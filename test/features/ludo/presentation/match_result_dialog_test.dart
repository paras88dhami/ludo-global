import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/match_result_dialog.dart';

void main() {
  testWidgets('result appears before optional replay ad and prevents double tap',
      (tester) async {
    final ad = Completer<void>();
    int adCalls = 0;
    int replays = 0;
    int backs = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MatchResultDialog(
          title: 'You win!',
          subtitle: 'Match complete',
          accentColor: Colors.amber,
          icon: Icons.emoji_events,
          beforePlayAgain: () {
            adCalls++;
            return ad.future;
          },
          onPlayAgain: () => replays++,
          onBack: () => backs++,
        ),
      ),
    ));

    expect(find.text('You win!'), findsOneWidget);
    expect(adCalls, 0);
    await tester.tap(find.text('Play Again'));
    await tester.pump();
    expect(adCalls, 1);
    expect(replays, 0);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Back')).onPressed, isNull);
    ad.complete();
    await tester.pump();
    expect(replays, 1);
    expect(backs, 0);
  });

  testWidgets('back does not request an ad', (tester) async {
    int adCalls = 0;
    int backs = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MatchResultDialog(
          title: 'Match complete',
          subtitle: 'Result',
          accentColor: Colors.amber,
          icon: Icons.emoji_events,
          beforePlayAgain: () async {
            adCalls++;
          },
          onPlayAgain: () {},
          onBack: () => backs++,
        ),
      ),
    ));
    await tester.tap(find.text('Back'));
    expect(backs, 1);
    expect(adCalls, 0);
  });

  testWidgets('ad errors still allow replay', (tester) async {
    int replays = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MatchResultDialog(
          title: 'Match complete',
          subtitle: 'Result',
          accentColor: Colors.amber,
          icon: Icons.emoji_events,
          beforePlayAgain: () async {
            throw StateError('Ad unavailable');
          },
          onPlayAgain: () => replays++,
          onBack: () {},
        ),
      ),
    ));
    await tester.tap(find.text('Play Again'));
    await tester.pump();
    expect(replays, 1);
  });
}
