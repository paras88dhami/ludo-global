import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/ludo_global_tokens.dart';
import '../../domain/entities/power_type.dart';
import 'power_icon.dart';

class PowerPickupMarker extends StatefulWidget {
  const PowerPickupMarker({
    required this.type,
    required this.size,
    this.collecting = false,
    super.key,
  });

  final PowerType type;
  final double size;
  final bool collecting;

  @override
  State<PowerPickupMarker> createState() => _PowerPickupMarkerState();
}

class _PowerPickupMarkerState extends State<PowerPickupMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  Color get _glowColor => switch (widget.type) {
        PowerType.doubleDistance => LudoGlobalColors.red,
        PowerType.shield => LudoGlobalColors.electricBlue,
        PowerType.diceControl => LudoGlobalColors.purple,
        PowerType.bonusRoll => LudoGlobalColors.gold,
      };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.collecting || MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget icon = PowerIcon(type: widget.type, size: widget.size);
    if (MediaQuery.disableAnimationsOf(context)) {
      if (widget.collecting) {
        return const SizedBox.shrink();
      }
      return IgnorePointer(
        child: _withGroundShadow(
          wave: 0.5,
          opacity: 1,
          child: Transform.translate(
            offset: Offset(0, -widget.size * 0.12),
            child: icon,
          ),
        ),
      );
    }

    if (widget.collecting) {
      return IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: icon,
          builder: (context, progress, child) {
            if (progress >= 1) {
              return SizedBox.square(dimension: widget.size);
            }
            return _withGroundShadow(
              wave: progress,
              opacity: 1 - progress,
              child: Transform.translate(
                offset: Offset(0, -widget.size * (0.30 + progress * 0.70)),
                child: Opacity(opacity: 1 - progress, child: child),
              ),
            );
          },
        ),
      );
    }

    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.85, end: 1),
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        child: icon,
        builder: (context, entranceScale, child) {
          return AnimatedBuilder(
            animation: _controller,
            child: child,
            builder: (context, iconChild) {
              final double wave =
                  (math.sin(_controller.value * math.pi * 2) + 1) / 2;
              return _withGroundShadow(
                wave: wave,
                opacity: entranceScale,
                child: Transform.translate(
                  // Raise the base position without increasing the previous
                  // travel distance now that the marker is larger.
                  offset: Offset(0, -widget.size * (0.12 + wave * 0.035)),
                  child: Transform.scale(
                    scale: entranceScale * (0.98 + wave * 0.03),
                    child: Opacity(
                      opacity: entranceScale,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _glowColor.withValues(
                                alpha: 0.23 + wave * 0.14,
                              ),
                              blurRadius: widget.size * (0.24 + wave * 0.12),
                            ),
                          ],
                        ),
                        child: iconChild,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _withGroundShadow({
    required double wave,
    required double opacity,
    required Widget child,
  }) {
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              key: const ValueKey<String>('power-ground-shadow'),
              painter: _PowerGroundShadowPainter(
                wave: wave,
                opacity: opacity,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// A stationary, feathered ellipse on the board, separate from the icon.
class _PowerGroundShadowPainter extends CustomPainter {
  const _PowerGroundShadowPainter({
    required this.wave,
    required this.opacity,
  });

  final double wave;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || opacity <= 0) {
      return;
    }

    final double strength = (0.32 - wave * 0.08) * opacity;
    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.90);
    canvas.scale(
      size.width * (0.36 + wave * 0.035),
      size.height * (0.10 + wave * 0.015),
    );
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            Colors.black.withValues(alpha: strength),
            Colors.black.withValues(alpha: strength * 0.55),
            Colors.transparent,
          ],
          stops: const <double>[0, 0.48, 1],
        ).createShader(const Rect.fromLTWH(-1, -1, 2, 2)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PowerGroundShadowPainter oldDelegate) {
    return oldDelegate.wave != wave || oldDelegate.opacity != opacity;
  }
}
