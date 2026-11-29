import 'dart:async';

/// A UI deadline is separate from native ad ownership. A missing SDK
/// callback releases the game UI, but never permits another fullscreen ad
/// until the original ad reports dismissal or failure.
class FullScreenAdSession {
  FullScreenAdSession({
    required bool foreground,
    this.launchTimeout = const Duration(seconds: 5),
    this.foregroundTimeout = const Duration(seconds: 45),
    this.returnTimeout = const Duration(seconds: 8),
  }) : _foreground = foreground {
    _arm(launchTimeout);
  }

  final Duration launchTimeout;
  final Duration foregroundTimeout;
  final Duration returnTimeout;
  final Completer<void> _ui = Completer<void>();
  Timer? _watchdog;
  bool _foreground;
  bool _shown = false;
  bool _terminal = false;

  Future<void> get uiReady => _ui.future;
  bool get hasShown => _shown;
  bool get isTerminal => _terminal;

  void markShown() {
    if (_terminal || _shown) {
      return;
    }
    _shown = true;
    _watchdog?.cancel();
    if (_foreground) {
      _arm(foregroundTimeout);
    }
  }

  void updateForeground(bool foreground) {
    if (_terminal || foreground == _foreground) {
      return;
    }
    _foreground = foreground;
    if (!_shown) {
      return;
    }
    _watchdog?.cancel();
    if (foreground) {
      _arm(returnTimeout);
    }
  }

  void _arm(Duration duration) {
    _watchdog?.cancel();
    if (!_ui.isCompleted) {
      _watchdog = Timer(duration, releaseUi);
    }
  }

  void releaseUi() {
    _watchdog?.cancel();
    if (!_ui.isCompleted) {
      _ui.complete();
    }
  }

  /// Returns true only for the first definitive terminal notification.
  bool finish() {
    if (_terminal) {
      return false;
    }
    _terminal = true;
    releaseUi();
    return true;
  }
}
