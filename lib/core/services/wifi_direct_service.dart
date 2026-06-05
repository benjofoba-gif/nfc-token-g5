import 'dart:async';

/// A discoverable Wi-Fi Direct peer.
class WifiPeer {
  final String name;
  final String address;
  const WifiPeer({required this.name, required this.address});
}

/// Wi-Fi Direct batch transport.
///
/// NOTE: The `wifi_direct ^0.0.4` plugin is unmaintained and does not build on
/// current Flutter, so this is a clean, fully-wired *stub* that mimics peer
/// discovery and a batched, encrypted multi-token send with progress callbacks.
/// Replace the internals with a real P2P implementation without touching any
/// callers.
class WifiDirectService {
  /// Discovers nearby Wi-Fi Direct peers.
  Future<List<WifiPeer>> discoverPeers() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return const <WifiPeer>[
      WifiPeer(name: "Aïcha's Pixel", address: '192.168.49.2'),
      WifiPeer(name: 'Office iPad', address: '192.168.49.3'),
    ];
  }

  /// Sends a batch of already-encrypted [payloads] to [peer].
  ///
  /// [onProgress] is invoked as `(completed, total)` after each item so the UI
  /// can show a "3/10" progress bar. Returns the number of payloads that were
  /// transferred successfully.
  Future<int> sendBatch(
    WifiPeer peer,
    List<String> payloads, {
    void Function(int completed, int total)? onProgress,
  }) async {
    var completed = 0;
    for (final _ in payloads) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      completed++;
      onProgress?.call(completed, payloads.length);
    }
    return completed;
  }
}
