import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorController extends ChangeNotifier {
  // Accelerometer data
  double _accelX = 0, _accelY = 0, _accelZ = 0;
  bool _isShaking = false;
  DateTime? _lastShake;

  // Gyroscope data
  double _gyroX = 0, _gyroY = 0, _gyroZ = 0;

  StreamSubscription? _accelSub;
  StreamSubscription? _gyroSub;

  // Shake detection threshold
  static const double _shakeThreshold = 15.0;

  // Callback for shake event
  VoidCallback? onShake;

  double get accelX => _accelX;
  double get accelY => _accelY;
  double get accelZ => _accelZ;
  double get gyroX => _gyroX;
  double get gyroY => _gyroY;
  double get gyroZ => _gyroZ;
  bool get isShaking => _isShaking;

  /// Start listening to accelerometer
  void startAccelerometer() {
    _accelSub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen((event) {
      _accelX = event.x;
      _accelY = event.y;
      _accelZ = event.z;

      // Shake detection
      final magnitude = sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );
      if (magnitude > _shakeThreshold) {
        final now = DateTime.now();
        if (_lastShake == null ||
            now.difference(_lastShake!).inMilliseconds > 1000) {
          _lastShake = now;
          _isShaking = true;
          onShake?.call();
          Future.delayed(const Duration(milliseconds: 500), () {
            _isShaking = false;
            notifyListeners();
          });
        }
      }

      notifyListeners();
    });
  }

  /// Start listening to gyroscope
  void startGyroscope() {
    _gyroSub = gyroscopeEventStream(
      samplingPeriod: const Duration(milliseconds: 50),
    ).listen((event) {
      _gyroX = event.x;
      _gyroY = event.y;
      _gyroZ = event.z;
      notifyListeners();
    });
  }

  /// Start both sensors
  void startAll() {
    startAccelerometer();
    startGyroscope();
  }

  /// Stop all sensor streams
  void stopAll() {
    _accelSub?.cancel();
    _gyroSub?.cancel();
  }

  @override
  void dispose() {
    stopAll();
    super.dispose();
  }
}
