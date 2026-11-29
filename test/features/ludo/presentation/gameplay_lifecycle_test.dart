import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/presentation/services/gameplay_navigation.dart';

void main() {
  testWidgets('one action at a time, background pauses and resume continues',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    int moves = 0;
    await tester.pumpWidget(MaterialApp(home: _Game(onMove: () => moves++)));
    await tester.tap(find.text('Move'));
    await tester.tap(find.text('Move'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 3));
    expect(moves, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(moves, 1);
    await tester.tap(find.text('Move'));
    await tester.pump(const Duration(seconds: 1));
    expect(moves, 2);
  });

  testWidgets('disposing during a pending delay cancels stale work',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    int moves = 0;
    for (int i = 0; i < 3; i++) {
      await tester.pumpWidget(MaterialApp(home: _Game(onMove: () => moves++)));
      await tester.tap(find.text('Move'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(moves, 0);
      expect(tester.takeException(), isNull);
    }
  });
}

class _Game extends StatefulWidget {
  const _Game({required this.onMove});
  final VoidCallback onMove;

  @override
  State<_Game> createState() => _GameState();
}

class _GameState extends State<_Game> with GameplayNavigation<_Game> {
  @override
  void resumeGameplay() {}

  Future<void> _move() async {
    await waitForGameplayDelay(const Duration(seconds: 1));
    if (mounted) {
      widget.onMove();
    }
  }

  @override
  Widget build(BuildContext context) {
    return guardGameplayBack(
      onBack: leaveGameplay,
      child: Scaffold(
        body: TextButton(
          onPressed: () => unawaited(runGameplayAction(_move)),
          child: const Text('Move'),
        ),
      ),
    );
  }
}
