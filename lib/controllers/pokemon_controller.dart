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
  int _offset = 0;
  static const int _limit = 20;
  bool _hasMore = true;

  List<PokemonModel> get pokemonList => _pokemonList;
  List<PokemonModel> get searchResults => _searchResults;
  PokemonModel? get selectedPokemon => _selectedPokemon;
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  String? get error => _error;
  bool get hasMore => _hasMore;

  /// Load initial Pokemon list
  Future<void> loadPokemon() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final list = await ApiService.getPokemonList(offset: 0, limit: _limit);
      final details = <PokemonModel>[];
      for (final p in list) {
        final url = p['url'] as String;
        final id = int.parse(url.split('/').where((s) => s.isNotEmpty).last);
        details.add(await ApiService.getPokemonDetail(id));
      }
      _pokemonList = details;
      _offset = _limit;
      _hasMore = list.length == _limit;
    } catch (e) {
      _error = 'Gagal memuat data: \$e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load more Pokemon (pagination)
  Future<void> loadMore() async {
    if (_isLoading || !_hasMore) return;
    _isLoading = true;
    notifyListeners();

    try {
      final list = await ApiService.getPokemonList(offset: _offset, limit: _limit);
      for (final p in list) {
        final url = p['url'] as String;
        final id = int.parse(url.split('/').where((s) => s.isNotEmpty).last);
        _pokemonList.add(await ApiService.getPokemonDetail(id));
      }
      _offset += _limit;
      _hasMore = list.length == _limit;
    } catch (e) {
      _error = 'Gagal memuat lebih banyak: \$e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Search Pokemon by name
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
      _searchResults = await ApiService.searchPokemon(query.trim());
    } catch (e) {
      _error = 'Gagal mencari: \$e';
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  /// Get a specific Pokemon by ID
  Future<void> getPokemonDetail(int id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _selectedPokemon = await ApiService.getPokemonDetail(id);
    } catch (e) {
      _error = 'Gagal memuat detail: \$e';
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
