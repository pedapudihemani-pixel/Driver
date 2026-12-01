import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../core/constants/app_constants.dart';

class LocationSample extends Equatable {
  const LocationSample({
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.heading,
    required this.accuracyMeters,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double speedKmh;
  final double heading;
  final double accuracyMeters;
  final DateTime timestamp;

  @override
  List<Object?> get props => [
        latitude,
        longitude,
        speedKmh,
        heading,
        accuracyMeters,
        timestamp,
      ];
}

abstract class LocationProvider {
  Stream<LocationSample> get locationStream;
  bool get isTracking;

  void startTracking({
    Duration interval = AppConstants.defaultTrackingInterval,
  });

  void stopTracking();

  Future<void> dispose();
}

/// Simulates a driver moving smoothly along an urban delivery loop with
/// realistic speed, bearing, and GPS accuracy readings.
class SimulatedLocationProvider implements LocationProvider {
  SimulatedLocationProvider({math.Random? random})
      : _random = random ?? math.Random();

  final math.Random _random;
  final StreamController<LocationSample> _controller =
      StreamController<LocationSample>.broadcast();

  Timer? _timer;
  bool _isTracking = false;
  int _segmentIndex = 0;
  double _segmentProgress = 0.0;

  // Realistic urban delivery loop waypoints (Bengaluru CBD / Indiranagar corridor).
  static const List<(double, double)> _waypoints = [
    (12.97160, 77.59460),
    (12.97390, 77.59880),
    (12.97650, 77.60320),
    (12.97810, 77.60890),
    (12.97520, 77.61340),
    (12.97110, 77.61190),
    (12.96780, 77.60710),
    (12.96690, 77.60100),
    (12.96920, 77.59620),
  ];

  @override
  Stream<LocationSample> get locationStream => _controller.stream;

  @override
  bool get isTracking => _isTracking;

  @override
  void startTracking({
    Duration interval = AppConstants.defaultTrackingInterval,
  }) {
    if (_isTracking) return;
    _isTracking = true;

    // Emit an immediate fix so the UI responds instantaneously.
    _emitNextSample();

    _timer = Timer.periodic(interval, (_) {
      if (!_isTracking) return;
      _emitNextSample();
    });
  }

  @override
  void stopTracking() {
    _isTracking = false;
    _timer?.cancel();
    _timer = null;
  }

  void _emitNextSample() {
    if (_controller.isClosed) return;

    final start = _waypoints[_segmentIndex];
    final nextIndex = (_segmentIndex + 1) % _waypoints.length;
    final end = _waypoints[nextIndex];

    final lat = start.$1 + (end.$1 - start.$1) * _segmentProgress;
    final lng = start.$2 + (end.$2 - start.$2) * _segmentProgress;

    // Subtle realistic GPS jitter (~2-4 meters).
    final jitterLat = (_random.nextDouble() - 0.5) * 0.00004;
    final jitterLng = (_random.nextDouble() - 0.5) * 0.00004;

    final heading = _calculateBearing(start.$1, start.$2, end.$1, end.$2);
    final speedKmh = 26.0 + _random.nextDouble() * 22.0; // 26 - 48 km/h
    final accuracyMeters = 3.2 + _random.nextDouble() * 4.8; // 3.2 - 8.0 m

    _controller.add(
      LocationSample(
        latitude: double.parse((lat + jitterLat).toStringAsFixed(6)),
        longitude: double.parse((lng + jitterLng).toStringAsFixed(6)),
        speedKmh: double.parse(speedKmh.toStringAsFixed(1)),
        heading: double.parse(heading.toStringAsFixed(1)),
        accuracyMeters: double.parse(accuracyMeters.toStringAsFixed(1)),
        timestamp: DateTime.now(),
      ),
    );

    _segmentProgress += 0.34;
    if (_segmentProgress >= 1.0) {
      _segmentProgress = 0.0;
      _segmentIndex = nextIndex;
    }
  }

  double _calculateBearing(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final phi1 = lat1 * math.pi / 180.0;
    final phi2 = lat2 * math.pi / 180.0;
    final dLambda = (lng2 - lng1) * math.pi / 180.0;

    final y = math.sin(dLambda) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
    final theta = math.atan2(y, x);
    return (theta * 180.0 / math.pi + 360.0) % 360.0;
  }

  @override
  Future<void> dispose() async {
    stopTracking();
    await _controller.close();
  }
}
