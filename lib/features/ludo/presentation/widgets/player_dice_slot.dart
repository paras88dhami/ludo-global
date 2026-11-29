import 'package:flutter/material.dart';

import 'animated_dice.dart';
import 'turn_glow.dart';

class PlayerDiceSlot extends StatelessWidget {
  const PlayerDiceSlot({
    required this.showRollCue,
    required this.value,
    required this.rolling,
    required this.enabled,
    required this.onRoll,
    required this.size,
    required this.launchDirection,
    this.tailOnRight = false,
    super.key,
  });

  final bool showRollCue;
  final int value;
  final bool rolling;
  final bool enabled;
  final VoidCallback onRoll;
  final double size;
  final Offset launchDirection;
  final bool tailOnRight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.20,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Speech-bubble pointer.
          Positioned(
            left: tailOnRight ? null : 0,
            right: tailOnRight ? 0 : null,
            top: size * 0.43,
            child: CustomPaint(
              size: Size(
                size * 0.30,
                size * 0.30,
              ),
              painter: _DiceBubbleTailPainter(
                pointRight: tailOnRight,
              ),
            ),
          ),

          if (showRollCue)
            Positioned(
              left: tailOnRight ? -2 : size * 0.20 - 2,
              right: tailOnRight ? size * 0.20 - 2 : -2,
              height: size * 0.88 + 4,
              child: TurnGlow(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * 0.19 + 2),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xB3FFFFFF),
                        blurRadius: size * 0.16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            left: tailOnRight ? 0 : size * 0.20,
            right: tailOnRight ? size * 0.20 : 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: size,

              // Keep the surrounding dice bubble compact.
              height: size * 0.88,

              // Reduced padding significantly so the dice has
              // more usable room.
              padding: EdgeInsets.all(
                size * 0.010,
              ),

              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  size * 0.19,
                ),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color(0xFF2B2B59),
                    Color(0xFF161638),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFF0B0E28),
                  width: size * 0.036,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: 0.48,
                    ),
                    blurRadius: size * 0.15,
                    offset: Offset(
                      0,
                      size * 0.07,
                    ),
                  ),
                ],
              ),

              // ------------------------------------------------
              // BIGGER DICE
              // ------------------------------------------------
              //
              // OverflowBox prevents the bubble's 0.88-height
              // constraint from shrinking the dice again.
              //
              child: OverflowBox(
                alignment: Alignment.center,
                minWidth: 0,
                minHeight: 0,
                maxWidth: size * 1.10,
                maxHeight: size * 1.10,
                child: AnimatedDice(
                  value: value,
                  enabled: enabled,
                  rolling: rolling,
                  onTap: onRoll,

                  size: size * 0.96,
                  launchDirection: launchDirection,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiceBubbleTailPainter extends CustomPainter {
  const _DiceBubbleTailPainter({
    required this.pointRight,
  });

  final bool pointRight;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final Path path = Path();

    if (pointRight) {
      path
        ..moveTo(
          0,
          size.height * 0.14,
        )
        ..lineTo(
          size.width,
          size.height * 0.50,
        )
        ..lineTo(
          0,
          size.height * 0.86,
        )
        ..close();
    } else {
      path
        ..moveTo(
          size.width,
          size.height * 0.14,
        )
        ..lineTo(
          0,
          size.height * 0.50,
        )
        ..lineTo(
          size.width,
          size.height * 0.86,
        )
        ..close();
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(
          0xFF171737,
        ),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(
          0xFF0B0E28,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.12,
    );
  }

  @override
  bool shouldRepaint(
    covariant _DiceBubbleTailPainter oldDelegate,
  ) {
    return oldDelegate.pointRight != pointRight;
  }
}
