import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/presentation/services/gameplay_navigation.dart';

void main() {
  testWidgets('system Back waits for the active action and confirms once',
      (tester) async {
    final action = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: (_) => _Game(action: action)),
          ),
          child: const Text('Start'),
        ),
      )),
    ));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.binding.handlePopRoute();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Finishing current action…'), findsOneWidget);
    expect(find.text('Quit match?'), findsNothing);
    action.complete();
    await tester.pumpAndSettle();
    expect(find.text('Quit match?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.text('Move'), findsOneWidget);
    expect(find.text('Resumed: 1'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quit'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });
}

class _Game extends StatefulWidget {
  const _Game({required this.action});
  final Completer<void> action;

  @override
  State<_Game> createState() => _GameState();
}

class _GameState extends State<_Game> with GameplayNavigation<_Game> {
  int resumed = 0;

  @override
  void resumeGameplay() {
    setState(() => resumed++);
  }

  Future<void> _confirmQuit() => requestGameplayControl(() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quit match?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    if (quit == true && mounted) {
      leaveGameplay();
    }
  });

  @override
  Widget build(BuildContext context) {
    return guardGameplayBack(
      onBack: _confirmQuit,
      child: Scaffold(body: Column(children: [
        Text('Resumed: $resumed'),
        TextButton(
          onPressed: () => unawaited(runGameplayAction(() => widget.action.future)),
          child: const Text('Move'),
        ),
      ])),
    );
  }
}
