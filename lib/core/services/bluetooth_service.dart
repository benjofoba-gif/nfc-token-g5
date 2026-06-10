import 'dart:async';

/// A discoverable Bluetooth device.
class BtDevice {
  final String name;
  final String address;
  final bool isPaired;
  const BtDevice(
      {required this.name, required this.address, this.isPaired = false});
}

/// Bluetooth service for 2-phase NFC + Bluetooth transfer.
///
/// NOTE: The legacy `flutter_bluetooth_serial` plugin does not build on current
/// Android Gradle/SDK levels. This is a stub that implements the full interface
/// needed for the 2-phase transfer. Swap internals for a working implementation
/// when a compatible Bluetooth plugin becomes available.
///
/// Handles:
/// - Making device discoverable (receiver side)
/// - Connecting to specific address (sender side)
/// - Sending encrypted token payloads over socket
/// - Receiving payloads and sending ACK
class BluetoothService {
  bool _isConnected = false;
  bool _isDiscoverable = false;
  final _connectionController = StreamController<bool>.broadcast();
  String? _connectedAddress;

  /// Stream that emits when connection state changes.
  Stream<bool> get connectionStream => _connectionController.stream;

  /// Whether Bluetooth hardware is available.
  Future<bool> isSupported() async => true;

  /// Whether Bluetooth is currently enabled.
  Future<bool> isEnabled() async => true;

  /// Enable Bluetooth (prompts user if needed).
  Future<bool> enable() async => true;

  /// Get this device's name and address.
  Future<BtDevice?> getLocalDevice() async {
    return BtDevice(
      name: 'My Device',
      address: 'AA:BB:CC:DD:EE:FF',
    );
  }

  /// Make device discoverable for [duration] (receiver side).
  /// Returns true if successful.
  Future<bool> makeDiscoverable({Duration duration = const Duration(seconds: 120)}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _isDiscoverable = true;
    return true;
  }

  /// Start listening for incoming connections (receiver side).
  /// Returns a stream that emits the connected address when a device connects.
  Stream<String> listenForConnections() async* {
    // Stub: simulate connection after delay
    await Future.delayed(const Duration(seconds: 2));
    yield 'XX:XX:XX:XX:XX:XX';
  }

  /// Connect to device at [address] (sender side).
  /// Returns true on success.
  Future<bool> connect(String address) async {
    await Future.delayed(const Duration(milliseconds: 800));
    _isConnected = true;
    _connectedAddress = address;
    _connectionController.add(true);
    return true;
  }

  /// Send encrypted [payload] over current connection.
  /// Returns true on success.
  Future<bool> sendPayload(String payload) async {
    if (!_isConnected) return false;
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  /// Receive data from current connection as a string.
  /// Returns null if no data or connection closed.
  Future<String?> receiveData() async {
    if (!_isConnected) return null;
    await Future.delayed(const Duration(milliseconds: 300));
    // Stub: return null - real implementation would read from socket
    return null;
  }

  /// Close current connection.
  Future<void> disconnect() async {
    _isConnected = false;
    _connectedAddress = null;
    _connectionController.add(false);
  }

  /// Stop discovery and clean up.
  Future<void> dispose() async {
    await disconnect();
    await _connectionController.close();
  }
}
