import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

// ─────────────────────────────────────────────
//  GYROSCOPE SERVICE
//
//  Reads accelerometer + gyroscope events via
//  sensors_plus and translates device tilt into
//  lane-change commands for the snowboard game.
//
//  Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7
// ─────────────────────────────────────────────

/// Emitted when the computed roll angle crosses the sensitivity threshold.
/// Values: -1 (move left), 0 (stay), +1 (move right).
typedef LaneEvent = int;

class GyroscopeService {
  // ── Configuration ──────────────────────────────────────────────────────────

  /// Tilt threshold in degrees that triggers a lane change.
  /// Configurable between 10° and 30° (req 1.7). Default: 15° (req 1.1, 1.2).
  double sensitivity;

  /// Shake detection threshold in m/s² (req 1.4).
  static const double _shakeThreshold = 20.0;

  /// Complementary filter coefficient — how much weight to give the
  /// gyroscope integration vs. the accelerometer-derived angle.
  /// Typical value: 0.98 (gyro) + 0.02 (accel).
  static const double _alpha = 0.98;

  /// Minimum sensor update interval to achieve ≥30 Hz (req 1.5).
  static const Duration _sensorInterval = SensorInterval.gameInterval;

  // ── State ──────────────────────────────────────────────────────────────────

  /// Whether the gyroscope sensor is available on this device (req 1.6).
  bool isAvailable = true;

  // Complementary filter state
  double _rollAngle = 0.0; // degrees
  DateTime? _lastGyroTime;

  // Lane debounce: only emit a new lane event when the lane actually changes.
  int _lastLane = 0; // -1, 0, +1

  // ── Streams ────────────────────────────────────────────────────────────────

  final StreamController<LaneEvent> _laneController =
      StreamController<LaneEvent>.broadcast();

  final StreamController<void> _shakeController =
      StreamController<void>.broadcast();

  /// Stream of lane-change events: -1 (left), 0 (stay), +1 (right).
  /// Emits only when the lane value changes (req 1.1, 1.2, 1.3).
  Stream<LaneEvent> get laneStream => _laneController.stream;

  /// Stream that fires whenever a shake gesture is detected (req 1.4).
  Stream<void> get shakeStream => _shakeController.stream;

  // ── Subscriptions ──────────────────────────────────────────────────────────

  StreamSubscription<GyroscopeEvent>? _gyroSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;

  // Latest accelerometer reading (used in complementary filter)
  double _accelX = 0.0;
  double _accelY = 0.0;
  double _accelZ = 9.81; // default: device lying flat

  // ── Constructor ────────────────────────────────────────────────────────────

  GyroscopeService({this.sensitivity = 15.0}) {
    _clampSensitivity();
    _startListening();
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Update the sensitivity threshold (10–30°). Persisting to SharedPreferences
  /// is handled by the caller (SnowboardGameScreen) per req 1.7.
  void setSensitivity(double degrees) {
    sensitivity = degrees.clamp(10.0, 30.0);
  }

  /// Release all sensor subscriptions and close streams.
  void dispose() {
    _gyroSub?.cancel();
    _accelSub?.cancel();
    _laneController.close();
    _shakeController.close();
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  void _clampSensitivity() {
    sensitivity = sensitivity.clamp(10.0, 30.0);
  }

  /// Subscribe to accelerometer and gyroscope streams.
  /// Falls back gracefully if sensors are unavailable (req 1.6).
  void _startListening() {
    try {
      // ── Accelerometer ──────────────────────────────────────────────────────
      // Used for:
      //   1. Correcting gyroscope drift in the complementary filter.
      //   2. Shake detection (req 1.4).
      _accelSub = accelerometerEventStream(samplingPeriod: _sensorInterval)
          .listen(
        _onAccelerometer,
        onError: (_) => _markUnavailable(),
        cancelOnError: false,
      );

      // ── Gyroscope ──────────────────────────────────────────────────────────
      // Provides high-frequency angular velocity for smooth roll tracking.
      _gyroSub = gyroscopeEventStream(samplingPeriod: _sensorInterval).listen(
        _onGyroscope,
        onError: (_) => _markUnavailable(),
        cancelOnError: false,
      );
    } on Exception {
      _markUnavailable();
    } catch (_) {
      _markUnavailable();
    }
  }

  /// Called when the gyroscope sensor (or any sensor) is not available.
  void _markUnavailable() {
    isAvailable = false;
    // Emit a neutral lane event so the game screen can react immediately.
    if (!_laneController.isClosed) {
      _laneController.add(0);
    }
  }

  // ── Accelerometer handler ──────────────────────────────────────────────────

  void _onAccelerometer(AccelerometerEvent event) {
    _accelX = event.x;
    _accelY = event.y;
    _accelZ = event.z;

    // ── Shake detection (req 1.4) ──────────────────────────────────────────
    final magnitude =
        sqrt(_accelX * _accelX + _accelY * _accelY + _accelZ * _accelZ);
    if (magnitude > _shakeThreshold && !_shakeController.isClosed) {
      _shakeController.add(null);
    }
  }

  // ── Gyroscope handler ──────────────────────────────────────────────────────

  void _onGyroscope(GyroscopeEvent event) {
    final now = DateTime.now();
    final dt = _lastGyroTime == null
        ? 0.0
        : now.difference(_lastGyroTime!).inMicroseconds / 1e6;
    _lastGyroTime = now;

    if (dt <= 0) return;

    // ── Complementary filter ───────────────────────────────────────────────
    //
    // The gyroscope gives angular velocity (rad/s). Integrating it gives a
    // roll angle, but it drifts over time. The accelerometer gives a
    // gravity-based roll estimate that is noisy but drift-free.
    //
    // Combined estimate:
    //   roll = α * (roll + ω_z * dt) + (1 - α) * accel_roll
    //
    // event.z is the angular velocity around the device's Z-axis (roll).
    // We convert the gyro contribution from radians to degrees.

    final gyroRollDelta = event.z * dt * (180.0 / pi); // rad/s → °/s * s = °

    // Accelerometer-derived roll: atan2(x, z) gives the tilt angle in the
    // plane perpendicular to the screen (portrait mode).
    final accelRoll = atan2(_accelX, _accelZ) * (180.0 / pi);

    _rollAngle = _alpha * (_rollAngle + gyroRollDelta) +
        (1.0 - _alpha) * accelRoll;

    // ── Lane mapping (req 1.1, 1.2, 1.3) ──────────────────────────────────
    final int newLane;
    if (_rollAngle > sensitivity) {
      newLane = 1; // tilt right → move right
    } else if (_rollAngle < -sensitivity) {
      newLane = -1; // tilt left → move left
    } else {
      newLane = 0; // within dead-zone → stay
    }

    // Only emit when the lane actually changes to avoid flooding the stream.
    if (newLane != _lastLane && !_laneController.isClosed) {
      _lastLane = newLane;
      _laneController.add(newLane);
    }
  }
}
