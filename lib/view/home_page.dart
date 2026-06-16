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
import 'package:pokedexapp/controllers/currency_controller.dart';
import 'package:pokedexapp/controllers/event_controller.dart';
import 'package:pokedexapp/models/pokemon_model.dart';
import 'package:pokedexapp/routes/app_routes.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _chartController;
  late Animation<double> _chartAnimation;
  String _selectedCurrency = 'USD';

  // Top Cards: collection cards with refreshed prices
  List<PokemonModel> _collectionTopCards = [];
  bool _isLoadingCollectionPrices = false;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _chartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _chartAnimation = CurvedAnimation(
      parent: _chartController,
      curve: Curves.easeOut,
    );

    _fadeController.forward();
    _chartController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthController>();
      final pokemonCtrl = context.read<PokemonController>();
      final collectionCtrl = context.read<CollectionController>();
      final sensorCtrl = context.read<SensorController>();
      final currencyCtrl = context.read<CurrencyController>();

      if (auth.currentUser != null) {
        collectionCtrl.setUsername(auth.currentUser!.username);
      }
      if (pokemonCtrl.pokemonList.isEmpty) {
        pokemonCtrl.loadPokemon();
      }

      // Load top gainers from API
      pokemonCtrl.loadTopGainers();

      // Refresh collection card prices from API
      _refreshCollectionPrices();

      // Fetch realtime exchange rates
      currencyCtrl.fetchRates();

      // Shake to refresh
      sensorCtrl.onShake = () {
        pokemonCtrl.loadPokemon();
        _refreshCollectionPrices();
      };
      sensorCtrl.startAccelerometer();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _chartController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF131313),
                  Color(0xFF16151B),
                  Color(0xFF131313),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopAppBar(),
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: RefreshIndicator(
                      onRefresh: () async {
                        await context.read<PokemonController>().loadPokemon();
                        context.read<PokemonController>().loadTopGainers();
                        _refreshCollectionPrices();
                      },
                      color: AppTheme.primary,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildPortfolioSummary(),
                            const SizedBox(height: 16),
                            _buildQuickActions(),
                            const SizedBox(height: 16),
                            _buildBentoStats(),
                            const SizedBox(height: 20),
                            _buildUpcomingEvents(),
                            const SizedBox(height: 20),
                            _buildRecentlyAdded(),
                            const SizedBox(height: 20),
                            _buildTopGainers(),
                            const SizedBox(height: 20),
                            _buildGameCenter(),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
  }

  // ─── TOP APP BAR ──────────────────────────────────────────
  Widget _buildTopAppBar() {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.surface.withValues(alpha: 0.4),
            border: Border(
              bottom: BorderSide(
                color: AppTheme.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: ClipOval(
                    child: auth.currentUser?.profileImagePath != null
                        ? Image.file(
                            File(auth.currentUser!.profileImagePath!),
                            fit: BoxFit.cover,
                          )
                        : Container(
                            color: AppTheme.surfaceContainerHigh,
                            child: const Icon(
                              Icons.person,
                              color: AppTheme.primary,
                              size: 22,
                            ),
                          ),
                  ),
                ),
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
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {},
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.notifications_outlined,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── PORTFOLIO SUMMARY ────────────────────────────────────
  Widget _buildPortfolioSummary() {
    return Consumer2<CollectionController, CurrencyController>(
      builder: (context, collection, currency, _) {
        // Portfolio value from actual collection market prices
        final baseValue = collection.totalValue;
        final convertedValue = currency.convertAmount(baseValue, 'USD', _selectedCurrency);
        final symbol = currency.currencySymbols[_selectedCurrency] ?? '\$';
        final changePercent = collection.totalCount > 0 ? 5.2 : 0.0;

        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Left: Net Worth info
                Expanded(
                  flex: 7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NET WORTH',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 2,
                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$symbol${_formatNumber(convertedValue)}',
                                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                      color: AppTheme.onSurface,
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (changePercent > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.tertiaryContainer.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.trending_up,
                                    size: 14,
                                    color: AppTheme.tertiary,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '+${changePercent.toStringAsFixed(1)}%',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.tertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Currency selector
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainer,
                          border: Border.all(
                            color: AppTheme.outlineVariant.withValues(alpha: 0.3),
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCurrency,
                            isDense: true,
                            dropdownColor: AppTheme.surfaceContainerHigh,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                              color: AppTheme.onSurfaceVariant,
                            ),
                            icon: const Icon(
                              Icons.expand_more,
                              size: 16,
                              color: AppTheme.onSurfaceVariant,
                            ),
                            items: currency.currencySymbols.keys
                                .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _selectedCurrency = v);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Right: Sparkline Chart
                Expanded(
                  flex: 5,
                  child: SizedBox(
                    height: 80,
                    child: AnimatedBuilder(
                      animation: _chartAnimation,
                      builder: (context, _) {
                        return CustomPaint(
                          size: const Size(double.infinity, 80),
                          painter: _SparklinePainter(
                            progress: _chartAnimation.value,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  String _formatNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(2)}M';
    } else if (value >= 1000) {
      return value.toStringAsFixed(2).replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
          );
    }
    return value.toStringAsFixed(2);
  }

  // ─── QUICK ACTIONS ────────────────────────────────────────
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'QUICK ACTIONS',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            letterSpacing: 2,
            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.photo_camera,
                label: 'Scan',
                color: AppTheme.primary,
                onTap: () => Navigator.pushNamed(context, AppRoutes.scan),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.map,
                label: 'Peta',
                color: AppTheme.tertiary,
                onTap: () => Navigator.pushNamed(context, AppRoutes.map),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.emoji_events,
                label: 'Event',
                color: Colors.orangeAccent,
                onTap: () => Navigator.pushNamed(context, AppRoutes.events),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionCard(
                icon: Icons.sports_esports,
                label: 'Game',
                color: AppTheme.secondaryFixedDim,
                onTap: () => Navigator.pushNamed(context, AppRoutes.miniGame),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          borderColor: color.withValues(alpha: 0.2),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.1),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── BENTO STATS GRID ─────────────────────────────────────
  Widget _buildBentoStats() {
    return Consumer<CollectionController>(
      builder: (context, collection, _) {
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.6,
          children: [
            _buildStatTile(
              icon: Icons.layers,
              iconColor: AppTheme.primary,
              label: 'TOTAL',
              value: '${collection.totalCount}',
            ),
            _buildStatTile(
              icon: Icons.star,
              iconColor: AppTheme.tertiary,
              label: 'FAVORIT',
              value: '${collection.favoriteCount}',
            ),
            _buildStatTile(
              icon: Icons.workspace_premium,
              iconColor: AppTheme.secondaryFixedDim,
              label: 'TIPE',
              value: '${collection.collectionTypes.length}',
            ),
            _buildStatTile(
              icon: Icons.history,
              iconColor: AppTheme.primary,
              label: 'TERBARU',
              value: '${collection.getRecentlyAdded(30).length}',
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatTile({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        border: Border.all(
          color: AppTheme.outlineVariant.withValues(alpha: 0.3),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1,
                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── REFRESH COLLECTION PRICES ─────────────────────────────
  Future<void> _refreshCollectionPrices() async {
    final collectionCtrl = context.read<CollectionController>();
    final pokemonCtrl = context.read<PokemonController>();

    if (collectionCtrl.collection.isEmpty) {
      setState(() => _collectionTopCards = []);
      return;
    }

    setState(() => _isLoadingCollectionPrices = true);

    try {
      final cardIds = collectionCtrl.collection.map((c) => c.cardId).toList();
      final refreshed = await pokemonCtrl.refreshCollectionPrices(cardIds);
      if (mounted) {
        setState(() {
          _collectionTopCards = refreshed;
          _isLoadingCollectionPrices = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingCollectionPrices = false);
      }
    }
  }

  // ─── RECENTLY ADDED CAROUSEL ──────────────────────────────
  Widget _buildRecentlyAdded() {
    return Consumer<CollectionController>(
      builder: (context, collection, _) {
        final recentItems = collection.getRecentlyAdded(10);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recently Added',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                if (recentItems.isNotEmpty)
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, AppRoutes.collection),
                    child: const Text(
                      'VIEW ALL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (recentItems.isEmpty)
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer,
                  border: Border.all(
                    color: AppTheme.outlineVariant.withValues(alpha: 0.2),
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.style_outlined,
                        size: 40,
                        color: AppTheme.onSurfaceVariant.withValues(alpha: 0.3),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Belum ada kartu di koleksi',
                        style: TextStyle(
                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Cari & tambahkan kartu dari Search',
                        style: TextStyle(
                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.35),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SizedBox(
                height: 210,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recentItems.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final item = recentItems[index];
                    return _buildCardItem(
                      name: item.name,
                      imageUrl: item.imageUrl,
                      badge: item.isFavorite ? '★ FAV' : (item.rarity ?? ''),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.detail,
                        arguments: item.cardId,
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCardItem({
    required String name,
    required String imageUrl,
    required String badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 140,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card image
            Container(
              height: 170,
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (_, _) => Container(
                        color: AppTheme.surfaceContainerHigh,
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                      errorWidget: (_, _, _) => const Center(
                        child: Icon(Icons.image_not_supported, color: AppTheme.outline),
                      ),
                    ),
                  ),
                  if (badge.isNotEmpty)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryFixedDim,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.onSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TOP GAINERS / PRICE INCREASE ──────────────────────────
  Widget _buildTopGainers() {
    return Consumer2<CollectionController, PokemonController>(
      builder: (context, collection, pokemonCtrl, _) {
        // Determine data source: collection cards with refreshed prices, or API top cards
        final hasCollection = collection.collection.isNotEmpty;
        final bool isLoading = hasCollection
            ? _isLoadingCollectionPrices
            : pokemonCtrl.isLoadingTopGainers;

        List<PokemonModel> displayList;
        if (hasCollection) {
          // Use collection cards with refreshed realtime prices, sorted by highest price
          displayList = _collectionTopCards.take(5).toList();
        } else {
          // Use API top cards by highest price
          displayList = pokemonCtrl.topGainers.take(5).toList();
        }

        final String badgeText = hasCollection ? 'MY COLLECTION' : 'TRENDING';
        final Color badgeColor = hasCollection ? AppTheme.tertiary : AppTheme.primary;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Top Cards',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.1),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.3),
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.trending_up,
                        size: 10,
                        color: badgeColor,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: badgeColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isLoading && displayList.isEmpty)
              ...List.generate(3, (_) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ),
              ))
            else if (displayList.isEmpty)
              Container(
                height: 100,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainer,
                  border: Border.all(
                    color: AppTheme.outlineVariant.withValues(alpha: 0.2),
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    'Memuat data harga...',
                    style: TextStyle(
                      color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                      fontSize: 13,
                    ),
                  ),
                ),
              )
            else
              ...displayList.asMap().entries.map((entry) {
                final index = entry.key;
                final pokemon = entry.value;
                // Calculate price gain indicator
                final priceGain = pokemon.bestPrice > 0 && pokemon.lowPrice != null && pokemon.lowPrice! > 0
                    ? ((pokemon.bestPrice - pokemon.lowPrice!) / pokemon.lowPrice! * 100)
                    : 0.0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.detail,
                        arguments: pokemon.id,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainer,
                          border: Border.all(
                            color: index == 0
                                ? AppTheme.tertiary.withValues(alpha: 0.3)
                                : AppTheme.outlineVariant.withValues(alpha: 0.3),
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            // Rank number
                            SizedBox(
                              width: 24,
                              child: Text(
                                '${index + 1}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: index < 3
                                      ? AppTheme.tertiary
                                      : AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Thumbnail
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceVariant,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: CachedNetworkImage(
                                  imageUrl: pokemon.bestArtwork,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => const SizedBox.shrink(),
                                  errorWidget: (_, __, ___) => const Icon(
                                    Icons.catching_pokemon,
                                    color: AppTheme.outline,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Name & rarity
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pokemon.displayName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    pokemon.rarity ?? pokemon.types.join(' · ').toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.5,
                                      color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            // Price & gain
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  pokemon.priceDisplay,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                if (priceGain > 0)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.arrow_drop_up,
                                        size: 16,
                                        color: AppTheme.tertiary,
                                      ),
                                      Text(
                                        '+${priceGain.toStringAsFixed(1)}%',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.tertiary,
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.remove,
                                        size: 12,
                                        color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        pokemon.setName,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            // View All button
            Center(
              child: TextButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
                child: const Text(
                  'Lihat Semua Kartu →',
                  style: TextStyle(
                    color: AppTheme.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── UPCOMING EVENTS ─────────────────────────────────────
  Widget _buildUpcomingEvents() {
    return Consumer<EventController>(
      builder: (context, eventCtrl, _) {
        final upcomingEvents = eventCtrl.getUpcomingEvents().take(3).toList();
        if (upcomingEvents.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Upcoming Events',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.events),
                  child: const Text(
                    'VIEW ALL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...upcomingEvents.map((event) {
              final timeRemaining = EventController.getTimeRemaining(event.timeUntil);
              final localTime = EventController.formatEventTimeLocal(event.dateTimeUtc);
              final hasReminder = eventCtrl.hasReminder(event.id);

              Color categoryColor;
              switch (event.category) {
                case 'tournament':
                  categoryColor = Colors.orangeAccent;
                  break;
                case 'official':
                  categoryColor = AppTheme.primary;
                  break;
                default:
                  categoryColor = AppTheme.tertiary;
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.events),
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      borderColor: categoryColor.withValues(alpha: 0.2),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: categoryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                event.categoryIcon,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  event.title,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  localTime,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                timeRemaining,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: event.timeUntil.inDays <= 7
                                      ? Colors.orangeAccent
                                      : AppTheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              GestureDetector(
                                onTap: () => eventCtrl.toggleReminder(event),
                                child: Icon(
                                  hasReminder ? Icons.notifications_active : Icons.notification_add_outlined,
                                  size: 18,
                                  color: hasReminder ? AppTheme.tertiary : AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  // ─── GAME CENTER ──────────────────────────────────────────
  Widget _buildGameCenter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Game Center',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.tertiary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'NEW',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                  color: AppTheme.tertiary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(16),
          borderColor: AppTheme.primary.withValues(alpha: 0.2),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.quiz,
                  color: AppTheme.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Guess the Card',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tebak Pokémon & Menangkan!',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                        color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.miniGame),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: AppTheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'PLAY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── SPARKLINE CHART PAINTER ──────────────────────────────
class _SparklinePainter extends CustomPainter {
  final double progress;

  _SparklinePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[
      Offset(0, size.height * 0.8),
      Offset(size.width * 0.12, size.height * 0.75),
      Offset(size.width * 0.2, size.height * 0.4),
      Offset(size.width * 0.32, size.height * 0.55),
      Offset(size.width * 0.45, size.height * 0.35),
      Offset(size.width * 0.55, size.height * 0.2),
      Offset(size.width * 0.68, size.height * 0.3),
      Offset(size.width * 0.75, size.height * 0.45),
      Offset(size.width * 0.88, size.height * 0.25),
      Offset(size.width, size.height * 0.1),
    ];

    // Only draw up to 'progress' portion of the line
    final visibleCount = (points.length * progress).ceil().clamp(0, points.length);
    if (visibleCount < 2) return;

    final visiblePoints = points.sublist(0, visibleCount);

    // Gradient fill under the line
    final fillPath = Path()..moveTo(visiblePoints.first.dx, size.height);
    for (final p in visiblePoints) {
      fillPath.lineTo(p.dx, p.dy);
    }
    fillPath.lineTo(visiblePoints.last.dx, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF00DCE5).withValues(alpha: 0.15),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    // Draw the line
    final linePaint = Paint()
      ..color = const Color(0xFF00DCE5)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final linePath = Path()..moveTo(visiblePoints.first.dx, visiblePoints.first.dy);
    for (int i = 1; i < visiblePoints.length; i++) {
      final prev = visiblePoints[i - 1];
      final curr = visiblePoints[i];
      final cpX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(cpX, prev.dy, cpX, curr.dy, curr.dx, curr.dy);
    }

    canvas.drawPath(linePath, linePaint);

    // Glow dot at the end
    if (progress >= 0.9) {
      final lastPt = visiblePoints.last;
      canvas.drawCircle(
        lastPt,
        4,
        Paint()
          ..color = const Color(0xFF00DCE5).withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        lastPt,
        3,
        Paint()..color = const Color(0xFF00DCE5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}