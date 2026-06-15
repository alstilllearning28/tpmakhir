import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/controllers/pokemon_controller.dart';
import 'package:pokedexapp/controllers/sensor_controller.dart';

class MiniGamePage extends StatefulWidget {
  const MiniGamePage({super.key});

  @override
  State<MiniGamePage> createState() => _MiniGamePageState();
}

class _MiniGamePageState extends State<MiniGamePage> with TickerProviderStateMixin {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Game Center', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF131313), Color(0xFF2E1717), Color(0xFF13131B)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Tab selector
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Expanded(child: _buildTab(0, Icons.sports_esports, 'Tilt Catch')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildTab(1, Icons.quiz, 'Quiz')),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Tab content
              Expanded(
                child: _currentTab == 0 ? const _TiltCatchGame() : const _QuizGame(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(int index, IconData icon, String label) {
    final isSelected = _currentTab == index;
    return GestureDetector(
      onTap: () => setState(() => _currentTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary.withValues(alpha: 0.2) : AppTheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: isSelected ? AppTheme.primary : AppTheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppTheme.primary : AppTheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── TAB 1: TILT CATCH GAME ─────────────────────────────────
class _TiltCatchGame extends StatefulWidget {
  const _TiltCatchGame();

  @override
  State<_TiltCatchGame> createState() => _TiltCatchGameState();
}

class _TiltCatchGameState extends State<_TiltCatchGame> with TickerProviderStateMixin {
  // Game state
  bool _isPlaying = false;
  int _score = 0;
  int _highScore = 0;
  int _lives = 3;
  int _level = 1;

  // Ball position (controlled by gyroscope)
  double _ballX = 0.5; // 0.0 - 1.0 normalized
  double _ballY = 0.8;

  // Falling cards
  final List<_FallingCard> _cards = [];
  final Random _random = Random();
  Timer? _gameLoop;
  Timer? _spawnTimer;

  // Card sprites for display
  final List<Map<String, String>> _cardSprites = [
    {'name': 'Pikachu', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/25.png'},
    {'name': 'Charizard', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/6.png'},
    {'name': 'Mewtwo', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/150.png'},
    {'name': 'Eevee', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/133.png'},
    {'name': 'Gengar', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/94.png'},
    {'name': 'Snorlax', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/143.png'},
    {'name': 'Bulbasaur', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/1.png'},
    {'name': 'Squirtle', 'img': 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/7.png'},
  ];

  @override
  void initState() {
    super.initState();
    _loadHighScore();
  }

  @override
  void dispose() {
    _gameLoop?.cancel();
    _spawnTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _highScore = prefs.getInt('tilt_game_highscore') ?? 0);
    }
  }

  Future<void> _saveHighScore() async {
    if (_score > _highScore) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('tilt_game_highscore', _score);
      setState(() => _highScore = _score);
    }
  }

  void _startGame() {
    final sensorCtrl = context.read<SensorController>();
    sensorCtrl.startAll();

    setState(() {
      _isPlaying = true;
      _score = 0;
      _lives = 3;
      _level = 1;
      _cards.clear();
      _ballX = 0.5;
      _ballY = 0.8;
    });

    // Game loop — 60fps equivalent
    _gameLoop = Timer.periodic(const Duration(milliseconds: 16), (_) => _updateGame());

    // Spawn cards
    _spawnTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) => _spawnCard());
  }

  void _stopGame() {
    _gameLoop?.cancel();
    _spawnTimer?.cancel();
    _saveHighScore();
    setState(() => _isPlaying = false);
  }

  void _updateGame() {
    if (!_isPlaying || !mounted) return;

    final sensorCtrl = context.read<SensorController>();

    setState(() {
      // Update ball position based on gyroscope
      // gyroY controls X axis (tilt left/right)
      // gyroX controls Y axis (tilt forward/back)
      _ballX += sensorCtrl.gyroY * 0.008;
      _ballY -= sensorCtrl.gyroX * 0.006;

      // Clamp ball position
      _ballX = _ballX.clamp(0.05, 0.95);
      _ballY = _ballY.clamp(0.3, 0.92);

      // Accelerometer shake detection — ball jump
      if (sensorCtrl.isShaking) {
        _ballY = (_ballY - 0.15).clamp(0.1, 0.92);
      }

      // Update falling cards
      final speed = 0.003 + (_level * 0.0005);
      for (final card in _cards) {
        card.y += speed;
      }

      // Check collisions
      _cards.removeWhere((card) {
        final dx = (card.x - _ballX).abs();
        final dy = (card.y - _ballY).abs();

        if (dx < 0.08 && dy < 0.06) {
          // Caught!
          if (card.isGolden) {
            _score += 25;
          } else {
            _score += 10;
          }
          // Level up every 50 points
          _level = (_score ~/ 50) + 1;
          return true;
        }

        if (card.y > 1.0) {
          // Missed — lose a life
          if (!card.isBomb) {
            _lives--;
            if (_lives <= 0) {
              _stopGame();
            }
          }
          return true;
        }

        return false;
      });
    });
  }

  void _spawnCard() {
    if (!_isPlaying) return;
    final sprite = _cardSprites[_random.nextInt(_cardSprites.length)];
    final isGolden = _random.nextDouble() < 0.15; // 15% golden cards
    final isBomb = _random.nextDouble() < 0.1; // 10% bombs (safe to miss)

    setState(() {
      _cards.add(_FallingCard(
        x: 0.1 + _random.nextDouble() * 0.8,
        y: -0.1,
        name: sprite['name']!,
        imgUrl: sprite['img']!,
        isGolden: isGolden,
        isBomb: isBomb,
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Score bar
          Row(
            children: [
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.stars, color: AppTheme.secondaryFixed, size: 20),
                      const SizedBox(width: 6),
                      Text('Score: $_score', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.emoji_events, color: AppTheme.tertiary, size: 20),
                      const SizedBox(width: 6),
                      Text('Best: $_highScore', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ),
              ),
              if (_isPlaying) ...[
                const SizedBox(width: 8),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  child: Row(
                    children: List.generate(3, (i) => Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Icon(
                        Icons.favorite,
                        size: 16,
                        color: i < _lives ? Colors.redAccent : Colors.grey.withValues(alpha: 0.3),
                      ),
                    )),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Game area
          Expanded(
            child: GlassCard(
              borderColor: _isPlaying
                  ? AppTheme.primary.withValues(alpha: 0.3)
                  : AppTheme.outlineVariant.withValues(alpha: 0.2),
              child: _isPlaying ? _buildGameArea() : _buildStartScreen(),
            ),
          ),
          const SizedBox(height: 12),

          // Controls info
          if (_isPlaying)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildControlHint(Icons.screen_rotation, 'Miringkan HP'),
                _buildControlHint(Icons.vibration, 'Goyangkan = Lompat'),
                _buildControlHint(Icons.speed, 'Lv $_level'),
              ],
            ),
          if (_isPlaying)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _stopGame,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.3)),
                  ),
                  child: const Text('BERHENTI'),
                ),
              ),
            ),
          if (!_isPlaying) const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildControlHint(IconData icon, String label) {
    return Column(
      children: [
        Icon(icon, size: 18, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5)),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5)),
        ),
      ],
    );
  }

  Widget _buildStartScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppTheme.primary.withValues(alpha: 0.2),
                  Colors.transparent,
                ],
              ),
            ),
            child: const Icon(Icons.catching_pokemon, size: 64, color: AppTheme.primary),
          ),
          const SizedBox(height: 24),
          const Text(
            'Poké Ball Tilt Catch',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Miringkan HP untuk menggerakkan Poké Ball\nTangkap kartu yang jatuh!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 8),
          Text(
            '⭐ Kartu emas = 25 poin  |  Kartu biasa = 10 poin',
            style: TextStyle(
              color: AppTheme.secondaryFixedDim,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 200,
            height: 56,
            child: ElevatedButton(
              onPressed: _startGame,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: AppTheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_arrow, size: 28),
                  SizedBox(width: 8),
                  Text('MAIN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2)),
                ],
              ),
            ),
          ),
          if (_highScore > 0) ...[
            const SizedBox(height: 16),
            Text(
              'Rekor Tertinggi: $_highScore',
              style: TextStyle(color: AppTheme.tertiary, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGameArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        return Stack(
          children: [
            // Falling cards
            ..._cards.map((card) {
              final x = card.x * w - 20;
              final y = card.y * h - 20;
              return Positioned(
                left: x.clamp(0, w - 44),
                top: y.clamp(-44, h),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: card.isGolden ? Colors.amber : AppTheme.outlineVariant.withValues(alpha: 0.5),
                      width: card.isGolden ? 2 : 1,
                    ),
                    boxShadow: card.isGolden
                        ? [BoxShadow(color: Colors.amber.withValues(alpha: 0.4), blurRadius: 8)]
                        : [],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: CachedNetworkImage(
                      imageUrl: card.imgUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: card.isGolden ? Colors.amber.withValues(alpha: 0.2) : AppTheme.surfaceContainerHigh,
                        child: Icon(
                          Icons.catching_pokemon,
                          size: 20,
                          color: card.isGolden ? Colors.amber : AppTheme.outline,
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppTheme.surfaceContainerHigh,
                        child: const Icon(Icons.catching_pokemon, size: 20, color: AppTheme.outline),
                      ),
                    ),
                  ),
                ),
              );
            }),

            // Poké Ball (player)
            Positioned(
              left: (_ballX * w - 28).clamp(0, w - 56),
              top: (_ballY * h - 28).clamp(0, h - 56),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.45, 0.55, 1.0],
                    colors: [
                      Colors.red,
                      Colors.red,
                      Colors.white,
                      Colors.white,
                    ],
                  ),
                  border: Border.all(color: Colors.black87, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.4),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.black87, width: 3),
                    ),
                  ),
                ),
              ),
            ),

            // Level indicator
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Level $_level',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FallingCard {
  double x;
  double y;
  final String name;
  final String imgUrl;
  final bool isGolden;
  final bool isBomb;

  _FallingCard({
    required this.x,
    required this.y,
    required this.name,
    required this.imgUrl,
    this.isGolden = false,
    this.isBomb = false,
  });
}

// ─── TAB 2: QUIZ GAME ──────────────────────────────────────
class _QuizGame extends StatefulWidget {
  const _QuizGame();

  @override
  State<_QuizGame> createState() => _QuizGameState();
}

class _QuizGameState extends State<_QuizGame> {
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
      setState(() => _highScore = prefs.getInt('pokemon_game_highscore') ?? 0);
    }
  }

  Future<void> _saveHighScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    if (score > _highScore) {
      await prefs.setInt('pokemon_game_highscore', score);
      setState(() => _highScore = score);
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
      final correctPokemon = list[_random.nextInt(list.length)];
      final name = correctPokemon.name[0].toUpperCase() + correctPokemon.name.substring(1);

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
          'sprite': correctPokemon.bestArtwork,
        };
        _options = optionsList;
        _isLoading = false;
      });
    } else {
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
        _score = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Scores
          Row(
            children: [
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.stars, color: AppTheme.secondaryFixed, size: 20),
                      const SizedBox(width: 6),
                      Text('Score: $_score', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.emoji_events, color: AppTheme.tertiary, size: 20),
                      const SizedBox(width: 6),
                      Text('Best: $_highScore', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Silhouette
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
                      height: 180,
                      width: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [AppTheme.primary.withValues(alpha: 0.2), Colors.transparent],
                        ),
                      ),
                      child: CachedNetworkImage(
                        imageUrl: _currentQuestion['sprite'],
                        color: _isAnswered ? null : Colors.black87,
                        colorBlendMode: _isAnswered ? null : BlendMode.srcIn,
                        placeholder: (_, __) => const CircularProgressIndicator(),
                        errorWidget: (_, __, ___) => const Icon(Icons.help_outline, size: 80, color: Colors.grey),
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_isAnswered)
                      Text(
                        _currentQuestion['name'].toString().toUpperCase(),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _isCorrect ? Colors.greenAccent : Colors.redAccent,
                          letterSpacing: 2,
                        ),
                      )
                    else
                      const Text('?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white60)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Options
          ...(_options).map((option) {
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
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => _checkAnswer(option),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: buttonColor,
                    side: borderSide,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    option,
                    style: TextStyle(
                      fontSize: 16,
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
          }),

          if (_isAnswered)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _generateQuestion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.tertiaryContainer,
                    foregroundColor: Colors.white,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('NEXT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
