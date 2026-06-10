import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/dimensions.dart';
import '../core/services/bluetooth_service.dart';
import '../core/services/encryption_service.dart';
import '../core/services/nearby_share_service.dart';
import '../core/services/nfc_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/wifi_direct_service.dart';
import '../core/services/transfer_orchestrator.dart';
import '../database/database_helper.dart';
import '../models/token_model.dart';
import '../models/transaction_model.dart';
import '../models/transfer_state_model.dart';

/// Lifecycle of a transfer session, surfaced to the transfer screens.
enum TransferState {
  idle,
  scanning, // waiting for proximity
  inRange, // within 4 cm, stabilising
  transferring, // writing/reading payload
  success,
  tooFar,
  timeout,
  error,
}

/// Coordinates token transfers across NFC (primary), Bluetooth, Wi-Fi Direct
/// (batch) and QR fallbacks, enforcing the hard 4 cm proximity rule for NFC.
///
/// On success it persists a [Transaction], marks one-time tokens used, registers
/// the contact, and fires a local notification. Supports a 5-second Undo window.
class TransferProvider extends ChangeNotifier {
  TransferProvider({
    required NfcService nfc,
    required EncryptionService encryption,
    NotificationService? notifications,
    BluetoothService? bluetooth,
    WifiDirectService? wifiDirect,
    NearbyShareService? nearbyShare,
    DatabaseHelper? db,
  })  : _nfc = nfc,
        _encryption = encryption,
        _notifications = notifications,
        _bluetooth = bluetooth ?? BluetoothService(),
        _wifiDirect = wifiDirect ?? WifiDirectService(),
        _nearbyShare = nearbyShare ?? NearbyShareService(),
        _db = db ?? DatabaseHelper.instance,
        _orchestratorState = TransferStateNotifier() {
    _orchestrator = TransferOrchestrator(
      nfcService: nfc,
      wifiService: _wifiDirect,
      db: _db,
      crypto: encryption,
      state: _orchestratorState,
    );
  }

  final NfcService _nfc;
  final EncryptionService _encryption;
  final NotificationService? _notifications;
  final BluetoothService _bluetooth;
  final WifiDirectService _wifiDirect;
  final NearbyShareService _nearbyShare;
  final DatabaseHelper _db;
  final Uuid _uuid = const Uuid();

  late final TransferOrchestrator _orchestrator;
  final TransferStateNotifier _orchestratorState;

  static const Duration _stableThreshold = Duration(milliseconds: 300);

  TransferState _state = TransferState.idle;
  double _distance = 5.0;
  String? _errorMessage;
  Transaction? _lastTransaction;
  Token? _lastReceivedToken;
  bool _undoConsumed = false;

  StreamSubscription<double>? _distanceSub;
  DateTime? _inRangeSince;
  Completer<bool>? _proximityCompleter;

  // ── Getters ──────────────────────────────────────────────────────────────
  TransferState get state => _state;
  double get distance => _distance;
  String? get errorMessage => _errorMessage;
  Transaction? get lastTransaction => _lastTransaction;
  Token? get lastReceivedToken => _lastReceivedToken;

  /// Whether the live distance is within the enforced 4 cm limit.
  bool get inRange => _distance <= AppDimens.maxTransferCm;

  void _set(TransferState s, {String? error}) {
    _state = s;
    _errorMessage = error;
    notifyListeners();
  }

  /// Expose Bluetooth/Wi-Fi/Nearby services for the connection-picker UIs.
  BluetoothService get bluetooth => _bluetooth;
  WifiDirectService get wifiDirect => _wifiDirect;
  NearbyShareService get nearbyShare => _nearbyShare;

  /// Expose the orchestrator state for UI to observe Wi-Fi Direct transfer phases.
  TransferStateNotifier get orchestratorState => _orchestratorState;

  /// Builds a transferable payload for [token], tagging the sender.
  /// Uses base64-encoded JSON with a SHA-256 integrity hash.
  /// NOT device-specific encryption so any device can receive it.
  String buildPayload(Token token, String senderName) {
    final payload = token.toJson()
      ..['_sender'] = senderName
      ..['_timestamp'] = DateTime.now().toIso8601String();
    final jsonStr = jsonEncode(payload);
    final integrity = sha256.convert(utf8.encode(jsonStr)).toString();
    final envelope = {
      'v': '1',
      'data': base64Encode(utf8.encode(jsonStr)),
      'hash': integrity,
    };
    return base64Encode(utf8.encode(jsonEncode(envelope)));
  }

  // ── NFC send ───────────────────────────────────────────────────────────

  /// Runs the full NFC send flow for [token].
  ///
  /// Waits until the simulated distance is ≤ 4 cm and stable for 300 ms, then
  /// writes the transferable payload. Returns the created [Transaction] on success
  /// or null on failure (state reflects the reason).
  Future<Transaction?> sendViaNfc(
    Token token, {
    required String senderName,
    String? note,
    bool notificationsEnabled = true,
  }) async {
    _undoConsumed = false;
    _set(TransferState.scanning);
    _nfc.startDistanceSimulation();
    _listenDistance();

    final reached = await _awaitProximity();
    if (!reached) {
      _stopDistance();
      return null; // state already set to tooFar/timeout
    }

    _set(TransferState.transferring);
    final payload = buildPayload(token, senderName);
    final result = await _nfc.writeToken(payload);
    _stopDistance();

    if (result != NfcResult.success) {
      _set(_mapError(result), error: _errorText(result));
      return null;
    }

    final tx = await _recordSend(
      token,
      method: TransferMethod.nfc,
      deviceName: 'Nearby device',
      note: note,
      notificationsEnabled: notificationsEnabled,
    );
    _set(TransferState.success);
    return tx;
  }

  /// Begins listening to the proximity stream; completes [_proximityCompleter]
  /// once a stable in-range reading is observed.
  void _listenDistance() {
    _inRangeSince = null;
    _proximityCompleter = Completer<bool>();
    _distanceSub = _nfc.distanceStream.listen((d) {
      _distance = d;
      if (d <= AppDimens.maxTransferCm) {
        _inRangeSince ??= DateTime.now();
        if (_state == TransferState.scanning ||
            _state == TransferState.tooFar) {
          _set(TransferState.inRange);
        }
        final stableFor = DateTime.now().difference(_inRangeSince!);
        if (stableFor >= _stableThreshold &&
            !(_proximityCompleter?.isCompleted ?? true)) {
          _proximityCompleter?.complete(true);
        }
      } else {
        _inRangeSince = null;
        if (_state == TransferState.inRange ||
            _state == TransferState.scanning) {
          _set(TransferState.tooFar,
              error: 'Devices too far apart. Keep within 4 cm.');
        }
      }
      notifyListeners();
    });
  }

  Future<bool> _awaitProximity() async {
    try {
      return await _proximityCompleter!.future
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      _set(TransferState.timeout,
          error: 'Transfer timed out. Please try again.');
      return false;
    }
  }

  void _stopDistance() {
    _distanceSub?.cancel();
    _distanceSub = null;
    _nfc.stopDistanceSimulation();
    _inRangeSince = null;
  }

  // ── NFC receive ──────────────────────────────────────────────────────────

  /// Listens for an incoming NFC token, decrypts + validates it, persists the
  /// token and a received [Transaction]. Returns the transaction or null.
  Future<Transaction?> receiveViaNfc({
    bool notificationsEnabled = true,
  }) async {
    _set(TransferState.scanning);
    final raw = await _nfc.readToken();
    if (raw == null) {
      _set(TransferState.timeout,
          error: 'No token received. Please try again.');
      return null;
    }
    return _ingestPayload(raw,
        method: TransferMethod.nfc,
        notificationsEnabled: notificationsEnabled);
  }

  // ── Bluetooth send ─────────────────────────────────────────────────────

  /// Sends [token] over Bluetooth to [device].
  Future<Transaction?> sendViaBluetooth(
    Token token,
    BtDevice device, {
    required String senderName,
    String? note,
    bool notificationsEnabled = true,
  }) async {
    _undoConsumed = false;
    _set(TransferState.transferring);
    final connected = await _bluetooth.connect(device.address);
    if (!connected) {
      _set(TransferState.error, error: 'Bluetooth connection failed.');
      return null;
    }
    final ok = await _bluetooth.sendPayload(buildPayload(token, senderName));
    if (!ok) {
      _set(TransferState.error, error: 'Bluetooth transfer failed.');
      return null;
    }
    final tx = await _recordSend(
      token,
      method: TransferMethod.bluetooth,
      deviceName: device.name,
      note: note,
      notificationsEnabled: notificationsEnabled,
    );
    _set(TransferState.success);
    return tx;
  }

  // ── Wi-Fi Direct batch send ────────────────────────────────────────────

  /// Sends multiple [tokens] over Wi-Fi Direct to [peer], recording one
  /// transaction per token. [onProgress] reports `(completed, total)`.
  Future<List<Transaction>> sendBatchViaWifi(
    List<Token> tokens,
    WifiPeer peer, {
    required String senderName,
    void Function(int completed, int total)? onProgress,
    bool notificationsEnabled = true,
  }) async {
    _set(TransferState.transferring);
    final payloads =
        tokens.map((t) => buildPayload(t, senderName)).toList();
    final sentCount = await _wifiDirect.sendBatch(peer, payloads,
        onProgress: onProgress);

    final txs = <Transaction>[];
    for (var i = 0; i < sentCount && i < tokens.length; i++) {
      txs.add(await _recordSend(
        tokens[i],
        method: TransferMethod.wifiDirect,
        deviceName: peer.name,
        notificationsEnabled: false,
      ));
    }
    if (notificationsEnabled && _notifications != null && txs.isNotEmpty) {
      await _notifications.showSent(
        type: txs.first.tokenType,
        value: txs.fold(0, (s, t) => s + t.tokenValue),
        currency: txs.first.currency,
        deviceName: peer.name,
      );
    }
    _set(TransferState.success);
    return txs;
  }

  // ── Wi-Fi Direct 2-phase transfer (NFC + Wi-Fi) ─────────────────────────────

  /// Initiates a 2-phase NFC + Wi-Fi Direct send for a single [token].
  /// Phase 1: NFC handshake as proximity trigger
  /// Phase 2: Wi-Fi Direct encrypted transfer
  Future<void> sendViaWifiDirect2Phase(Token token) async {
    await _orchestrator.initiateSend(token);
  }

  /// Initiates a 2-phase NFC + Wi-Fi Direct receive.
  /// Phase 1: NFC handshake as proximity trigger
  /// Phase 2: Wi-Fi Direct encrypted transfer
  Future<void> receiveViaWifiDirect2Phase() async {
    await _orchestrator.initiateReceive();
  }

  /// Cancels an ongoing 2-phase Wi-Fi Direct transfer.
  Future<void> cancelWifiDirect2Phase() async {
    await _orchestrator.cancel();
  }

  // ── Nearby Share (Quick Share technology) ────────────────────────────────────

  StreamSubscription<Map<String, dynamic>>? _nearbyPayloadSub;

  /// Sends [token] to a nearby device using Google's Nearby Connections API.
  /// This is the same tech behind Quick Share — uses BLE for discovery,
  /// then auto-upgrades to Wi-Fi Direct for fast transfer.
  Future<Transaction?> sendViaNearbyShare(
    Token token, {
    required String senderName,
    String? note,
    bool notificationsEnabled = true,
  }) async {
    _undoConsumed = false;
    _set(TransferState.scanning);

    // Check permissions
    final permitted = await _nearbyShare.checkPermissions();
    if (!permitted) {
      _set(TransferState.error, error: _nearbyShare.errorMessage ?? 'Permissions denied');
      return null;
    }

    // Start advertising so the receiver can find us
    final advertised = await _nearbyShare.startAdvertising(senderName);
    if (!advertised) {
      _set(TransferState.error, error: _nearbyShare.errorMessage ?? 'Could not start advertising');
      return null;
    }

    // Wait for a connection (timeout 60s — give receiver more time to discover)
    NearbyShareState connected;
    try {
      connected = await _nearbyShare.stateStream
          .firstWhere(
            (s) => s == NearbyShareState.connected || s == NearbyShareState.error,
            orElse: () => NearbyShareState.error,
          )
          .timeout(const Duration(seconds: 60), onTimeout: () => NearbyShareState.error);
    } catch (_) {
      connected = NearbyShareState.error;
    }

    if (connected != NearbyShareState.connected) {
      await _nearbyShare.stopAll();
      _set(TransferState.error,
          error: _nearbyShare.errorMessage ?? 'No device connected in time');
      return null;
    }

    // Wait a moment for the connection to fully stabilize on both sides
    await Future.delayed(const Duration(seconds: 1));

    // Send the token payload
    _set(TransferState.transferring);
    final endpointId = _nearbyShare.connectedEndpointId!;
    final payload = {
      'sessionId': _uuid.v4(),
      'token': token.toJson(),
      'senderName': senderName,
      'sentAt': DateTime.now().toIso8601String(),
    };
    await _nearbyShare.sendTokenPayload(endpointId, payload);

    // Wait for the payload to be delivered (2s to ensure receiver gets it)
    await Future.delayed(const Duration(seconds: 2));

    final tx = await _recordSend(
      token,
      method: TransferMethod.nearbyShare,
      deviceName: _nearbyShare.connectedEndpointName ?? 'Nearby device',
      note: note,
      notificationsEnabled: notificationsEnabled,
    );

    await _nearbyShare.stopAll();
    _set(TransferState.success);
    return tx;
  }

  /// Starts listening for a nearby token transfer.
  /// Returns the received [Transaction] or null on failure.
  Future<Transaction?> receiveViaNearbyShare({
    required String userName,
    bool notificationsEnabled = true,
  }) async {
    _set(TransferState.scanning);

    // Check permissions
    final permitted = await _nearbyShare.checkPermissions();
    if (!permitted) {
      _set(TransferState.error, error: _nearbyShare.errorMessage ?? 'Permissions denied');
      return null;
    }

    // Set up payload listener BEFORE anything else so we never miss data
    final completer = Completer<Transaction?>();
    _nearbyPayloadSub = _nearbyShare.receivedPayload.listen((data) async {
      if (completer.isCompleted) return;

      final senderName = data['senderName'] as String? ?? 'Unknown';
      final tokenData = data['token'] as Map<String, dynamic>?;
      if (tokenData == null) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }

      Token token;
      try {
        token = Token.fromJson(tokenData)..id = _uuid.v4();
      } catch (_) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }

      await _db.insertToken(token);
      final tx = Transaction(
        id: _uuid.v4(),
        tokenId: token.id,
        tokenType: token.type,
        tokenValue: token.value,
        currency: token.currency,
        direction: TransferDirection.received,
        deviceName: senderName,
        timestamp: DateTime.now(),
        method: TransferMethod.nearbyShare,
      );
      await _db.insertTransaction(tx);
      await _db.updateContactTransferCount(senderName);

      _lastReceivedToken = token;
      _lastTransaction = tx;

      if (notificationsEnabled && _notifications != null) {
        await _notifications.showReceived(
          type: token.type,
          value: token.value,
          currency: token.currency,
          deviceName: senderName,
        );
      }

      if (!completer.isCompleted) completer.complete(tx);
    });

    // Start discovering
    final discovering = await _nearbyShare.startDiscovering(userName);
    if (!discovering) {
      await _nearbyPayloadSub?.cancel();
      _nearbyPayloadSub = null;
      _set(TransferState.error, error: _nearbyShare.errorMessage ?? 'Could not start discovery');
      return null;
    }

    // Poll for discovered endpoints (timeout 60s)
    final endpointDeadline = DateTime.now().add(const Duration(seconds: 60));
    while (_nearbyShare.discoveredEndpoints.isEmpty &&
        DateTime.now().isBefore(endpointDeadline) &&
        _nearbyShare.state != NearbyShareState.error) {
      await Future.delayed(const Duration(milliseconds: 500));
    }

    // Auto-connect to the first discovered endpoint
    if (_nearbyShare.discoveredEndpoints.isEmpty) {
      await _nearbyPayloadSub?.cancel();
      _nearbyPayloadSub = null;
      await _nearbyShare.stopAll();
      _set(TransferState.timeout, error: 'No nearby device found. Make sure the sender is advertising.');
      return null;
    }

    final endpoint = _nearbyShare.discoveredEndpoints.first;
    await _nearbyShare.requestConnection(userName, endpoint.id);

    // Wait for connection (timeout 30s)
    NearbyShareState connected;
    try {
      connected = await _nearbyShare.stateStream
          .firstWhere(
            (s) => s == NearbyShareState.connected || s == NearbyShareState.error,
            orElse: () => NearbyShareState.error,
          )
          .timeout(const Duration(seconds: 30), onTimeout: () => NearbyShareState.error);
    } catch (_) {
      connected = NearbyShareState.error;
    }

    if (connected != NearbyShareState.connected) {
      await _nearbyPayloadSub?.cancel();
      _nearbyPayloadSub = null;
      await _nearbyShare.stopAll();
      _set(TransferState.error, error: _nearbyShare.errorMessage ?? 'Connection failed');
      return null;
    }

    _set(TransferState.transferring);

    // Wait for payload with timeout (60s — give sender plenty of time)
    final tx = await completer.future
        .timeout(const Duration(seconds: 60), onTimeout: () => null);

    await _nearbyPayloadSub?.cancel();
    _nearbyPayloadSub = null;
    await _nearbyShare.stopAll();

    if (tx != null) {
      _set(TransferState.success);
    } else {
      _set(TransferState.error, error: 'No token received.');
    }
    return tx;
  }

  /// Stops any ongoing Nearby Share operation.
  Future<void> stopNearbyShare() async {
    await _nearbyPayloadSub?.cancel();
    _nearbyPayloadSub = null;
    await _nearbyShare.stopAll();
    _set(TransferState.idle);
  }

  // ── QR fallback ────────────────────────────────────────────────────────

  /// Encodes [token] to an encrypted QR payload string.
  String qrPayload(Token token, String senderName) =>
      buildPayload(token, senderName);

  /// Records a QR-based send (after the recipient scans the code).
  Future<Transaction?> recordQrSend(
    Token token, {
    String? note,
    bool notificationsEnabled = true,
  }) async {
    final tx = await _recordSend(
      token,
      method: TransferMethod.qrCode,
      deviceName: 'QR recipient',
      note: note,
      notificationsEnabled: notificationsEnabled,
    );
    _set(TransferState.success);
    return tx;
  }

  /// Ingests a scanned QR [raw] payload as a received token.
  Future<Transaction?> receiveViaQr(
    String raw, {
    bool notificationsEnabled = true,
  }) {
    return _ingestPayload(raw,
        method: TransferMethod.qrCode,
        notificationsEnabled: notificationsEnabled);
  }

  // ── Shared helpers ───────────────────────────────────────────────────────

  /// Parses a transferable payload [raw], validates integrity, persists the
  /// received token + transaction.
  Future<Transaction?> _ingestPayload(
    String raw, {
    required TransferMethod method,
    required bool notificationsEnabled,
  }) async {
    Map<String, dynamic> json;
    try {
      // Decode the outer envelope
      final envelopeStr = utf8.decode(base64Decode(raw));
      final envelope = jsonDecode(envelopeStr) as Map<String, dynamic>;

      // Verify integrity hash
      final dataB64 = envelope['data'] as String?;
      final expectedHash = envelope['hash'] as String?;
      if (dataB64 == null || expectedHash == null) {
        _set(TransferState.error, error: 'Invalid token format');
        return null;
      }

      final jsonStr = utf8.decode(base64Decode(dataB64));
      final actualHash = sha256.convert(utf8.encode(jsonStr)).toString();
      if (actualHash != expectedHash) {
        _set(TransferState.error, error: 'Token integrity check failed');
        return null;
      }

      json = jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      // Try legacy encrypted format for backward compatibility
      try {
        json = _encryption.decryptPayload(raw);
      } on TokenDecryptionException catch (e) {
        _set(TransferState.error, error: e.message);
        return null;
      } catch (_) {
        _set(TransferState.error, error: 'Unrecognized token format');
        return null;
      }
    }

    final senderName = (json['_sender'] as String?) ?? 'Unknown device';
    Token token;
    try {
      token = Token.fromJson(json)..id = _uuid.v4(); // fresh local id
    } catch (_) {
      _set(TransferState.error, error: 'This QR code is not a valid token');
      return null;
    }

    await _db.insertToken(token);
    final tx = Transaction(
      id: _uuid.v4(),
      tokenId: token.id,
      tokenType: token.type,
      tokenValue: token.value,
      currency: token.currency,
      direction: TransferDirection.received,
      deviceName: senderName,
      timestamp: DateTime.now(),
      method: method,
    );
    await _db.insertTransaction(tx);
    await _db.updateContactTransferCount(senderName);

    _lastReceivedToken = token;
    _lastTransaction = tx;

    if (notificationsEnabled && _notifications != null) {
      await _notifications.showReceived(
        type: token.type,
        value: token.value,
        currency: token.currency,
        deviceName: senderName,
      );
    }
    _set(TransferState.success);
    return tx;
  }

  /// Persists a sent transaction, marks one-time tokens used, updates the
  /// contact and fires a notification.
  Future<Transaction> _recordSend(
    Token token, {
    required TransferMethod method,
    required String deviceName,
    String? note,
    required bool notificationsEnabled,
  }) async {
    if (token.isOneTimeUse) {
      await _db.updateToken(token.copyWith(isUsed: true));
    }
    final tx = Transaction(
      id: _uuid.v4(),
      tokenId: token.id,
      tokenType: token.type,
      tokenValue: token.value,
      currency: token.currency,
      direction: TransferDirection.sent,
      deviceName: deviceName,
      transferNote: note,
      timestamp: DateTime.now(),
      method: method,
    );
    await _db.insertTransaction(tx);
    await _db.updateContactTransferCount(deviceName);
    _lastTransaction = tx;

    if (notificationsEnabled && _notifications != null) {
      await _notifications.showSent(
        type: token.type,
        value: token.value,
        currency: token.currency,
        deviceName: deviceName,
      );
    }
    return tx;
  }

  /// Undoes the last *sent* transfer if still within the 5-second window.
  ///
  /// Deletes the transaction and restores a one-time token's `isUsed` flag.
  Future<bool> undoLast() async {
    final tx = _lastTransaction;
    if (tx == null || _undoConsumed) return false;
    _undoConsumed = true;
    await _db.deleteTransaction(tx.id);
    final token = await _db.getTokenById(tx.tokenId);
    if (token != null && token.isOneTimeUse && token.isUsed) {
      await _db.updateToken(token.copyWith(isUsed: false));
    }
    _lastTransaction = null;
    notifyListeners();
    return true;
  }

  /// Resets transient transfer state back to idle.
  void reset() {
    _stopDistance();
    _distance = 5.0;
    _errorMessage = null;
    _state = TransferState.idle;
    notifyListeners();
  }

  TransferState _mapError(NfcResult r) {
    switch (r) {
      case NfcResult.timeout:
        return TransferState.timeout;
      case NfcResult.tooFar:
        return TransferState.tooFar;
      default:
        return TransferState.error;
    }
  }

  String _errorText(NfcResult r) {
    switch (r) {
      case NfcResult.unavailable:
        return 'NFC is unavailable on this device.';
      case NfcResult.timeout:
        return 'Transfer timed out. Please try again.';
      case NfcResult.tooFar:
        return 'Devices too far apart. Keep within 4 cm.';
      default:
        return 'Transfer failed. Please try again.';
    }
  }

  @override
  void dispose() {
    _stopDistance();
    _orchestrator.dispose();
    super.dispose();
  }
}
