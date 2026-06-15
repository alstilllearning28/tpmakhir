import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/controllers/pokemon_controller.dart';
import 'package:pokedexapp/controllers/collection_controller.dart';
import 'package:pokedexapp/controllers/sensor_controller.dart';
import 'package:pokedexapp/services/ai_service.dart';
import 'package:pokedexapp/models/pokemon_model.dart';

class DetailCardPage extends StatefulWidget {
  final int pokemonId;

  const DetailCardPage({super.key, required this.pokemonId});

  @override
  State<DetailCardPage> createState() => _DetailCardPageState();
}

class _DetailCardPageState extends State<DetailCardPage> {
  String _aiInfo = '';
  bool _aiLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PokemonController>().getPokemonDetail(widget.pokemonId);
      context.read<SensorController>().startGyroscope();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer2<PokemonController, SensorController>(
        builder: (context, ctrl, sensor, _) {
          if (ctrl.isLoading || ctrl.selectedPokemon == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final pokemon = ctrl.selectedPokemon!;
          return CustomScrollView(
            slivers: [
              _buildAppBar(pokemon, sensor),
              SliverToBoxAdapter(child: _buildContent(pokemon, sensor)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAppBar(PokemonModel pokemon, SensorController sensor) {
    return SliverAppBar(
      expandedHeight: 350,
      pinned: true,
      backgroundColor: AppTheme.surface,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.surface.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back, color: AppTheme.onSurface),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(icon: const Icon(Icons.share, color: AppTheme.onSurface), onPressed: () {}),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Transform(
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateX(sensor.gyroY * 0.02)
            ..rotateY(sensor.gyroX * 0.02),
          alignment: Alignment.center,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.primary.withValues(alpha: 0.15),
                      AppTheme.background,
                    ],
                  ),
                ),
              ),
              Center(
                child: Hero(
                  tag: 'pokemon_${pokemon.id}',
                  child: CachedNetworkImage(
                    imageUrl: pokemon.bestArtwork,
                    height: 250,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              if (pokemon.types.isNotEmpty)
                Positioned(
                  top: 100,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      pokemon.types.first.toUpperCase(),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.black),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(PokemonModel pokemon, SensorController sensor) {
    final collectionCtrl = context.read<CollectionController>();
    final isCollected = collectionCtrl.isInCollection(pokemon.id);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isCollected
                      ? null
                      : () {
                          collectionCtrl.addPokemon(pokemon);
                          setState(() {});
                        },
                  icon: Icon(isCollected ? Icons.check_circle : Icons.add_circle),
                  label: Text(isCollected ? 'Sudah Ada' : 'Tambah Koleksi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCollected ? AppTheme.tertiaryContainer : AppTheme.primary,
                    foregroundColor: isCollected ? AppTheme.onTertiaryContainer : AppTheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pokemon.displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                        Text(pokemon.paddedId, style: TextStyle(color: AppTheme.onSurfaceVariant)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Total Stats', style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant)),
                        Text('${pokemon.totalStats}', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                _buildStatRow('HP', pokemon.hp, 255, AppTheme.tertiary),
                _buildStatRow('Attack', pokemon.attack, 255, Colors.redAccent),
                _buildStatRow('Defense', pokemon.defense, 255, Colors.blueAccent),
                _buildStatRow('Sp. Atk', pokemon.specialAttack, 255, Colors.purpleAccent),
                _buildStatRow('Sp. Def', pokemon.specialDefense, 255, Colors.greenAccent),
                _buildStatRow('Speed', pokemon.speed, 255, Colors.orangeAccent),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Detail', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                _buildInfoRow('Types', pokemon.types.join(', ')),
                _buildInfoRow('Height', '${pokemon.height} m'),
                _buildInfoRow('Weight', '${pokemon.weight} kg'),
                _buildInfoRow('Abilities', pokemon.abilities.join(', ')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    const Text('AI Pokédex', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    if (_aiLoading) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_aiInfo.isEmpty)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _loadAiInfo,
                      icon: const Icon(Icons.psychology),
                      label: const Text('Generate AI Info'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppTheme.primary),
                    ),
                  )
                else
                  Text(_aiInfo, style: TextStyle(color: AppTheme.onSurfaceVariant, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, int value, int max, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 70, child: Text(label, style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13))),
          SizedBox(width: 40, child: Text('$value', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value / max,
                backgroundColor: AppTheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: AppTheme.onSurfaceVariant)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Future<void> _loadAiInfo() async {
    final pokemon = context.read<PokemonController>().selectedPokemon;
    if (pokemon == null) return;

    setState(() => _aiLoading = true);
    final info = await AiService.generatePokemonInfo(pokemon.name);
    if (mounted) setState(() { _aiInfo = info; _aiLoading = false; });
  }
}