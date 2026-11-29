import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/features/ludo/domain/entities/power_type.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/power_icon.dart';
import 'package:ludo_global/features/ludo/presentation/widgets/power_pickup_marker.dart';

void main() {
  Future<void> showPickup(
    WidgetTester tester, {
    bool collecting = false,
    bool reducedMotion = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reducedMotion),
          child: Center(
            child: PowerPickupMarker(
              type: PowerType.shield,
              size: 24,
              collecting: collecting,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a collected power rises and fades out', (tester) async {
    await showPickup(tester, collecting: true);
    final icon = find.byType(PowerIcon);
    final initialPosition = tester.getTopLeft(icon);

    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.getTopLeft(icon).dy, lessThan(initialPosition.dy));
    expect(
      tester.widget<Opacity>(find.ancestor(
        of: icon,
        matching: find.byType(Opacity),
      ).first).opacity,
      lessThan(1.0),
    );

    await tester.pumpAndSettle();
    expect(icon, findsNothing);
  });

  testWidgets('reduced motion keeps available powers still and skips collection effects',
      (tester) async {
    await showPickup(tester, reducedMotion: true);
    final icon = find.byType(PowerIcon);
    final position = tester.getTopLeft(icon);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(icon), position);

    await showPickup(tester, collecting: true, reducedMotion: true);
    await tester.pumpAndSettle();
    expect(icon, findsNothing);
  });
}
