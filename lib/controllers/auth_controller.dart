import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';
import '../services/encryption_service.dart';
import '../services/session_service.dart';

class AuthController extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;

  /// Initialize - check for existing session
  Future<bool> checkSession() async {
    final loggedIn = await SessionService.isLoggedIn();
    if (loggedIn) {
      final username = await SessionService.getCurrentUsername();
      if (username != null) {
        _currentUser = DatabaseService.getUser(username);
        notifyListeners();
        return _currentUser != null;
      }
    }
    return false;
  }

  /// Register a new user
  Future<bool> register({
    required String fullName,
    required String email,
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Validations
      if (fullName.trim().isEmpty) {
        _error = 'Nama lengkap tidak boleh kosong';
        return false;
      }
      if (!_isValidEmail(email)) {
        _error = 'Format email tidak valid';
        return false;
      }
      if (username.trim().length < 3) {
        _error = 'Username minimal 3 karakter';
        return false;
      }
      if (password.length < 8) {
        _error = 'Password minimal 8 karakter';
        return false;
      }
      if (DatabaseService.userExists(username)) {
        _error = 'Username sudah terdaftar';
        return false;
      }
      if (DatabaseService.emailExists(email)) {
        _error = 'Email sudah terdaftar';
        return false;
      }

      // Create user with encrypted password
      final salt = EncryptionService.generateSalt();
      final hash = EncryptionService.hashPassword(password, salt);

      final user = UserModel(
        fullName: fullName.trim(),
        email: email.trim().toLowerCase(),
        username: username.trim(),
        passwordHash: hash,
        salt: salt,
      );

      await DatabaseService.saveUser(user);
      _currentUser = user;
      await SessionService.createSession(username);
      return true;
    } catch (e) {
      _error = 'Gagal mendaftar: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Login with username/email and password
  Future<bool> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (usernameOrEmail.trim().isEmpty) {
        _error = 'Username atau email tidak boleh kosong';
        return false;
      }
      if (password.isEmpty) {
        _error = 'Password tidak boleh kosong';
        return false;
      }

      final user = DatabaseService.findUser(usernameOrEmail.trim());
      if (user == null) {
        _error = 'Akun tidak ditemukan';
        return false;
      }

      if (!EncryptionService.verifyPassword(password, user.passwordHash, user.salt)) {
        _error = 'Password salah';
        return false;
      }

      _currentUser = user;
      await SessionService.createSession(user.username);
      return true;
    } catch (e) {
      _error = 'Gagal login: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Logout
  Future<void> logout() async {
    await SessionService.clearSession();
    _currentUser = null;
    _error = null;
    notifyListeners();
  }

  /// Update user profile image
  Future<void> updateProfileImage(String imagePath) async {
    if (_currentUser != null) {
      _currentUser!.profileImagePath = imagePath;
      await DatabaseService.updateUser(_currentUser!);
      notifyListeners();
    }
  }

  /// Update user profile (fullName, username)
  Future<bool> updateProfile({
    required String fullName,
    required String username,
    String? imagePath,
  }) async {
    if (_currentUser == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final oldUsername = _currentUser!.username;

      // Check if new username conflicts
      if (username != oldUsername && DatabaseService.userExists(username)) {
        _error = 'Username sudah digunakan';
        return false;
      }

      _currentUser!.fullName = fullName.trim();
      if (imagePath != null) {
        _currentUser!.profileImagePath = imagePath;
      }

      // If username changed, need to re-key in Hive
      if (username != oldUsername) {
        // Delete old entry, save under new key
        await DatabaseService.userBox.delete(oldUsername);
        _currentUser!.username = username.trim();
        await DatabaseService.saveUser(_currentUser!);
        await SessionService.createSession(username.trim());
      } else {
        await DatabaseService.updateUser(_currentUser!);
      }

      return true;
    } catch (e) {
      _error = 'Gagal memperbarui profil: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Change password
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Verify old password
      if (!EncryptionService.verifyPassword(
          oldPassword, _currentUser!.passwordHash, _currentUser!.salt)) {
        _error = 'Password lama salah';
        return false;
      }

      // Generate new salt & hash
      final newSalt = EncryptionService.generateSalt();
      final newHash = EncryptionService.hashPassword(newPassword, newSalt);

      _currentUser!.passwordHash = newHash;
      _currentUser!.salt = newSalt;
      await DatabaseService.updateUser(_currentUser!);

      return true;
    } catch (e) {
      _error = 'Gagal mengubah password: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Enable/disable biometric
  Future<void> toggleBiometric(bool enabled) async {
    if (_currentUser != null) {
      _currentUser!.biometricEnabled = enabled;
      await DatabaseService.updateUser(_currentUser!);
      notifyListeners();
    }
  }

  /// Biometric login (uses session to find the last logged-in user)
  Future<bool> biometricLogin() async {
    final username = await SessionService.getCurrentUsername();
    if (username != null) {
      final user = DatabaseService.getUser(username);
      if (user != null && user.biometricEnabled) {
        _currentUser = user;
        await SessionService.createSession(username);
        notifyListeners();
        return true;
      }
    }
    _error = 'Biometrik belum diaktifkan atau akun tidak ditemukan';
    notifyListeners();
    return false;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }
}
