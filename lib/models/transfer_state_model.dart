import 'package:flutter/foundation.dart';
import '../models/token_model.dart';

/// Phases of the 2-phase NFC + Wi-Fi Direct transfer.
enum TransferPhase {
  idle,
  waitingForNfc,
  discovering,
  connectingWifi,
  transferring,
  success,
  error,
}

/// Extension helpers for [TransferPhase].
extension TransferPhaseX on TransferPhase {
  String get label {
    switch (this) {
      case TransferPhase.idle:
        return 'Idle';
      case TransferPhase.waitingForNfc:
        return 'Hold phones together (4 cm)';
      case TransferPhase.discovering:
        return 'Scanning for device...';
      case TransferPhase.connectingWifi:
        return 'Connecting via Wi-Fi Direct...';
      case TransferPhase.transferring:
        return 'Transferring token...';
      case TransferPhase.success:
        return 'Success';
      case TransferPhase.error:
        return 'Error';
    }
  }
}

/// State notifier for the 2-phase NFC + Bluetooth transfer process.
/// Exposes transfer phase, progress, and any error/received token data.
class TransferStateNotifier extends ChangeNotifier {
  TransferPhase _phase = TransferPhase.idle;
  double _progress = 0.0;
  String? _errorMessage;
  Token? _receivedToken;
  String? _otherDeviceName;

  TransferPhase get phase => _phase;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  Token? get receivedToken => _receivedToken;
  String? get otherDeviceName => _otherDeviceName;

  bool get isIdle => _phase == TransferPhase.idle;
  bool get isSuccess => _phase == TransferPhase.success;
  bool get isError => _phase == TransferPhase.error;
  bool get isTransferring => _phase == TransferPhase.transferring;

  /// Updates the transfer phase and notifies listeners.
  void setPhase(TransferPhase phase) {
    _phase = phase;
    notifyListeners();
  }

  /// Updates progress (0.0 to 1.0) and notifies listeners.
  void setProgress(double progress) {
    _progress = progress.clamp(0.0, 1.0);
    notifyListeners();
  }

  /// Sets an error state with a message.
  void setError(String message) {
    _phase = TransferPhase.error;
    _errorMessage = message;
    _progress = 0.0;
    notifyListeners();
  }

  /// Sets success state with received token (if any).
  void setSuccess({Token? receivedToken, String? otherDeviceName}) {
    _phase = TransferPhase.success;
    _receivedToken = receivedToken;
    _otherDeviceName = otherDeviceName;
    _progress = 1.0;
    _errorMessage = null;
    notifyListeners();
  }

  /// Resets state to idle.
  void reset() {
    _phase = TransferPhase.idle;
    _progress = 0.0;
    _errorMessage = null;
    _receivedToken = null;
    _otherDeviceName = null;
    notifyListeners();
  }
}
