import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/ads/ad_service.dart';
import '../../../../core/audio/game_audio_service.dart';
import '../../../../core/settings/game_preferences.dart';
import '../../../../core/theme/ludo_global_tokens.dart';
import '../../../../core/widgets/game_background.dart';
import '../../domain/entities/game_config.dart';
import '../../domain/entities/game_phase.dart';
import '../../domain/entities/ludo_game_event.dart';
import '../../domain/entities/ludo_game_state.dart';
import '../../domain/entities/power_type.dart';
import '../../domain/power/power_game_event.dart';
import '../../domain/power/power_inventory.dart';
import '../../domain/power/power_ludo_action_result.dart';
import '../../domain/power/power_ludo_engine.dart';
import '../../domain/power/power_ludo_state.dart';
import '../../domain/rules/classic_rules.dart';
import '../services/game_feedback_service.dart';
import '../services/gameplay_navigation.dart';
import '../widgets/game_board_stage.dart';
import '../widgets/game_fx_overlay.dart';
import '../widgets/gameplay_header.dart';
import '../widgets/ludo_board.dart';
import '../widgets/match_result_dialog.dart';
import '../widgets/power_action_bar.dart';

class PowerLocalGameScreen extends StatefulWidget {
  const PowerLocalGameScreen({
    required this.playerNames,
    super.key,
  });

  final List<String> playerNames;

  @override
  State<PowerLocalGameScreen> createState() =>
      _PowerLocalGameScreenState();
}

class _PowerLocalGameScreenState
    extends State<PowerLocalGameScreen> with GameplayNavigation<PowerLocalGameScreen> {
  final PowerLudoEngine _engine = PowerLudoEngine();
  final Map<int, int> _visualPathOverrides = <int, int>{};

  late PowerLudoState _powerState;

  int _lastDiceValue = 1;
  int _fxSequence = 0;
  int _autoMoveSequence = 0;
  int? _movingTokenId;
  Set<int> _capturedTokenIds = const <int>{};
  Set<int> _returningTokenIds = const <int>{};
  GameFxType? _fxType;
  String? _fxLabel;

  bool _isRolling = false;
  bool _isMoving = false;
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;

  String _message = '';

  LudoGameState get _state => _powerState.gameState;

  bool get _isBusy => _isRolling || _isMoving;

  GameFeedbackService get _feedback => GameFeedbackService(
        soundEnabled: _soundEnabled,
        hapticsEnabled: _hapticsEnabled,
      );

  @override
  void initState() {
    super.initState();
    _resetGame();
    unawaited(GameAudioService.instance.preload());
    unawaited(_loadPreferences());
  }

  Future<void> _loadPreferences() async {
    final settings = await GamePreferences.load();
    if (!mounted) {
      return;
    }

    setState(() {
      _soundEnabled = settings.soundEnabled;
      _hapticsEnabled = settings.hapticsEnabled;
    });
  }

  void _resetGame() {
    _autoMoveSequence++;
    _powerState = _engine.createGame(
      config: LudoGameConfig(
        mode: LudoGameMode.power,
        matchType: LudoMatchType.localPassAndPlay,
        playerCount: widget.playerNames.length,
      ),
      playerNames: widget.playerNames,
    );

    _lastDiceValue = 1;
    _fxSequence = 0;
    _movingTokenId = null;
    _capturedTokenIds = const <int>{};
    _returningTokenIds = const <int>{};
    _fxType = null;
    _fxLabel = null;
    _isRolling = false;
    _isMoving = false;
    _visualPathOverrides.clear();
    _message = '${_state.currentPlayer.name}, choose a power or roll.';
  }

  Future<void> _rollDice() async {
    if (!_canRoll) {
      return;
    }

    final bool doubleArmed = _powerState.doubleDistanceArmed;
    _autoMoveSequence++;

    setState(() {
      _isRolling = true;
      _message = doubleArmed ? 'Rolling Double Distance...' : 'Rolling...';
    });

    unawaited(_feedback.diceRoll());
    await Future<void>.delayed(const Duration(milliseconds: 650));

    if (!mounted) {
      return;
    }

    final PowerLudoActionResult result =
        _engine.rollDice(_powerState);
    final LudoGameEvent? diceEvent = _eventOfType(
      result.gameEvents,
      LudoGameEventType.diceRolled,
    );

    _applyActionResult(
      result,
      updateDice: true,
    );

    if (doubleArmed && diceEvent?.value != null) {
      final int rolled = diceEvent!.value!;
      await _triggerFx(
        GameFxType.doubleDistance,
        label: '$rolled × 2 = ${rolled * 2}',
        durationMs: 760,
      );
    }

    _scheduleSingleLegalAutoMove();
  }

  Future<void> _useDiceControl() async {
    if (_isBusy) {
      return;
    }

    final int? value = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: LudoGlobalColors.surface,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'DICE CONTROL',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose the exact dice value for this roll.',
                  style: TextStyle(
                    color: LudoGlobalColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (int face = 1; face <= 6; face++)
                      SizedBox(
                        width: 82,
                        height: 54,
                        child: FilledButton(
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(face),
                          child: Text(
                            '$face',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (value == null || !mounted) {
      return;
    }

    _autoMoveSequence++;

    setState(() {
      _isRolling = true;
      _message = 'Dice Control: $value';
    });

    unawaited(_feedback.diceControl());
    unawaited(_feedback.diceRoll());
    await Future<void>.delayed(const Duration(milliseconds: 650));

    if (!mounted) {
      return;
    }

    final PowerLudoActionResult result =
        _engine.useDiceControl(_powerState, value);

    _applyActionResult(
      result,
      updateDice: true,
      fallbackMessage: 'Dice Control selected $value.',
    );
    _scheduleSingleLegalAutoMove();
  }

  void _useDoubleDistance() {
    if (_isBusy) {
      return;
    }

    try {
      final PowerLudoActionResult result =
          _engine.armDoubleDistance(_powerState);

      unawaited(_feedback.doubleDistance());
      setState(() {
        _powerState = result.state;
        _message = 'Double Distance armed. Roll the dice.';
      });
    } on StateError catch (error) {
      _showRuleMessage(error.message);
    }
  }

  Future<void> _useShield() async {
    if (_isBusy) {
      return;
    }

    try {
      final PowerLudoActionResult result =
          _engine.applyShield(_powerState);
      final int protectedCount = result.powerEvents
          .where((event) => event.type == PowerGameEventType.shieldApplied)
          .length;

      unawaited(_feedback.shield());
      setState(() {
        _powerState = result.state;
        _message = protectedCount == 1
            ? 'Shield active on your track pawn.'
            : 'Shield active on all $protectedCount track pawns.';
      });
    } on StateError catch (error) {
      _showRuleMessage(error.message);
    }
  }

  Future<void> _onPowerTap(PowerType type) async {
    switch (type) {
      case PowerType.doubleDistance:
        _useDoubleDistance();
      case PowerType.shield:
        await _useShield();
      case PowerType.diceControl:
        await _useDiceControl();
      case PowerType.bonusRoll:
        _showRuleMessage(
          'Bonus Roll activates automatically when you land on it.',
        );
    }
  }

  void _onTokenTap(int tokenId) {
    if (_isBusy ||
        _state.phase != GamePhase.selectingToken) {
      return;
    }

    _autoMoveSequence++;
    unawaited(runGameplayAction(() => _moveToken(tokenId)));
  }

  @override
  void resumeGameplay() {
    _scheduleSingleLegalAutoMove();
  }

  void _scheduleSingleLegalAutoMove() {
    if (!mounted || gameplayControlsPending || !ClassicRules.autoMoveSingleLegalToken ||
        _state.phase != GamePhase.selectingToken ||
        _state.movableTokenIds.length != 1 ||
        _isBusy) {
      return;
    }

    final int tokenId = _state.movableTokenIds.single;
    final int sequence = ++_autoMoveSequence;

    Future<void>.delayed(
      ClassicRules.singleLegalTokenAutoMoveDelay,
      () {
        if (!mounted ||
            sequence != _autoMoveSequence ||
            gameplayControlsPending ||
            _isBusy ||
            _state.phase != GamePhase.selectingToken ||
            _state.movableTokenIds.length != 1 ||
            _state.movableTokenIds.single != tokenId) {
          return;
        }

        unawaited(runGameplayAction(() => _moveToken(tokenId)));
      },
    );
  }

  Future<void> _moveToken(int tokenId) async {

    PowerLudoActionResult result;
    try {
      result = _engine.moveToken(_powerState, tokenId);
    } on StateError catch (error) {
      _showRuleMessage(error.message);
      return;
    }

    _playPowerEventFeedback(result);

    final LudoGameEvent moveEvent = result.gameEvents.firstWhere(
      (event) =>
          event.type == LudoGameEventType.tokenMoved ||
          event.type == LudoGameEventType.tokenReleased,
    );

    final int from = moveEvent.fromPosition ?? -1;
    final int to = moveEvent.toPosition ?? from;

    final LudoGameEvent? captureEvent = _eventOfType(
      result.gameEvents,
      LudoGameEventType.tokenCaptured,
    );

    final bool reachedHome = result.gameEvents.any(
      (event) => event.type == LudoGameEventType.tokenFinished,
    );
    final bool won = result.gameEvents.any(
      (event) => event.type == LudoGameEventType.playerWon,
    );

    setState(() {
      _isMoving = true;
      _movingTokenId = tokenId;
      _message = _powerState.doubleDistanceArmed
          ? 'Double Distance!'
          : 'Moving token...';
    });

    for (int progress = from + 1; progress <= to; progress++) {
      if (!mounted) {
        return;
      }

      setState(() {
        _visualPathOverrides[tokenId] = progress;
      });

      if (moveEvent.type == LudoGameEventType.tokenReleased &&
          progress == to) {
        unawaited(_feedback.pawnRelease());
      } else {
        unawaited(_feedback.tokenStep());
      }
      await Future<void>.delayed(const Duration(milliseconds: 155));
    }

    if (!mounted) {
      return;
    }

    if (captureEvent != null) {
      setState(() {
        _capturedTokenIds = captureEvent.otherTokenIds.toSet();
      });
      unawaited(_feedback.capture());
      await _triggerFx(GameFxType.capture, durationMs: 520);
    }

    if (captureEvent != null) {
      if (!mounted) {
        return;
      }

      final Set<int> returning =
          captureEvent.otherTokenIds.toSet();

      unawaited(_feedback.returnHome());

      setState(() {
        _visualPathOverrides.remove(tokenId);
        _capturedTokenIds = const <int>{};
        _returningTokenIds = returning;
        _movingTokenId = null;
        _powerState = result.state;
        _message = _messageForResult(result);
      });

      await Future<void>.delayed(
        const Duration(milliseconds: 540),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _returningTokenIds = const <int>{};
        _isMoving = false;
      });
    } else {
      if (reachedHome) {
        unawaited(_feedback.home());
        await _triggerFx(GameFxType.home, durationMs: 520);
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _visualPathOverrides.remove(tokenId);
        _capturedTokenIds = const <int>{};
        _movingTokenId = null;
        _powerState = result.state;
        _isMoving = false;
        _message = _messageForResult(result);
      });
    }

    if (won) {
      unawaited(_feedback.win());
      await _triggerFx(
        GameFxType.winner,
        label: '${_winnerName(_state)} wins!',
        durationMs: 900,
      );
      if (mounted) {
        await _showWinner();
      }
      return;
    }

  }

  bool get _canRoll =>
      !_isBusy &&
      _state.phase == GamePhase.waitingForRoll &&
      !_state.isGameOver;

  Set<PowerType> get _enabledPowers {
    final Set<PowerType> enabled = <PowerType>{};

    if (_engine.canUseDoubleDistance(_powerState)) {
      enabled.add(PowerType.doubleDistance);
    }
    if (_engine.canUseShield(_powerState)) {
      enabled.add(PowerType.shield);
    }
    if (_engine.canUseDiceControl(_powerState)) {
      enabled.add(PowerType.diceControl);
    }

    return enabled;
  }

  Set<PowerType> get _activePowers {
    final Set<PowerType> active = <PowerType>{};

    if (_powerState.doubleDistanceArmed) {
      active.add(PowerType.doubleDistance);
    }

    final bool currentHasShield = _state.currentPlayer.tokens.any(
      (token) => _powerState.isShielded(token.id),
    );
    if (currentHasShield) {
      active.add(PowerType.shield);
    }

    return active;
  }

  Map<PowerType, int> get _powerCounts {
    final PowerInventory inventory =
        _powerState.inventoryFor(_state.currentPlayer.id);

    return <PowerType, int>{
      for (final PowerType type in PowerType.values)
        type: inventory.count(type),
    };
  }

  void _applyActionResult(
    PowerLudoActionResult result, {
    bool updateDice = false,
    String? fallbackMessage,
  }) {
    _playPowerEventFeedback(result);

    final LudoGameEvent? diceEvent = _eventOfType(
      result.gameEvents,
      LudoGameEventType.diceRolled,
    );

    setState(() {
      _powerState = result.state;
      _isRolling = false;

      if (updateDice && diceEvent?.value != null) {
        _lastDiceValue = diceEvent!.value!;
      }

      _message = _messageForResult(
        result,
        fallbackMessage: fallbackMessage,
      );
    });
  }

  void _playPowerEventFeedback(PowerLudoActionResult result) {
    final bool bonusTriggered = result.powerEvents.any(
      (event) =>
          event.type == PowerGameEventType.bonusRollTriggered,
    );

    if (bonusTriggered) {
      unawaited(_feedback.bonusRoll());
      return;
    }

    if (result.powerEvents.any(
      (event) => event.type == PowerGameEventType.powerCollected,
    )) {
      unawaited(_feedback.powerPickup());
    }
  }

  String _messageForResult(
    PowerLudoActionResult result, {
    String? fallbackMessage,
  }) {
    if (result.powerEvents.any(
      (event) =>
          event.type == PowerGameEventType.bonusRollTriggered,
    )) {
      return 'Bonus Roll activated! Roll again.';
    }

    if (result.gameEvents.any(
      (event) =>
          event.type == LudoGameEventType.threeSixesForfeit,
    )) {
      return 'Three consecutive sixes — turn forfeited.';
    }

    if (result.gameEvents.any(
      (event) => event.type == LudoGameEventType.playerWon,
    )) {
      return '${_winnerName(result.state.gameState)} wins!';
    }

    if (result.gameEvents.any(
      (event) => event.type == LudoGameEventType.tokenCaptured,
    )) {
      return 'Capture! Extra roll awarded.';
    }

    if (result.gameEvents.any(
      (event) => event.type == LudoGameEventType.tokenFinished,
    )) {
      return 'Token reached home.';
    }

    if (result.gameEvents.any(
      (event) => event.type == LudoGameEventType.noLegalMove,
    )) {
      if (result.gameEvents.any(
        (event) => event.type == LudoGameEventType.extraTurn,
      )) {
        return 'No legal move. Roll again.';
      }
      return '${_state.currentPlayer.name}, choose a power or roll.';
    }

    if (_state.phase == GamePhase.selectingToken) {
      return fallbackMessage ??
          'Rolled $_lastDiceValue. Tap a glowing token.';
    }

    if (result.gameEvents.any(
      (event) => event.type == LudoGameEventType.extraTurn,
    )) {
      return '${result.state.gameState.currentPlayer.name}, roll again.';
    }

    return fallbackMessage ??
        '${result.state.gameState.currentPlayer.name}, choose a power or roll.';
  }

  LudoGameEvent? _eventOfType(
    List<LudoGameEvent> events,
    LudoGameEventType type,
  ) {
    for (final LudoGameEvent event in events) {
      if (event.type == type) {
        return event;
      }
    }
    return null;
  }

  String _winnerName(LudoGameState state) {
    final String? winnerId = state.winnerPlayerId;
    if (winnerId == null) {
      return 'Player';
    }

    return state.players
        .firstWhere((player) => player.id == winnerId)
        .name;
  }

  Future<void> _triggerFx(
    GameFxType type, {
    String? label,
    int durationMs = 650,
  }) async {
    if (!mounted) {
      return;
    }

    setState(() {
      _fxType = type;
      _fxSequence++;
      _fxLabel = label;
    });

    await Future<void>.delayed(Duration(milliseconds: durationMs));

    if (!mounted) {
      return;
    }

    setState(() {
      _fxType = null;
      _fxLabel = null;
    });
  }

  void _showRuleMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  Future<void> _showWinner() async {
    cancelPendingGameplayControl();
    final String winner = _winnerName(_state);

    final bool? replay = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => MatchResultDialog(
        title: '$winner wins Power Ludo!',
        subtitle: 'All four tokens reached the center.',
        accentColor: LudoGlobalColors.gold,
        icon: Icons.emoji_events_rounded,
        beforePlayAgain: AdService.instance.showMatchFinishInterstitialIfNeeded,
        onPlayAgain: () => Navigator.of(dialogContext).pop(true),
        onBack: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    if (!mounted) {
      return;
    }
    if (replay == true) {
      setState(_resetGame);
    } else if (replay == false) {
      leaveGameplay();
    }
  }

  Future<void> _openGameMenu() => requestGameplayControl(_showGameMenu);

  Future<void> _showGameMenu() async {
    final String? action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: LudoGlobalColors.surface,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'POWER GAME MENU',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      value: _soundEnabled,
                      secondary: const Icon(Icons.volume_up_rounded),
                      title: const Text('Sound'),
                      onChanged: (value) {
                        setState(() => _soundEnabled = value);
                        unawaited(
                          GamePreferences.setSoundEnabled(value),
                        );
                        setSheetState(() {});
                      },
                    ),
                    SwitchListTile(
                      value: _hapticsEnabled,
                      secondary: const Icon(Icons.vibration_rounded),
                      title: const Text('Haptics'),
                      onChanged: (value) {
                        setState(() => _hapticsEnabled = value);
                        unawaited(
                          GamePreferences.setHapticsEnabled(value),
                        );
                        setSheetState(() {});
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.restart_alt_rounded),
                      title: const Text('Restart Match'),
                      onTap: () => Navigator.of(sheetContext).pop('restart'),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.exit_to_app_rounded,
                        color: LudoGlobalColors.red,
                      ),
                      title: const Text(
                        'Quit Match',
                        style: TextStyle(
                          color: LudoGlobalColors.red,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetContext).pop('quit'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (!mounted) {
      return;
    }
    if (action == 'restart') {
      await _confirmRestart();
    } else if (action == 'quit') {
      await _showQuitConfirmation();
    }
  }

  Future<void> _confirmRestart() async {
    final bool restart = await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Restart Power Ludo?'),
              content: const Text(
                'Token positions and all power charges will reset.',
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(true),
                  child: const Text('Restart'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (restart && mounted) {
      setState(_resetGame);
    }
  }

  Future<void> _confirmQuit() =>
      requestGameplayControl(_showQuitConfirmation);

  Future<void> _showQuitConfirmation() async {

    final bool quit = await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Quit match?'),
              content: const Text(
                'Your current Power Ludo match progress will be lost.',
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(false),
                  child: const Text('Stay'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(true),
                  child: const Text('Quit'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (quit && mounted) {
      leaveGameplay();
    }
  }

  @override
  Widget build(BuildContext context) {
    return guardGameplayBack(
      onBack: _confirmQuit,
      child: Scaffold(
      body: Stack(
        children: [
          GameBackground(
            referencePurple: true,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    GameplayHeader(
                      title: 'POWER LUDO',
                      badge: 'LOCAL',
                      leadingIcon: Icons.bolt_rounded,
                      accentColor: LudoGlobalColors.gold,
                      onBack: _confirmQuit,
                      onMenu: _openGameMenu,
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: GameBoardStage(
                        gameState: _state,
                        diceValue: _lastDiceValue,
                        diceRolling: _isRolling,
                        moveInProgress: _isMoving,
                        turnAnnouncement: _message,
                        diceEnabled: _canRoll && !gameplayControlsPending,
                        onRoll: () => unawaited(runGameplayAction(_rollDice)),
                        board: LudoBoard(
                          gameState: _state,
                          activePlayerCount: _state.players.length,
                          movableTokenIds: _isBusy || gameplayControlsPending
                              ? const <int>{}
                              : _state.movableTokenIds.toSet(),
                          visualPathOverrides: _visualPathOverrides,
                          movingTokenId: _movingTokenId,
                          capturedTokenIds: _capturedTokenIds,
                          returningTokenIds: _returningTokenIds,
                          shieldedTokenIds:
                              _powerState.shields.keys.toSet(),
                          powerPickupPositions: <int, PowerType>{
                            for (final entry
                                in _powerState.pickups.entries)
                              entry.key: entry.value.type,
                          },
                          onTokenTap: _onTokenTap,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    PowerActionBar(
                      counts: _powerCounts,
                      enabledPowers: gameplayControlsPending
                          ? const <PowerType>{}
                          : _enabledPowers,
                      activePowers: _activePowers,
                      onPowerTap: (type) =>
                          unawaited(runGameplayAction(() => _onPowerTap(type))),
                    ),
                  ],
                ),
              ),
            ),
          ),
          GameFxOverlay(
            type: _fxType,
            sequence: _fxSequence,
            label: _fxLabel,
          ),
        ],
      ),
      ),
    );
  }
}

