import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/core/settings/game_preferences.dart';
import 'package:ludo_global/features/home/presentation/widgets/home_settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Home settings persist sound and vibration preferences',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HomeSettingsSheet(
            soundEnabled: true,
            hapticsEnabled: true,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('home_sound_switch')));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const Key('home_vibration_switch')));
    await tester.pump();
    await tester.pump();

    final settings = await GamePreferences.load();
    expect(settings.soundEnabled, isFalse);
    expect(settings.hapticsEnabled, isFalse);
  });
}
