import 'package:flutter/material.dart';

class HowToPlaySheet extends StatelessWidget {
  const HowToPlaySheet({super.key});

  static Future<void> show(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => const FractionallySizedBox(
        heightFactor: 0.82,
        child: HowToPlaySheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'How to Play',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const TabBar(
              tabs: [
                Tab(text: 'Normal Ludo'),
                Tab(text: 'Power Ludo'),
              ],
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _NormalRules(),
                  _PowerRules(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Got it!'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NormalRules extends StatelessWidget {
  const _NormalRules();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('normal_rules_list'),
      padding: const EdgeInsets.all(16),
      children: const [
        _RuleTile(
          icon: Icons.people_alt_rounded,
          title: 'Choose your match',
          description: 'Play with 2–4 people on one device, or play against computer opponents.',
        ),
        _RuleTile(
          icon: Icons.casino_rounded,
          title: 'Roll a six to leave base',
          description: 'Tap the dice on your turn. A six brings a token onto its starting square.',
        ),
        _RuleTile(
          icon: Icons.touch_app_rounded,
          title: 'Move a token',
          description: 'Tap a highlighted legal token. If only one move is available, it moves automatically.',
        ),
        _RuleTile(
          icon: Icons.security_rounded,
          title: 'Capture and safe squares',
          description: 'Land on an opponent on a non-safe track square to send their token back to base. Starting and star squares are safe. Token stacks do not block movement.',
        ),
        _RuleTile(
          icon: Icons.replay_rounded,
          title: 'Extra rolls',
          description: 'A six, capture or finished token grants one extra roll. Bonuses do not stack. Three consecutive sixes forfeit the third roll and end your turn.',
        ),
        _RuleTile(
          icon: Icons.emoji_events_rounded,
          title: 'Win the match',
          description: 'Use the exact roll needed to finish each token. The first player to bring all four tokens to the center wins.',
        ),
        _RuleTile(
          icon: Icons.info_outline_rounded,
          title: 'Competitive dice',
          description: 'Normal local matches use assisted, weighted dice to keep matches competitive. Roll probabilities can change with the game situation.',
        ),
      ],
    );
  }
}

class _PowerRules extends StatelessWidget {
  const _PowerRules();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('power_rules_list'),
      padding: const EdgeInsets.all(16),
      children: const [
        _RuleTile(
          icon: Icons.auto_awesome_rounded,
          title: 'Collect powers',
          description: 'Normal Ludo rules still apply. Start with no held powers. Land exactly on a power pickup to collect it; the pickup then relocates.',
        ),
        _RuleTile(
          icon: Icons.bolt_rounded,
          title: 'Double Distance',
          description: 'Activate before rolling to double the movement distance. You need an eligible token out of base. This power cannot release a token from base.',
        ),
        _RuleTile(
          icon: Icons.shield_rounded,
          title: 'Shield',
          description: 'Activate before rolling to protect your eligible, unshielded track tokens from capture until your next turn. Other players can share their squares while protected.',
        ),
        _RuleTile(
          icon: Icons.casino_rounded,
          title: 'Dice Control',
          description: 'Activate before rolling and choose a value from 1 to 6. Normal six and extra-roll rules still apply.',
        ),
        _RuleTile(
          icon: Icons.replay_rounded,
          title: 'Bonus Roll',
          description: 'Land on the Bonus Roll pickup for an immediate extra roll. It is not stored, and extra-roll bonuses never stack.',
        ),
        _RuleTile(
          icon: Icons.smart_toy_rounded,
          title: 'Same power rules for everyone',
          description: 'Computer opponents must also collect powers before using them. First to finish all four tokens wins.',
        ),
      ],
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(description),
      ),
    );
  }
}
