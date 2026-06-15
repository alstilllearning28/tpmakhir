import 'package:flutter/material.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _searchController = TextEditingController();

  // Dummy gym locations
  final List<Map<String, dynamic>> _gyms = [
    {
      'name': 'Pewter City Gym',
      'leader': 'Brock',
      'type': 'Rock',
      'distance': '1.2 km',
      'rating': 4.8,
      'badges': 128,
      'isOpen': true,
      'closeTime': '20:00',
      'isElite': false,
    },
    {
      'name': 'Cerulean City Gym',
      'leader': 'Misty',
      'type': 'Water',
      'distance': '3.5 km',
      'rating': 4.6,
      'badges': 89,
      'isOpen': true,
      'closeTime': '21:00',
      'isElite': false,
    },
    {
      'name': 'Indigo Plateau',
      'leader': 'Elite Four',
      'type': 'Various',
      'distance': '15.8 km',
      'rating': 5.0,
      'badges': 999,
      'isOpen': false,
      'closeTime': '00:00',
      'isElite': true,
    },
  ];

  int _selectedGym = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map placeholder
          Container(
            color: AppTheme.surfaceContainerLowest,
            child: Stack(
              children: [
                // Grid pattern as map placeholder
                CustomPaint(
                  size: MediaQuery.of(context).size,
                  painter: _MapGridPainter(),
                ),
                // Map markers
                ..._buildMarkers(),
              ],
            ),
          ),

          // Map gradient overlay
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.2, 0.8, 1.0],
                    colors: [
                      AppTheme.background.withValues(alpha: 0.8),
                      Colors.transparent,
                      Colors.transparent,
                      AppTheme.background.withValues(alpha: 0.9),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // App bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.surface.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back, color: AppTheme.onSurface, size: 20),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E).withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
                        ),
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(color: AppTheme.onSurface),
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search, color: AppTheme.outline),
                            hintText: 'Search Pokémon Gyms...',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Floating actions
          Positioned(
            top: MediaQuery.of(context).padding.top + 70,
            right: 16,
            child: Column(
              children: [
                _buildFloatingAction(Icons.my_location),
                const SizedBox(height: 12),
                _buildFloatingAction(Icons.layers),
              ],
            ),
          ),

          // Bottom sheet
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomSheet(),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMarkers() {
    final positions = [
      const Offset(0.35, 0.4),
      const Offset(0.6, 0.55),
      const Offset(0.52, 0.25),
    ];

    return List.generate(_gyms.length, (i) {
      return Positioned(
        left: MediaQuery.of(context).size.width * positions[i].dx - 20,
        top: MediaQuery.of(context).size.height * positions[i].dy - 20,
        child: GestureDetector(
          onTap: () => setState(() => _selectedGym = i),
          child: Column(
            children: [
              Container(
                width: _selectedGym == i ? 48 : 36,
                height: _selectedGym == i ? 48 : 36,
                decoration: BoxDecoration(
                  color: _selectedGym == i ? AppTheme.primary : AppTheme.surfaceVariant,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppTheme.primary.withValues(alpha: _selectedGym == i ? 0.4 : 0), blurRadius: 12)],
                ),
                child: Icon(Icons.sports_kabaddi, size: _selectedGym == i ? 24 : 18, color: _selectedGym == i ? AppTheme.onPrimary : AppTheme.primary),
              ),
              if (_selectedGym == i)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E).withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _gyms[i]['name'],
                    style: TextStyle(fontSize: 10, color: AppTheme.primary, letterSpacing: 0.5),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildFloatingAction(IconData icon) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: IconButton(icon: Icon(icon, color: AppTheme.primary), onPressed: () {}),
    );
  }

  Widget _buildBottomSheet() {
    final gym = _gyms[_selectedGym];
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(top: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3))),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 24, offset: const Offset(0, -8))],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 48, height: 4, decoration: BoxDecoration(color: AppTheme.outlineVariant.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nearby Gyms', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  Text('Found ${_gyms.length} gyms in your area', style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14)),
                ],
              ),
              if (gym['isElite'])
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppTheme.primaryContainer, borderRadius: BorderRadius.circular(20)),
                  child: Text('ELITE', style: TextStyle(fontSize: 10, color: AppTheme.onPrimaryContainer, letterSpacing: 1)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Gym card
          GlassCard(
            padding: const EdgeInsets.all(12),
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: AppTheme.surfaceVariant, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.stadium, color: AppTheme.primary, size: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(gym['name'], style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                          Text(gym['distance'], style: const TextStyle(color: AppTheme.tertiary, fontWeight: FontWeight.w700, fontSize: 14)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: gym['isOpen'] ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: gym['isOpen'] ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2)),
                            ),
                            child: Text(
                              gym['isOpen'] ? 'Open' : 'Closed',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: gym['isOpen'] ? Colors.green : Colors.red),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('Closes at ${gym["closeTime"]}', style: TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 14, color: AppTheme.secondaryFixedDim),
                          const SizedBox(width: 4),
                          Text('${gym["rating"]}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          Text(' (${gym["badges"]} challengers)', style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6))),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.directions),
                  label: const Text('Directions'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: AppTheme.onPrimary, padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.people),
                  label: const Text('Challengers'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.onSurface,
                    side: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.outlineVariant.withValues(alpha: 0.1)
      ..strokeWidth = 0.5;

    for (double i = 0; i < size.width; i += 40) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i < size.height; i += 40) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}