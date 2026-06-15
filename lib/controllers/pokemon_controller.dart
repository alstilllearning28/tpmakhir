import 'package:flutter/material.dart';
import '../models/pokemon_model.dart';
import '../services/api_service.dart';

class PokemonController extends ChangeNotifier {
  List<PokemonModel> _pokemonList = [];
  List<PokemonModel> _searchResults = [];
  PokemonModel? _selectedPokemon;
  bool _isLoading = false;
  bool _isSearching = false;
  String? _error;
  int _currentPage = 1;
  static const int _pageSize = 20;
  bool _hasMore = true;

  List<PokemonModel> get pokemonList => _pokemonList;
  List<PokemonModel> get searchResults => _searchResults;
  PokemonModel? get selectedPokemon => _selectedPokemon;
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  String? get error => _error;
  bool get hasMore => _hasMore;

  /// Load initial TCG card list
  Future<void> loadPokemon() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final cards = await ApiService.getCardList(page: 1, pageSize: _pageSize);
      _pokemonList = cards;
      _currentPage = 1;
      _hasMore = cards.length == _pageSize;
    } catch (e) {
      _error = 'Gagal memuat kartu: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load more cards (pagination)
  Future<void> loadMore() async {
    if (_isLoading || !_hasMore) return;
    _isLoading = true;
    notifyListeners();

    try {
      _currentPage++;
      final cards = await ApiService.getCardList(page: _currentPage, pageSize: _pageSize);
      _pokemonList.addAll(cards);
      _hasMore = cards.length == _pageSize;
    } catch (e) {
      _error = 'Gagal memuat lebih banyak: $e';
      _currentPage--; // revert page on error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Search TCG cards by name
  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    try {
      _searchResults = await ApiService.searchCards(query.trim());
    } catch (e) {
      _error = 'Gagal mencari: $e';
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  /// Get a specific card by ID (String, e.g. "swsh4-25")
  Future<void> getPokemonDetail(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _selectedPokemon = await ApiService.getCardDetail(id);
    } catch (e) {
      _error = 'Gagal memuat detail: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchResults = [];
    _isSearching = false;
    notifyListeners();
  }

  void clearSelection() {
    _selectedPokemon = null;
    notifyListeners();
  }
}
