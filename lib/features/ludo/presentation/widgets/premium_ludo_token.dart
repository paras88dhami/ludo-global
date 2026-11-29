import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/assets/game_asset_paths.dart';
import '../../domain/entities/player_color.dart';
import '../style/ludo_reference_visuals.dart';

import 'turn_glow.dart';

class PremiumLudoToken extends StatefulWidget {
  const PremiumLudoToken({
    required this.playerColor,
    this.size = 50,
    this.dimmed = false,
    this.highlighted = false,
    this.moving = false,
    this.movementStep,
    this.captured = false,
    this.returning = false,
    this.shielded = false,
    this.onTap,
    super.key,
  });

  final PlayerColor playerColor;
  final double size;
  final bool dimmed;
  final bool highlighted;
  final bool moving;
  final int? movementStep;
  final bool captured;
  final bool returning;
  final bool shielded;
  final VoidCallback? onTap;

  @override
  State<PremiumLudoToken> createState() => _PremiumLudoTokenState();
}

class _PremiumLudoTokenState extends State<PremiumLudoToken>
    with SingleTickerProviderStateMixin {
  static const double _pawnHeightScale = 1.10;

  late final AnimationController _motionController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 155),
  );

  @override
  void initState() {
    super.initState();
    _syncMotion();
  }

  bool get _showBeam => widget.highlighted || widget.moving;

  @override
  void didUpdateWidget(covariant PremiumLudoToken oldWidget) {
    super.didUpdateWidget(oldWidget);

    final bool movedOneStep =
        widget.moving && oldWidget.movementStep != widget.movementStep;

    if (movedOneStep) {
      _motionController
        ..duration = const Duration(milliseconds: 155)
        ..forward(from: 0);
      return;
    }

    if (oldWidget.moving != widget.moving ||
        oldWidget.captured != widget.captured ||
        oldWidget.returning != widget.returning) {
      _syncMotion();
    }
  }

  void _syncMotion() {
    if (widget.captured) {
      _motionController
        ..duration = const Duration(milliseconds: 420)
        ..forward(from: 0);
      return;
    }

    if (widget.returning) {
      _motionController
        ..duration = const Duration(milliseconds: 520)
        ..forward(from: 0);
      return;
    }

    if (widget.moving) {
      _motionController
        ..duration = const Duration(milliseconds: 155)
        ..forward(from: 0);
      return;
    }

    _motionController
      ..stop()
      ..reset();
  }

  @override
  void dispose() {
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PlayerColor displayColor =
        LudoReferenceVisuals.displayColorFor(widget.playerColor);

    return Semantics(
      button: widget.onTap != null,
      enabled: widget.onTap != null,
      label: widget.highlighted ? 'Movable Ludo pawn' : 'Ludo pawn',
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: widget.dimmed ? 0.28 : 1,
          child: AnimatedScale(
            scale: widget.highlighted ? 1.09 : 1,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutBack,
            alignment: Alignment.bottomCenter,
            child: AnimatedBuilder(
              animation: _motionController,
              child: SvgPicture.asset(
                GameAssetPaths.pawnFor(displayColor),
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
              ),
              builder: (context, pawn) {
                final double t = _motionController.value;

                final double lift = widget.returning
                    ? math.sin(t * math.pi).abs()
                    : widget.moving
                        ? math.sin(t * math.pi).abs()
                        : 0;

                final double hop = widget.returning
                    ? -lift * widget.size * 0.52
                    : widget.moving
                        ? -lift * widget.size * 0.28
                        : 0;

                final double squash = widget.returning
                    ? 1 - lift * 0.05
                    : widget.moving
                        ? 1 - lift * 0.055
                        : 1;

                final double screenPop = widget.moving ? 1 + lift * 0.10 : 1;

                final double shake = widget.captured
                    ? math.sin(t * math.pi * 10) * widget.size * 0.15 * (1 - t)
                    : 0;

                final double captureScale = widget.captured
                    ? 1 - (0.28 * Curves.easeIn.transform(t))
                    : widget.returning
                        ? 0.92 + lift * 0.12
                        : 1;

                return SizedBox(
                  width: widget.size,
                  height: widget.size * 1.30,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      if (widget.shielded)
                        Positioned(
                          left: -widget.size * 0.18,
                          right: -widget.size * 0.18,
                          bottom: widget.size * 0.04,
                          height: widget.size * 0.72,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: const Color(0x9429D9FF),
                                  blurRadius: widget.size * 0.58,
                                  spreadRadius: widget.size * 0.025,
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Ground shadow.
                      Positioned(
                        bottom: widget.size * 0.025,
                        child: Container(
                          width: widget.size * (0.62 - lift * 0.10),
                          height: widget.size * 0.075,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: 0.28 - lift * 0.10,
                                ),
                                blurRadius: widget.size * 0.11,
                                spreadRadius: widget.size * 0.005,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // -------------------------------------------------
                      // PAWN
                      // -------------------------------------------------
                      Transform.translate(
                        offset: Offset(shake, hop + widget.size * 0.08),
                        child: Transform.scale(
                          scaleX: captureScale / squash * screenPop,
                          scaleY: captureScale *
                              squash *
                              screenPop *
                              _pawnHeightScale,
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(
                            width: widget.size * 1.92,
                            height: widget.size * 1.30,
                            child: Stack(
                              fit: StackFit.expand,
                              clipBehavior: Clip.none,
                              children: [
                                if (_showBeam)
                                  TurnGlow(
                                    child: ImageFiltered(
                                      imageFilter: ui.ImageFilter.blur(
                                        sigmaX: widget.size * 0.055,
                                        sigmaY: widget.size * 0.055,
                                      ),
                                      child: Transform.scale(
                                        scale: 1.20,
                                        alignment: const Alignment(0, 0.24),
                                        child: SvgPicture.asset(
                                          GameAssetPaths.pawnFor(displayColor),
                                          fit: BoxFit.contain,
                                          alignment: Alignment.bottomCenter,
                                          colorFilter: const ColorFilter.mode(
                                            Colors.white,
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (_showBeam)
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: widget.size * 0.10,
                                    child: Center(
                                      child: Container(
                                        width: widget.size * 0.88,
                                        height: widget.size * 0.24,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: const Color(0x80000000),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                pawn!,
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Shield badge.
                      if (widget.shielded)
                        Positioned(
                          right: -widget.size * 0.06,
                          top: widget.size * 0.01,
                          child: Container(
                            width: widget.size * 0.38,
                            height: widget.size * 0.38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: <Color>[
                                  Color(0xFF67F0FF),
                                  Color(0xFF0876E8),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white,
                                width: 1,
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0xAA00C8FF),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.shield_rounded,
                              size: widget.size * 0.23,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
