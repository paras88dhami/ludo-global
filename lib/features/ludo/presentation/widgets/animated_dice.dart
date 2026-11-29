import 'package:flutter/material.dart';

import '../animations/dice_roll_animation.dart';
import '../painters/dice_cube_painter.dart';

class AnimatedDice extends StatefulWidget {
  const AnimatedDice({
    required this.value,
    required this.enabled,
    required this.rolling,
    required this.onTap,
    this.size = 110,
    this.compact = false,
    this.launchDirection = Offset.zero,
    super.key,
  });

  final int value;
  final bool enabled;
  final bool rolling;
  final VoidCallback onTap;
  final double size;
  final bool compact;
  final Offset launchDirection;

  @override
  State<AnimatedDice> createState() => _AnimatedDiceState();
}

class _AnimatedDiceState extends State<AnimatedDice>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DiceRollAnimation.visualDuration,
  );

  late int _from;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _from = widget.value;
    if (widget.rolling) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _controller.stop();
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedDice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rolling && !oldWidget.rolling) {
      _from = oldWidget.value;
      if (!_reduceMotion) {
        _controller.forward(from: 0);
      }
    } else if (!widget.rolling && oldWidget.rolling) {
      _controller.stop();
      _controller.value = 1;
    }
  }

  DiceRollFrame _frame() {
    if (!widget.rolling || _reduceMotion) {
      return DiceRollFrame.rest(widget.value);
    }
    return DiceRollAnimation.frame(
      from: _from,
      to: widget.value,
      progress: _controller.value,
      launchDirection: widget.launchDirection,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool canTap = widget.enabled && !widget.rolling;
    return Semantics(
      button: true,
      enabled: canTap,
      label: 'Roll dice',
      value: widget.rolling ? 'Rolling' : '${widget.value}',
      child: GestureDetector(
        key: const Key('roll_dice_button'),
        onTap: canTap ? widget.onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: widget.enabled || widget.rolling ? 1 : 0.74,
          child: RepaintBoundary(
            child: SizedBox.square(
              dimension: widget.size,
              child: CustomPaint(
                painter: DiceCubePainter(
                  frame: _frame,
                  animation: _controller,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
