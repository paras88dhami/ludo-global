import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/ludo_global_tokens.dart';
import '../../domain/entities/power_type.dart';
import 'power_icon.dart';

class PowerPickupMarker extends StatefulWidget {
  const PowerPickupMarker({
    required this.type,
    required this.size,
    super.key,
  });

  final PowerType type;
  final double size;

  @override
  State<PowerPickupMarker> createState() => _PowerPickupMarkerState();
}

class _PowerPickupMarkerState extends State<PowerPickupMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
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
    if (MediaQuery.disableAnimationsOf(context)) {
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
      return IgnorePointer(child: icon);
    }

    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.62, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        child: AnimatedBuilder(
          animation: _controller,
          child: icon,
          builder: (context, child) {
            final double wave =
                (math.sin(_controller.value * math.pi * 2) + 1) / 2;
            return Transform.translate(
              offset: Offset(0, -widget.size * (0.025 + wave * 0.035)),
              child: Transform.scale(
                scale: 0.96 + wave * 0.07,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _glowColor.withValues(alpha: 0.18 + wave * 0.20),
                        blurRadius: widget.size * (0.18 + wave * 0.17),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            );
          },
        ),
        builder: (context, entranceScale, child) {
          return Transform.scale(
            scale: entranceScale,
            child: Opacity(
              opacity: entranceScale.clamp(0.0, 1.0).toDouble(),
              child: child,
            ),
          );
        },
      ),
    );
  }
}
