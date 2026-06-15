import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class EncryptionService {
  /// Generate a random salt for password hashing
  static String generateSalt([int length = 32]) {
    final random = Random.secure();
    final saltBytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Encode(saltBytes);
  }

  /// Hash a password with SHA-256 + salt
  static String hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt$password');
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  /// Verify a password against a stored hash
  static bool verifyPassword(String password, String storedHash, String salt) {
    final computedHash = hashPassword(password, salt);
    return computedHash == storedHash;
  }
}
