import 'dart:async';
import 'dart:math' as math;

import 'package:apex_blade_tft/models/app_settings.dart';
import 'package:apex_blade_tft/services/sensor_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class RideMapScreen extends StatefulWidget {
  const RideMapScreen({
    super.key,
    required this.sensorService,
    required this.palette,
    this.initialTick,
    this.embedded = false,
    this.userAgentPackageName = 'com.ibtipoint.apexblade',
  });

  final SensorService sensorService;
  final CockpitPalette palette;
  final SensorTick? initialTick;
  final bool embedded;
  final String userAgentPackageName;

  @override
  State<RideMapScreen> createState() => _RideMapScreenState();
}

class _TrailPoint {
  const _TrailPoint({
    required this.point,
    required this.speedKmh,
  });

  final LatLng point;
  final double speedKmh;
}

class _RideMapScreenState extends State<RideMapScreen> {
  static const int _maxTrailPoints = 1200;
  static const double _minSegmentMeters = 2.0;
  static const double _followZoom = 16.0;

  static const ColorFilter _darkTileFilter = ColorFilter.matrix(<double>[
    -0.80, 0.0, 0.0, 0.0, 210,
    0.0, -0.80, 0.0, 0.0, 215,
    0.0, 0.0, -0.80, 0.0, 225,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ]);

  final MapController _mapController = MapController();
  final Distance _distance = const Distance();
  final List<_TrailPoint> _trailPoints = <_TrailPoint>[];

  StreamSubscription<SensorTick>? _subscription;
  SensorTick? _latestTick;
  LatLng? _currentPoint;
  double _totalDistanceM = 0.0;
  bool _isMapReady = false;
  bool _hasCenteredOnFix = false;
  bool _followRider = true;
  late bool _darkTiles;

  @override
  void initState() {
    super.initState();
    _darkTiles = widget.palette.isDark;

    final SensorTick? seed = widget.initialTick;
    if (seed != null) {
      _applyTick(seed, allowCameraMove: false);
    }

    _subscription = widget.sensorService.stream.listen((SensorTick tick) {
      if (!mounted) return;
      setState(() {
        _applyTick(tick, allowCameraMove: true);
      });
    });
  }

  @override
  void didUpdateWidget(covariant RideMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.palette.isDark != widget.palette.isDark) {
      _darkTiles = widget.palette.isDark;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  LatLng? _extractLatLng(SensorTick tick) {
    final double? lat = tick.latitude;
    final double? lng = tick.longitude;
    if (lat == null || lng == null) return null;
    if (lat.isNaN || lng.isNaN) return null;
    if (lat.abs() < 0.0001 && lng.abs() < 0.0001) return null;
    return LatLng(lat, lng);
  }

  void _applyTick(SensorTick tick, {required bool allowCameraMove}) {
    _latestTick = tick;
    final LatLng? next = _extractLatLng(tick);
    if (next == null) return;

    if (_trailPoints.isNotEmpty) {
      final double movedM = _distance(_trailPoints.last.point, next);
      if (movedM >= _minSegmentMeters) {
        _totalDistanceM += movedM;
        _trailPoints.add(_TrailPoint(point: next, speedKmh: tick.speedKmh));
        if (_trailPoints.length > _maxTrailPoints) {
          _trailPoints.removeAt(0);
        }
      }
    } else {
      _trailPoints.add(_TrailPoint(point: next, speedKmh: tick.speedKmh));
    }

    _currentPoint = next;

    if (allowCameraMove && _isMapReady) {
      if (!_hasCenteredOnFix) {
        _hasCenteredOnFix = true;
        _mapController.move(next, _followZoom);
      } else if (_followRider) {
        _mapController.move(next, _mapController.camera.zoom);
      }
    }
  }

  Color _speedColor(double speedKmh, CockpitPalette p) {
    if (speedKmh >= 130.0) return p.danger;
    if (speedKmh >= 70.0) return p.warn;
    return p.ok;
  }

  List<Polyline> _buildSpeedPolylines(CockpitPalette p) {
    if (_trailPoints.length < 2) return const <Polyline>[];

    final List<Polyline> lines = <Polyline>[];
    Color segmentColor = _speedColor(_trailPoints[1].speedKmh, p);
    List<LatLng> segmentPoints = <LatLng>[
      _trailPoints[0].point,
      _trailPoints[1].point,
    ];

    for (int i = 2; i < _trailPoints.length; i++) {
      final Color nextColor = _speedColor(_trailPoints[i].speedKmh, p);
      if (nextColor == segmentColor) {
        segmentPoints.add(_trailPoints[i].point);
      } else {
        lines.add(
          Polyline(
            points: segmentPoints,
            color: segmentColor,
            strokeWidth: 4.0,
            strokeCap: StrokeCap.round,
            strokeJoin: StrokeJoin.round,
          ),
        );
        segmentColor = nextColor;
        segmentPoints = <LatLng>[
          _trailPoints[i - 1].point,
          _trailPoints[i].point,
        ];
      }
    }

    lines.add(
      Polyline(
        points: segmentPoints,
        color: segmentColor,
        strokeWidth: 4.0,
        strokeCap: StrokeCap.round,
        strokeJoin: StrokeJoin.round,
      ),
    );
    return lines;
  }

  void _recenterOnRider() {
    setState(() => _followRider = true);
    final LatLng? point = _currentPoint;
    if (_isMapReady && point != null) {
      final double targetZoom = _mapController.camera.zoom < 13.0
          ? _followZoom
          : _mapController.camera.zoom;
      _mapController.move(point, targetZoom);
    }
  }

  void _clearTrail() {
    setState(() {
      _totalDistanceM = 0.0;
      if (_currentPoint != null && _latestTick != null) {
        _trailPoints
          ..clear()
          ..add(
            _TrailPoint(
              point: _currentPoint!,
              speedKmh: _latestTick!.speedKmh,
            ),
          );
      } else {
        _trailPoints.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final CockpitPalette p = widget.palette;
    final SensorTick? tick = _latestTick;
    final LatLng? point = _currentPoint;
    final double headingRad = ((tick?.headingDeg ?? 0.0) * math.pi) / 180.0;

    final Widget tileLayer = TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: widget.userAgentPackageName,
      maxNativeZoom: 19,
    );

    final Widget mapBody = Stack(
      children: <Widget>[
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: point ?? const LatLng(0.0, 0.0),
            initialZoom: point != null ? _followZoom : 2.0,
            minZoom: 2.0,
            maxZoom: 19.0,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
            ),
            onMapReady: () {
              _isMapReady = true;
              if (point != null) _hasCenteredOnFix = true;
            },
            onPositionChanged: (MapCamera camera, bool hasGesture) {
              if (hasGesture && _followRider) {
                setState(() => _followRider = false);
              }
            },
          ),
          children: <Widget>[
            if (_darkTiles)
              ColorFiltered(colorFilter: _darkTileFilter, child: tileLayer)
            else
              tileLayer,
            PolylineLayer(polylines: _buildSpeedPolylines(p)),
            if (point != null)
              MarkerLayer(
                markers: <Marker>[
                  Marker(
                    point: point,
                    width: 40.0,
                    height: 40.0,
                    rotate: false,
                    child: Transform.rotate(
                      angle: headingRad,
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.bg, width: 2.0),
                        ),
                        child: Icon(
                          Icons.navigation_rounded,
                          color: p.accentOnContrast,
                          size: 20.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        Positioned(
          top: 8.0,
          left: 8.0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
            decoration: BoxDecoration(
              color: p.panelStrong,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(4.0),
            ),
            child: Text(
              point != null ? 'LIVE GPS TRAIL' : 'LIVE MAP · NO FIX',
              style: TextStyle(
                color: p.textSoft,
                fontSize: 9.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
        Positioned(
          right: 6.0,
          bottom: 4.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.panelStrong,
              borderRadius: BorderRadius.circular(4.0),
              border: Border.all(color: p.border),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
              child: Text(
                '© OpenStreetMap contributors',
                style: TextStyle(
                  color: p.textDim,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        if (!widget.embedded) ...<Widget>[
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              child: Row(
                children: <Widget>[
                  _MapIconButton(
                    palette: p,
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back to cockpit',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  _MapIconButton(
                    palette: p,
                    icon: _darkTiles
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    tooltip: 'Toggle night/day tiles',
                    onPressed: () => setState(() => _darkTiles = !_darkTiles),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 12.0,
            bottom: 92.0,
            child: Column(
              children: <Widget>[
                _MapIconButton(
                  palette: p,
                  icon: _followRider
                      ? Icons.my_location_rounded
                      : Icons.location_searching_rounded,
                  tooltip: 'Follow rider',
                  isActive: _followRider,
                  onPressed: _recenterOnRider,
                ),
                const SizedBox(height: 8.0),
                _MapIconButton(
                  palette: p,
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Clear trail',
                  onPressed: _clearTrail,
                ),
              ],
            ),
          ),
          Positioned(
            left: 12.0,
            right: 72.0,
            bottom: 24.0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
              decoration: BoxDecoration(
                color: p.panelStrong,
                borderRadius: BorderRadius.circular(10.0),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _MiniStat(
                    p: p,
                    label: 'SPD',
                    value: '${tick?.speedKmh.toStringAsFixed(0) ?? '—'} km/h',
                  ),
                  _MiniStat(
                    p: p,
                    label: 'TRAIL',
                    value: '${(_totalDistanceM / 1000.0).toStringAsFixed(2)} km',
                  ),
                  _MiniStat(
                    p: p,
                    label: 'ACC',
                    value: tick?.accuracyM != null
                        ? '±${tick!.accuracyM!.toStringAsFixed(0)} m'
                        : '—',
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );

    if (widget.embedded) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10.0),
        child: Container(
          decoration: BoxDecoration(
            color: p.panel,
            border: Border.all(color: p.border),
          ),
          child: mapBody,
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.bg,
      body: mapBody,
    );
  }
}

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.palette,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
  });

  final CockpitPalette palette;
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive ? palette.accent : palette.panelStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0),
        side: BorderSide(color: isActive ? palette.accent : palette.border),
      ),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(
          icon,
          color: isActive ? palette.accentOnContrast : palette.textPrimary,
          size: 20.0,
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.p,
    required this.label,
    required this.value,
  });

  final CockpitPalette p;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: p.textDim,
            fontSize: 9.0,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 12.0,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
