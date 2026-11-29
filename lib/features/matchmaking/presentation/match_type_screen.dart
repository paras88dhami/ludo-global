import 'package:flutter/material.dart';

import '../../../core/ads/home_banner_ad.dart';
import '../../../core/theme/ludo_global_tokens.dart';
import '../../../core/theme/responsive_layout.dart';
import '../../../core/widgets/game_background.dart';
import '../../../core/widgets/game_icon_tile.dart';
import '../../ludo/domain/entities/game_config.dart';
import 'computer_setup_screen.dart';
import 'local_player_setup_screen.dart';

class MatchTypeScreen extends StatelessWidget {
  const MatchTypeScreen({
    required this.mode,
    super.key,
  });

  final LudoGameMode mode;

  String get _modeName =>
      mode == LudoGameMode.normal ? 'Normal Ludo' : 'Power Ludo';

  void _openLocal(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocalPlayerSetupScreen(mode: mode),
      ),
    );
  }

  void _openComputer(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ComputerSetupScreen(mode: mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: LudoGlobalSpacing.md,
            ),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(
                      top: LudoGlobalSpacing.md,
                      bottom: LudoGlobalSpacing.sm,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: ResponsiveLayout.contentMaxWidth),
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(modeName: _modeName),
                        const SizedBox(height: 22),
                        _MatchTypeCard(
                          icon: Icons.phone_android_rounded,
                          title: 'Local / Pass-and-Play',
                          subtitle:
                              '2, 3, or 4 humans • Same device • Offline',
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFFFB62C),
                              Color(0xFFEA6B16),
                            ],
                          ),
                          onTap: () => _openLocal(context),
                        ),
                        const SizedBox(height: 12),
                        _MatchTypeCard(
                          icon: Icons.smart_toy_rounded,
                          title: 'Play with Computer',
                          subtitle: 'Practice against AI players',
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF9B55FF),
                              Color(0xFF5628CE),
                            ],
                          ),
                          onTap: () => _openComputer(context),
                        ),
                      ],
                    ),
                      ),
                    ),
                  ),
                ),
                const HomeBannerAd(
                  key: Key('match_type_bottom_banner'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.modeName});

  final String modeName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SELECT MATCH TYPE',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                modeName,
                style: const TextStyle(
                  color: LudoGlobalColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MatchTypeCard extends StatelessWidget {
  const _MatchTypeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(LudoGlobalRadius.large),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: LudoGlobalColors.surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(LudoGlobalRadius.large),
            border: Border.all(
              color: LudoGlobalColors.border,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x44000000),
                blurRadius: 10,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              GameIconTile(
                icon: icon,
                gradient: gradient,
                size: 58,
                iconSize: 30,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: LudoGlobalColors.textSecondary,
                        fontSize: 11,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: LudoGlobalColors.green.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(
                    LudoGlobalRadius.pill,
                  ),
                ),
                child: const Text(
                  'READY',
                  style: TextStyle(
                    color: LudoGlobalColors.green,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
