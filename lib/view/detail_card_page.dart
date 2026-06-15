import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/controllers/pokemon_controller.dart';
import 'package:pokedexapp/controllers/collection_controller.dart';
import 'package:pokedexapp/controllers/sensor_controller.dart';
import 'package:pokedexapp/services/ai_service.dart';

class DetailCardPage extends StatefulWidget {
  final String cardId;

  const DetailCardPage({super.key, required this.cardId});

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
      context.read<PokemonController>().getPokemonDetail(widget.cardId);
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

  Widget _buildAppBar(dynamic card, SensorController sensor) {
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
                  tag: 'card_${card.id}',
                  child: CachedNetworkImage(
                    imageUrl: card.imageLarge.isNotEmpty ? card.imageLarge : card.imageSmall,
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      card.rarity!.toUpperCase(),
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

  Widget _buildContent(dynamic card) {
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

          // Card Info
          GlassCard(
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
                          Text(card.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(
                            '${card.setName} · ${card.paddedId}',
                            style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    if (card.bestPrice > 0)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Market', style: TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant)),
                          Text(
                            card.priceDisplay,
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppTheme.primary),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                _buildInfoRow('Supertype', card.supertype),
                if (card.subtypes.isNotEmpty)
                  _buildInfoRow('Subtypes', card.subtypes.join(', ')),
                if (card.hp != null)
                  _buildInfoRow('HP', card.hp!),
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
          ),
          const SizedBox(height: 16),

          // Price Details
          if (card.lowPrice != null || card.midPrice != null || card.highPrice != null)
            GlassCard(
              borderColor: AppTheme.tertiary.withValues(alpha: 0.2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.attach_money, color: AppTheme.tertiary, size: 20),
                      SizedBox(width: 6),
                      Text('TCGPlayer Prices', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (card.lowPrice != null)
                        Expanded(child: _buildPriceChip('Low', card.lowPrice!, Colors.greenAccent)),
                      if (card.midPrice != null)
                        Expanded(child: _buildPriceChip('Mid', card.midPrice!, AppTheme.primary)),
                      if (card.highPrice != null)
                        Expanded(child: _buildPriceChip('High', card.highPrice!, Colors.orangeAccent)),
                      if (card.marketPrice != null)
                        Expanded(child: _buildPriceChip('Market', card.marketPrice!, AppTheme.tertiary)),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Flavor text
          if (card.flavorText != null)
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Flavor Text', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(
                    card.flavorText!,
                    style: TextStyle(
                      color: AppTheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // AI Info
          GlassCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    const Text('AI Card Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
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

  Widget _buildPriceChip(String label, double price, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: AppTheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text(
            '\$${price.toStringAsFixed(2)}',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color),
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
          Flexible(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500), textAlign: TextAlign.end)),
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