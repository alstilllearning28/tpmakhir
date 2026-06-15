import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/view/widgets/bottom_nav_bar.dart';
import 'package:pokedexapp/controllers/auth_controller.dart';
import 'package:pokedexapp/controllers/collection_controller.dart';
import 'package:pokedexapp/routes/app_routes.dart';

class CollectionPage extends StatelessWidget {
  const CollectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: Consumer<CollectionController>(
                builder: (context, ctrl, _) {
                  return RefreshIndicator(
                    onRefresh: () async => ctrl.loadCollection(),
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: _buildPortfolioSummary(context, ctrl)),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: ctrl.collection.isEmpty
                              ? SliverToBoxAdapter(child: _buildEmptyState(context))
                              : SliverGrid(
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.65,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) => _buildCardItem(context, ctrl, index),
                                    childCount: ctrl.collection.length,
                                  ),
                                ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 100)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: AppTheme.onPrimary,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
        child: const Icon(Icons.add, size: 32),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.4),
        border: Border(bottom: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3))),
      ),
      child: Row(
        children: [
          Consumer<AuthController>(
            builder: (context, auth, _) => CircleAvatar(
              radius: 20,
              backgroundColor: AppTheme.surfaceContainerHigh,
              child: const Icon(Icons.person, color: AppTheme.primary),
            ),
          ),
          const SizedBox(width: 12),
          Text('Pokedex', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppTheme.primary, fontWeight: FontWeight.w700)),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.currency),
            icon: const Icon(Icons.payments_outlined, color: AppTheme.primary),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_outlined, color: AppTheme.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioSummary(BuildContext context, CollectionController ctrl) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TOTAL KOLEKSI', style: TextStyle(fontSize: 12, letterSpacing: 2, color: AppTheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Text(
              '${ctrl.totalCount} Pokémon',
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -1),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.favorite, size: 16, color: AppTheme.tertiary),
                const SizedBox(width: 4),
                Text('${ctrl.favoriteCount} favorit', style: const TextStyle(color: AppTheme.tertiary, fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('${ctrl.collectionTypes.length} tipe unik', style: TextStyle(color: AppTheme.onSurfaceVariant)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.catching_pokemon, size: 80, color: AppTheme.outlineVariant),
            const SizedBox(height: 16),
            Text('Belum ada Pokémon', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Text('Mulai cari dan tambahkan Pokémon!', style: TextStyle(color: AppTheme.outline)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
              icon: const Icon(Icons.search),
              label: const Text('Cari Pokémon'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardItem(BuildContext context, CollectionController ctrl, int index) {
    final item = ctrl.collection[index];
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.detail, arguments: item.pokemonId),
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    child: SizedBox(
                      width: double.infinity,
                      child: CachedNetworkImage(
                        imageUrl: item.imageUrl,
                        fit: BoxFit.contain,
                        placeholder: (_, _) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                    ),
                  ),
                  if (item.types.isNotEmpty)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _getTypeColor(item.types.first),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.types.first.toUpperCase(),
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: GestureDetector(
                      onTap: () => ctrl.toggleFavorite(item.pokemonId),
                      child: Icon(
                        item.isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: item.isFavorite ? Colors.redAccent : AppTheme.outline,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    item.types.join(', '),
                    style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor(String type) {
    final colors = {
      'fire': Colors.deepOrange,
      'water': Colors.blue,
      'grass': Colors.green,
      'electric': Colors.amber,
      'psychic': Colors.purple,
      'ice': Colors.cyan,
      'dragon': Colors.indigo,
      'dark': Colors.brown,
      'fairy': Colors.pink,
      'normal': Colors.grey,
      'fighting': Colors.red,
      'flying': Colors.lightBlue,
      'poison': Colors.deepPurple,
      'ground': Colors.orange,
      'rock': Colors.brown,
      'bug': Colors.lightGreen,
      'ghost': Colors.deepPurple,
      'steel': Colors.blueGrey,
    };
    return colors[type.toLowerCase()] ?? Colors.grey;
  }
}