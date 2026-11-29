import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/domain/engine/ludo_game_engine.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_config.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_phase.dart';
import 'package:ludo_global/features/ludo/domain/entities/player_color.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/game_board_stage.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/player_dice_slot.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/premium_ludo_token.dart';

import 'package:ludo_global/features/ludo/presentation/widgets/turn_glow.dart';

void main() {
  testWidgets('die cue follows the roll phase on either seat', (tester) async {
    final initial = LudoGameEngine().createGame(
      config: const LudoGameConfig(
        mode: LudoGameMode.normal,
        matchType: LudoMatchType.computer,
        playerCount: 2,
      ),
      playerNames: const ['You', 'Computer 1'],
      startingPlayerIndex: 0,
    );

    Future<PlayerDiceSlot> showTurn(int player, GamePhase phase) async {
      final state = initial.copyWith(currentPlayerIndex: player, phase: phase);
      await tester.pumpWidget(MaterialApp(
        home: GameBoardStage(
          gameState: state,
          board: const SizedBox.expand(),
          diceValue: 6,
          diceRolling: false,
          diceEnabled: player == 0 && phase == GamePhase.waitingForRoll,
          moveInProgress: false,
          turnAnnouncement: 'Turn of ${state.currentPlayer.name}',
          computerPlayerIds: {initial.players.last.id},
          onRoll: () {},
        ),
      ));
      expect(find.text('Turn of ${state.currentPlayer.name}'), findsNothing);
      expect(find.bySemanticsLabel('Turn of ${state.currentPlayer.name}'),
          findsOneWidget);
      return tester.widget<PlayerDiceSlot>(find.byType(PlayerDiceSlot));
    }

    expect((await showTurn(0, GamePhase.waitingForRoll)).showRollCue, isTrue);
    final fade = find.descendant(of: find.byType(TurnGlow), matching: find.byType(FadeTransition));
    double light() => tester.widget<FadeTransition>(fade).opacity.value;
    final initialLight = light();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(light(), isNot(closeTo(initialLight, 0.01)));
    final computer = await showTurn(1, GamePhase.waitingForRoll);
    expect(computer.showRollCue, isTrue);
    expect(computer.enabled, isFalse);
    expect((await showTurn(0, GamePhase.selectingToken)).showRollCue, isFalse);
    expect((await showTurn(1, GamePhase.gameOver)).showRollCue, isFalse);
  });

  testWidgets('pawn outer glow tracks selection and motion with reduced motion',
      (tester) async {
    Future<void> showPawn({bool selectable = false, bool moving = false}) {
      return tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: PremiumLudoToken(
              playerColor: PlayerColor.red,
              highlighted: selectable,
              moving: moving,
              shielded: true,
            ),
          ),
        ),
      ));
    }

    await showPawn(selectable: true);
    expect(find.byType(TurnGlow), findsOneWidget);
    expect(find.byType(ShaderMask), findsNothing);
    await tester.pumpAndSettle();
    await showPawn(moving: true);
    expect(find.byType(TurnGlow), findsOneWidget);
    await showPawn();
    expect(find.byType(TurnGlow), findsNothing);
    expect(find.byIcon(Icons.shield_rounded), findsOneWidget);
  });

  testWidgets('selectable pawns grow and return to normal size', (tester) async {
    Future<void> showPawn({
      bool highlighted = false,
      bool moving = false,
      bool reduceMotion = false,
    }) {
      return tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Center(
            child: PremiumLudoToken(
              playerColor: PlayerColor.blue,
              highlighted: highlighted,
              moving: moving,
            ),
          ),
        ),
      ));
    }

    double selectionScale() {
      final pulse = find.descendant(
        of: find.byType(PremiumLudoToken),
        matching: find.byType(ScaleTransition),
      );
      return tester.widget<ScaleTransition>(pulse).scale.value;
    }

    await showPawn(highlighted: true);
    expect(selectionScale(), 1.0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 540));
    expect(selectionScale(), closeTo(1.08, 0.001));
    await tester.pump(const Duration(milliseconds: 540));
    expect(selectionScale(), closeTo(1.0, 0.001));

    await tester.pump(const Duration(milliseconds: 270));
    await showPawn(highlighted: true, moving: true);
    expect(selectionScale(), 1.0);

    await showPawn(highlighted: true, reduceMotion: true);
    await tester.pumpAndSettle();
    expect(selectionScale(), 1.0);
    expect(find.byType(TurnGlow), findsOneWidget);

    await showPawn();
    expect(selectionScale(), 1.0);
    expect(find.byType(TurnGlow), findsNothing);
  });
}
