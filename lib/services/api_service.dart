import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/pokemon_model.dart';

class ApiService {
  static const String _baseUrl = 'https://pokeapi.co/api/v2';

  /// Fetch a list of Pokemon (paginated)
  static Future<List<Map<String, dynamic>>> getPokemonList({
    int offset = 0,
    int limit = 20,
  }) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/pokemon?offset=$offset&limit=$limit'),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return List<Map<String, dynamic>>.from(data['results']);
    }
    throw Exception('Failed to load Pokemon list');
  }

  /// Fetch detailed Pokemon data by ID
  static Future<PokemonModel> getPokemonDetail(int id) async {
    final response = await http.get(Uri.parse('$_baseUrl/pokemon/$id'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return PokemonModel.fromJson(data);
    }
    throw Exception('Failed to load Pokemon #$id');
  }

  /// Fetch detailed Pokemon data by name
  static Future<PokemonModel> getPokemonByName(String name) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/pokemon/${name.toLowerCase()}'),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return PokemonModel.fromJson(data);
    }
    throw Exception('Pokemon "$name" not found');
  }

  /// Search Pokemon by name or retrieve list
  static Future<List<PokemonModel>> searchPokemon(String query) async {
    if (query.isEmpty) return [];

    // Try exact match first
    try {
      final pokemon = await getPokemonByName(query);
      return [pokemon];
    } catch (_) {
      // Fall back to list search
    }

    final list = await getPokemonList(limit: 150);
    final matches = list
        .where((p) => (p['name'] as String).contains(query.toLowerCase()))
        .toList();

    final results = <PokemonModel>[];
    for (final match in matches.take(10)) {
      final url = match['url'] as String;
      final id = int.parse(url.split('/').where((s) => s.isNotEmpty).last);
      try {
        results.add(await getPokemonDetail(id));
      } catch (_) {}
    }
    return results;
  }

  /// Get multiple Pokemon details by IDs
  static Future<List<PokemonModel>> getPokemonByIds(List<int> ids) async {
    final results = <PokemonModel>[];
    for (final id in ids) {
      try {
        results.add(await getPokemonDetail(id));
      } catch (_) {}
    }
    return results;
  }

  /// Get exchange rates (using a free API)
  static Future<Map<String, double>> getExchangeRates(String baseCurrency) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.exchangerate-data.com/v4/latest/$baseCurrency'),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rates = Map<String, double>.from(
          (data['rates'] as Map).map((k, v) => MapEntry(k, (v as num).toDouble())),
        );
        return rates;
      }
    } catch (_) {}

    // Fallback hardcoded rates
    return {
      'USD': 1.0,
      'IDR': 15850.0,
      'JPY': 149.5,
      'EUR': 0.92,
      'GBP': 0.79,
    };
  }
}
