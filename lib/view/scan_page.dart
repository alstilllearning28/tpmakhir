import 'package:flutter/material.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/services/ai_service.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with SingleTickerProviderStateMixin {
  late AnimationController _scanLineController;
  late Animation<double> _scanLineAnimation;
  String _aiResult = '';
  bool _aiLoading = false;
  final _promptController = TextEditingController();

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
          // Camera background placeholder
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

          // UI Overlay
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
                            Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.primary)),
                            const SizedBox(width: 8),
                            Text('AI SCAN', style: TextStyle(fontSize: 12, letterSpacing: 2, color: AppTheme.primary, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                      _buildCircleButton(Icons.flash_on, () {}),
                    ],
                  ),
                ),

                // Scanning frame area
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Tanya AI tentang Pokémon', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('Ketik nama/deskripsi untuk identifikasi', style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14)),
                      const SizedBox(height: 32),

                      // Scanning frame
                      SizedBox(
                        width: 280,
                        height: 280,
                        child: Stack(
                          children: [
                            // Corner borders
                            ...[ Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight].map(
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
                            // Scan line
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
                                      color: AppTheme.primary,
                                      boxShadow: [BoxShadow(color: AppTheme.primary.withValues(alpha: 0.8), blurRadius: 15)],
                                    ),
                                  ),
                                );
                              },
                            ),
                            // Center icon
                            Center(
                              child: Icon(Icons.auto_awesome, size: 48, color: AppTheme.primary.withValues(alpha: 0.3)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom panel
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.surface.withValues(alpha: 0.9),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    border: Border(top: BorderSide(color: AppTheme.primary.withValues(alpha: 0.2))),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 48, height: 4, decoration: BoxDecoration(color: AppTheme.outlineVariant.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(2))),
                      const SizedBox(height: 16),

                      // AI prompt input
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

                      // AI Result
                      if (_aiResult.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome, size: 16, color: AppTheme.primary),
                                  const SizedBox(width: 8),
                                  Text('AI Result', style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600, letterSpacing: 1)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(_aiResult, style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13, height: 1.5)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
}