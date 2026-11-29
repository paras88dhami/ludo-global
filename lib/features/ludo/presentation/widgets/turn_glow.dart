import 'package:flutter/material.dart';

/// Pulses only the light layer so the artwork stays fully opaque.
class TurnGlow extends StatefulWidget {
  const TurnGlow({required this.child, super.key});

  final Widget child;

  @override
  State<TurnGlow> createState() => _TurnGlowState();
}

class _TurnGlowState extends State<TurnGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: 0.75,
  );
  late final Animation<double> _opacity = Tween<double>(begin: 0.08, end: 0.94)
      .chain(CurveTween(curve: Curves.easeInOut))
      .animate(_controller);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.75;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: FadeTransition(opacity: _opacity, child: widget.child),
    );
  }
}
