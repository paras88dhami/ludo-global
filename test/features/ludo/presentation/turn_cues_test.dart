import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/domain/engine/ludo_game_engine.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_config.dart';
import 'package:ludo_global/features/ludo/domain/entities/game_phase.dart';
import 'package:ludo_global/features/ludo/domain/entities/player_color.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/game_board_stage.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/player_dice_slot.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/premium_ludo_token.dart';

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

    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    expect((await showTurn(0, GamePhase.waitingForRoll)).showRollCue, isTrue);
    final computer = await showTurn(1, GamePhase.waitingForRoll);
    expect(computer.showRollCue, isTrue);
    expect(computer.enabled, isFalse);
    expect((await showTurn(0, GamePhase.selectingToken)).showRollCue, isFalse);
    expect((await showTurn(1, GamePhase.gameOver)).showRollCue, isFalse);
  });

  testWidgets('pawn shimmer tracks selection and motion with reduced motion',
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
    expect(tester.widget<ShaderMask>(find.byType(ShaderMask)).blendMode,
        BlendMode.srcATop);
    await tester.pumpAndSettle();
    await showPawn(moving: true);
    expect(find.byType(ShaderMask), findsOneWidget);
    await showPawn();
    expect(find.byType(ShaderMask), findsNothing);
    expect(find.byIcon(Icons.shield_rounded), findsOneWidget);
  });
}
