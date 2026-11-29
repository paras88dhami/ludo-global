import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/presentation/animations/dice_roll_animation.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/animated_dice.dart';

void main() {
  test('every roll starts and ends at the requested faces', () {
    for (int from = 1; from <= 6; from++) {
      for (int to = 1; to <= 6; to++) {
        final DiceRollFrame start = DiceRollAnimation.frame(
          from: from,
          to: to,
          progress: 0,
          launchDirection: Offset.zero,
        );
        final DiceRollFrame end = DiceRollAnimation.frame(
          from: from,
          to: to,
          progress: 1,
          launchDirection: Offset.zero,
        );
        final DiceRollFrame expectedStart = DiceRollFrame.rest(from);
        final DiceRollFrame expectedEnd = DiceRollFrame.rest(to);
        expect(<double>[start.x, start.y, start.z],
            <double>[expectedStart.x, expectedStart.y, expectedStart.z]);
        expect(<double>[end.x, end.y, end.z],
            <double>[expectedEnd.x, expectedEnd.y, expectedEnd.z]);
        expect(end.lift, 0);
        expect(end.horizontal, 0);
      }
    }
  });

  test('bounce height decreases and fits the gameplay delay', () {
    DiceRollFrame at(double t) => DiceRollAnimation.frame(
          from: 1,
          to: 6,
          progress: t,
          launchDirection: const Offset(-0.18, 0),
        );
    expect(at(0.24).lift, greaterThan(at(0.615).lift));
    expect(at(0.615).lift, greaterThan(at(0.825).lift));
    expect(at(0.48).lift, closeTo(0, 0.0001));
    expect(at(0.75).lift, closeTo(0, 0.0001));
    expect(at(0.24).horizontal, lessThan(0));
    expect(DiceRollAnimation.duration,
        greaterThan(DiceRollAnimation.visualDuration));
  });

  testWidgets('roll blocks taps, paints the result, and disposes safely',
      (WidgetTester tester) async {
    int taps = 0;
    Widget dice(int value, bool rolling) => MaterialApp(
          home: Center(
            child: AnimatedDice(
              value: value,
              enabled: true,
              rolling: rolling,
              onTap: () => taps++,
            ),
          ),
        );
    final Finder button = find.byKey(const Key('roll_dice_button'));
    await tester.pumpWidget(dice(1, false));
    await tester.tap(button);
    expect(taps, 1);
    await tester.pumpWidget(dice(6, true));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(button);
    expect(taps, 1);
    await tester.pump(DiceRollAnimation.visualDuration);
    await tester.pumpWidget(dice(6, false));
    await tester.tap(button);
    expect(taps, 2);
    await tester.pumpWidget(dice(3, true));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
