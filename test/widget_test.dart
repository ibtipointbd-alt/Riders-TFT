import 'package:apex_blade_tft/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Apex Blade boots clean without fake RPM, gear, or demo data',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 600);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ApexBladeApp(enableHardware: false));
    await tester.pumpAndSettle();

    expect(find.text('KM/H'), findsWidgets);
    expect(find.textContaining('IMU LEAN'), findsOneWidget);
    expect(find.textContaining('ARM'), findsOneWidget);
    expect(find.text('WAITING FOR GPS'), findsOneWidget);
    expect(find.textContaining('OBD RPM'), findsNothing);
    expect(find.text('GEAR'), findsNothing);

    // Verify Bike Maintenance Dashboard opens cleanly
    await tester.tap(find.byTooltip('Bike Maintenance Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('BIKE MAINTENANCE'), findsOneWidget);
    expect(find.text('Engine Oil Change'), findsOneWidget);
    expect(find.text('Chain Clean & Lube'), findsOneWidget);
  });
}
