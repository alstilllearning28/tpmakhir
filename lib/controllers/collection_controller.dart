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
      pokemonId: pokemon.id,
      name: pokemon.displayName,
      imageUrl: pokemon.bestArtwork,
      types: pokemon.types,
      ownerUsername: _currentUsername,
    );

    await DatabaseService.addToCollection(item);
    await NotificationService.showCollectionNotification(pokemon.displayName);
    loadCollection();
  }

  Future<void> removePokemon(int pokemonId) async {
    await DatabaseService.removeFromCollection(_currentUsername, pokemonId);
    loadCollection();
  }

  Future<void> toggleFavorite(int pokemonId) async {
    await DatabaseService.toggleFavorite(_currentUsername, pokemonId);
    loadCollection();
  }

  bool isInCollection(int pokemonId) {
    return DatabaseService.isInCollection(_currentUsername, pokemonId);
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

  /// Filter collection by type
  List<CollectionModel> filterByType(String type) {
    return _collection.where((c) => c.types.contains(type)).toList();
  }
}
