import 'package:flutter/material.dart';

import '../../../../core/settings/game_preferences.dart';
import '../../../../core/theme/ludo_global_tokens.dart';

class HomeSettingsSheet extends StatefulWidget {
  const HomeSettingsSheet({
    required this.soundEnabled,
    required this.hapticsEnabled,
    super.key,
  });

  final bool soundEnabled;
  final bool hapticsEnabled;

  static Future<void> show(BuildContext context) async {
    try {
      final settings = await GamePreferences.load();
      if (!context.mounted) {
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: LudoGlobalColors.surface,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => HomeSettingsSheet(
          soundEnabled: settings.soundEnabled,
          hapticsEnabled: settings.hapticsEnabled,
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open settings. Try again.')),
        );
      }
    }
  }

  @override
  State<HomeSettingsSheet> createState() => _HomeSettingsSheetState();
}

class _HomeSettingsSheetState extends State<HomeSettingsSheet> {
  late bool _soundEnabled = widget.soundEnabled;
  late bool _hapticsEnabled = widget.hapticsEnabled;
  bool _saving = false;

  Future<void> _save(bool value, {required bool sound}) async {
    if (_saving) {
      return;
    }
    setState(() {
      _saving = true;
    });
    try {
      if (sound) {
        await GamePreferences.setSoundEnabled(value);
      } else {
        await GamePreferences.setHapticsEnabled(value);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        if (sound) {
          _soundEnabled = value;
        } else {
          _hapticsEnabled = value;
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save settings. Try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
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
              'SETTINGS',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              key: const Key('home_sound_switch'),
              value: _soundEnabled,
              secondary: const Icon(Icons.volume_up_rounded),
              title: const Text('Sound'),
              onChanged: _saving ? null : (value) => _save(value, sound: true),
            ),
            SwitchListTile(
              key: const Key('home_vibration_switch'),
              value: _hapticsEnabled,
              secondary: const Icon(Icons.vibration_rounded),
              title: const Text('Vibration'),
              onChanged: _saving ? null : (value) => _save(value, sound: false),
            ),
          ],
        ),
      ),
    );
  }
}
