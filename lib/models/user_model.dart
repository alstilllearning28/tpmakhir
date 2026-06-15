import 'package:hive/hive.dart';

part 'user_model.g.dart';

@HiveType(typeId: 0)
class UserModel extends HiveObject {
  @HiveField(0)
  String fullName;

  @HiveField(1)
  String email;

  @HiveField(2)
  String username;

  @HiveField(3)
  String passwordHash;

  @HiveField(4)
  String salt;

  @HiveField(5)
  String? profileImagePath;

  @HiveField(6)
  bool biometricEnabled;

  @HiveField(7)
  DateTime createdAt;

  UserModel({
    required this.fullName,
    required this.email,
    required this.username,
    required this.passwordHash,
    required this.salt,
    this.profileImagePath,
    this.biometricEnabled = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
