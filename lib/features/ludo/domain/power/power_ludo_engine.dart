import 'dart:math';

import '../engine/ludo_board_map.dart';
import '../engine/ludo_game_engine.dart';
import '../entities/game_config.dart';
import '../entities/game_phase.dart';
import '../entities/ludo_game_action_result.dart';
import '../entities/ludo_game_event.dart';
import '../entities/ludo_game_state.dart';
import '../entities/ludo_token.dart';
import '../entities/power_type.dart';
import '../entities/token_status.dart';
import '../rules/classic_rules.dart';
import 'board_power_pickup.dart';
import 'power_game_event.dart';
import 'power_inventory.dart';
import 'power_ludo_action_result.dart';
import 'power_ludo_state.dart';
import 'power_rules.dart';
import 'shield_effect.dart';

class PowerLudoEngine {
  PowerLudoEngine({
    LudoGameEngine? classicEngine,
    Random? random,
  })  : _classic = classicEngine ?? LudoGameEngine(),
        _random = random ?? Random();

  final LudoGameEngine _classic;
  final Random _random;

  PowerLudoState createGame({
    required LudoGameConfig config,
    required List<String> playerNames,
    int? startingPlayerIndex,
  }) {
    if (config.mode != LudoGameMode.power) {
      throw ArgumentError(
        'PowerLudoEngine requires LudoGameMode.power.',
      );
    }

    final LudoGameState gameState = _classic.createGame(
      config: config,
      playerNames: playerNames,
      startingPlayerIndex: startingPlayerIndex,
    );

    return PowerLudoState(
      gameState: gameState,
      inventories: <String, PowerInventory>{
        for (final player in gameState.players)
          player.id: PowerInventory.initial(),
      },
      pickups: _createInitialPickups(),
    );
  }

  PowerLudoActionResult rollDice(
    PowerLudoState state, {
    int? forcedValue,
  }) {
    _requirePowerMode(state);
    final bool doubleArmed = state.doubleDistanceArmed;

    return _resolveClassicAction(
      before: state,
      baseResult: _classic.rollDice(
        state.gameState,
        forcedValue: forcedValue,
        movementMultiplier:
            doubleArmed ? PowerRules.doubleDistanceMultiplier : 1,
        allowBaseRelease: !doubleArmed,
      ),
    );
  }

  PowerLudoActionResult useDiceControl(
    PowerLudoState state,
    int value,
  ) {
    _requirePowerMode(state);
    _requirePhase(state.gameState, GamePhase.waitingForRoll);

    if (value < PowerRules.minimumControlledDiceValue ||
        value > PowerRules.maximumControlledDiceValue) {
      throw ArgumentError.value(
        value,
        'value',
        'Dice Control value must be from 1 through 6.',
      );
    }

    final String playerId = state.gameState.currentPlayer.id;
    final PowerLudoState consumed = _consume(
      state,
      playerId,
      PowerType.diceControl,
    );

    final LudoGameActionResult result = _classic.rollDice(
      consumed.gameState,
      forcedValue: value,
    );

    return _resolveClassicAction(
      before: consumed,
      baseResult: result,
      powerEvents: <PowerGameEvent>[
        PowerGameEvent(
          type: PowerGameEventType.powerActivated,
          playerId: playerId,
          powerType: PowerType.diceControl,
          value: value,
        ),
        PowerGameEvent(
          type: PowerGameEventType.diceControlled,
          playerId: playerId,
          powerType: PowerType.diceControl,
          value: value,
        ),
      ],
    );
  }

  PowerLudoActionResult armDoubleDistance(
    PowerLudoState state,
  ) {
    _requirePowerMode(state);
    _requirePhase(state.gameState, GamePhase.waitingForRoll);

    final String playerId = state.gameState.currentPlayer.id;
    if (state.doubleDistanceArmed) {
      throw StateError('Double Distance is already armed.');
    }

    final bool hasEligibleToken = state.gameState.currentPlayer.tokens.any(
      (LudoToken token) => !token.isInBase && !token.isFinished,
    );
    if (!hasEligibleToken) {
      throw StateError(
        'Move a token out of base before using Double Distance.',
      );
    }

    final PowerLudoState consumed = _consume(
      state,
      playerId,
      PowerType.doubleDistance,
    );

    final PowerLudoState next = consumed.copyWith(
      doubleDistancePlayerId: playerId,
    );

    return PowerLudoActionResult(
      state: next,
      powerEvents: <PowerGameEvent>[
        PowerGameEvent(
          type: PowerGameEventType.powerActivated,
          playerId: playerId,
          powerType: PowerType.doubleDistance,
        ),
        PowerGameEvent(
          type: PowerGameEventType.doubleDistanceArmed,
          playerId: playerId,
          powerType: PowerType.doubleDistance,
        ),
      ],
    );
  }

  PowerLudoActionResult applyShield(
    PowerLudoState state,
  ) {
    _requirePowerMode(state);
    _requirePhase(state.gameState, GamePhase.waitingForRoll);

    final String playerId = state.gameState.currentPlayer.id;
    final List<LudoToken> eligibleTokens = state.gameState.currentPlayer.tokens
        .where(
          (LudoToken token) =>
              token.status == TokenStatus.active &&
              !state.isShielded(token.id),
        )
        .toList(growable: false);

    if (eligibleTokens.isEmpty) {
      throw StateError(
        'Shield needs at least one unshielded token on the shared track.',
      );
    }

    final PowerLudoState consumed = _consume(
      state,
      playerId,
      PowerType.shield,
    );

    final Map<int, ShieldEffect> shields =
        Map<int, ShieldEffect>.of(consumed.shields);
    for (final LudoToken token in eligibleTokens) {
      shields[token.id] = ShieldEffect(
        tokenId: token.id,
        ownerPlayerId: playerId,
        activatedAtTurnSerial: state.turnSerial,
      );
    }

    return PowerLudoActionResult(
      state: consumed.copyWith(shields: shields),
      powerEvents: <PowerGameEvent>[
        PowerGameEvent(
          type: PowerGameEventType.powerActivated,
          playerId: playerId,
          powerType: PowerType.shield,
        ),
        for (final LudoToken token in eligibleTokens)
          PowerGameEvent(
            type: PowerGameEventType.shieldApplied,
            playerId: playerId,
            powerType: PowerType.shield,
            tokenId: token.id,
          ),
      ],
    );
  }

  PowerLudoActionResult moveToken(
    PowerLudoState state,
    int tokenId,
  ) {
    _requirePowerMode(state);
    _requirePhase(state.gameState, GamePhase.selectingToken);

    final int actingPlayerIndex = state.gameState.currentPlayerIndex;
    final String playerId = state.gameState.currentPlayer.id;
    final int diceValue = state.gameState.diceValue ??
        (throw StateError('A token cannot move without a dice value.'));

    final bool doubleArmed = state.doubleDistanceArmed;
    final int? movementDistance = doubleArmed
        ? diceValue * PowerRules.doubleDistanceMultiplier
        : null;

    LudoGameActionResult gameResult = _classic.moveToken(
      state.gameState,
      tokenId,
      movementDistance: movementDistance,
      protectedTokenIds: state.shields.keys.toSet(),
    );

    final List<PowerGameEvent> powerEvents = <PowerGameEvent>[];
    PowerLudoState working = doubleArmed
        ? state.copyWith(clearDoubleDistancePlayerId: true)
        : state;

    if (doubleArmed) {
      powerEvents.add(
        PowerGameEvent(
          type: PowerGameEventType.doubleDistanceUsed,
          playerId: playerId,
          powerType: PowerType.doubleDistance,
          tokenId: tokenId,
          value: movementDistance,
        ),
      );
    }

    final LudoGameEvent moveEvent = gameResult.events.firstWhere(
      (LudoGameEvent event) =>
          event.type == LudoGameEventType.tokenMoved ||
          event.type == LudoGameEventType.tokenReleased,
    );

    final int? toPosition = moveEvent.toPosition;
    if (toPosition != null &&
        toPosition >= 0 &&
        toPosition < ClassicRules.sharedPathProgressLength) {
      final int globalIndex = LudoBoardMap.globalIndexFor(
        color: state.gameState.currentPlayer.color,
        pathPosition: toPosition,
      );
      final BoardPowerPickup? pickup =
          working.pickupAtGlobalIndex(globalIndex);

      if (pickup != null) {
        final Map<int, BoardPowerPickup> relocated =
            _relocatePickup(
          working.pickups,
          pickup,
          gameResult.state,
        );

        powerEvents.add(
          PowerGameEvent(
            type: PowerGameEventType.powerCollected,
            playerId: playerId,
            powerType: pickup.type,
            tokenId: tokenId,
            globalIndex: globalIndex,
          ),
        );

        powerEvents.add(
          PowerGameEvent(
            type: PowerGameEventType.powerRelocated,
            playerId: playerId,
            powerType: pickup.type,
            previousGlobalIndex: globalIndex,
            globalIndex: relocated.entries
                .firstWhere((entry) => !working.pickups.containsKey(entry.key))
                .value.globalIndex,
          ),
        );

        if (pickup.type == PowerType.bonusRoll) {
          powerEvents.add(
            PowerGameEvent(
              type: PowerGameEventType.bonusRollTriggered,
              playerId: playerId,
              powerType: PowerType.bonusRoll,
              tokenId: tokenId,
              globalIndex: globalIndex,
            ),
          );

          gameResult = _grantImmediateBonusRoll(
            baseResult: gameResult,
            actingPlayerIndex: actingPlayerIndex,
            actingPlayerId: playerId,
          );
          working = working.copyWith(pickups: relocated);
        } else {
          final PowerInventory inventory =
              working.inventoryFor(playerId).add(pickup.type);
          working = working.copyWith(
            inventories: <String, PowerInventory>{
              ...working.inventories,
              playerId: inventory,
            },
            pickups: relocated,
          );
        }
      }
    }

    return _resolveClassicAction(
      before: working,
      baseResult: gameResult,
      powerEvents: powerEvents,
    );
  }

  bool canUseDoubleDistance(PowerLudoState state) {
    return state.gameState.phase == GamePhase.waitingForRoll &&
        !state.doubleDistanceArmed &&
        _hasCharge(
          state,
          state.gameState.currentPlayer.id,
          PowerType.doubleDistance,
        ) &&
        state.gameState.currentPlayer.tokens.any(
          (LudoToken token) => !token.isInBase && !token.isFinished,
        );
  }

  bool canUseShield(PowerLudoState state) {
    return state.gameState.phase == GamePhase.waitingForRoll &&
        _hasCharge(
          state,
          state.gameState.currentPlayer.id,
          PowerType.shield,
        ) &&
        state.gameState.currentPlayer.tokens.any(
          (LudoToken token) =>
              token.status == TokenStatus.active &&
              !state.isShielded(token.id),
        );
  }

  bool canUseDiceControl(PowerLudoState state) {
    return state.gameState.phase == GamePhase.waitingForRoll &&
        !state.doubleDistanceArmed &&
        _hasCharge(
          state,
          state.gameState.currentPlayer.id,
          PowerType.diceControl,
        );
  }

  Map<int, BoardPowerPickup> _createInitialPickups() {
    const int half = ClassicRules.commonPathLength ~/ 2;
    final List<int> candidates = PowerRules.pickupEligibleGlobalIndices
        .where((index) => index < half &&
            PowerRules.pickupEligibleGlobalIndices.contains(index + half))
        .toList()
      ..shuffle(_random);
    final Map<int, BoardPowerPickup> pickups = <int, BoardPowerPickup>{};
    for (final PowerType type in PowerType.values) {
      final int index = candidates.firstWhere((index) =>
          pickups.keys.every((other) => _trackDistance(index, other) >= 3),
          orElse: () => candidates.first);
      candidates.remove(index);
      for (final int cell in <int>[index, index + half]) {
        pickups[cell] = BoardPowerPickup(type: type, globalIndex: cell);
      }
    }
    return pickups;
  }

  int _trackDistance(int first, int second) {
    final int difference = (first - second).abs();
    return min(difference, ClassicRules.commonPathLength - difference);
  }

  Map<int, BoardPowerPickup> _relocatePickup(
    Map<int, BoardPowerPickup> pickups,
    BoardPowerPickup current,
    LudoGameState gameState,
  ) {
    const int half = ClassicRules.commonPathLength ~/ 2;
    final int opposite = (current.globalIndex + half) %
        ClassicRules.commonPathLength;
    final Set<int> occupied = <int>{...pickups.keys};
    for (final player in gameState.players) {
      for (final LudoToken token in player.tokens) {
        if (token.status == TokenStatus.active &&
            token.pathPosition >= 0 &&
            token.pathPosition < ClassicRules.sharedPathProgressLength) {
          occupied.add(LudoBoardMap.globalIndexFor(
            color: token.color,
            pathPosition: token.pathPosition,
          ));
        }
      }
    }
    final List<int> available = PowerRules.pickupEligibleGlobalIndices
        .where((index) => !occupied.contains(index))
        .toList();
    if (available.isEmpty) {
      for (int index = 0; index < ClassicRules.commonPathLength; index++) {
        if (!ClassicRules.safeGlobalIndices.contains(index) &&
            !occupied.contains(index)) {
          available.add(index);
        }
      }
    }
    final List<int> oppositeSide = available
        .where((index) => _trackDistance(index, opposite) <= 12)
        .toList();
    List<int> candidates = oppositeSide;
    if (candidates.isEmpty) {
      candidates = available;
    }
    final List<int> spaced = candidates.where((index) =>
        pickups.keys.where((other) => other != current.globalIndex)
            .every((other) => _trackDistance(index, other) >= 3)).toList();
    if (spaced.isNotEmpty) {
      candidates = spaced;
    }
    final int nextIndex = candidates[_random.nextInt(candidates.length)];
    return <int, BoardPowerPickup>{
      ...pickups,
      nextIndex: BoardPowerPickup(type: current.type, globalIndex: nextIndex),
    }..remove(current.globalIndex);
  }

  LudoGameActionResult _grantImmediateBonusRoll({
    required LudoGameActionResult baseResult,
    required int actingPlayerIndex,
    required String actingPlayerId,
  }) {
    if (baseResult.state.isGameOver ||
        baseResult.state.currentPlayerIndex == actingPlayerIndex) {
      return baseResult;
    }

    final List<LudoGameEvent> events = baseResult.events
        .where(
          (LudoGameEvent event) =>
              event.type != LudoGameEventType.turnChanged,
        )
        .toList(growable: true);

    if (!events.any(
      (event) => event.type == LudoGameEventType.extraTurn,
    )) {
      events.add(
        LudoGameEvent(
          type: LudoGameEventType.extraTurn,
          playerId: actingPlayerId,
        ),
      );
    }

    return LudoGameActionResult(
      state: baseResult.state.copyWith(
        currentPlayerIndex: actingPlayerIndex,
        phase: GamePhase.waitingForRoll,
        clearDiceValue: true,
        movableTokenIds: const <int>[],
        consecutiveSixes: 0,
      ),
      events: events,
    );
  }

  PowerLudoActionResult _resolveClassicAction({
    required PowerLudoState before,
    required LudoGameActionResult baseResult,
    List<PowerGameEvent> powerEvents = const <PowerGameEvent>[],
  }) {
    final int actingPlayerIndex = before.gameState.currentPlayerIndex;
    final bool changedPlayer =
        baseResult.state.currentPlayerIndex != actingPlayerIndex;

    PowerLudoState next = before.copyWith(
      gameState: baseResult.state,
      clearDoubleDistancePlayerId:
          changedPlayer || baseResult.state.phase != GamePhase.selectingToken,
    );

    final List<PowerGameEvent> resolvedPowerEvents =
        List<PowerGameEvent>.of(powerEvents);

    if (changedPlayer) {
      final int nextTurnSerial = before.turnSerial + 1;
      final String nextPlayerId =
          baseResult.state.currentPlayer.id;
      final Map<int, ShieldEffect> shields =
          Map<int, ShieldEffect>.of(before.shields);

      final List<int> expiredTokenIds = <int>[];
      for (final MapEntry<int, ShieldEffect> entry
          in before.shields.entries) {
        final ShieldEffect effect = entry.value;
        if (effect.ownerPlayerId == nextPlayerId &&
            nextTurnSerial > effect.activatedAtTurnSerial) {
          expiredTokenIds.add(entry.key);
        }
      }

      for (final int tokenId in expiredTokenIds) {
        final ShieldEffect effect = shields.remove(tokenId)!;
        resolvedPowerEvents.add(
          PowerGameEvent(
            type: PowerGameEventType.shieldExpired,
            playerId: effect.ownerPlayerId,
            powerType: PowerType.shield,
            tokenId: tokenId,
          ),
        );
      }

      next = next.copyWith(
        turnSerial: nextTurnSerial,
        shields: shields,
      );
    }

    return PowerLudoActionResult(
      state: next,
      gameEvents: baseResult.events,
      powerEvents: resolvedPowerEvents,
    );
  }

  PowerLudoState _consume(
    PowerLudoState state,
    String playerId,
    PowerType type,
  ) {
    if (!PowerRules.heldPowerTypes.contains(type)) {
      throw StateError('$type is not a manually activated power.');
    }

    final PowerInventory inventory = state.inventoryFor(playerId);
    if (!inventory.has(type)) {
      throw StateError('Collect $type from the board first.');
    }

    return state.copyWith(
      inventories: <String, PowerInventory>{
        ...state.inventories,
        playerId: inventory.consume(type),
      },
    );
  }

  bool _hasCharge(
    PowerLudoState state,
    String playerId,
    PowerType type,
  ) {
    return state.inventoryFor(playerId).has(type);
  }

  void _requirePowerMode(PowerLudoState state) {
    if (state.gameState.mode != LudoGameMode.power) {
      throw StateError('Power action attempted outside Power Ludo.');
    }
  }

  void _requirePhase(
    LudoGameState state,
    GamePhase expected,
  ) {
    if (state.phase != expected) {
      throw StateError(
        'Expected game phase $expected but was ${state.phase}.',
      );
    }
  }
}
