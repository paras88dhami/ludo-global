import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/gameplay_menu.dart';

void main() {
  testWidgets('shared gameplay menu saves settings and confirms restart',
      (tester) async {
    bool sound = true;
    bool haptics = true;
    int restarts = 0;
    int quits = 0;

    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => GameplayMenu.show(
            context,
            soundEnabled: sound,
            hapticsEnabled: haptics,
            onSoundChanged: (value) => sound = value,
            onHapticsChanged: (value) => haptics = value,
            onRestart: () => restarts++,
            onQuit: () async { quits++; },
          ),
          child: const Text('Menu'),
        ),
      )),
    ));

    Future<void> openMenu() async {
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
    }

    await openMenu();
    await tester.tap(find.text('Sound'));
    await tester.tap(find.text('Haptics'));
    await tester.pumpAndSettle();
    expect(sound, isFalse);
    expect(haptics, isFalse);

    await tester.tap(find.text('How to Play'));
    await tester.pumpAndSettle();
    expect(find.text('Normal Ludo'), findsOneWidget);
    expect(find.text('Power Ludo'), findsOneWidget);
    await tester.tap(find.text('Got it!'));
    await tester.pumpAndSettle();

    await openMenu();
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
        isFalse);
    await tester.tap(find.text('Restart Match'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(restarts, 0);

    await openMenu();
    await tester.tap(find.text('Restart Match'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    expect(restarts, 1);

    await openMenu();
    await tester.tap(find.text('Quit Match'));
    await tester.pumpAndSettle();
    expect(quits, 1);
  });
}
