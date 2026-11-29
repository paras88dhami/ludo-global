import 'package:flutter/material.dart';

import '../../../../core/theme/ludo_global_tokens.dart';
import '../../../home/presentation/widgets/how_to_play_sheet.dart';

enum _MenuAction { howToPlay, restart, quit }

/// Shared presentation controls. The caller keeps the match paused for
/// the lifetime of the sheet and any follow-up dialog.
class GameplayMenu extends StatefulWidget {
  const GameplayMenu({
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.onSoundChanged,
    required this.onHapticsChanged,
    super.key,
  });

  final bool soundEnabled;
  final bool hapticsEnabled;
  final ValueChanged<bool> onSoundChanged;
  final ValueChanged<bool> onHapticsChanged;

  static Future<void> show(
    BuildContext context, {
    required bool soundEnabled,
    required bool hapticsEnabled,
    required ValueChanged<bool> onSoundChanged,
    required ValueChanged<bool> onHapticsChanged,
    required VoidCallback onRestart,
    required Future<void> Function() onQuit,
  }) async {
    final _MenuAction? action = await showModalBottomSheet<_MenuAction>(
      context: context,
      backgroundColor: LudoGlobalColors.surface,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => GameplayMenu(
        soundEnabled: soundEnabled,
        hapticsEnabled: hapticsEnabled,
        onSoundChanged: onSoundChanged,
        onHapticsChanged: onHapticsChanged,
      ),
    );

    if (!context.mounted) {
      return;
    }

    switch (action) {
      case _MenuAction.howToPlay:
        await HowToPlaySheet.show(context);
        break;
      case _MenuAction.restart:
        final bool? restart = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Restart match?'),
            content: const Text('All current token positions will be reset.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Restart'),
              ),
            ],
          ),
        );
        if (restart == true && context.mounted) {
          onRestart();
        }
        break;
      case _MenuAction.quit:
        await onQuit();
        break;
      case null:
        break;
    }
  }

  @override
  State<GameplayMenu> createState() => _GameplayMenuState();
}

class _GameplayMenuState extends State<GameplayMenu> {
  late bool _soundEnabled = widget.soundEnabled;
  late bool _hapticsEnabled = widget.hapticsEnabled;

  void _closeWith(_MenuAction action) {
    Navigator.of(context).pop(action);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'GAME MENU',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              value: _soundEnabled,
              secondary: const Icon(Icons.volume_up_rounded),
              title: const Text('Sound'),
              onChanged: (value) {
                setState(() => _soundEnabled = value);
                widget.onSoundChanged(value);
              },
            ),
            SwitchListTile(
              value: _hapticsEnabled,
              secondary: const Icon(Icons.vibration_rounded),
              title: const Text('Haptics'),
              onChanged: (value) {
                setState(() => _hapticsEnabled = value);
                widget.onHapticsChanged(value);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: const Text('How to Play'),
              onTap: () => _closeWith(_MenuAction.howToPlay),
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt_rounded),
              title: const Text('Restart Match'),
              onTap: () => _closeWith(_MenuAction.restart),
            ),
            ListTile(
              leading: const Icon(
                Icons.exit_to_app_rounded,
                color: LudoGlobalColors.red,
              ),
              title: const Text(
                'Quit Match',
                style: TextStyle(color: LudoGlobalColors.red),
              ),
              onTap: () => _closeWith(_MenuAction.quit),
            ),
          ],
        ),
      ),
    );
  }
}
