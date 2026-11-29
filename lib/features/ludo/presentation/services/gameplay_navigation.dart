import 'dart:async';

import 'package:flutter/material.dart';

/// Serializes gameplay actions and coordinates them with navigation and the
/// application lifecycle, without changing any domain-engine decisions.
mixin GameplayNavigation<T extends StatefulWidget> on State<T> {
  late final AppLifecycleListener _lifecycleListener;
  final Map<Timer, Completer<void>> _delays = {};
  Timer? _autoMoveTimer;
  Completer<void>? _foregroundSignal;
  Completer<void>? _idle;
  VoidCallback? _pendingRestart;
  bool _actionRunning = false;
  bool _controlsPending = false;
  bool _leaving = false;
  bool _disposed = false;
  bool _foreground = true;
  int _requestSequence = 0;

  bool get gameplayControlsPending =>
      _controlsPending || _leaving || _disposed || !_foreground;

  bool get gameplayInputBlocked => gameplayControlsPending || _actionRunning;

  void resumeGameplay();

  @override
  void initState() {
    super.initState();
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _lifecycleListener = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  void _onLifecycle(AppLifecycleState state) {
    if (_disposed || !mounted) {
      return;
    }
    final bool foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) {
      return;
    }
    setState(() => _foreground = foreground);
    if (!foreground) {
      cancelGameplayAutoMove();
      return;
    }
    _foregroundSignal?.complete();
    _foregroundSignal = null;
    _resumeWhenIdle();
  }

  Future<void> _waitForForeground() async {
    while (!_foreground && !_disposed && !_leaving) {
      _foregroundSignal ??= Completer<void>();
      await _foregroundSignal!.future;
    }
  }

  /// Delays used by dice, pawn and AI actions cannot advance the match
  /// in the background. Disposal releases every pending continuation.
  Future<void> waitForGameplayDelay(Duration duration) async {
    if (_disposed || _leaving) {
      return;
    }
    final completion = Completer<void>();
    late final Timer timer;
    timer = Timer(duration, () {
      _delays.remove(timer);
      completion.complete();
    });
    _delays[timer] = completion;
    await completion.future;
    await _waitForForeground();
  }

  void cancelGameplayAutoMove() {
    _autoMoveTimer?.cancel();
    _autoMoveTimer = null;
  }

  void scheduleGameplayAutoMove(Duration duration, VoidCallback callback) {
    cancelGameplayAutoMove();
    if (gameplayInputBlocked || !mounted) {
      return;
    }
    _autoMoveTimer = Timer(duration, () {
      _autoMoveTimer = null;
      if (mounted && !gameplayInputBlocked) {
        callback();
      }
    });
  }

  void _resumeWhenIdle() {
    if (!mounted || gameplayInputBlocked ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final restart = _pendingRestart;
    _pendingRestart = null;
    if (restart != null) {
      restart();
    }
    resumeGameplay();
  }

  /// Replays requested from a winner dialog start only after the previous
  /// action (including the AI loop) has returned.
  void restartAfterGameplayAction(VoidCallback restart) {
    _pendingRestart = restart;
    _resumeWhenIdle();
  }

  Future<void> runGameplayAction(Future<void> Function() action) async {
    if (!mounted || gameplayInputBlocked ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    cancelGameplayAutoMove();
    setState(() => _actionRunning = true);
    try {
      await action();
    } finally {
      _actionRunning = false;
      _idle?.complete();
      _idle = null;
      if (mounted && !_disposed && !_leaving) {
        setState(() {});
        _resumeWhenIdle();
      }
    }
  }

  Future<void> requestGameplayControl(
    Future<void> Function() showControl,
  ) async {
    if (!mounted || gameplayControlsPending ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    final int request = ++_requestSequence;
    setState(() => _controlsPending = true);
    cancelGameplayAutoMove();
    final bool waiting = _actionRunning;
    if (waiting) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Finishing current action…')),
      );
      _idle ??= Completer<void>();
      await _idle!.future;
    }

    try {
      await _waitForForeground();
      if (!mounted || _disposed || _leaving || request != _requestSequence ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      if (waiting) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      }
      await showControl();
    } finally {
      if (mounted && !_disposed && !_leaving && request == _requestSequence) {
        setState(() => _controlsPending = false);
        _resumeWhenIdle();
      }
    }
  }

  /// A completed match takes precedence over a pending menu/quit request.
  void cancelPendingGameplayControl() {
    if (!_controlsPending) {
      return;
    }
    _requestSequence++;
    setState(() => _controlsPending = false);
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  }

  void leaveGameplay() {
    if (!mounted || _leaving) {
      return;
    }
    _leaving = true;
    cancelGameplayAutoMove();
    _pendingRestart = null;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestSequence++;
    _lifecycleListener.dispose();
    cancelGameplayAutoMove();
    _pendingRestart = null;
    for (final entry in _delays.entries) {
      entry.key.cancel();
      entry.value.complete();
    }
    _delays.clear();
    _foregroundSignal?.complete();
    _foregroundSignal = null;
    _idle?.complete();
    _idle = null;
    super.dispose();
  }

  Widget guardGameplayBack({
    required VoidCallback onBack,
    required Widget child,
  }) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          onBack();
        }
      },
      child: TickerMode(enabled: _foreground, child: child),
    );
  }
}
