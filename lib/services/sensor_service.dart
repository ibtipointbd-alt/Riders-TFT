import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorTick {
  const SensorTick({
    required this.speedKmh,
    required this.topKmh,
    required this.avgKmh,
    required this.tripKm,
    required this.elapsedSec,
    required this.leanDeg,
    required this.maxLeanL,
    required this.maxLeanR,
    required this.gForce,
    required this.gpsStatus,
    required this.sprintArmed,
    this.accelTimeSec,
    this.latitude,
    this.longitude,
    this.altitudeM,
    this.accuracyM,
    this.headingDeg,
    this.timestamp,
  });

  final double speedKmh;
  final double topKmh;
  final double avgKmh;
  final double tripKm;
  final double elapsedSec;
  final double leanDeg;
  final double maxLeanL;
  final double maxLeanR;
  final double gForce;
  final String gpsStatus;
  final bool sprintArmed;
  final double? accelTimeSec;
  final double? latitude;
  final double? longitude;
  final double? altitudeM;
  final double? accuracyM;
  final double? headingDeg;
  final DateTime? timestamp;

  static const SensorTick empty = SensorTick(
    speedKmh: 0.0,
    topKmh: 0.0,
    avgKmh: 0.0,
    tripKm: 0.0,
    elapsedSec: 0.0,
    leanDeg: 0.0,
    maxLeanL: 0.0,
    maxLeanR: 0.0,
    gForce: 0.0,
    gpsStatus: 'WAITING FOR GPS',
    sprintArmed: false,
  );
}

class SensorService {
  SensorService({
    this.enableHardware = true,
    this.onDistanceDeltaKm,
  });

  final bool enableHardware;
  final void Function(double deltaKm)? onDistanceDeltaKm;
  final StreamController<SensorTick> _controller =
      StreamController<SensorTick>.broadcast();

  StreamSubscription<Position>? _gpsSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  Timer? _tripTimer;

  double _speedKmh = 0.0;
  double _prevSpeedKmh = 0.0;
  double _topKmh = 0.0;
  double _avgSum = 0.0;
  int _avgCount = 0;
  double _tripKm = 0.0;
  double _elapsedSec = 0.0;
  double _leanDeg = 0.0;
  double _maxLeanL = 0.0;
  double _maxLeanR = 0.0;
  double _gForce = 0.0;
  bool _sprintArmed = false;
  double? _accelStartSec;
  double? _accelTimeSec;
  String _gpsStatus = 'WAITING FOR GPS';
  double? _latitude;
  double? _longitude;
  double? _altitudeM;
  double? _accuracyM;
  double? _headingDeg;
  Position? _lastPos;
  DateTime? _lastPosTime;
  bool _permissionDeniedForever = false;

  Stream<SensorTick> get stream => _controller.stream;
  bool get permissionDeniedForever => _permissionDeniedForever;
  SensorTick get currentTick => _buildTick();

  Future<void> start() async {
    if (!enableHardware) {
      _gpsStatus = 'WAITING FOR GPS';
      _emit();
      return;
    }

    _tripTimer?.cancel();
    _tripTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSec += 1.0;
      _emit();
    });

    _startImu();
    await _startGps();
  }

  void resetTrip() {
    _topKmh = _speedKmh;
    _avgSum = _speedKmh > 1.0 ? _speedKmh : 0.0;
    _avgCount = _speedKmh > 1.0 ? 1 : 0;
    _tripKm = 0.0;
    _elapsedSec = 0.0;
    _maxLeanL = 0.0;
    _maxLeanR = 0.0;
    _sprintArmed = false;
    _accelStartSec = null;
    _accelTimeSec = null;
    _emit();
  }

  void toggleSprintArm() {
    _sprintArmed = !_sprintArmed;
    if (_sprintArmed) {
      _accelStartSec = _speedKmh < 5.0 ? _elapsedSec : null;
      _accelTimeSec = null;
    } else {
      _accelStartSec = null;
    }
    _emit();
  }

  void _startImu() {
    _accelSub?.cancel();
    _accelSub = accelerometerEventStream().listen(
      (AccelerometerEvent event) {
        final double rawLean =
            math.atan2(event.x, event.y.abs().clamp(0.1, 20.0)) *
                (180.0 / math.pi);
        _leanDeg = (_leanDeg * 0.75) + (rawLean * 0.25);
        if (_leanDeg < 0 && _leanDeg.abs() > _maxLeanL) {
          _maxLeanL = _leanDeg.abs();
        }
        if (_leanDeg > 0 && _leanDeg > _maxLeanR) {
          _maxLeanR = _leanDeg;
        }
        _emit();
      },
      onError: (_) {},
    );
  }

  Future<void> _startGps() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _gpsStatus = 'GPS OFF';
      _emit();
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      _permissionDeniedForever = true;
      _gpsStatus = 'PERMISSION DENIED FOREVER';
      _emit();
      return;
    }

    if (permission == LocationPermission.denied) {
      _gpsStatus = 'LOCATION DENIED';
      _emit();
      return;
    }

    _permissionDeniedForever = false;
    final LocationAccuracyStatus accuracy =
        await Geolocator.getLocationAccuracy();
    _gpsStatus = accuracy == LocationAccuracyStatus.reduced
        ? 'APPROX LOCATION'
        : 'ACQUIRING FIX';
    _emit();

    const AndroidSettings androidSettings = AndroidSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
      intervalDuration: Duration(seconds: 1),
      forceLocationManager: false,
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: 'Apex Blade GPS Active',
        notificationText: 'Tracking speed and ride telemetry',
        enableWakeLock: true,
        setOngoing: true,
      ),
    );

    _gpsSub?.cancel();
    _gpsSub = Geolocator.getPositionStream(
      locationSettings: androidSettings,
    ).listen(
      (Position pos) {
        final DateTime now = DateTime.now();
        final double speedMs =
            pos.speed.isFinite && pos.speed > 0 ? pos.speed : 0.0;
        _prevSpeedKmh = _speedKmh;
        _speedKmh = speedMs * 3.6;

        if (_lastPosTime != null) {
          final double dt =
              now.difference(_lastPosTime!).inMilliseconds / 1000.0;
          if (dt >= 0.2) {
            final double accelMps2 = ((_speedKmh - _prevSpeedKmh) / 3.6) / dt;
            _gForce = (accelMps2 / 9.81).clamp(-1.5, 1.5);
          }
        }

        if (_lastPos != null) {
          final double movedM = Geolocator.distanceBetween(
            _lastPos!.latitude,
            _lastPos!.longitude,
            pos.latitude,
            pos.longitude,
          );
          if (movedM >= 1.5 && movedM <= 250.0) {
            final double deltaKm = movedM / 1000.0;
            _tripKm += deltaKm;
            onDistanceDeltaKm?.call(deltaKm);
          }
        }

        if (_speedKmh > _topKmh) _topKmh = _speedKmh;
        if (_speedKmh > 1.0) {
          _avgSum += _speedKmh;
          _avgCount += 1;
        }

        if (_sprintArmed) {
          if (_speedKmh < 5.0 && _accelStartSec == null) {
            _accelStartSec = _elapsedSec;
          }
          if (_accelStartSec != null &&
              _speedKmh >= 100.0 &&
              _accelTimeSec == null) {
            _accelTimeSec = _elapsedSec - _accelStartSec!;
            _sprintArmed = false;
          }
        }

        _lastPos = pos;
        _lastPosTime = now;
        _latitude = pos.latitude;
        _longitude = pos.longitude;
        _altitudeM = pos.altitude;
        _accuracyM = pos.accuracy;
        _headingDeg = pos.heading.isFinite ? pos.heading : null;
        _gpsStatus = pos.accuracy <= 12.0 ? 'GPS LOCK' : 'GPS WEAK';
        _emit();
      },
      onError: (_) {
        _gpsStatus = 'GPS ERROR';
        _emit();
      },
    );
  }

  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  Future<void> stop() async {
    _tripTimer?.cancel();
    await _gpsSub?.cancel();
    await _accelSub?.cancel();
    _tripTimer = null;
    _gpsSub = null;
    _accelSub = null;
  }

  void dispose() {
    stop();
    _controller.close();
  }

  SensorTick _buildTick() {
    return SensorTick(
      speedKmh: _speedKmh,
      topKmh: _topKmh,
      avgKmh: _avgCount > 0 ? _avgSum / _avgCount : 0.0,
      tripKm: _tripKm,
      elapsedSec: _elapsedSec,
      leanDeg: _leanDeg,
      maxLeanL: _maxLeanL,
      maxLeanR: _maxLeanR,
      gForce: _gForce,
      gpsStatus: _gpsStatus,
      sprintArmed: _sprintArmed,
      accelTimeSec: _accelTimeSec,
      latitude: _latitude,
      longitude: _longitude,
      altitudeM: _altitudeM,
      accuracyM: _accuracyM,
      headingDeg: _headingDeg,
      timestamp: DateTime.now(),
    );
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_buildTick());
    }
  }
}
