import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';

class AiService {
  static const String _apiKey = 'YOUR_GEMINI_API_KEY'; // TODO: Replace with real key
  static GenerativeModel? _model;
  static GenerativeModel? _visionModel;

  static GenerativeModel get model {
    _model ??= GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: _apiKey,
    );
    return _model!;
  }

  static GenerativeModel get visionModel {
    _visionModel ??= GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: _apiKey,
    );
    return _visionModel!;
  }

  /// Check if the API key has been configured
  static bool get isConfigured => _apiKey != 'YOUR_GEMINI_API_KEY';

  /// Generate a description/fun fact about a Pokemon
  static Future<String> generatePokemonInfo(String pokemonName) async {
    if (!isConfigured) {
      return _getFallbackInfo(pokemonName);
    }

    try {
      final prompt = '''
Kamu adalah Pokédex AI assistant. Berikan informasi menarik tentang Pokémon "\$pokemonName" dalam bahasa Indonesia.
Sertakan fakta unik, tips, dan kemampuan spesialnya. Maksimal 3 paragraf pendek.
''';
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? _getFallbackInfo(pokemonName);
    } catch (e) {
      return _getFallbackInfo(pokemonName);
    }
  }

  /// Identify a Pokemon from description
  static Future<String> identifyPokemon(String description) async {
    if (!isConfigured) {
      return 'Fitur AI membutuhkan Gemini API Key. Silakan konfigurasi di ai_service.dart.';
    }

    try {
      final prompt = '''
Berdasarkan deskripsi berikut, identifikasi Pokémon apa ini dan berikan informasi singkat:
"\$description"
Jawab dalam bahasa Indonesia.
''';
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Tidak dapat mengidentifikasi Pokémon.';
    } catch (e) {
      return 'Gagal mengidentifikasi: \$e';
    }
  }

  /// Identify a Pokemon TCG card from a camera image
  /// Returns a structured result with card name, set, and description
  static Future<Map<String, String>> identifyCardFromImage(Uint8List imageBytes) async {
    if (!isConfigured) {
      return {
        'name': '',
        'set': '',
        'description': 'Fitur AI Scan membutuhkan Gemini API Key.\nSilakan konfigurasi di ai_service.dart.',
        'error': 'not_configured',
      };
    }

    try {
      final prompt = '''
Kamu adalah ahli kartu Pokemon TCG. Analisis gambar kartu Pokemon TCG ini dan berikan informasi:

1. Nama Pokemon/kartu yang ada di gambar
2. Set kartu (jika terlihat, misalnya "Scarlet & Violet", "Sword & Shield", dll)
3. Nomor kartu (jika terlihat)
4. Rarity/kelangkaan (Common, Uncommon, Rare, dll)
5. Deskripsi singkat tentang kartu ini

Jawab dalam format:
NAMA: [nama pokemon]
SET: [nama set]
NOMOR: [nomor kartu]
RARITY: [kelangkaan]
DESKRIPSI: [deskripsi singkat dalam bahasa Indonesia]

Jika gambar bukan kartu Pokemon TCG, jawab:
NAMA: unknown
DESKRIPSI: Gambar ini bukan kartu Pokemon TCG.
''';

      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', imageBytes),
        ]),
      ];

      final response = await visionModel.generateContent(content);
      final text = response.text ?? '';

      // Parse the response
      final result = <String, String>{};
      final lines = text.split('\n');
      for (final line in lines) {
        if (line.startsWith('NAMA:')) {
          result['name'] = line.substring(5).trim();
        } else if (line.startsWith('SET:')) {
          result['set'] = line.substring(4).trim();
        } else if (line.startsWith('NOMOR:')) {
          result['number'] = line.substring(6).trim();
        } else if (line.startsWith('RARITY:')) {
          result['rarity'] = line.substring(7).trim();
        } else if (line.startsWith('DESKRIPSI:')) {
          result['description'] = line.substring(10).trim();
        }
      }

      // If parsing failed, use raw text
      if (result.isEmpty) {
        result['description'] = text;
      }

      return result;
    } catch (e) {
      return {
        'name': '',
        'description': 'Gagal menganalisis gambar: $e',
        'error': 'api_error',
      };
    }
  }

  /// Chat with the AI about Pokemon
  static Future<String> chat(String message) async {
    if (!isConfigured) {
      return 'Fitur AI Chat membutuhkan Gemini API Key. Silakan konfigurasi di ai_service.dart.';
    }

    try {
      final prompt = '''
Kamu adalah Pokédex AI assistant yang ramah. Jawab pertanyaan berikut tentang Pokémon dalam bahasa Indonesia:
"\$message"
''';
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Maaf, saya tidak dapat menjawab saat ini.';
    } catch (e) {
      return 'Gagal memproses: \$e';
    }
  }

  static String _getFallbackInfo(String pokemonName) {
    final name = pokemonName[0].toUpperCase() + pokemonName.substring(1);
    return '$name adalah salah satu Pokémon yang menarik! '
        'Pokémon ini memiliki kemampuan unik dan sering menjadi favorit para trainer. '
        'Untuk informasi lebih detail, aktifkan fitur AI dengan memasukkan Gemini API Key.';
  }
}
