import 'dart:async';

import 'package:flutter/material.dart';

/// Coordinates route controls with the presentation layer's asynchronous
/// actions. Finish an in-flight move, but do not start another while a
/// control request is pending. The domain engines remain independent.
mixin GameplayNavigation<T extends StatefulWidget> on State<T> {
  int _activeActions = 0;
  Completer<void>? _idle;
  bool _controlsPending = false;
  bool _leaving = false;
  int _requestSequence = 0;

  bool get gameplayControlsPending => _controlsPending || _leaving;

  void resumeGameplay();

  Future<void> runGameplayAction(Future<void> Function() action) async {
    if (!mounted || gameplayControlsPending) {
      return;
    }
    _activeActions++;
    try {
      await action();
    } finally {
      _activeActions--;
      if (_activeActions == 0) {
        _idle?.complete();
        _idle = null;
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
    final bool waiting = _activeActions > 0;
    if (waiting) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Finishing current action…')),
      );
      _idle ??= Completer<void>();
      await _idle!.future;
    }

    try {
      if (!mounted || _leaving || request != _requestSequence ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      if (waiting) {
        ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
      }
      await showControl();
    } finally {
      if (mounted && !_leaving && request == _requestSequence) {
        setState(() => _controlsPending = false);
        resumeGameplay();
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
    Navigator.of(context).pop();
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
      child: child,
    );
  }
}
