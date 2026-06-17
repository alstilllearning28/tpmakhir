import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/controllers/pokemon_controller.dart';
import 'package:pokedexapp/controllers/collection_controller.dart';
import 'package:pokedexapp/controllers/sensor_controller.dart';
import 'package:pokedexapp/controllers/auth_controller.dart';
import 'package:pokedexapp/models/pokemon_model.dart';
import 'package:pokedexapp/models/graded_card_model.dart';
import 'package:pokedexapp/services/database_service.dart';

class DetailCardPage extends StatefulWidget {
  final String cardId;

  const DetailCardPage({super.key, required this.cardId});

  @override
  State<DetailCardPage> createState() => _DetailCardPageState();
}

class _DetailCardPageState extends State<DetailCardPage>
    with SingleTickerProviderStateMixin {
  // Price chart mode
  int _priceMode = 0; // 0 = RAW, 1 = GRADED
  String _selectedVendor = 'PSA';
  double _selectedGrade = 10;

  // Graded card form
  String _formVendor = 'PSA';
  String _formVariant = ''; // set dynamically from card's available variants
  double _formGrade = 10;

  // Graded cards list
  List<GradedCardModel> _gradedCards = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PokemonController>().getPokemonDetail(widget.cardId);
      context.read<SensorController>().startGyroscope();
      _loadGradedCards();
    });
  }

  Future<void> _loadGradedCards() async {
    try {
      final auth = context.read<AuthController>();
      final username = auth.currentUser?.username ?? '';
      final cards =
          await DatabaseService.getGradedCards(username, widget.cardId);
      if (mounted) {
        setState(() {
          _gradedCards = cards;
        });
      }
    } catch (_) {
      // Silently fail — graded cards are optional
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer2<PokemonController, SensorController>(
        builder: (context, ctrl, sensor, _) {
          if (ctrl.isLoading || ctrl.selectedPokemon == null) {
            return Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF131313), Color(0xFF16151B)],
                ),
              ),
              child: const Center(
                child:
                    CircularProgressIndicator(color: AppTheme.primary),
              ),
            );
          }
          final card = ctrl.selectedPokemon!;
          return CustomScrollView(
            slivers: [
              _buildAppBar(card, sensor),
              SliverToBoxAdapter(child: _buildContent(card)),
            ],
          );
        },
      ),
    );
  }

  // ─── APP BAR ──────────────────────────────────────────────
  Widget _buildAppBar(PokemonModel card, SensorController sensor) {
    return SliverAppBar(
      expandedHeight: 400,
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
        IconButton(
            icon: const Icon(Icons.share, color: AppTheme.onSurface),
            onPressed: () {}),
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
                  tag: 'card_${card.id}',
                  child: CachedNetworkImage(
                    imageUrl: card.imageLarge.isNotEmpty
                        ? card.imageLarge
                        : card.imageSmall,
                    height: 320,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              if (card.rarity != null)
                Positioned(
                  top: 100,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      card.rarity!.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.black),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── CONTENT ──────────────────────────────────────────────
  Widget _buildContent(PokemonModel card) {
    final collectionCtrl = context.read<CollectionController>();
    final isCollected = collectionCtrl.isInCollection(card.id);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Add to collection button
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isCollected
                      ? null
                      : () {
                          collectionCtrl.addPokemon(card);
                          setState(() {});
                        },
                  icon: Icon(isCollected
                      ? Icons.check_circle
                      : Icons.add_circle),
                  label:
                      Text(isCollected ? 'Sudah Ada' : 'Tambah Koleksi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCollected
                        ? AppTheme.tertiaryContainer
                        : AppTheme.primary,
                    foregroundColor: isCollected
                        ? AppTheme.onTertiaryContainer
                        : AppTheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Card Info
          _buildCardInfo(card),
          const SizedBox(height: 16),

          // Price Chart Section
          _buildPriceChartSection(card),
          const SizedBox(height: 16),

          // Add Graded Card
          _buildAddGradedCard(card),
          const SizedBox(height: 16),

          // My Graded Cards
          if (_gradedCards.isNotEmpty) ...[
            _buildMyGradedCards(card),
            const SizedBox(height: 16),
          ],

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // ─── CARD INFO ────────────────────────────────────────────
  Widget _buildCardInfo(PokemonModel card) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(card.name,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      '${card.setName} · ${card.paddedId}',
                      style: TextStyle(
                          color: AppTheme.onSurfaceVariant, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (card.bestPrice > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Market',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.onSurfaceVariant)),
                    Text(
                      card.priceDisplay,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
              color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          _buildInfoRow('Supertype', card.supertype),
          if (card.subtypes.isNotEmpty)
            _buildInfoRow('Subtypes', card.subtypes.join(', ')),
          if (card.hp != null) _buildInfoRow('HP', card.hp!),
          if (card.types.isNotEmpty)
            _buildInfoRow('Types', card.types.join(', ')),
          if (card.rarity != null)
            _buildInfoRow('Rarity', card.rarity!),
          if (card.artist != null)
            _buildInfoRow('Artist', card.artist!),
          _buildInfoRow('Set', card.setName),
          _buildInfoRow('Series', card.setSeries),
          if (card.evolvesFrom != null)
            _buildInfoRow('Evolves From', card.evolvesFrom!),
        ],
      ),
    );
  }

  // ─── PRICE CHART SECTION ──────────────────────────────────
  Widget _buildPriceChartSection(PokemonModel card) {
    return GlassCard(
      borderColor: AppTheme.tertiary.withValues(alpha: 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          const Row(
            children: [
              Icon(Icons.show_chart, color: AppTheme.tertiary, size: 20),
              SizedBox(width: 6),
              Text('Price History',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),

          // RAW / GRADED Slider
          _buildPriceModeSlider(),
          const SizedBox(height: 12),

          // Graded vendor + grade tabs (only in GRADED mode)
          if (_priceMode == 1) ...[
            _buildVendorTabs(),
            const SizedBox(height: 10),
            _buildGradeTabs(card),
            const SizedBox(height: 12),
          ],

          // Line Chart
          _buildLineChart(card),
        ],
      ),
    );
  }

  // ─── RAW / GRADED SLIDER ──────────────────────────────────
  Widget _buildPriceModeSlider() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          _buildModeTab('RAW', 0, Icons.style),
          _buildModeTab('GRADED', 1, Icons.verified),
        ],
      ),
    );
  }

  Widget _buildModeTab(String label, int index, IconData icon) {
    final isSelected = _priceMode == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _priceMode = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primary.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.4))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 14,
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: isSelected
                      ? AppTheme.primary
                      : AppTheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── VENDOR TABS ──────────────────────────────────────────
  Widget _buildVendorTabs() {
    final vendors = ['PSA', 'CGC', 'TAG', 'ACE'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: vendors.map((vendor) {
          final isSelected = _selectedVendor == vendor;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => setState(() => _selectedVendor = vendor),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _vendorColor(vendor).withValues(alpha: 0.15)
                      : AppTheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? _vendorColor(vendor).withValues(alpha: 0.5)
                        : AppTheme.outlineVariant
                            .withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  vendor,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: isSelected
                        ? _vendorColor(vendor)
                        : AppTheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _vendorColor(String vendor) {
    switch (vendor) {
      case 'PSA':
        return const Color(0xFFFF6B6B);
      case 'CGC':
        return const Color(0xFF4ECDC4);
      case 'TAG':
        return const Color(0xFFFFE66D);
      case 'ACE':
        return const Color(0xFFA78BFA);
      default:
        return AppTheme.primary;
    }
  }

  // ─── GRADE TABS + POPULATION ──────────────────────────────
  Widget _buildGradeTabs(PokemonModel card) {
    final grades = [10.0, 9.0, 8.0];
    return Row(
      children: grades.map((grade) {
        final isSelected = _selectedGrade == grade;
        final pop = GradedCardModel.estimatePopulation(
            card.rarity, _selectedVendor, grade);

        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedGrade = grade),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? _vendorColor(_selectedVendor)
                        .withValues(alpha: 0.12)
                    : AppTheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? _vendorColor(_selectedVendor)
                          .withValues(alpha: 0.4)
                      : AppTheme.outlineVariant
                          .withValues(alpha: 0.2),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    grade.toInt().toString(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? _vendorColor(_selectedVendor)
                          : AppTheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    GradedCardModel.gradeConditions[grade] ?? '',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.onSurfaceVariant
                          .withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline,
                            size: 10,
                            color: AppTheme.onSurfaceVariant
                                .withValues(alpha: 0.6)),
                        const SizedBox(width: 3),
                        Text(
                          _formatPopulation(pop),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.onSurfaceVariant
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _formatPopulation(int pop) {
    if (pop >= 1000) return '${(pop / 1000).toStringAsFixed(1)}K';
    return pop.toString();
  }

  // ─── LINE CHART ───────────────────────────────────────────
  Widget _buildLineChart(PokemonModel card) {
    final priceData = _generatePriceHistory(card);
    if (priceData.isEmpty) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        child: Text(
          'No price data available',
          style: TextStyle(
            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
            fontSize: 13,
          ),
        ),
      );
    }

    final maxY = priceData.map((e) => e.y).reduce(max) * 1.15;
    final minY = priceData.map((e) => e.y).reduce(min) * 0.85;
    final lineColor = _priceMode == 0
        ? AppTheme.tertiary
        : _vendorColor(_selectedVendor);

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: (maxY - minY) / 4,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppTheme.outlineVariant.withValues(alpha: 0.15),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 50,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '\$${value.toStringAsFixed(value >= 100 ? 0 : 2)}',
                    style: TextStyle(
                      fontSize: 9,
                      color: AppTheme.onSurfaceVariant
                          .withValues(alpha: 0.6),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: (priceData.length / 5).ceilToDouble().clamp(1, 10),
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= priceData.length) {
                    return const SizedBox.shrink();
                  }
                  final date = DateTime.now().subtract(
                      Duration(days: (priceData.length - 1 - idx) * 5));
                  final months = [
                    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                  ];
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${months[date.month - 1]} ${date.day}',
                      style: TextStyle(
                        fontSize: 8,
                        color: AppTheme.onSurfaceVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: (priceData.length - 1).toDouble(),
          minY: minY.clamp(0, double.infinity),
          maxY: maxY,
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) =>
                  AppTheme.surfaceContainerHigh.withValues(alpha: 0.95),
              tooltipRoundedRadius: 8,
              getTooltipItems: (spots) => spots.map((spot) {
                return LineTooltipItem(
                  '\$${spot.y.toStringAsFixed(2)}',
                  TextStyle(
                    color: lineColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: priceData,
              isCurved: true,
              curveSmoothness: 0.35,
              preventCurveOverShooting: true,
              color: lineColor,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    lineColor.withValues(alpha: 0.2),
                    lineColor.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      ),
    );
  }

  /// Get available variant display names for this card (from API data)
  List<String> _getCardVariants(PokemonModel card) {
    if (card.variantPrices.isEmpty) {
      return GradedCardModel.variants; // fallback
    }
    return card.variantPrices.keys
        .map((k) => PokemonModel.variantApiKeyToDisplay(k))
        .toList();
  }

  /// Ensure _formVariant is valid for the current card
  void _ensureValidVariant(PokemonModel card) {
    final available = _getCardVariants(card);
    if (!available.contains(_formVariant)) {
      _formVariant = available.isNotEmpty ? available.first : 'Normal';
    }
  }

  /// Generate simulated price history from API price data points
  List<FlSpot> _generatePriceHistory(PokemonModel card) {
    // Use variant-specific price when in graded mode
    final variantData = (_priceMode == 1 && _formVariant.isNotEmpty)
        ? card.getVariantPrice(_formVariant)
        : null;

    final basePrice = variantData?.bestPrice ?? card.bestPrice;
    if (basePrice <= 0) return [];

    double currentPrice = basePrice;

    // Apply graded multiplier if in graded mode
    if (_priceMode == 1) {
      currentPrice *= GradedCardModel.getPriceMultiplier(
          _selectedVendor, _selectedGrade);
    }

    final low = variantData?.low ?? card.lowPrice ?? basePrice * 0.7;
    final high = variantData?.high ?? card.highPrice ?? basePrice * 1.4;

    // Generate ~30 data points over 6 months
    final rng = Random(card.id.hashCode +
        _priceMode +
        _selectedGrade.toInt() +
        _selectedVendor.hashCode);
    final spots = <FlSpot>[];
    final count = 30;

    for (int i = 0; i < count; i++) {
      final progress = i / (count - 1);
      // Trend from low-ish to current price
      final trendPrice = low + (currentPrice - low) * progress;
      // Add noise within range
      final noise = (rng.nextDouble() - 0.5) * (high - low) * 0.25;
      final price = (trendPrice + noise).clamp(low * 0.8, high * 1.2);

      spots.add(FlSpot(i.toDouble(), price));
    }

    // Ensure last point is close to current price
    spots[spots.length - 1] = FlSpot((count - 1).toDouble(), currentPrice);

    return spots;
  }

  // ─── ADD GRADED CARD ──────────────────────────────────────
  Widget _buildAddGradedCard(PokemonModel card) {
    return GlassCard(
      borderColor: AppTheme.primary.withValues(alpha: 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.add_card, color: AppTheme.primary, size: 20),
              SizedBox(width: 6),
              Text('Add Graded Card',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),

          // Vendor dropdown
          _buildFormDropdown(
            label: 'Grading Vendor',
            value: _formVendor,
            items: GradedCardModel.vendors,
            onChanged: (v) => setState(() => _formVendor = v!),
          ),
          const SizedBox(height: 12),

          // Variant dropdown — uses actual card variants with real prices
          Builder(builder: (_) {
            _ensureValidVariant(card);
            final variants = _getCardVariants(card);
            // Build display map with prices
            final displayMap = <String, String>{};
            for (final v in variants) {
              final vPrice = card.getVariantBasePrice(v);
              displayMap[v] = vPrice > 0
                  ? '$v — \$${vPrice.toStringAsFixed(2)}'
                  : v;
            }
            return _buildFormDropdown(
              label: 'Card Variant',
              value: _formVariant,
              items: variants,
              displayMap: displayMap,
              onChanged: (v) => setState(() => _formVariant = v!),
            );
          }),
          const SizedBox(height: 12),

          // Grade / Condition dropdown
          _buildFormDropdown(
            label: 'Grade & Condition',
            value: _formGrade.toString(),
            items: GradedCardModel.gradeConditions.keys
                .map((g) => g.toString())
                .toList(),
            displayMap: GradedCardModel.gradeConditions.map(
                (k, v) => MapEntry(k.toString(), '$k — $v')),
            onChanged: (v) =>
                setState(() => _formGrade = double.parse(v!)),
          ),
          const SizedBox(height: 16),

          // Estimated graded price preview
          _buildGradedPricePreview(card),
          const SizedBox(height: 16),

          // Add button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _addGradedCard(card),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('ADD GRADED CARD'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: AppTheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormDropdown({
    required String label,
    required String value,
    required List<String> items,
    Map<String, String>? displayMap,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.5,
            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppTheme.outlineVariant.withValues(alpha: 0.3),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: AppTheme.surfaceContainerHigh,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.onSurface),
              icon: const Icon(Icons.expand_more,
                  color: AppTheme.onSurfaceVariant, size: 20),
              items: items
                  .map((item) => DropdownMenuItem(
                        value: item,
                        child: Text(displayMap?[item] ?? item),
                      ))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGradedPricePreview(PokemonModel card) {
    // Use variant-specific base price from API
    final variantBase = card.getVariantBasePrice(_formVariant);
    if (variantBase <= 0) return const SizedBox.shrink();

    final multiplier =
        GradedCardModel.getPriceMultiplier(_formVendor, _formGrade);
    final gradedPrice = variantBase * multiplier;
    final diff = gradedPrice - variantBase;
    final pctDiff =
        variantBase > 0 ? (diff / variantBase * 100) : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.tertiary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.tertiary.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'UNGRADED',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1,
                    color: AppTheme.onSurfaceVariant
                        .withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${variantBase.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.tertiary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.arrow_forward,
                    size: 12, color: AppTheme.tertiary),
                const SizedBox(width: 3),
                Text(
                  '+${pctDiff.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.tertiary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'GRADED',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1,
                    color: AppTheme.onSurfaceVariant
                        .withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${gradedPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.tertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addGradedCard(PokemonModel card) async {
    final auth = context.read<AuthController>();
    final username = auth.currentUser?.username ?? '';
    if (username.isEmpty) return;

    // Use variant-specific base price from API
    final variantBase = card.getVariantBasePrice(_formVariant);
    final multiplier =
        GradedCardModel.getPriceMultiplier(_formVendor, _formGrade);
    final gradedPrice = variantBase * multiplier;
    final condition =
        GradedCardModel.gradeConditions[_formGrade] ?? 'Unknown';

    final gradedCard = GradedCardModel(
      id: '${username}_${card.id}_${_formVendor}_${_formGrade}_${DateTime.now().millisecondsSinceEpoch}',
      cardId: card.id,
      vendor: _formVendor,
      grade: _formGrade,
      variant: _formVariant,
      condition: condition,
      estimatedPrice: gradedPrice,
      ownerUsername: username,
    );

    await DatabaseService.saveGradedCard(gradedCard);
    await _loadGradedCards();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '$_formVendor Grade ${_formGrade.toInt()} added!'),
          backgroundColor: AppTheme.tertiaryContainer,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  // ─── MY GRADED CARDS ──────────────────────────────────────
  Widget _buildMyGradedCards(PokemonModel card) {
    return GlassCard(
      borderColor: AppTheme.secondaryFixedDim.withValues(alpha: 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium,
                  color: AppTheme.secondaryFixedDim, size: 20),
              const SizedBox(width: 6),
              const Text('My Graded Cards',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryFixedDim
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_gradedCards.length}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.secondaryFixedDim,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._gradedCards.map((graded) {
            final pctDiff = card.bestPrice > 0
                ? ((graded.estimatedPrice - card.bestPrice) /
                        card.bestPrice *
                        100)
                : 0.0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _vendorColor(graded.vendor)
                      .withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  // Vendor badge
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _vendorColor(graded.vendor)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          graded.vendor,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: _vendorColor(graded.vendor),
                          ),
                        ),
                        Text(
                          graded.grade.toInt().toString(),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _vendorColor(graded.vendor),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          graded.variant,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          graded.condition,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppTheme.onSurfaceVariant
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Price comparison
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '\$${graded.estimatedPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            pctDiff >= 0
                                ? Icons.arrow_drop_up
                                : Icons.arrow_drop_down,
                            size: 16,
                            color: pctDiff >= 0
                                ? AppTheme.tertiary
                                : AppTheme.error,
                          ),
                          Text(
                            '${pctDiff >= 0 ? "+" : ""}${pctDiff.toStringAsFixed(0)}% vs raw',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: pctDiff >= 0
                                  ? AppTheme.tertiary
                                  : AppTheme.error,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // Delete button
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () async {
                      await DatabaseService.removeGradedCard(graded.id);
                      await _loadGradedCards();
                    },
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: AppTheme.onSurfaceVariant
                          .withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── HELPERS ──────────────────────────────────────────────
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: AppTheme.onSurfaceVariant)),
          Flexible(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                  textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}