import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';
import 'package:pokedexapp/services/ai_service.dart';
import 'package:pokedexapp/services/api_service.dart';
import 'package:pokedexapp/controllers/collection_controller.dart';
import 'package:pokedexapp/models/pokemon_model.dart';
import 'package:pokedexapp/routes/app_routes.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with SingleTickerProviderStateMixin {
  late AnimationController _scanLineController;
  late Animation<double> _scanLineAnimation;

  // AI scan state
  bool _isScanning = false;
  Map<String, String>? _scanResult;
  Uint8List? _capturedImage;
  PokemonModel? _matchedCard;
  bool _isSearchingCard = false;

  // Text prompt state
  String _aiResult = '';
  bool _aiLoading = false;
  final _promptController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _scanLineAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _scanLineController, curve: Curves.easeInOut),
    );
    _scanLineController.repeat();
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.surfaceContainerLowest,
                  AppTheme.background,
                ],
              ),
            ),
          ),

          // UI
          SafeArea(
            child: Column(
              children: [
                // Top controls
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCircleButton(Icons.close, () => Navigator.pop(context)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surface.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8, height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isScanning ? Colors.orangeAccent : AppTheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isScanning ? 'SCANNING...' : 'AI CARD SCAN',
                              style: TextStyle(
                                fontSize: 12,
                                letterSpacing: 2,
                                color: _isScanning ? Colors.orangeAccent : AppTheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildCircleButton(Icons.help_outline, _showHelp),
                    ],
                  ),
                ),

                // Main content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        // Scan area / captured image
                        _buildScanArea(),
                        const SizedBox(height: 20),

                        // Camera action buttons
                        _buildCameraButtons(),
                        const SizedBox(height: 16),

                        // Scan result
                        if (_scanResult != null) _buildScanResult(),

                        // Matched card from TCG API
                        if (_matchedCard != null) _buildMatchedCard(),

                        const SizedBox(height: 16),

                        // Divider
                        Row(
                          children: [
                            Expanded(child: Divider(color: AppTheme.outlineVariant.withValues(alpha: 0.3))),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'ATAU TANYA AI',
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 2,
                                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: AppTheme.outlineVariant.withValues(alpha: 0.3))),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Text prompt
                        _buildTextPrompt(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanArea() {
    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        children: [
          // Show captured image or scan frame
          if (_capturedImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _capturedImage!,
                width: 280,
                height: 280,
                fit: BoxFit.cover,
              ),
            )
          else ...[
            // Corner borders
            ...[Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight].map(
              (alignment) => Align(
                alignment: alignment,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border(
                      top: alignment == Alignment.topLeft || alignment == Alignment.topRight
                          ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                      bottom: alignment == Alignment.bottomLeft || alignment == Alignment.bottomRight
                          ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                      left: alignment == Alignment.topLeft || alignment == Alignment.bottomLeft
                          ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                      right: alignment == Alignment.topRight || alignment == Alignment.bottomRight
                          ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                    ),
                  ),
                ),
              ),
            ),
            // Scan line animation
            if (_isScanning)
              AnimatedBuilder(
                animation: _scanLineAnimation,
                builder: (context, _) {
                  return Positioned(
                    top: _scanLineAnimation.value * 276,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: Colors.orangeAccent,
                        boxShadow: [BoxShadow(color: Colors.orangeAccent.withValues(alpha: 0.8), blurRadius: 15)],
                      ),
                    ),
                  );
                },
              ),
            // Center icon
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isScanning ? Icons.hourglass_top : Icons.photo_camera,
                    size: 48,
                    color: AppTheme.primary.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isScanning ? 'Menganalisis kartu...' : 'Scan Kartu TCG',
                    style: TextStyle(
                      color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Scanning overlay on captured image
          if (_capturedImage != null && _isScanning)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: Colors.orangeAccent),
                      const SizedBox(height: 12),
                      Text(
                        'AI sedang menganalisis...',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isScanning ? null : () => _captureImage(ImageSource.camera),
            icon: const Icon(Icons.photo_camera, size: 20),
            label: const Text('Kamera'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: AppTheme.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isScanning ? null : () => _captureImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library, size: 20),
            label: const Text('Galeri'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.onSurface,
              side: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        if (_capturedImage != null) ...[
          const SizedBox(width: 12),
          _buildCircleButton(Icons.refresh, _resetScan),
        ],
      ],
    );
  }

  Widget _buildScanResult() {
    final result = _scanResult!;
    final hasError = result.containsKey('error');
    final name = result['name'] ?? '';
    final set = result['set'] ?? '';
    final rarity = result['rarity'] ?? '';
    final description = result['description'] ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        borderColor: hasError
            ? Colors.orangeAccent.withValues(alpha: 0.3)
            : AppTheme.tertiary.withValues(alpha: 0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  hasError ? Icons.warning_amber : Icons.auto_awesome,
                  size: 18,
                  color: hasError ? Colors.orangeAccent : AppTheme.tertiary,
                ),
                const SizedBox(width: 8),
                Text(
                  'AI SCAN RESULT',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                    color: hasError ? Colors.orangeAccent : AppTheme.tertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (name.isNotEmpty && name != 'unknown') ...[
              Text(
                name,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              if (set.isNotEmpty)
                Text('Set: $set', style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13)),
              if (rarity.isNotEmpty)
                Text('Rarity: $rarity', style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 8),
            ],
            if (description.isNotEmpty)
              Text(description, style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13, height: 1.5)),

            // Search button
            if (name.isNotEmpty && name != 'unknown') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSearchingCard ? null : () => _searchMatchingCard(name),
                  icon: _isSearchingCard
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.search, size: 18),
                  label: Text(_isSearchingCard ? 'Mencari...' : 'Cari di TCG Database'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.tertiary,
                    foregroundColor: AppTheme.onTertiary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMatchedCard() {
    final card = _matchedCard!;
    final collectionCtrl = context.read<CollectionController>();
    final isCollected = collectionCtrl.isInCollection(card.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        borderColor: AppTheme.primary.withValues(alpha: 0.3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, size: 18, color: AppTheme.primary),
                const SizedBox(width: 8),
                const Text(
                  'KARTU DITEMUKAN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                // Card image
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: card.imageSmall,
                    width: 80,
                    height: 112,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      width: 80, height: 112,
                      color: AppTheme.surfaceContainerHigh,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      width: 80, height: 112,
                      color: AppTheme.surfaceContainerHigh,
                      child: const Icon(Icons.image_not_supported),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(card.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        '${card.setName} · ${card.paddedId}',
                        style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                      ),
                      if (card.rarity != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(card.rarity!, style: TextStyle(color: AppTheme.tertiary, fontSize: 12)),
                        ),
                      if (card.bestPrice > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            card.priceDisplay,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.primary),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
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
                    icon: Icon(isCollected ? Icons.check_circle : Icons.add_circle, size: 18),
                    label: Text(isCollected ? 'Sudah Ada' : 'Tambah Koleksi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isCollected ? AppTheme.surfaceContainerHigh : AppTheme.primary,
                      foregroundColor: isCollected ? AppTheme.onSurfaceVariant : AppTheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.detail, arguments: card.id),
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: const Text('Detail'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.onSurface,
                      side: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextPrompt() {
    return Column(
      children: [
        TextField(
          controller: _promptController,
          style: const TextStyle(color: AppTheme.onSurface),
          decoration: InputDecoration(
            hintText: 'Ketik nama Pokémon untuk AI...',
            suffixIcon: IconButton(
              icon: _aiLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send, color: AppTheme.primary),
              onPressed: _aiLoading ? null : _askAi,
            ),
          ),
          onSubmitted: (_) => _askAi(),
        ),
        const SizedBox(height: 12),
        if (_aiResult.isNotEmpty)
          GlassCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, size: 16, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'AI Result',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _aiResult,
                  style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCircleButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.surface.withValues(alpha: 0.4),
          border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
        ),
        child: Icon(icon, color: AppTheme.onSurface),
      ),
    );
  }

  /// Capture image from camera or gallery
  Future<void> _captureImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (photo == null) return;

      final bytes = await photo.readAsBytes();

      setState(() {
        _capturedImage = bytes;
        _scanResult = null;
        _matchedCard = null;
        _isScanning = true;
      });

      // Send to AI for analysis
      final result = await AiService.identifyCardFromImage(bytes);

      if (mounted) {
        setState(() {
          _scanResult = result;
          _isScanning = false;
        });

        // Auto-search if a card name was identified
        final name = result['name'] ?? '';
        if (name.isNotEmpty && name != 'unknown') {
          _searchMatchingCard(name);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isScanning = false;
          _scanResult = {
            'description': 'Gagal mengambil gambar: $e',
            'error': 'capture_error',
          };
        });
      }
    }
  }

  /// Search TCG API for matching card
  Future<void> _searchMatchingCard(String cardName) async {
    setState(() => _isSearchingCard = true);

    try {
      final results = await ApiService.searchCards(cardName);
      if (results.isNotEmpty && mounted) {
        setState(() {
          _matchedCard = results.first;
          _isSearchingCard = false;
        });
      } else if (mounted) {
        setState(() => _isSearchingCard = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearchingCard = false);
      }
    }
  }

  /// Reset scan state
  void _resetScan() {
    setState(() {
      _capturedImage = null;
      _scanResult = null;
      _matchedCard = null;
      _isScanning = false;
      _isSearchingCard = false;
    });
  }

  Future<void> _askAi() async {
    if (_promptController.text.trim().isEmpty) return;
    setState(() => _aiLoading = true);
    final result = await AiService.identifyPokemon(_promptController.text.trim());
    if (mounted) {
      setState(() {
        _aiResult = result;
        _aiLoading = false;
      });
    }
  }

  void _showHelp() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 48, height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.outlineVariant.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Cara Scan Kartu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _helpItem(Icons.camera_alt, 'Ambil foto kartu TCG fisik dengan kamera'),
            _helpItem(Icons.photo_library, 'Atau pilih foto dari galeri'),
            _helpItem(Icons.auto_awesome, 'AI akan mengidentifikasi kartu secara otomatis'),
            _helpItem(Icons.search, 'Kartu akan dicari di database TCG'),
            _helpItem(Icons.add_circle, 'Tambahkan langsung ke koleksi kamu!'),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _helpItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14))),
        ],
      ),
    );
  }
}