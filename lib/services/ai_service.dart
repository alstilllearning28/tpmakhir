import 'package:google_generative_ai/google_generative_ai.dart';

class AiService {
  static const String _apiKey = 'YOUR_GEMINI_API_KEY'; // TODO: Replace with real key
  static GenerativeModel? _model;

  static GenerativeModel get model {
    _model ??= GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: _apiKey,
    );
    return _model!;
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
    return '\$name adalah salah satu Pokémon yang menarik! '
        'Pokémon ini memiliki kemampuan unik dan sering menjadi favorit para trainer. '
        'Untuk informasi lebih detail, aktifkan fitur AI dengan memasukkan Gemini API Key.';
  }
}
