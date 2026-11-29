import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/ludo_global_tokens.dart';
import '../../../../core/theme/responsive_layout.dart';
import '../../domain/entities/power_type.dart';
import '../../domain/power/power_rules.dart';
import 'power_icon.dart';

class PowerActionBar extends StatelessWidget {
  const PowerActionBar({
    required this.counts,
    required this.enabledPowers,
    required this.activePowers,
    required this.onPowerTap,
    this.landscape = false,
    super.key,
  });

  final Map<PowerType, int> counts;
  final Set<PowerType> enabledPowers;
  final Set<PowerType> activePowers;
  final ValueChanged<PowerType> onPowerTap;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ResponsiveLayout.boardMaxSize),
        child: Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
      decoration: BoxDecoration(
        color: const Color(0xD907142A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: LudoGlobalColors.electricBlue.withValues(alpha: 0.26),
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool compact = constraints.maxWidth < 344 ||
              MediaQuery.textScalerOf(context).scale(11) > 13;
          const heading = Text(
            'POWERS',
            style: TextStyle(
              color: LudoGlobalColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          );
          if (landscape) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                heading,
                const SizedBox(height: 6),
                for (int i = 0; i < PowerRules.heldPowerTypes.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      for (int j = i;
                          j < math.min(i + 2, PowerRules.heldPowerTypes.length);
                          j++) ...[
                        if (j > i) const SizedBox(width: 4),
                        Expanded(
                          child: _powerButton(
                            PowerRules.heldPowerTypes.elementAt(j),
                            compact: true,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          }
          final buttons = <Widget>[
            for (final PowerType type in PowerRules.heldPowerTypes) ...[
              if (type != PowerRules.heldPowerTypes.first)
                const SizedBox(width: 6),
              Expanded(
                child: _powerButton(type, compact: compact),
              ),
            ],
          ];
          if (compact) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                const SizedBox(height: 4),
                Row(children: buttons),
              ],
            );
          }
          return Row(children: [heading, const SizedBox(width: 6), ...buttons]);
        },
      ),
        ),
      ),
    );
  }
  Widget _powerButton(PowerType type, {required bool compact}) {
    return _CompactPowerButton(
      type: type,
      count: counts[type] ?? 0,
      enabled: enabledPowers.contains(type),
      active: activePowers.contains(type),
      onTap: () => onPowerTap(type),
      compact: compact,
      landscape: landscape,
    );
  }
}

class _CompactPowerButton extends StatelessWidget {
  const _CompactPowerButton({
    required this.type,
    required this.count,
    required this.enabled,
    required this.active,
    required this.onTap,
    required this.compact,
    required this.landscape,
  });

  final PowerType type;
  final int count;
  final bool enabled;
  final bool active;
  final VoidCallback onTap;
  final bool compact;
  final bool landscape;

  Color get _color => switch (type) {
        PowerType.doubleDistance => LudoGlobalColors.red,
        PowerType.shield => LudoGlobalColors.electricBlue,
        PowerType.diceControl => LudoGlobalColors.purple,
        PowerType.bonusRoll => LudoGlobalColors.gold,
      };

  String get _label => switch (type) {
        PowerType.doubleDistance => 'DOUBLE',
        PowerType.shield => 'SHIELD',
        PowerType.diceControl => 'CONTROL',
        PowerType.bonusRoll => 'BONUS',
      };

  Widget _content() {
    final icon = Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PowerIcon(type: type, size: 30),
                    Positioned(
                      right: -5,
                      top: -5,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: count > 0
                              ? LudoGlobalColors.red
                              : const Color(0xFF33435A),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.65),
                            width: 0.7,
                          ),
                        ),
                        child: Text(
                          '$count',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
    final label = Text(
      active ? 'ACTIVE' : _label,
      textAlign: TextAlign.center,
      maxLines: landscape ? 1 : null,
      overflow: landscape ? TextOverflow.ellipsis : null,
      style: TextStyle(
        color: active ? _color : Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w900,
      ),
    );
    if (compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [icon, const SizedBox(height: 4), label],
      );
    }
    return Row(
      children: [icon, const SizedBox(width: 5), Expanded(child: label)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool interactive = enabled && count > 0;

    return Semantics(
      button: true,
      enabled: interactive,
      label: '$_label power, $count remaining',
      child: GestureDetector(
        onTap: interactive ? onTap : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: interactive || active ? 1 : 0.65,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  _color.withValues(alpha: active ? 0.34 : 0.16),
                  const Color(0xFF07162D),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _color.withValues(alpha: active ? 0.95 : 0.44),
                width: active ? 1.4 : 0.8,
              ),
              boxShadow: <BoxShadow>[
                if (active)
                  BoxShadow(
                    color: _color.withValues(alpha: 0.34),
                    blurRadius: 10,
                  ),
              ],
            ),
            child: _content(),
          ),
        ),
      ),
    );
  }
}
