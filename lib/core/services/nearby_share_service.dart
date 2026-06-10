import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

/// State of the Nearby Share transfer.
enum NearbyShareState {
  idle,
  advertising,
  discovering,
  connecting,
  connected,
  transferring,
  success,
  error,
}

/// A discovered nearby endpoint.
class NearbyEndpoint {
  final String id;
  final String name;
  const NearbyEndpoint({required this.id, required this.name});
}

/// Service for phone-to-phone token transfer using Google's Nearby Connections API.
///
/// This is the same technology behind Quick Share on Android:
/// - Discovery uses Bluetooth/BLE
/// - Data transfer automatically upgrades to Wi-Fi Direct or Wi-Fi hotspot
/// - Fully offline, no internet required
/// - No NFC tag needed — works phone-to-phone directly
class NearbyShareService extends ChangeNotifier {
  static const _serviceId = 'com.ict218.nfc_token_app';

  NearbyShareState _state = NearbyShareState.idle;
  String? _errorMessage;
  String? _connectedEndpointId;
  String? _connectedEndpointName;
  final List<NearbyEndpoint> _discoveredEndpoints = [];

  // Stream controllers for UI
  final StreamController<NearbyShareState> _stateController =
      StreamController<NearbyShareState>.broadcast();
  final StreamController<double> _progressController =
      StreamController<double>.broadcast();
  final StreamController<Map<String, dynamic>> _receivedPayloadController =
      StreamController<Map<String, dynamic>>.broadcast();

  NearbyShareState get state => _state;
  String? get errorMessage => _errorMessage;
  String? get connectedEndpointId => _connectedEndpointId;
  String? get connectedEndpointName => _connectedEndpointName;
  List<NearbyEndpoint> get discoveredEndpoints =>
      List.unmodifiable(_discoveredEndpoints);

  Stream<NearbyShareState> get stateStream => _stateController.stream;
  Stream<double> get progressStream => _progressController.stream;
  Stream<Map<String, dynamic>> get receivedPayload =>
      _receivedPayloadController.stream;

  void _setState(NearbyShareState s, {String? error}) {
    _state = s;
    _errorMessage = error;
    _stateController.add(s);
    notifyListeners();
  }

  /// Checks and requests required permissions for Nearby Connections.
  Future<bool> checkPermissions() async {
    try {
      final statuses = await [
        Permission.bluetooth,
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
        Permission.bluetoothAdvertise,
        Permission.location,
        Permission.nearbyWifiDevices,
      ].request();

      final bluetoothOk = statuses[Permission.bluetooth]?.isGranted == true ||
          statuses[Permission.bluetoothConnect]?.isGranted == true;
      final locationOk = statuses[Permission.location]?.isGranted == true ||
          statuses[Permission.location]?.isLimited == true;

      if (!bluetoothOk && !locationOk) {
        _setState(NearbyShareState.error,
            error: 'Permissions denied. Enable Bluetooth and Location.');
        return false;
      }
      return true;
    } catch (e) {
      _setState(NearbyShareState.error,
          error: 'Permissions check failed: $e');
      return false;
    }
  }

  /// SENDER: Start advertising this device so receivers can find it.
  Future<bool> startAdvertising(String userName) async {
    try {
      _setState(NearbyShareState.advertising);
      _discoveredEndpoints.clear();

      final started = await Nearby().startAdvertising(
        userName,
        Strategy.P2P_STAR,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: _serviceId,
      );

      if (!started) {
        _setState(NearbyShareState.error,
            error: 'Could not start advertising');
        return false;
      }
      return true;
    } catch (e) {
      _setState(NearbyShareState.error,
          error: 'Advertising failed: $e');
      return false;
    }
  }

  /// RECEIVER: Start discovering nearby advertisers.
  Future<bool> startDiscovering(String userName) async {
    try {
      _setState(NearbyShareState.discovering);
      _discoveredEndpoints.clear();

      final started = await Nearby().startDiscovery(
        userName,
        Strategy.P2P_STAR,
        onEndpointFound: (id, name, serviceId) {
          _discoveredEndpoints
              .add(NearbyEndpoint(id: id, name: name));
          notifyListeners();
        },
        onEndpointLost: (id) {
          if (id != null) {
            _discoveredEndpoints.removeWhere((e) => e.id == id);
          }
          notifyListeners();
        },
        serviceId: _serviceId,
      );

      if (!started) {
        _setState(NearbyShareState.error,
            error: 'Could not start discovery');
        return false;
      }
      return true;
    } catch (e) {
      _setState(NearbyShareState.error,
          error: 'Discovery failed: $e');
      return false;
    }
  }

  /// Request connection to a discovered endpoint.
  Future<void> requestConnection(String userName, String endpointId) async {
    try {
      _setState(NearbyShareState.connecting);
      await Nearby().requestConnection(
        userName,
        endpointId,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
      );
    } catch (e) {
      _setState(NearbyShareState.error,
          error: 'Connection failed: $e');
    }
  }

  /// Accept an incoming connection (called by both sides after handshake).
  Future<void> acceptConnection(String endpointId) async {
    try {
      await Nearby().acceptConnection(
        endpointId,
        onPayLoadRecieved: _onPayloadReceived,
        onPayloadTransferUpdate: _onPayloadTransferUpdate,
      );
      _connectedEndpointId = endpointId;
      _setState(NearbyShareState.connected);
    } catch (e) {
      _setState(NearbyShareState.error,
          error: 'Accept failed: $e');
    }
  }

  /// Send a token payload to the connected endpoint.
  Future<void> sendTokenPayload(String endpointId, Map<String, dynamic> payload) async {
    try {
      _setState(NearbyShareState.transferring);
      final jsonStr = jsonEncode(payload);
      final bytes = Uint8List.fromList(jsonStr.codeUnits);
      await Nearby().sendBytesPayload(endpointId, bytes);
      _progressController.add(1.0);
    } catch (e) {
      _setState(NearbyShareState.error,
          error: 'Send failed: $e');
    }
  }

  /// Stop all advertising, discovery, and connections.
  Future<void> stopAll() async {
    try {
      await Nearby().stopAdvertising();
    } catch (_) {}
    try {
      await Nearby().stopDiscovery();
    } catch (_) {}
    try {
      await Nearby().stopAllEndpoints();
    } catch (_) {}
    _discoveredEndpoints.clear();
    _connectedEndpointId = null;
    _connectedEndpointName = null;
    _setState(NearbyShareState.idle);
  }

  // ── Callbacks ──────────────────────────────────────────────────────────

  void _onConnectionInitiated(String endpointId, ConnectionInfo info) {
    // Auto-accept incoming connections
    _connectedEndpointName = info.endpointName;
    notifyListeners();
    acceptConnection(endpointId);
  }

  void _onConnectionResult(String endpointId, Status status) {
    if (status == Status.CONNECTED) {
      _connectedEndpointId = endpointId;
      _setState(NearbyShareState.connected);
      // Once connected, ensure we accept on this side too (both sides need accept)
      try {
        Nearby().acceptConnection(
          endpointId,
          onPayLoadRecieved: _onPayloadReceived,
          onPayloadTransferUpdate: _onPayloadTransferUpdate,
        );
      } catch (_) {
        // Already accepted — ignore
      }
    } else {
      _setState(NearbyShareState.error,
          error: 'Connection rejected');
    }
  }

  void _onDisconnected(String endpointId) {
    _connectedEndpointId = null;
    _connectedEndpointName = null;
    if (_state != NearbyShareState.success) {
      _setState(NearbyShareState.error,
          error: 'Device disconnected');
    }
  }

  void _onPayloadReceived(String endpointId, Payload payload) {
    if (payload.type == PayloadType.BYTES && payload.bytes != null) {
      try {
        final jsonStr = String.fromCharCodes(payload.bytes!);
        final data = jsonDecode(jsonStr) as Map<String, dynamic>;
        _receivedPayloadController.add(data);
        _setState(NearbyShareState.success);
      } catch (e) {
        _setState(NearbyShareState.error,
            error: 'Invalid payload received');
      }
    }
  }

  void _onPayloadTransferUpdate(
      String endpointId, PayloadTransferUpdate update) {
    if (update.status == PayloadStatus.IN_PROGRESS) {
      final progress = update.totalBytes > 0
          ? update.bytesTransferred / update.totalBytes
          : 0.0;
      _progressController.add(progress);
    }
  }

  @override
  void dispose() {
    stopAll();
    _stateController.close();
    _progressController.close();
    _receivedPayloadController.close();
    super.dispose();
  }
}
