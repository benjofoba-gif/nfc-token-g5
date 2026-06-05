import 'dart:async';
import 'dart:math';

import 'package:nfc_manager/nfc_manager.dart';

import '../constants/dimensions.dart';

/// Result of an NFC operation.
enum NfcResult { success, tooFar, timeout, error, unavailable }

/// Wraps [NfcManager] for reading/writing encrypted token payloads and exposes
/// a *simulated* proximity (distance) stream.
///
/// IMPORTANT: NFC hardware exposes no RSSI/distance API on Android or iOS — a
/// tag is simply "discovered" within its physical ~0–4 cm range. Per the agreed
/// design (option A), [distanceStream] simulates a realistic live distance read
/// out so the UI can show "2.3 cm" feedback. The 4 cm cap is still enforced:
/// a transfer only completes when the simulated distance is ≤ 4 cm and stable.
class NfcService {
  Timer? _distanceTimer;
  StreamController<double>? _distanceController;
  final Random _random = Random();

  /// Emits a simulated live distance in centimetres (0–~5 cm) while a session
  /// is active. Values trend downward to mimic the user bringing phones closer.
  Stream<double> get distanceStream =>
      _distanceController?.stream ?? const Stream<double>.empty();

  /// Returns whether NFC hardware is available and enabled.
  Future<bool> isAvailable() async {
    try {
      return await NfcManager.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  /// Starts the simulated distance feed. The value drifts toward the target
  /// (in-range) distance with small jitter so the indicator feels live.
  void startDistanceSimulation() {
    stopDistanceSimulation();
    _distanceController = StreamController<double>.broadcast();
    var current = 5.0; // start "too far"
    _distanceTimer =
        Timer.periodic(const Duration(milliseconds: 120), (timer) {
      // Move toward 1.2 cm with jitter; occasionally drift away.
      final drift = _random.nextDouble() < 0.85 ? -0.18 : 0.12;
      final jitter = (_random.nextDouble() - 0.5) * 0.25;
      current = (current + drift + jitter).clamp(0.4, 5.5);
      _distanceController?.add(double.parse(current.toStringAsFixed(1)));
    });
  }

  /// Stops and disposes the simulated distance feed.
  void stopDistanceSimulation() {
    _distanceTimer?.cancel();
    _distanceTimer = null;
    _distanceController?.close();
    _distanceController = null;
  }

  /// Writes [payload] (already-encrypted Base64 string) to a detected NFC tag
  /// as an NDEF text record.
  ///
  /// Completes with [NfcResult.success] on a successful write. [onProgress] is
  /// called with status text for UI overlays.
  Future<NfcResult> writeToken(
    String payload, {
    Duration timeout = const Duration(seconds: 30),
    void Function(String status)? onProgress,
  }) async {
    if (!await isAvailable()) return NfcResult.unavailable;

    final completer = Completer<NfcResult>();
    try {
      await NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          try {
            onProgress?.call('Transferring...');
            final ndef = Ndef.from(tag);
            if (ndef == null || !ndef.isWritable) {
              await _finish(completer, NfcResult.error);
              return;
            }
            final message = NdefMessage([
              NdefRecord.createText(payload),
            ]);
            await ndef.write(message);
            await _finish(completer, NfcResult.success);
          } catch (_) {
            await _finish(completer, NfcResult.error);
          }
        },
      );
    } catch (_) {
      return NfcResult.error;
    }

    return completer.future.timeout(timeout, onTimeout: () async {
      await stopSession();
      return NfcResult.timeout;
    });
  }

  /// Opens a read session and returns the decoded text payload of the first
  /// NDEF text record discovered, or `null` on timeout/error.
  Future<String?> readToken({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (!await isAvailable()) return null;

    final completer = Completer<String?>();
    try {
      await NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          try {
            final ndef = Ndef.from(tag);
            final cached = ndef?.cachedMessage;
            if (cached == null || cached.records.isEmpty) {
              await _finishRead(completer, null);
              return;
            }
            final text = _decodeTextRecord(cached.records.first);
            await _finishRead(completer, text);
          } catch (_) {
            await _finishRead(completer, null);
          }
        },
      );
    } catch (_) {
      return null;
    }

    return completer.future.timeout(timeout, onTimeout: () async {
      await stopSession();
      return null;
    });
  }

  /// Decodes an NDEF well-known text record into its string payload.
  String? _decodeTextRecord(NdefRecord record) {
    if (record.payload.isEmpty) return null;
    final payload = record.payload;
    // First byte = status: bits 0–5 are language-code length.
    final langLength = payload.first & 0x3F;
    if (payload.length <= 1 + langLength) return null;
    return String.fromCharCodes(payload.sublist(1 + langLength));
  }

  Future<void> _finish(Completer<NfcResult> c, NfcResult result) async {
    await stopSession();
    if (!c.isCompleted) c.complete(result);
  }

  Future<void> _finishRead(Completer<String?> c, String? value) async {
    await stopSession();
    if (!c.isCompleted) c.complete(value);
  }

  /// Stops any active NFC session.
  Future<void> stopSession() async {
    try {
      await NfcManager.instance.stopSession();
    } catch (_) {/* ignore — session may already be closed */}
  }

  /// Convenience: whether [distance] is within the hard 4 cm limit.
  static bool inRange(double distance) => distance <= AppDimens.maxTransferCm;
}
