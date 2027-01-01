import 'package:apex_blade_tft/screens/cockpit_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ApexBladeApp(enableHardware: true));
}

class ApexBladeApp extends StatelessWidget {
  const ApexBladeApp({
    super.key,
    this.enableHardware = true,
  });

  final bool enableHardware;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Apex Blade TFT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: CockpitScreen(enableHardware: enableHardware),
    );
  }
}
