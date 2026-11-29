import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/core/theme/responsive_layout.dart';
import 'package:ludo_global/features/ludo/domain/engine/ludo_game_engine.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_config.dart';
import 'package:ludo_global/features/ludo/domain/entities/power_type.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/animated_dice.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/game_board_stage.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/gameplay_header.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/player_dice_slot.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/player_game_panel.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/power_action_bar.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/responsive_gameplay_layout.dart';

void main() {
  for (final bool withPowers in <bool>[false, true]) {
    for (final Size size in <Size>[
      const Size(568, 320),
      const Size(640, 360),
      const Size(844, 390),
      const Size(1024, 768),
    ]) {
      testWidgets('landscape board fits $size (powers: $withPowers)',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        final state = LudoGameEngine().createGame(
          config: const LudoGameConfig(
            mode: LudoGameMode.normal,
            matchType: LudoMatchType.localPassAndPlay,
            playerCount: 4,
          ),
          playerNames: const <String>['A', 'B', 'C', 'D'],
          startingPlayerIndex: 0,
        );
        int rolls = 0;
        int menus = 0;
        int back = 0;
        int powerTaps = 0;
        const Key boardKey = Key('adaptive_board');
        const EdgeInsets safeInsets = EdgeInsets.fromLTRB(24, 0, 24, 8);

        for (final double scale in <double>[1, 2]) {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  padding: safeInsets,
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: SafeArea(
                    child: ResponsiveGameplayLayout(
                      headerBuilder: (landscape) => GameplayHeader(
                        landscape: landscape,
                        title: 'POWER VS AI',
                        badge: 'HARD',
                        onBack: () => back++,
                        onMenu: () => menus++,
                      ),
                      stageBuilder: (landscape) => GameBoardStage(
                        landscape: landscape,
                        gameState: state,
                        board: const SizedBox.expand(key: boardKey),
                        diceValue: 1,
                        diceRolling: false,
                        diceEnabled: true,
                        moveInProgress: false,
                        turnAnnouncement: 'Roll',
                        onRoll: () => rolls++,
                      ),
                      powerBarBuilder: withPowers
                          ? (landscape) => PowerActionBar(
                                landscape: landscape,
                                counts: const <PowerType, int>{
                                  PowerType.shield: 2,
                                },
                                enabledPowers: const <PowerType>{
                                  PowerType.shield,
                                },
                                activePowers: const <PowerType>{},
                                onPowerTap: (_) => powerTaps++,
                              )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          final Rect board = tester.getRect(find.byKey(boardKey));
          final Rect stage = tester.getRect(find.byType(GameBoardStage));
          expect(board.width, closeTo(board.height, 0.01));
          expect(
            board.width,
            closeTo(
              ResponsiveLayout.landscapeBoardSize(
                width: stage.width,
                height: stage.height,
              ),
              0.01,
            ),
          );
          expect(board.height, greaterThan(stage.height * 0.7));
          // Fractional logical pixels can differ by floating-point rounding.
          expect(board.center.dx, closeTo(stage.center.dx, 0.01));
          expect(board.center.dy, closeTo(stage.center.dy, 0.01));

          for (final Finder finder in <Finder>[
            find.byType(PlayerGamePanel),
            find.byType(PlayerDiceSlot),
          ]) {
            for (int i = 0; i < finder.evaluate().length; i++) {
              final Rect hud = tester.getRect(finder.at(i));
              expect(hud.overlaps(board), isFalse);
              expect(hud.left, greaterThanOrEqualTo(stage.left));
              expect(hud.right, lessThanOrEqualTo(stage.right));
              expect(hud.top, greaterThanOrEqualTo(stage.top));
              expect(hud.bottom, lessThanOrEqualTo(stage.bottom));
            }
          }

          final Rect header = tester.getRect(find.byType(GameplayHeader));
          expect(header.right, lessThan(board.left));
          if (withPowers) {
            final Rect powers = tester.getRect(find.byType(PowerActionBar));
            expect(powers.left, greaterThan(board.right));
            final int before = powerTaps;
            await tester.ensureVisible(find.text('SHIELD'));
            await tester.tap(find.text('SHIELD'));
            expect(powerTaps, before + 1);
          }

          final int beforeRoll = rolls;
          await tester.tap(find.byKey(const Key('roll_dice_button')));
          expect(rolls, beforeRoll + 1);
          final int beforeMenu = menus;
          await tester.tap(find.byKey(const Key('game_menu_button')));
          expect(menus, beforeMenu + 1);
          final int beforeBack = back;
          await tester.tap(find.byIcon(Icons.arrow_back_rounded));
          expect(back, beforeBack + 1);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('rotating during a roll keeps the dice element mounted',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final state = LudoGameEngine().createGame(
      config: const LudoGameConfig(
        mode: LudoGameMode.normal,
        matchType: LudoMatchType.localPassAndPlay,
        playerCount: 4,
      ),
      playerNames: const <String>['A', 'B', 'C', 'D'],
      startingPlayerIndex: 0,
    );
    const Key boardKey = Key('rotating_board');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: ResponsiveGameplayLayout(
            headerBuilder: (landscape) => GameplayHeader(
              landscape: landscape,
              title: 'NORMAL LUDO',
              onBack: () {},
            ),
            stageBuilder: (landscape) => GameBoardStage(
              landscape: landscape,
              gameState: state,
              board: const SizedBox.expand(key: boardKey),
              diceValue: 6,
              diceRolling: true,
              diceEnabled: false,
              moveInProgress: false,
              turnAnnouncement: 'Rolling',
              onRoll: () {},
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    final diceState = tester.state(find.byType(AnimatedDice));
    final boardElement = tester.element(find.byKey(boardKey));

    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    expect(tester.state(find.byType(AnimatedDice)), same(diceState));
    expect(tester.element(find.byKey(boardKey)), same(boardElement));
    expect(tester.widget<GameBoardStage>(find.byType(GameBoardStage)).landscape,
        isTrue);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(tester.state(find.byType(AnimatedDice)), same(diceState));
    expect(tester.element(find.byKey(boardKey)), same(boardElement));
    expect(tester.widget<GameBoardStage>(find.byType(GameBoardStage)).landscape,
        isFalse);
    expect(tester.takeException(), isNull);
  });
}
