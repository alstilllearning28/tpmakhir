import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/pokemon_model.dart';

class ApiService {
  static const String _baseUrl = 'https://api.pokemontcg.io/v2';

  // TODO: Replace with your actual API key from https://dev.pokemontcg.io
  static const String _apiKey = '5d703ca1-059c-48a2-b839-1b8a12e32c5b';

  static Map<String, String> get _headers => {
        'X-Api-Key': _apiKey,
        'Content-Type': 'application/json',
      };

  /// Fetch a paginated list of TCG cards
  static Future<List<PokemonModel>> getCardList({
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/cards?page=$page&pageSize=$pageSize&orderBy=-set.releaseDate'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final cards = data['data'] as List;
      return cards.map((c) => PokemonModel.fromTcgJson(c as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load cards (${response.statusCode})');
  }

  /// Fetch a specific card by ID (e.g. "swsh4-25")
  static Future<PokemonModel> getCardDetail(String id) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/cards/$id'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return PokemonModel.fromTcgJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception('Failed to load card $id (${response.statusCode})');
  }

  /// Search cards by name
  static Future<List<PokemonModel>> searchCards(String query) async {
    if (query.isEmpty) return [];

    final response = await http.get(
      Uri.parse('$_baseUrl/cards?q=name:$query*&pageSize=20&orderBy=name'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final cards = data['data'] as List;
      return cards.map((c) => PokemonModel.fromTcgJson(c as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to search cards (${response.statusCode})');
  }

  /// Search cards by type
  static Future<List<PokemonModel>> searchCardsByType(String type) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/cards?q=types:$type&pageSize=20&orderBy=name'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final cards = data['data'] as List;
      return cards.map((c) => PokemonModel.fromTcgJson(c as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to search by type (${response.statusCode})');
  }

  /// Fetch top cards ordered by highest market price (proxy for biggest price gains)
  static Future<List<PokemonModel>> getTopCardsByPrice({int pageSize = 10}) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/cards?q=tcgplayer.prices.holofoil.market:[5 TO *]&orderBy=-tcgplayer.prices.holofoil.market&pageSize=$pageSize'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final cards = data['data'] as List;
      return cards.map((c) => PokemonModel.fromTcgJson(c as Map<String, dynamic>)).toList();
    }
    // Fallback: try normal variant
    final fallback = await http.get(
      Uri.parse('$_baseUrl/cards?q=tcgplayer.prices.normal.market:[1 TO *]&orderBy=-tcgplayer.prices.normal.market&pageSize=$pageSize'),
      headers: _headers,
    );
    if (fallback.statusCode == 200) {
      final data = json.decode(fallback.body);
      final cards = data['data'] as List;
      return cards.map((c) => PokemonModel.fromTcgJson(c as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load top cards');
  }

  /// Refresh price data for a specific card from API
  static Future<PokemonModel?> refreshCardPrice(String cardId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/cards/$cardId'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return PokemonModel.fromTcgJson(data['data'] as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  /// Get realtime exchange rates from open.er-api.com (free, no key needed)
  static Future<Map<String, double>> getExchangeRates(String baseCurrency) async {
    try {
      final response = await http.get(
        Uri.parse('https://open.er-api.com/v6/latest/$baseCurrency'),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          final allRates = data['rates'] as Map<String, dynamic>;
          // Only return currencies we care about
          final filtered = <String, double>{};
          for (final key in ['USD', 'IDR', 'JPY', 'EUR', 'GBP']) {
            if (allRates.containsKey(key)) {
              filtered[key] = (allRates[key] as num).toDouble();
            }
          }
          return filtered;
        }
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
