import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/core/theme/responsive_layout.dart';
import 'package:ludo_global/features/ludo/domain/engine/ludo_game_engine.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_config.dart';
import 'package:ludo_global/features/ludo/domain/entities/power_type.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/game_board_stage.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/player_dice_slot.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/player_game_panel.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/power_action_bar.dart';

void main() {
  for (final size in const [
    Size(320, 568), Size(360, 640), Size(393, 852),
    Size(430, 932), Size(600, 960), Size(800, 1280), Size(640, 360),
  ]) {
    testWidgets('board and controls fit $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = LudoGameEngine().createGame(
        config: const LudoGameConfig(
          mode: LudoGameMode.normal,
          matchType: LudoMatchType.localPassAndPlay,
          playerCount: 4,
        ),
        playerNames: const ['A', 'B', 'C', 'D'],
        startingPlayerIndex: 0,
      );
      const boardKey = Key('test_board');
      const stageKey = Key('test_stage');
      int rolls = 0;
      for (final scale in [1.0, 1.5, 2.0]) {
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 42),
                    Expanded(
                      child: GameBoardStage(
                        key: stageKey,
                        gameState: state,
                        board: const SizedBox.expand(key: boardKey),
                        diceValue: 1,
                        diceRolling: false,
                        diceEnabled: true,
                        moveInProgress: false,
                        turnAnnouncement: 'Roll',
                        onRoll: () => rolls++,
                      ),
                    ),
                    PowerActionBar(
                      counts: const {PowerType.shield: 2},
                      enabledPowers: const {PowerType.shield},
                      activePowers: const {},
                      onPowerTap: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
        await tester.pump();
        final board = tester.getRect(find.byKey(boardKey));
        final stage = tester.getRect(find.byKey(stageKey));
        expect(board.width, closeTo(board.height, 0.01));
        expect(board.width, lessThanOrEqualTo(ResponsiveLayout.boardMaxSize));
        for (final finder in [find.byType(PlayerDiceSlot), find.byType(PlayerGamePanel)]) {
          for (int i = 0; i < finder.evaluate().length; i++) {
            final rect = tester.getRect(finder.at(i));
            expect(rect.top, greaterThanOrEqualTo(stage.top));
            expect(rect.bottom, lessThanOrEqualTo(stage.bottom));
            expect(rect.left, greaterThanOrEqualTo(stage.left));
            expect(rect.right, lessThanOrEqualTo(stage.right));
          }
        }
        final before = rolls;
        await tester.tap(find.byKey(const Key('roll_dice_button')));
        expect(rolls, before + 1);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
