import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/core/ads/ad_free_match_credits.dart';
import 'package:ludo_global/core/ads/full_screen_ad_session.dart';

void main() {
  testWidgets('missing launch callback releases UI, not native ownership',
      (tester) async {
    final session = FullScreenAdSession(foreground: true);
    bool released = false;
    unawaited(session.uiReady.then((_) => released = true));
    await tester.pump(const Duration(seconds: 5));
    expect(released, isTrue);
    expect(session.isTerminal, isFalse);
    expect(session.finish(), isTrue);
    expect(session.finish(), isFalse);
  });

  testWidgets('shown ad has no background deadline; return has a fallback',
      (tester) async {
    final session = FullScreenAdSession(foreground: true);
    bool released = false;
    unawaited(session.uiReady.then((_) => released = true));
    session.markShown();
    session.updateForeground(false);
    await tester.pump(const Duration(minutes: 3));
    expect(released, isFalse);
    session.updateForeground(true);
    await tester.pump(const Duration(seconds: 7));
    expect(released, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(released, isTrue);
    expect(session.isTerminal, isFalse);
    expect(session.finish(), isTrue);
  });

  testWidgets('normal dismissal immediately completes UI once', (tester) async {
    final session = FullScreenAdSession(foreground: true);
    session.markShown();
    expect(session.finish(), isTrue);
    await session.uiReady;
    expect(session.finish(), isFalse);
  });

  test('credits survive serialized writes and never go negative', () async {
    final saved = <int>[];
    final credits = AdFreeMatchCredits();
    credits.restore(0, (count) async { saved.add(count); });
    final first = credits.grant();
    final second = credits.grant();
    expect(credits.count, 2);
    expect(credits.consume(), isTrue);
    expect(credits.consume(), isTrue);
    expect(credits.consume(), isFalse);
    await first;
    await second;
    await Future<void>.delayed(Duration.zero);
    expect(saved, [1, 2, 1, 0]);
  });

  test('storage failure keeps earned credit available in memory', () async {
    final credits = AdFreeMatchCredits();
    credits.restore(0, (_) async { throw StateError('storage'); });
    await credits.grant();
    expect(credits.count, 1);
    expect(credits.consume(), isTrue);
    expect(credits.count, 0);
  });
}
