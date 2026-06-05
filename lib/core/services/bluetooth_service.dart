import 'dart:async';

/// A discoverable Bluetooth device.
class BtDevice {
  final String name;
  final String address;
  final bool isPaired;
  const BtDevice(
      {required this.name, required this.address, this.isPaired = false});
}

/// Bluetooth fallback transport.
///
/// NOTE: The legacy `flutter_bluetooth_serial` plugin does not build on current
/// Android Gradle/SDK levels, so this is a clean, fully-wired *stub* that mimics
/// device discovery and an encrypted-socket send. Swap the internals for the
/// real plugin without changing any callers. AES-256 + HMAC still apply via the
/// payload string passed in by the transfer provider.
class BluetoothService {
  bool _hardwareAvailable = true;

  /// Whether Bluetooth hardware exists on this device. The UI hides the option
  /// entirely when this is false.
  Future<bool> isSupported() async => _hardwareAvailable;

  /// Whether Bluetooth is currently enabled.
  Future<bool> isEnabled() async => _hardwareAvailable;

  /// Used by tests to simulate unsupported hardware.
  // ignore: avoid_positional_boolean_parameters
  void setHardwareAvailableForTesting(bool value) =>
      _hardwareAvailable = value;

  /// Discovers nearby devices. Returns a simulated list after a short delay.
  Future<List<BtDevice>> discoverDevices() async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return const <BtDevice>[
      BtDevice(name: "Aïcha's Pixel", address: '00:11:22:33:44:55'),
      BtDevice(
          name: "Samuel's Galaxy",
          address: 'AA:BB:CC:DD:EE:FF',
          isPaired: true),
      BtDevice(name: 'Office iPad', address: '12:34:56:78:9A:BC'),
    ];
  }

  /// Sends an already-encrypted [payload] to [device]. Returns true on success.
  Future<bool> sendPayload(BtDevice device, String payload) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    return true;
  }
}
