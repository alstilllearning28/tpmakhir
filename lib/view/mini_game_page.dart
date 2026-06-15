import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/controllers/pokemon_controller.dart';

class MiniGamePage extends StatefulWidget {
  const MiniGamePage({super.key});

  @override
  State<MiniGamePage> createState() => _MiniGamePageState();
}

class _MiniGamePageState extends State<MiniGamePage> {
  final List<Map<String, dynamic>> _fallbackPokemon = [
    {'id': 1, 'name': 'Bulbasaur', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/1.png'},
    {'id': 4, 'name': 'Charmander', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/4.png'},
    {'id': 7, 'name': 'Squirtle', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/7.png'},
    {'id': 25, 'name': 'Pikachu', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/25.png'},
    {'id': 39, 'name': 'Jigglypuff', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/39.png'},
    {'id': 52, 'name': 'Meowth', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/52.png'},
    {'id': 63, 'name': 'Abra', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/63.png'},
    {'id': 94, 'name': 'Gengar', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/94.png'},
    {'id': 133, 'name': 'Eevee', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/133.png'},
    {'id': 143, 'name': 'Snorlax', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/143.png'},
    {'id': 150, 'name': 'Mewtwo', 'sprite': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/150.png'},
  ];

  late Map<String, dynamic> _currentQuestion;
  late List<String> _options;
  bool _isAnswered = false;
  String? _selectedOption;
  int _score = 0;
  int _highScore = 0;
  bool _isCorrect = false;
  bool _isLoading = false;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _loadHighScore();
    _generateQuestion();
  }

  Future<void> _loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _highScore = prefs.getInt('pokemon_game_highscore') ?? 0;
      });
    }
  }

  Future<void> _saveHighScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    if (score > _highScore) {
      await prefs.setInt('pokemon_game_highscore', score);
      setState(() {
        _highScore = score;
      });
    }
  }

  void _generateQuestion() {
    setState(() {
      _isLoading = true;
      _isAnswered = false;
      _selectedOption = null;
      _isCorrect = false;
    });

    final pokemonController = Provider.of<PokemonController>(context, listen: false);
    final list = pokemonController.pokemonList;

    if (list.length > 5) {
      // Pick a random pokemon from controllers list
      final correctPokemon = list[_random.nextInt(list.length)];
      final name = correctPokemon.name[0].toUpperCase() + correctPokemon.name.substring(1);
      
      // Get 3 incorrect names
      final Set<String> optionSet = {name};
      while (optionSet.length < 4) {
        final randomPoke = list[_random.nextInt(list.length)];
        final randomName = randomPoke.name[0].toUpperCase() + randomPoke.name.substring(1);
        optionSet.add(randomName);
      }

      final optionsList = optionSet.toList()..shuffle();

      setState(() {
        _currentQuestion = {
          'id': correctPokemon.id,
          'name': name,
          'sprite': correctPokemon.imageUrl,
        };
        _options = optionsList;
        _isLoading = false;
      });
    } else {
      // Use fallback pokemon list
      final correctPokemon = _fallbackPokemon[_random.nextInt(_fallbackPokemon.length)];
      final String name = correctPokemon['name'];

      final Set<String> optionSet = {name};
      while (optionSet.length < 4) {
        final randomPoke = _fallbackPokemon[_random.nextInt(_fallbackPokemon.length)];
        final String randomName = randomPoke['name'];
        optionSet.add(randomName);
      }

      final optionsList = optionSet.toList()..shuffle();

      setState(() {
        _currentQuestion = correctPokemon;
        _options = optionsList;
        _isLoading = false;
      });
    }
  }

  void _checkAnswer(String option) {
    if (_isAnswered) return;

    final isCorrectAnswer = option.toLowerCase() == _currentQuestion['name'].toString().toLowerCase();
    setState(() {
      _isAnswered = true;
      _selectedOption = option;
      _isCorrect = isCorrectAnswer;
      if (isCorrectAnswer) {
        _score += 10;
        _saveHighScore(_score);
      } else {
        _score = 0; // reset on wrong answer
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Who\'s That Pokémon?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _generateQuestion,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF131313),
              Color(0xFF2E1717),
              Color(0xFF13131B),
            ],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Scores Card
                      Row(
                        children: [
                          Expanded(
                            child: GlassCard(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.stars, color: AppTheme.secondaryFixed, size: 24),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Score: $_score',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: GlassCard(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.emoji_events, color: AppTheme.tertiary, size: 24),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Best: $_highScore',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Pokémon Silhouette Image
                      Expanded(
                        child: GlassCard(
                          borderColor: _isAnswered
                              ? (_isCorrect ? Colors.green.withValues(alpha: 0.5) : Colors.red.withValues(alpha: 0.5))
                              : AppTheme.primary.withValues(alpha: 0.2),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  height: 220,
                                  width: 220,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        AppTheme.primary.withValues(alpha: 0.2),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                  child: CachedNetworkImage(
                                    imageUrl: _currentQuestion['sprite'],
                                    color: _isAnswered ? null : Colors.black87,
                                    colorBlendMode: _isAnswered ? null : BlendMode.srcIn,
                                    placeholder: (context, url) => const CircularProgressIndicator(),
                                    errorWidget: (context, url, error) => const Icon(
                                      Icons.help_outline,
                                      size: 100,
                                      color: Colors.grey,
                                    ),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (_isAnswered)
                                  Text(
                                    _currentQuestion['name'].toString().toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: _isCorrect ? Colors.greenAccent : Colors.redAccent,
                                      letterSpacing: 2,
                                    ),
                                  )
                                else
                                  const Text(
                                    '?',
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white60,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Options grid/list
                      Column(
                        children: _options.map((option) {
                          Color buttonColor = AppTheme.surfaceContainer;
                          BorderSide borderSide = BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3));

                          if (_isAnswered) {
                            if (option.toLowerCase() == _currentQuestion['name'].toString().toLowerCase()) {
                              buttonColor = Colors.green.withValues(alpha: 0.2);
                              borderSide = const BorderSide(color: Colors.greenAccent, width: 2);
                            } else if (_selectedOption == option) {
                              buttonColor = Colors.red.withValues(alpha: 0.2);
                              borderSide = const BorderSide(color: Colors.redAccent, width: 2);
                            }
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: OutlinedButton(
                                onPressed: () => _checkAnswer(option),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: buttonColor,
                                  side: borderSide,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  option,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: _isAnswered
                                        ? (option.toLowerCase() == _currentQuestion['name'].toString().toLowerCase()
                                            ? Colors.greenAccent
                                            : (_selectedOption == option ? Colors.redAccent : Colors.white))
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      // Next Button
                      if (_isAnswered)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _generateQuestion,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.tertiaryContainer,
                                foregroundColor: Colors.white,
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'NEXT ROUND',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
