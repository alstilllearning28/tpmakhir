import 'package:hive_flutter/hive_flutter.dart';
import '../models/user_model.dart';
import '../models/collection_model.dart';

class DatabaseService {
  static const String userBoxName = 'users';
  static const String collectionBoxName = 'collections';

  static Future<void> init() async {
    await Hive.initFlutter();
    Hive.registerAdapter(UserModelAdapter());
    Hive.registerAdapter(CollectionModelAdapter());
    await Hive.openBox<UserModel>(userBoxName);
    await Hive.openBox<CollectionModel>(collectionBoxName);
  }

  // --- User Operations ---
  static Box<UserModel> get userBox => Hive.box<UserModel>(userBoxName);

  static Future<void> saveUser(UserModel user) async {
    await userBox.put(user.username, user);
  }

  static UserModel? getUser(String username) {
    return userBox.get(username);
  }

  static UserModel? getUserByEmail(String email) {
    try {
      return userBox.values.firstWhere((u) => u.email == email);
    } catch (_) {
      return null;
    }
  }

  static UserModel? findUser(String usernameOrEmail) {
    return getUser(usernameOrEmail) ?? getUserByEmail(usernameOrEmail);
  }

  static Future<void> updateUser(UserModel user) async {
    await user.save();
  }

  static bool userExists(String username) {
    return userBox.containsKey(username);
  }

  static bool emailExists(String email) {
    return userBox.values.any((u) => u.email == email);
  }

  // --- Collection Operations ---
  static Box<CollectionModel> get collectionBox =>
      Hive.box<CollectionModel>(collectionBoxName);

  static Future<void> addToCollection(CollectionModel item) async {
    final key = '${item.ownerUsername}_${item.pokemonId}';
    await collectionBox.put(key, item);
  }

  static Future<void> removeFromCollection(String username, int pokemonId) async {
    final key = '${username}_$pokemonId';
    await collectionBox.delete(key);
  }

  static List<CollectionModel> getUserCollection(String username) {
    return collectionBox.values
        .where((c) => c.ownerUsername == username)
        .toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  }

  static bool isInCollection(String username, int pokemonId) {
    final key = '${username}_$pokemonId';
    return collectionBox.containsKey(key);
  }

  static Future<void> toggleFavorite(String username, int pokemonId) async {
    final key = '${username}_$pokemonId';
    final item = collectionBox.get(key);
    if (item != null) {
      item.isFavorite = !item.isFavorite;
      await item.save();
    }
  }

  static int getCollectionCount(String username) {
    return collectionBox.values.where((c) => c.ownerUsername == username).length;
  }

  static int getFavoriteCount(String username) {
    return collectionBox.values
        .where((c) => c.ownerUsername == username && c.isFavorite)
        .length;
  }
}
