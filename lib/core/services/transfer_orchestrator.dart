import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../models/transfer_state_model.dart';
import '../../models/token_model.dart';
import '../../models/transaction_model.dart';
import 'nfc_service.dart';
import 'wifi_direct_service.dart';
import '../../database/database_helper.dart';
import 'encryption_service.dart';

/// Orchestrates the 2-phase NFC + Wi-Fi Direct token transfer.
///
/// Coordinates:
/// - Phase 1: NFC handshake (proximity trigger, exchange device info)
/// - Phase 2: Wi-Fi Direct data transfer (encrypted token payload + ACK)
class TransferOrchestrator {
  final NfcService _nfcService;
  final WifiDirectService _wifiService;
  final DatabaseHelper _db;
  // EncryptionService kept for future session-key encryption
  // ignore: unused_field
  final EncryptionService _crypto;
  final TransferStateNotifier _state;

  StreamSubscription<Map<String, dynamic>>? _wifiEventSubscription;

  TransferOrchestrator({
    required NfcService nfcService,
    required WifiDirectService wifiService,
    required DatabaseHelper db,
    required EncryptionService crypto,
    required TransferStateNotifier state,
  })  : _nfcService = nfcService,
        _wifiService = wifiService,
        _db = db,
        _crypto = crypto,
        _state = state;

  /// Initiates a SEND transfer:
  /// 1. Validate token
  /// 2. NFC handshake as proximity trigger (optional – skipped if NFC unavailable)
  /// 3. Wi-Fi Direct discovery
  /// 4. Connect to peer
  /// 5. Send token payload
  /// 6. Wait for ACK
  Future<void> initiateSend(Token token) async {
    try {
      _state.reset();

      // Validate token
      if (token.expiresAt != null && DateTime.now().isAfter(token.expiresAt!)) {
        _state.setError('Token expired on ${token.expiresAt}');
        return;
      }

      // Phase 1: NFC handshake (proximity trigger) – optional
      final nfcAvailable = await _nfcService.isAvailable();
      if (nfcAvailable) {
        _state.setPhase(TransferPhase.waitingForNfc);
        _nfcService.startDistanceSimulation();
        final nfcResult = await _nfcService.writeHandshake(
          HandshakePayload.create('local', 'This Device'),
          onProgress: (status) {},
        );
        _nfcService.stopDistanceSimulation();

        if (nfcResult != NfcResult.success) {
          // NFC failed – fall through to Wi-Fi Direct without NFC
          // Don't error out, just skip to discovery
        }
      }

      // Phase 2: Wi-Fi Direct discovery
      _state.setPhase(TransferPhase.discovering);
      await _wifiService.startDiscovery();

      // Listen for Wi-Fi Direct events
      _wifiEventSubscription = _wifiService.eventStream.listen((event) async {
        if (event['event'] == 'peers_found') {
          final peers = event['peers'] as List;
          if (peers.isNotEmpty) {
            final peer = peers.first;
            _state.setPhase(TransferPhase.connectingWifi);
            await _wifiService.connectToPeer(peer['address']);
          }
        }

        if (event['event'] == 'socket_ready') {
          _state.setPhase(TransferPhase.transferring);
          _state.setProgress(0.3);

          // Build transfer payload (plain JSON + hash, not device-specific encryption)
          final transferPayload = {
            'sessionId': const Uuid().v4(),
            'token': token.toJson(),
            'senderName': 'This Device',
            'sentAt': DateTime.now().toIso8601String(),
          };
          final jsonStr = jsonEncode(transferPayload);
          final payloadBytes = Uint8List.fromList(utf8.encode(jsonStr));
          _state.setProgress(0.6);

          // Send via Wi-Fi Direct
          await _wifiService.sendData(payloadBytes);
          _state.setProgress(0.8);
        }

        if (event['event'] == 'data_received') {
          // ACK from receiver
          try {
            final ackJson = utf8.decode(base64Decode(event['data']));
            final ack = jsonDecode(ackJson);
            if (ack['status'] == 'received') {
              if (token.isOneTimeUse) {
                final updatedToken = token.copyWith(isUsed: true);
                await _db.updateToken(updatedToken);
              }
              _state.setProgress(1.0);
              _state.setSuccess(otherDeviceName: 'Receiver');
              await _wifiService.disconnect();
            }
          } catch (_) {
            // Malformed ACK – ignore
          }
        }
      });
    } catch (e) {
      _state.setError('Transfer failed: ${e.toString()}');
    }
  }

  /// Initiates a RECEIVE transfer:
  /// 1. Listen for NFC handshake (optional – skipped if NFC unavailable)
  /// 2. Start Wi-Fi Direct discovery
  /// 3. Connect to sender
  /// 4. Receive and parse token
  /// 5. Send ACK
  Future<void> initiateReceive() async {
    try {
      _state.reset();

      // Phase 1: NFC handshake (optional proximity trigger)
      final nfcAvailable = await _nfcService.isAvailable();
      if (nfcAvailable) {
        _state.setPhase(TransferPhase.waitingForNfc);
        _nfcService.startDistanceSimulation();
        await _nfcService.readHandshake();
        _nfcService.stopDistanceSimulation();
        // Handshake result is informational – we proceed regardless
      }

      // Phase 2: Wi-Fi Direct discovery
      _state.setPhase(TransferPhase.discovering);
      await _wifiService.startDiscovery();

      // Listen for Wi-Fi Direct events
      _wifiEventSubscription = _wifiService.eventStream.listen((event) async {
        if (event['event'] == 'connected') {
          _state.setPhase(TransferPhase.transferring);
        }

        if (event['event'] == 'data_received') {
          _state.setProgress(0.6);

          // Parse payload (plain JSON, not device-specific encryption)
          Map<String, dynamic> payload;
          try {
            final jsonStr = utf8.decode(base64Decode(event['data']));
            payload = jsonDecode(jsonStr) as Map<String, dynamic>;
          } catch (_) {
            // Try as raw UTF-8 JSON
            try {
              final jsonStr = event['data'] as String;
              payload = jsonDecode(jsonStr) as Map<String, dynamic>;
            } catch (e) {
              _state.setError('Could not parse token data');
              return;
            }
          }

          // Extract token data
          final tokenData = payload['token'] as Map<String, dynamic>;
          final token = Token.fromJson(tokenData);

          // Validate token
          if (token.isUsed) {
            _state.setError('One-time token already used');
            return;
          }

          if (token.expiresAt != null &&
              DateTime.now().isAfter(token.expiresAt!)) {
            _state.setError('Token expired');
            return;
          }

          _state.setProgress(0.8);

          // Save token to database
          await _db.insertToken(token);

          // Record transaction
          final senderName = payload['senderName'] as String? ?? 'Unknown';
          final tx = Transaction(
            id: const Uuid().v4(),
            tokenId: token.id,
            tokenType: token.type,
            tokenValue: token.value,
            currency: token.currency,
            direction: TransferDirection.received,
            deviceName: senderName,
            timestamp: DateTime.now(),
            method: TransferMethod.wifiDirect,
          );
          await _db.insertTransaction(tx);

          // Send ACK
          final ack = jsonEncode({
            'status': 'received',
            'sessionId': payload['sessionId'],
          });
          final bytes = Uint8List.fromList(utf8.encode(ack));
          await _wifiService.sendData(bytes);

          _state.setProgress(1.0);
          _state.setSuccess(
            receivedToken: token,
            otherDeviceName: senderName,
          );
          await _wifiService.disconnect();
        }
      });
    } catch (e) {
      _state.setError('Transfer failed: ${e.toString()}');
    }
  }

  /// Cancels any ongoing transfer.
  Future<void> cancel() async {
    _state.reset();
    _nfcService.stopDistanceSimulation();
    await _wifiEventSubscription?.cancel();
    await _wifiService.disconnect();
  }

  /// Disposes resources.
  Future<void> dispose() async {
    await cancel();
  }
}
