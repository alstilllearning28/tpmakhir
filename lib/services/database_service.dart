import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/collection_model.dart';
import '../models/graded_card_model.dart';

class DatabaseService {
  static const String userBoxName = 'users';
  static const String collectionBoxName = 'collections';
  static const String _gradedCardsKey = 'graded_cards';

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
    final key = '${item.ownerUsername}_${item.cardId}';
    await collectionBox.put(key, item);
  }

  static Future<void> removeFromCollection(String username, String cardId) async {
    final key = '${username}_$cardId';
    await collectionBox.delete(key);
  }

  static List<CollectionModel> getUserCollection(String username) {
    return collectionBox.values
        .where((c) => c.ownerUsername == username)
        .toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  }

  static bool isInCollection(String username, String cardId) {
    final key = '${username}_$cardId';
    return collectionBox.containsKey(key);
  }

  static Future<void> toggleFavorite(String username, String cardId) async {
    final key = '${username}_$cardId';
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

  // --- Graded Card Operations (SharedPreferences + JSON) ---
  static Future<List<GradedCardModel>> _getAllGradedCards() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_gradedCardsKey) ?? '';
    return GradedCardModel.listFromJson(jsonStr);
  }

  static Future<void> _saveAllGradedCards(List<GradedCardModel> cards) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_gradedCardsKey, GradedCardModel.listToJson(cards));
  }

  static Future<void> saveGradedCard(GradedCardModel card) async {
    final cards = await _getAllGradedCards();
    // Remove existing with same id if updating
    cards.removeWhere((c) => c.id == card.id);
    cards.add(card);
    await _saveAllGradedCards(cards);
  }

  static Future<List<GradedCardModel>> getGradedCards(
      String username, String cardId) async {
    final cards = await _getAllGradedCards();
    return cards
        .where((c) => c.ownerUsername == username && c.cardId == cardId)
        .toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  }

  static Future<void> removeGradedCard(String id) async {
    final cards = await _getAllGradedCards();
    cards.removeWhere((c) => c.id == id);
    await _saveAllGradedCards(cards);
  }
}
