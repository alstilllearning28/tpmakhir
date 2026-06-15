import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/view/widgets/bottom_nav_bar.dart';
import 'package:pokedexapp/controllers/auth_controller.dart';
import 'package:pokedexapp/controllers/pokemon_controller.dart';
import 'package:pokedexapp/controllers/collection_controller.dart';
import 'package:pokedexapp/controllers/sensor_controller.dart';
import 'package:pokedexapp/routes/app_routes.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final pokemonCtrl = context.read<PokemonController>();
      final collectionCtrl = context.read<CollectionController>();
      final sensorCtrl = context.read<SensorController>();

      if (auth.currentUser != null) {
        collectionCtrl.setUsername(auth.currentUser!.username);
      }
      if (pokemonCtrl.pokemonList.isEmpty) {
        pokemonCtrl.loadPokemon();
      }

      // Shake to refresh
      sensorCtrl.onShake = () {
        pokemonCtrl.loadPokemon();
      };
      sensorCtrl.startAccelerometer();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await context.read<PokemonController>().loadPokemon();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildQuickActions(),
                      const SizedBox(height: 24),
                      _buildPokemonList(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }

  Widget _buildAppBar() {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.surfaceContainerHigh,
                backgroundImage: auth.currentUser?.profileImagePath != null
                    ? FileImage(File(auth.currentUser!.profileImagePath!))
                    : null,
                child: auth.currentUser?.profileImagePath == null
                    ? const Icon(Icons.person, color: AppTheme.primary)
                    : null,
              ),
              const SizedBox(width: 12),
              Text(
                'Pokédex',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications_outlined, color: AppTheme.primary),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildActionButton(Icons.search, 'Search', AppTheme.primary, () => Navigator.pushNamed(context, AppRoutes.search))),
            const SizedBox(width: 12),
            Expanded(child: _buildActionButton(Icons.photo_camera, 'Scan', AppTheme.tertiary, () => Navigator.pushNamed(context, AppRoutes.scan))),
            const SizedBox(width: 12),
            Expanded(child: _buildActionButton(Icons.map, 'Map', AppTheme.secondaryFixedDim, () => Navigator.pushNamed(context, AppRoutes.map))),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 16),
        borderColor: color.withValues(alpha: 0.2),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildPokemonList() {
    return Consumer<PokemonController>(
      builder: (context, ctrl, _) {
        if (ctrl.isLoading && ctrl.pokemonList.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('All Pokémon', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ctrl.pokemonList.length + (ctrl.hasMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == ctrl.pokemonList.length) {
                  return Center(
                    child: TextButton(
                      onPressed: ctrl.loadMore,
                      child: const Text('Load More'),
                    ),
                  );
                }
                final pokemon = ctrl.pokemonList[index];
                return GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.detail, arguments: pokemon.id),
                  child: GlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CachedNetworkImage(imageUrl: pokemon.bestArtwork, width: 60, height: 60),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(pokemon.displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              Text(pokemon.paddedId, style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12)),
                            ],
                          ),
                        ),
                        Row(
                          children: pokemon.types.map((t) => Container(
                            margin: const EdgeInsets.only(left: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: AppTheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                            child: Text(t, style: TextStyle(fontSize: 10, color: AppTheme.onPrimaryContainer)),
                          )).toList(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}