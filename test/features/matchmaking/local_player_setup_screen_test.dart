import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/domain/engine/ludo_game_engine.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_config.dart';
import 'package:ludo_global/features/matchmaking/presentation/local_player_setup_screen.dart';

void main() {
  for (final LudoGameMode mode in [
    LudoGameMode.normal,
    LudoGameMode.power,
  ]) {
    testWidgets('Setup colors match engine in ${mode.name} mode',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(home: LocalPlayerSetupScreen(mode: mode)),
      );

      await tester.enterText(find.byType(TextField).at(1), 'Alex');

      for (final int count in [2, 3, 4, 2]) {
        await tester.tap(find.text('$count'));
        await tester.pump();

        final state = LudoGameEngine().createGame(
          config: LudoGameConfig(
            mode: mode,
            matchType: LudoMatchType.localPassAndPlay,
            playerCount: count,
          ),
          playerNames: List.generate(count, (index) => 'Player $index'),
          startingPlayerIndex: 0,
        );

        final labels = tester
            .widgetList<Text>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Text &&
                    const ['RED', 'GREEN', 'YELLOW', 'BLUE']
                        .contains(widget.data),
              ),
            )
            .map((widget) => widget.data)
            .toList();

        expect(labels, state.players.map((player) {
          return player.color.name.toUpperCase();
        }).toList());
        expect(find.byType(TextField), findsNWidgets(count));
        expect(
          tester.widget<TextField>(find.byType(TextField).at(1))
              .controller!.text,
          'Alex',
        );
      }

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
