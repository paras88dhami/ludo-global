import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/app/ludo_global_app.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_config.dart';
import 'package:ludo_global/features/matchmaking/presentation/computer_setup_screen.dart';

void main() {
  testWidgets('Ludo Global splash transitions to premium home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LudoGlobalApp());

    expect(find.text('LUDO'), findsOneWidget);
    expect(find.text('GLOBAL'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1800));
    await _pumpUi(tester);

    expect(find.text('NORMAL\nLUDO'), findsOneWidget);
    expect(find.text('POWER\nLUDO'), findsOneWidget);
    expect(find.byKey(const Key('home_top_banner')), findsNothing);
    expect(find.byKey(const Key('home_bottom_banner')), findsOneWidget);
    expect(
      find.byKey(const Key('rewarded_ad_free_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('privacy_policy_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('ad_privacy_choices_button')),
      findsNothing,
    );
    expect(find.text('Lv. 1'), findsNothing);
    expect(find.text('12,500'), findsNothing);
    expect(find.text('320'), findsNothing);
    expect(find.text('Shop'), findsNothing);
    expect(find.text('Friends'), findsNothing);
    expect(find.text('Missions'), findsNothing);
    expect(find.text('Events'), findsNothing);
    expect(find.text('Computer'), findsNothing);
    expect(find.text('Local'), findsNothing);
  });

  testWidgets('How to Play explains both modes', (tester) async {
    await tester.pumpWidget(const LudoGlobalApp());
    await tester.pump(const Duration(milliseconds: 1800));
    await _pumpUi(tester);

    final help = find.byKey(const Key('how_to_play_button'));
    await tester.ensureVisible(help);
    await tester.tap(help);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('normal_rules_list')), findsOneWidget);
    expect(find.text('Roll a six to leave base'), findsOneWidget);
    await tester.tap(find.text('Power Ludo'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('power_rules_list')), findsOneWidget);
    expect(find.text('Collect powers'), findsOneWidget);
    await tester.tap(find.text('Got it!'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('power_rules_list')), findsNothing);
  });

  testWidgets('Send Feedback opens the configured external contact',
      (tester) async {
    const channel = MethodChannel('com.local.ludo_global/privacy');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(const LudoGlobalApp());
    await tester.pump(const Duration(milliseconds: 1800));
    await _pumpUi(tester);

    final feedback = find.byKey(const Key('send_feedback_button'));
    await tester.ensureVisible(feedback);
    await tester.tap(feedback);
    await tester.pump();
    expect(received?.method, 'openFeedback');
    expect(received?.arguments, isA<Map>());
  });

  testWidgets('Normal mode opens match type directly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LudoGlobalApp());
    await tester.pump(const Duration(milliseconds: 1800));
    await _pumpUi(tester);

    await tester.tap(find.text('Play Now').first);
    await _pumpUi(tester);

    expect(find.text('SELECT MATCH TYPE'), findsOneWidget);
    expect(find.text('Normal Ludo'), findsOneWidget);
    expect(
      find.byKey(const Key('match_type_bottom_banner')),
      findsOneWidget,
    );
    expect(find.text('CHOOSE YOUR MODE'), findsNothing);
  });

  testWidgets('local pass-and-play reaches the playable game board', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LudoGlobalApp());
    await tester.pump(const Duration(milliseconds: 1800));
    await _pumpUi(tester);

    await tester.tap(find.text('Play Now').first);
    await _pumpUi(tester);

    expect(find.text('SELECT MATCH TYPE'), findsOneWidget);
    expect(find.text('Local / Pass-and-Play'), findsOneWidget);

    await tester.tap(find.text('Local / Pass-and-Play'));
    await _pumpUi(tester);

    expect(find.text('LOCAL PLAYERS'), findsOneWidget);

    await tester.tap(find.text('2'));
    await _pumpUi(tester);

    final startGame = find.text('Start Game');
    await tester.ensureVisible(startGame);
    await tester.tap(startGame);
    await _pumpUi(tester);

    expect(find.text('NORMAL LUDO'), findsOneWidget);
    expect(find.text('LOCAL'), findsOneWidget);
    expect(find.text('Roll the dice to begin.'), findsNothing);
    expect(find.byKey(const Key('roll_dice_button')), findsOneWidget);
  });

  testWidgets('Power Ludo local flow exposes collected power controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LudoGlobalApp());
    await tester.pump(const Duration(milliseconds: 1800));
    await _pumpUi(tester);

    final Finder powerPlay = find.text('Play Now').at(1);
    await tester.ensureVisible(powerPlay);
    await tester.tap(powerPlay);
    await _pumpUi(tester);

    expect(find.text('SELECT MATCH TYPE'), findsOneWidget);
    expect(find.text('Power Ludo'), findsOneWidget);

    await tester.tap(find.text('Local / Pass-and-Play'));
    await _pumpUi(tester);

    await tester.tap(find.text('2'));
    await _pumpUi(tester);

    final Finder startGame = find.text('Start Game');
    await tester.ensureVisible(startGame);
    await tester.tap(startGame);
    await _pumpUi(tester);

    expect(find.text('POWER LUDO'), findsWidgets);
    expect(find.text('DOUBLE'), findsOneWidget);
    expect(find.text('SHIELD'), findsOneWidget);
    expect(find.text('CONTROL'), findsOneWidget);
    expect(find.text('BONUS'), findsNothing);
    expect(find.byKey(const Key('roll_dice_button')), findsOneWidget);
  });

  testWidgets('computer setup launches an offline AI match', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ComputerSetupScreen(
          mode: LudoGameMode.normal,
        ),
      ),
    );

    expect(find.text('PLAY WITH COMPUTER'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);

    final Finder start = find.text('Start vs Computer');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await _pumpUi(tester);

    expect(find.text('VS COMPUTER'), findsOneWidget);
    expect(find.byKey(const Key('roll_dice_button')), findsOneWidget);

    // The computer can be randomly selected to start. Dispose the match,
    // then advance fake time so any in-flight AI delay can finish its
    // mounted check without leaving a pending timer behind.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
}


Future<void> _pumpUi(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 650));
}
