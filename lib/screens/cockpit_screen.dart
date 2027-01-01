import 'dart:async';

import 'package:apex_blade_tft/models/app_settings.dart';
import 'package:apex_blade_tft/models/maintenance_item.dart';
import 'package:apex_blade_tft/screens/maintenance_screen.dart';
import 'package:apex_blade_tft/screens/ride_map_screen.dart';
import 'package:apex_blade_tft/services/maintenance_service.dart';
import 'package:apex_blade_tft/services/sensor_service.dart';
import 'package:material_ui/material_ui.dart';

class CockpitScreen extends StatefulWidget {
  const CockpitScreen({
    super.key,
    required this.enableHardware,
  });

  final bool enableHardware;

  @override
  State<CockpitScreen> createState() => _CockpitScreenState();
}

class _CockpitScreenState extends State<CockpitScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final MaintenanceService _maintenanceService = MaintenanceService();
  late final SensorService _sensorService;
  StreamSubscription<SensorTick>? _subscription;

  AppSettings _settings = const AppSettings();
  SensorTick _tick = SensorTick.empty;
  double _odoKm = 0.0;
  String _bikeName = '';
  List<MaintenanceItem> _maintenanceItems =
      MaintenanceService.defaultTemplates();

  @override
  void initState() {
    super.initState();
    _sensorService = SensorService(
      enableHardware: widget.enableHardware,
      onDistanceDeltaKm: (double deltaKm) {
        _odoKm += deltaKm;
        _maintenanceService.saveOdoKm(_odoKm);
      },
    );
    _subscription = _sensorService.stream.listen((SensorTick tick) {
      if (!mounted) return;
      setState(() => _tick = tick);
    });
    _loadMaintenanceState();
    _sensorService.start();
  }

  Future<void> _loadMaintenanceState() async {
    final double odo = await _maintenanceService.loadOdoKm();
    final String name = await _maintenanceService.loadBikeName();
    final List<MaintenanceItem> items = await _maintenanceService.loadItems();
    if (!mounted) return;
    setState(() {
      _odoKm = odo;
      _bikeName = name;
      _maintenanceItems = items;
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _sensorService.dispose();
    super.dispose();
  }

  int get _dueAlertsCount {
    int count = 0;
    for (final MaintenanceItem item in _maintenanceItems) {
      final MaintenanceStatus s = item.statusFor(_odoKm);
      if (s == MaintenanceStatus.overdue || s == MaintenanceStatus.dueSoon) {
        count += 1;
      }
    }
    return count;
  }

  double _convertSpeed(double kmh) {
    return _settings.unit == SpeedUnit.mph ? kmh * 0.621371 : kmh;
  }

  double _convertDist(double km) {
    return _settings.unit == SpeedUnit.mph ? km * 0.621371 : km;
  }

  String _formatTime(double seconds) {
    final int s = seconds.floor();
    final String mm = (s ~/ 60).toString().padLeft(2, '0');
    final String ss = (s % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  void _openFullMap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RideMapScreen(
          sensorService: _sensorService,
          palette: _settings.palette,
          initialTick: _tick,
          embedded: false,
        ),
      ),
    );
  }

  void _openMaintenance() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MaintenanceScreen(
          palette: _settings.palette,
          odoKm: _odoKm,
          bikeName: _bikeName,
          items: _maintenanceItems,
          onUpdateOdo: (double nextOdo) {
            setState(() => _odoKm = nextOdo);
            _maintenanceService.saveOdoKm(nextOdo);
          },
          onUpdateBikeName: (String nextName) {
            setState(() => _bikeName = nextName);
            _maintenanceService.saveBikeName(nextName);
          },
          onUpdateItems: (List<MaintenanceItem> nextItems) {
            setState(() => _maintenanceItems = nextItems);
            _maintenanceService.saveItems(nextItems);
          },
          onResetAll: () {
            setState(() {
              _odoKm = 0.0;
              _bikeName = '';
              _maintenanceItems = MaintenanceService.defaultTemplates();
            });
            _maintenanceService.resetAll();
          },
        ),
      ),
    );
  }

  Widget _buildSegmentedSpeedBar(CockpitPalette p) {
    const int totalSegs = 22;
    final int litSegs =
        ((_tick.speedKmh / 220.0) * totalSegs).round().clamp(0, totalSegs);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          height: 24.0,
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 3.0),
          decoration: BoxDecoration(
            color: p.panel,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(4.0),
          ),
          child: Row(
            children: List<Widget>.generate(totalSegs, (int i) {
              Color segColor = p.tickOff;
              if (i < litSegs) {
                if (i >= 18) {
                  segColor = p.danger;
                } else if (i >= 14) {
                  segColor = p.warn;
                } else {
                  segColor = p.accent;
                }
              }
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: Transform(
                    transform: Matrix4.skewX(-0.32),
                    child: Container(
                      decoration: BoxDecoration(
                        color: segColor,
                        borderRadius: BorderRadius.circular(1.0),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 3.0),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('0', style: _scaleStyle(p.textDim)),
              Text('60', style: _scaleStyle(p.textDim)),
              Text('120', style: _scaleStyle(p.textDim)),
              Text('160', style: _scaleStyle(p.warn)),
              Text('220', style: _scaleStyle(p.danger)),
            ],
          ),
        ),
      ],
    );
  }

  TextStyle _scaleStyle(Color c) {
    return TextStyle(
      color: c,
      fontSize: 9.0,
      fontWeight: FontWeight.w700,
    );
  }

  Widget _buildHeroZone(CockpitPalette p) {
    final String speedText = _convertSpeed(_tick.speedKmh).toStringAsFixed(0);
    final String accelText = _tick.accelTimeSec != null
        ? '${_tick.accelTimeSec!.toStringAsFixed(2)}s'
        : '--';
    final bool hasResult = _tick.accelTimeSec != null;
    final bool armed = _tick.sprintArmed;

    // Clean skewed badge with full 4-side uniform border (zero clipped corners)
    final Color badgeFill = armed ? p.accent : p.panelStrong;
    final Color badgeBorder =
        armed ? p.accent : (hasResult ? p.ok : p.border);
    final Color badgeTitle =
        armed ? p.accentOnContrast : p.textPrimary;
    final Color badgeSub =
        armed ? p.accentOnContrast : (hasResult ? p.ok : p.accent);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  speedText,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 102.0,
                    fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic,
                    height: 0.85,
                    letterSpacing: -2.0,
                  ),
                ),
              ),
              const SizedBox(height: 2.0),
              Row(
                children: <Widget>[
                  Text(
                    _settings.unit.label,
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w800,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Text(
                    '0-${_settings.unit.accelLabel}: $accelText',
                    style: TextStyle(
                      color: p.textSoft,
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12.0),
        Transform(
          transform: Matrix4.skewX(-0.14),
          alignment: Alignment.center,
          child: Material(
            color: badgeFill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8.0),
              side: BorderSide(color: badgeBorder, width: 2.0),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(8.0),
              onTap: _sensorService.toggleSprintArm,
              child: SizedBox(
                width: 96.0,
                height: 88.0,
                child: Transform(
                  transform: Matrix4.skewX(0.14),
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          armed
                              ? 'SPRINT\nARMED'
                              : (hasResult ? 'SPRINT\nLOGGED' : 'ARM\nSPRINT'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: badgeTitle,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 5.0),
                        Text(
                          armed
                              ? 'STOP'
                              : (hasResult ? 'RE-ARM' : 'TAP TO ARM'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: badgeSub,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLeanBox(CockpitPalette p) {
    final double leanAbs = _tick.leanDeg.abs().clamp(0.0, 48.0);
    final double frac = (leanAbs / 48.0) * 0.5;
    final String dir = _tick.leanDeg < -1.0
        ? ' L'
        : _tick.leanDeg > 1.0
            ? ' R'
            : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: p.panel,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'IMU LEAN L ${_tick.maxLeanL.toStringAsFixed(0)}°',
                style: TextStyle(
                  color: p.textDim,
                  fontSize: 9.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              Text(
                '${leanAbs.toStringAsFixed(0)}°$dir',
                style: TextStyle(
                  color: p.accent,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'R ${_tick.maxLeanR.toStringAsFixed(0)}°',
                style: TextStyle(
                  color: p.textDim,
                  fontSize: 9.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6.0),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double w = constraints.maxWidth;
              final double barW = w * frac;
              final double left = _tick.leanDeg < 0 ? (w * 0.5) - barW : w * 0.5;
              return Container(
                height: 6.0,
                width: w,
                decoration: BoxDecoration(
                  color: p.trackBg,
                  borderRadius: BorderRadius.circular(2.0),
                ),
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      left: w * 0.5 - 1.0,
                      top: 0.0,
                      bottom: 0.0,
                      child: Container(width: 2.0, color: p.textDim),
                    ),
                    Positioned(
                      left: left,
                      top: 0.0,
                      bottom: 0.0,
                      child: Container(
                        width: barW,
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(2.0),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 5.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('BRAKE -G', style: _scaleStyle(p.textDim)),
              Text(
                '${_tick.gForce >= 0 ? '+' : ''}${_tick.gForce.toStringAsFixed(2)} G',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 10.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text('ACCEL +G', style: _scaleStyle(p.textDim)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(CockpitPalette p) {
    return Row(
      children: <Widget>[
        _StatCell(
          p: p,
          label: 'TOP',
          value: _convertSpeed(_tick.topKmh).toStringAsFixed(0),
        ),
        const SizedBox(width: 5.0),
        _StatCell(
          p: p,
          label: 'AVG',
          value: _convertSpeed(_tick.avgKmh).toStringAsFixed(0),
        ),
        const SizedBox(width: 5.0),
        _StatCell(
          p: p,
          label: 'TRIP',
          value: _convertDist(_tick.tripKm).toStringAsFixed(1),
        ),
        const SizedBox(width: 5.0),
        _StatCell(
          p: p,
          label: 'ALT',
          value: _tick.altitudeM != null
              ? '${_tick.altitudeM!.toStringAsFixed(0)}m'
              : '—',
        ),
        const SizedBox(width: 5.0),
        _StatCell(
          p: p,
          label: 'TIME',
          value: _formatTime(_tick.elapsedSec),
        ),
      ],
    );
  }

  Widget _buildMapCard(CockpitPalette p) {
    if (!widget.enableHardware) {
      return InkWell(
        onTap: _openFullMap,
        borderRadius: BorderRadius.circular(10.0),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: p.panel,
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(10.0),
          ),
          child: Center(
            child: Text(
              'LIVE MAP READY',
              style: TextStyle(
                color: p.textSoft,
                fontSize: 11.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onDoubleTap: _openFullMap,
      child: RideMapScreen(
        sensorService: _sensorService,
        palette: p,
        initialTick: _tick,
        embedded: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CockpitPalette p = _settings.palette;
    final int alerts = _dueAlertsCount;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: p.bg,
      endDrawer: _buildDrawer(p),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12.0, 6.0, 12.0, 10.0),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 6.0,
                    height: 6.0,
                    decoration: BoxDecoration(
                      color: _tick.latitude != null ? p.ok : p.warn,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  Text(
                    _tick.gpsStatus,
                    style: TextStyle(
                      color: p.textSoft,
                      fontSize: 10.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Bike Maintenance Dashboard',
                    onPressed: _openMaintenance,
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Icon(
                          Icons.build_circle_outlined,
                          color: alerts > 0 ? p.warn : p.textPrimary,
                          size: 20.0,
                        ),
                        if (alerts > 0)
                          Positioned(
                            right: -3.0,
                            top: -3.0,
                            child: Container(
                              padding: const EdgeInsets.all(3.0),
                              decoration: BoxDecoration(
                                color: p.danger,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                alerts.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6.0),
                      minimumSize: const Size(0, 28),
                    ),
                    onPressed: () {
                      setState(() {
                        _settings = _settings.copyWith(
                          unit: _settings.unit == SpeedUnit.kmh
                              ? SpeedUnit.mph
                              : SpeedUnit.kmh,
                        );
                      });
                    },
                    child: Text(
                      _settings.unit.label,
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Open Rider Drawer',
                    onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                    icon: Icon(
                      Icons.tune_rounded,
                      color: p.textPrimary,
                      size: 20.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4.0),
              _buildSegmentedSpeedBar(p),
              const SizedBox(height: 8.0),
              Expanded(
                child: OrientationBuilder(
                  builder: (BuildContext context, Orientation orientation) {
                    if (orientation == Orientation.landscape) {
                      return Row(
                        children: <Widget>[
                          Expanded(
                            flex: 11,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                _buildHeroZone(p),
                                const SizedBox(height: 10.0),
                                _buildLeanBox(p),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12.0),
                          Expanded(
                            flex: 10,
                            child: Column(
                              children: <Widget>[
                                _buildStatsRow(p),
                                const SizedBox(height: 8.0),
                                Expanded(child: _buildMapCard(p)),
                              ],
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: <Widget>[
                        _buildHeroZone(p),
                        const SizedBox(height: 10.0),
                        _buildLeanBox(p),
                        const SizedBox(height: 8.0),
                        _buildStatsRow(p),
                        const SizedBox(height: 8.0),
                        Expanded(child: _buildMapCard(p)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(CockpitPalette p) {
    return Drawer(
      backgroundColor: p.panelStrong,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: <Widget>[
            Text(
              'APEX BLADE SETTINGS',
              style: TextStyle(
                color: p.textSoft,
                fontSize: 11.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12.0),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
                side: BorderSide(color: p.border),
              ),
              leading: Icon(Icons.build_rounded, color: p.accent),
              title: Text(
                'Bike Maintenance',
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                'ODO ${_odoKm.toStringAsFixed(0)} km · $_dueAlertsCount alerts',
                style: TextStyle(color: p.textSoft, fontSize: 11.0),
              ),
              onTap: () {
                Navigator.of(context).pop();
                _openMaintenance();
              },
            ),
            const SizedBox(height: 8.0),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
                side: BorderSide(color: p.border),
              ),
              leading: Icon(Icons.map_rounded, color: p.accent),
              title: Text(
                'Full-Screen Live Map',
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                'OpenStreetMap + speed trail',
                style: TextStyle(color: p.textSoft, fontSize: 11.0),
              ),
              onTap: () {
                Navigator.of(context).pop();
                _openFullMap();
              },
            ),
            const SizedBox(height: 8.0),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
                side: BorderSide(color: p.border),
              ),
              leading: Icon(Icons.restart_alt_rounded, color: p.warn),
              title: Text(
                'Reset Trip & Peak Data',
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () {
                _sensorService.resetTrip();
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 18.0),
            Text(
              'THEME',
              style: TextStyle(
                color: p.textDim,
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            RadioGroup<CockpitThemeId>(
              groupValue: _settings.themeId,
              onChanged: (CockpitThemeId? value) {
                if (value != null) {
                  setState(() => _settings = _settings.copyWith(themeId: value));
                }
              },
              child: Column(
                children: [
                  ...CockpitThemeId.values.map(
                    (CockpitThemeId theme) => RadioListTile<CockpitThemeId>(
                      value: theme,
                      activeColor: p.accent,
                      title: Text(
                        theme.label,
                        style: TextStyle(color: p.textPrimary, fontSize: 13.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),
            Text(
              'ACCENT SWATCH',
              style: TextStyle(
                color: p.textDim,
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              children: AccentSwatchId.values.map((AccentSwatchId swatch) {
                final bool selected = _settings.accentId == swatch;
                return InkWell(
                  onTap: () => setState(
                    () => _settings = _settings.copyWith(accentId: swatch),
                  ),
                  borderRadius: BorderRadius.circular(20.0),
                  child: Container(
                    width: 32.0,
                    height: 32.0,
                    decoration: BoxDecoration(
                      color: swatch.color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? p.textPrimary : p.border,
                        width: selected ? 2.5 : 1.0,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.p,
    required this.label,
    required this.value,
  });

  final CockpitPalette p;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
        decoration: BoxDecoration(
          color: p.panel,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(6.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                color: p.textDim,
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
