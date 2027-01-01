import 'dart:convert';

import 'package:apex_blade_tft/models/maintenance_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MaintenanceService {
  static const String _keyOdoKm = 'apex_blade_odo_km';
  static const String _keyBikeName = 'apex_blade_bike_name';
  static const String _keyItems = 'apex_blade_maintenance_items';

  static List<MaintenanceItem> defaultTemplates() {
    return const <MaintenanceItem>[
      MaintenanceItem(
        id: 'engine_oil',
        name: 'Engine Oil Change',
        intervalKm: 2500.0,
        note: 'Replace oil & inspect drain plug',
      ),
      MaintenanceItem(
        id: 'chain_lube',
        name: 'Chain Clean & Lube',
        intervalKm: 500.0,
        note: 'Check slack & lubricate rollers',
      ),
      MaintenanceItem(
        id: 'air_filter',
        name: 'Air Filter Service',
        intervalKm: 5000.0,
        note: 'Clean or replace filter element',
      ),
      MaintenanceItem(
        id: 'brake_pads',
        name: 'Brake Pads & Fluid',
        intervalKm: 8000.0,
        note: 'Inspect pad thickness & fluid level',
      ),
      MaintenanceItem(
        id: 'spark_plug',
        name: 'Spark Plug',
        intervalKm: 10000.0,
        note: 'Check gap or replace',
      ),
      MaintenanceItem(
        id: 'tire_check',
        name: 'Tire Pressure & Tread',
        intervalKm: 1000.0,
        note: 'Verify cold PSI & tread depth',
      ),
    ];
  }

  Future<double> loadOdoKm() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyOdoKm) ?? 0.0;
  }

  Future<void> saveOdoKm(double odoKm) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyOdoKm, odoKm < 0.0 ? 0.0 : odoKm);
  }

  Future<String> loadBikeName() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyBikeName) ?? '';
  }

  Future<void> saveBikeName(String name) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBikeName, name.trim());
  }

  Future<List<MaintenanceItem>> loadItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_keyItems);
    if (raw == null || raw.isEmpty) {
      return defaultTemplates();
    }
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      final List<MaintenanceItem> parsed = decoded
          .whereType<Map<String, dynamic>>()
          .map(MaintenanceItem.fromJson)
          .where((MaintenanceItem item) => item.id.isNotEmpty)
          .toList();
      return parsed.isEmpty ? defaultTemplates() : parsed;
    } catch (_) {
      return defaultTemplates();
    }
  }

  Future<void> saveItems(List<MaintenanceItem> items) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(
      items.map((MaintenanceItem item) => item.toJson()).toList(),
    );
    await prefs.setString(_keyItems, encoded);
  }

  Future<void> resetAll() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyOdoKm);
    await prefs.remove(_keyBikeName);
    await prefs.remove(_keyItems);
  }
}
