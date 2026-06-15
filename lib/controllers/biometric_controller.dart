import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricController extends ChangeNotifier {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAvailable = false;
  bool _isAuthenticating = false;
  String _status = '';
  List<BiometricType> _availableBiometrics = [];

  bool get isAvailable => _isAvailable;
  bool get isAuthenticating => _isAuthenticating;
  String get status => _status;
  List<BiometricType> get availableBiometrics => _availableBiometrics;

  /// Check if biometric authentication is available
  Future<void> checkAvailability() async {
    try {
      _isAvailable = await _localAuth.canCheckBiometrics;
      if (_isAvailable) {
        _availableBiometrics = await _localAuth.getAvailableBiometrics();
      }
    } on PlatformException {
      _isAvailable = false;
    }
    notifyListeners();
  }

  /// Authenticate using biometrics
  Future<bool> authenticate() async {
    _isAuthenticating = true;
    _status = 'SCANNING...';
    notifyListeners();

    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Scan sidik jari untuk masuk ke Pokedex',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (authenticated) {
        _status = 'AUTHENTICATED';
      } else {
        _status = 'GAGAL';
      }

      _isAuthenticating = false;
      notifyListeners();
      return authenticated;
    } on PlatformException catch (e) {
      _status = 'ERROR: ${e.message}';
      _isAuthenticating = false;
      notifyListeners();
      return false;
    }
  }

  void resetStatus() {
    _status = '';
    notifyListeners();
  }
}
