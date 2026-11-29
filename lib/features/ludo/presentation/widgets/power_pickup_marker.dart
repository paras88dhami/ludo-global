import 'package:flutter/material.dart';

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
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        child: PowerIcon(type: widget.type, size: widget.size),
        builder: (context, child) {
          if (MediaQuery.disableAnimationsOf(context)) {
            return child!;
          }
          final double progress = Curves.easeInOut.transform(_controller.value);
          return Transform.translate(
            offset: Offset(0, -widget.size * 0.035 * progress),
            child: Transform.scale(
              scale: 0.96 + progress * 0.04,
              child: child,
            ),
          );
        },
      ),
    );
  }
}
