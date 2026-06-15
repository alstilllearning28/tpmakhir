import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/view/widgets/bottom_nav_bar.dart';
import 'package:pokedexapp/controllers/pokemon_controller.dart';
import 'package:pokedexapp/models/pokemon_model.dart';
import 'package:pokedexapp/routes/app_routes.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchController = TextEditingController();
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Fire', 'Water', 'Grass', 'Lightning', 'Psychic', 'Fighting', 'Darkness', 'Metal', 'Dragon', 'Colorless'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = context.read<PokemonController>();
      if (ctrl.pokemonList.isEmpty) ctrl.loadPokemon();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildFilterChips(),
            Expanded(child: _buildResults()),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 2),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.4),
        border: Border(bottom: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3))),
      ),
      child: Row(
        children: [
          Text('Pokédex', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppTheme.primary, fontWeight: FontWeight.w700)),
          const Spacer(),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_outlined, color: AppTheme.primary)),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: AppTheme.onSurface, fontSize: 16),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search, color: AppTheme.outline),
          suffixIcon: IconButton(
            icon: const Icon(Icons.document_scanner, color: AppTheme.primary),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.scan),
          ),
          hintText: 'Search TCG cards by name...',
          filled: true,
          fillColor: AppTheme.surfaceContainerLow,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppTheme.outlineVariant),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onChanged: (value) {
          if (value.length >= 2) {
            context.read<PokemonController>().search(value);
          } else if (value.isEmpty) {
            context.read<PokemonController>().clearSearch();
          }
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = filter == _selectedFilter;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = filter),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: isSelected ? null : Border.all(color: AppTheme.outlineVariant),
              ),
              child: Text(
                filter,
                style: TextStyle(
                  color: isSelected ? AppTheme.onPrimary : AppTheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildResults() {
    return Consumer<PokemonController>(
      builder: (context, ctrl, _) {
        if (ctrl.isSearching) {
          return const Center(child: CircularProgressIndicator());
        }

        final list = _searchController.text.isNotEmpty ? ctrl.searchResults : ctrl.pokemonList;
        final filteredList = _selectedFilter == 'All'
            ? list
            : list.where((p) => p.types.any((t) => t.toLowerCase() == _selectedFilter.toLowerCase())).toList();

        if (filteredList.isEmpty && !ctrl.isLoading) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, size: 64, color: AppTheme.outlineVariant),
                const SizedBox(height: 16),
                Text('Tidak ditemukan', style: TextStyle(color: AppTheme.onSurfaceVariant)),
              ],
            ),
          );
        }

        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification is ScrollEndNotification &&
                notification.metrics.pixels >= notification.metrics.maxScrollExtent - 200 &&
                _searchController.text.isEmpty) {
              ctrl.loadMore();
            }
            return false;
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: filteredList.length + (ctrl.isLoading ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index >= filteredList.length) {
                return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2)));
              }
              return _buildCardTile(filteredList[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildCardTile(PokemonModel card) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.detail, arguments: card.id),
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Card thumbnail (TCG card aspect ratio)
            Container(
              width: 60,
              height: 84,
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: card.imageSmall,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => const Center(
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary)),
                  ),
                  errorWidget: (_, _, _) => const Icon(Icons.style, color: AppTheme.outline, size: 24),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(card.displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    '${card.setName} · ${card.paddedId}',
                    style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      if (card.rarity != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.secondaryFixedDim.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            card.rarity!,
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: AppTheme.secondaryFixedDim),
                          ),
                        ),
                      ...card.types.map((t) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(t.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w500, letterSpacing: 0.5)),
                      )),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (card.hp != null)
                  Text('HP ${card.hp}', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  card.priceDisplay,
                  style: TextStyle(color: AppTheme.tertiary, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}