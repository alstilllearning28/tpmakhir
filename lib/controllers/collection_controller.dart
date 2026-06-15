import 'package:flutter/material.dart';
import '../models/collection_model.dart';
import '../models/pokemon_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class CollectionController extends ChangeNotifier {
  List<CollectionModel> _collection = [];
  String _currentUsername = '';

  List<CollectionModel> get collection => _collection;
  int get totalCount => _collection.length;
  int get favoriteCount => _collection.where((c) => c.isFavorite).length;

  /// Total estimated value of collection
  double get totalValue {
    double total = 0;
    for (final item in _collection) {
      total += item.marketPrice ?? 0;
    }
    return total;
  }

  void setUsername(String username) {
    _currentUsername = username;
    loadCollection();
  }

  void loadCollection() {
    _collection = DatabaseService.getUserCollection(_currentUsername);
    notifyListeners();
  }

  Future<void> addPokemon(PokemonModel pokemon) async {
    if (isInCollection(pokemon.id)) return;

    final item = CollectionModel(
      cardId: pokemon.id,
      name: pokemon.displayName,
      imageUrl: pokemon.bestArtwork,
      types: pokemon.types,
      ownerUsername: _currentUsername,
      rarity: pokemon.rarity,
      setName: pokemon.setName,
      marketPrice: pokemon.bestPrice > 0 ? pokemon.bestPrice : null,
    );

    await DatabaseService.addToCollection(item);
    await NotificationService.showCollectionNotification(pokemon.displayName);
    loadCollection();
  }

  Future<void> removePokemon(String cardId) async {
    await DatabaseService.removeFromCollection(_currentUsername, cardId);
    loadCollection();
  }

  Future<void> toggleFavorite(String cardId) async {
    await DatabaseService.toggleFavorite(_currentUsername, cardId);
    loadCollection();
  }

  bool isInCollection(String cardId) {
    return DatabaseService.isInCollection(_currentUsername, cardId);
  }

  List<CollectionModel> getRecentlyAdded([int count = 5]) {
    return _collection.take(count).toList();
  }

  /// Get unique types in collection
  Set<String> get collectionTypes {
    final types = <String>{};
    for (final item in _collection) {
      types.addAll(item.types);
    }
    return types;
  }

  /// Get unique rarities in collection
  Set<String> get collectionRarities {
    final rarities = <String>{};
    for (final item in _collection) {
      if (item.rarity != null) rarities.add(item.rarity!);
    }
    return rarities;
  }

  /// Filter collection by type
  List<CollectionModel> filterByType(String type) {
    return _collection.where((c) => c.types.contains(type)).toList();
  }
}
