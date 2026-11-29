import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/ads/ad_service.dart';
import '../../../core/ads/home_banner_ad.dart';
import '../../../core/theme/ludo_global_tokens.dart';
import '../../../core/widgets/game_background.dart';
import '../../ludo/domain/entities/game_config.dart';
import '../../matchmaking/presentation/match_type_screen.dart';
import 'widgets/how_to_play_sheet.dart';
import 'widgets/ludo_mode_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const MethodChannel _privacyChannel =
      MethodChannel('com.local.ludo_global/privacy');

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    try {
      await _privacyChannel.invokeMethod<void>('openPrivacyPolicy');
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the Privacy Policy.'),
          ),
        );
      }
    }
  }

  static const String _feedbackFormUrl =
      String.fromEnvironment('LUDO_FEEDBACK_FORM_URL');
  static const String _feedbackEmail = 'parasparepsd@gmail.com';

  Future<void> _sendFeedback(BuildContext context) async {
    try {
      await _privacyChannel.invokeMethod<void>(
        'openFeedback',
        <String, String>{'formUrl': _feedbackFormUrl},
      );
    } catch (_) {
      if (!context.mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Send Feedback'),
          content: const Text(
            'Could not open the feedback form or email app. '
            'You can send your feedback to $_feedbackEmail.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: () async {
                await Clipboard.setData(
                  const ClipboardData(text: _feedbackEmail),
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Copy email'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _openAdPrivacyChoices(BuildContext context) async {
    final bool success =
        await AdService.instance.showPrivacyOptionsForm();

    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Privacy choices are unavailable. Try again later.'),
        ),
      );
    }
  }

  void _openMatchType(
    BuildContext context,
    LudoGameMode mode,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MatchTypeScreen(mode: mode),
      ),
    );
  }

  Future<void> _watchRewardedAd(BuildContext context) async {
    final RewardedAdOutcome outcome =
        await AdService.instance.showRewardedForAdFreeMatch();

    if (!context.mounted) {
      return;
    }

    final String message = switch (outcome) {
      RewardedAdOutcome.earned =>
        'Reward earned: your next eligible match-end ad will be skipped.',
      RewardedAdOutcome.dismissedWithoutReward =>
        'Finish the video to skip the next eligible match-end ad.',
      RewardedAdOutcome.unavailable =>
        'The rewarded ad is still loading. Try again in a moment.',
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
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
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 520,
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 4),
                            const _HomeLogo(),
                            const SizedBox(height: 22),
                            Text(
                              'CHOOSE GAME MODE',
                              style: TextStyle(
                                color: Colors.white.withValues(
                                  alpha: 0.72,
                                ),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: LudoModeCard(
                                    title: 'NORMAL\nLUDO',
                                    subtitle: 'Classic Game',
                                    icon: Icons.casino_rounded,
                                    gradient:
                                        LudoGlobalGradients.normal,
                                    onPressed: () =>
                                        _openMatchType(
                                      context,
                                      LudoGameMode.normal,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: LudoModeCard(
                                    title: 'POWER\nLUDO',
                                    subtitle: 'Play With Powers',
                                    icon: Icons.bolt_rounded,
                                    gradient:
                                        LudoGlobalGradients.power,
                                    onPressed: () =>
                                        _openMatchType(
                                      context,
                                      LudoGameMode.power,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 42,
                              child: OutlinedButton.icon(
                                key: const Key(
                                  'rewarded_ad_free_button',
                                ),
                                onPressed: () =>
                                    _watchRewardedAd(context),
                                icon: const Icon(
                                  Icons.play_circle_fill_rounded,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Watch Ad • Skip Next Match-End Ad',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(
                                      alpha: 0.32,
                                    ),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(13),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              key: const Key('how_to_play_button'),
                              onPressed: () => HowToPlaySheet.show(context),
                              icon: const Icon(Icons.menu_book_rounded, size: 18),
                              label: const Text('How to Play'),
                            ),
                            TextButton.icon(
                              key: const Key('send_feedback_button'),
                              onPressed: () => _sendFeedback(context),
                              icon: const Icon(Icons.feedback_outlined, size: 18),
                              label: const Text('Send Feedback'),
                            ),
                            TextButton.icon(
                              key: const Key('privacy_policy_button'),
                              onPressed: () => _openPrivacyPolicy(context),
                              icon: const Icon(
                                Icons.privacy_tip_outlined,
                                size: 18,
                              ),
                              label: const Text('Privacy Policy'),
                            ),
                            AnimatedBuilder(
                              animation: AdService.instance,
                              builder: (context, child) {
                                if (!AdService.instance.privacyOptionsRequired) {
                                  return const SizedBox.shrink();
                                }

                                return TextButton.icon(
                                  key: const Key('ad_privacy_choices_button'),
                                  onPressed: () =>
                                      _openAdPrivacyChoices(context),
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Privacy choices'),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const HomeBannerAd(
                  key: Key('home_bottom_banner'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeLogo extends StatelessWidget {
  const _HomeLogo();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LudoGlobalGradients.normal,
              boxShadow: [
                BoxShadow(
                  color: LudoGlobalColors.electricBlue.withValues(
                    alpha: 0.45,
                  ),
                  blurRadius: 26,
                ),
              ],
            ),
            child: const Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.casino_rounded,
                  size: 46,
                  color: Colors.white,
                ),
                Positioned(
                  top: -2,
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    size: 29,
                    color: LudoGlobalColors.gold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ShaderMask(
            shaderCallback: LudoGlobalGradients.gold.createShader,
            child: const Text(
              'LUDO',
              style: TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                height: 0.95,
                letterSpacing: 1,
              ),
            ),
          ),
          const Text(
            'GLOBAL',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 4,
            ),
          ),
        ],
      ),
    );
  }
}
