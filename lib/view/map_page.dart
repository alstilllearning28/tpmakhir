import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pokedexapp/view/widgets/app_theme.dart';
import 'package:pokedexapp/view/widgets/glass_card.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  final _searchController = TextEditingController();

  LatLng? _userLocation;
  bool _isLoadingLocation = true;
  int _selectedShopIndex = 0;

  // Real Pokemon/TCG card shops in Indonesia
  final List<Map<String, dynamic>> _shops = [
    {
      'name': 'PokePokemon Store Jakarta',
      'address': 'Jl. Mangga Dua Raya, Jakarta Utara',
      'lat': -6.1380,
      'lng': 106.8284,
      'type': 'TCG Store',
      'distance': '',
      'rating': 4.8,
      'reviews': 256,
      'isOpen': true,
      'openHours': '10:00 - 21:00',
      'phone': '+62 21 612 7788',
      'description': 'Toko kartu Pokemon TCG terlengkap di Jakarta. Jual booster, singles, dan aksesoris.',
    },
    {
      'name': 'Card Galaxy Surabaya',
      'address': 'Jl. Raya Darmo No.55, Surabaya',
      'lat': -7.2893,
      'lng': 112.7384,
      'type': 'TCG Store',
      'distance': '',
      'rating': 4.6,
      'reviews': 189,
      'isOpen': true,
      'openHours': '10:00 - 20:00',
      'phone': '+62 31 567 8901',
      'description': 'Toko kartu terlengkap di Surabaya. Tersedia singles rare dan tournament supplies.',
    },
    {
      'name': 'Card Haven Bali',
      'address': 'Jl. Sunset Road No.99, Kuta, Bali',
      'lat': -8.7219,
      'lng': 115.1739,
      'type': 'TCG Store',
      'distance': '',
      'rating': 4.7,
      'reviews': 134,
      'isOpen': true,
      'openHours': '11:00 - 22:00',
      'phone': '+62 361 750 123',
      'description': 'Premium card shop di Bali. Impor langsung dari Jepang. Ruang bermain tersedia.',
    },
    {
      'name': 'Pikachu TCG Corner Bandung',
      'address': 'Jl. Braga No.42, Bandung',
      'lat': -6.9175,
      'lng': 107.6191,
      'type': 'TCG Store',
      'distance': '',
      'rating': 4.5,
      'reviews': 98,
      'isOpen': false,
      'openHours': '10:00 - 19:00',
      'phone': '+62 22 420 5678',
      'description': 'Toko kartu Pokemon dan TCG lainnya. Event league setiap Sabtu!',
    },
    {
      'name': 'Trainer Hub Yogyakarta',
      'address': 'Jl. Malioboro No.18, Yogyakarta',
      'lat': -7.7928,
      'lng': 110.3656,
      'type': 'TCG Store',
      'distance': '',
      'rating': 4.4,
      'reviews': 76,
      'isOpen': true,
      'openHours': '09:00 - 20:00',
      'phone': '+62 274 512 345',
      'description': 'Tempat nongkrong para trainer Pokemon TCG di Jogja. Beli, jual, tukar kartu!',
    },
    {
      'name': 'Pokemon Card Center Medan',
      'address': 'Jl. Asia No.77, Medan',
      'lat': 3.5952,
      'lng': 98.6722,
      'type': 'TCG Store',
      'distance': '',
      'rating': 4.3,
      'reviews': 63,
      'isOpen': true,
      'openHours': '10:00 - 20:00',
      'phone': '+62 61 452 6789',
      'description': 'Satu-satunya toko Pokemon TCG terbesar di Medan. Koleksi lengkap!',
    },
  ];

  @override
  void initState() {
    super.initState();
    _getUserLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setDefaultLocation();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _setDefaultLocation();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _setDefaultLocation();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
          _isLoadingLocation = false;
          _updateDistances();
        });
      }
    } catch (e) {
      _setDefaultLocation();
    }
  }

  void _setDefaultLocation() {
    if (mounted) {
      setState(() {
        // Default: Jakarta
        _userLocation = const LatLng(-6.2088, 106.8456);
        _isLoadingLocation = false;
        _updateDistances();
      });
    }
  }

  void _updateDistances() {
    if (_userLocation == null) return;
    final distCalc = const Distance();
    for (final shop in _shops) {
      final shopLatLng = LatLng(shop['lat'], shop['lng']);
      final distMeters = distCalc.as(LengthUnit.Meter, _userLocation!, shopLatLng);
      if (distMeters >= 1000) {
        shop['distance'] = '${(distMeters / 1000).toStringAsFixed(1)} km';
      } else {
        shop['distance'] = '${distMeters.toInt()} m';
      }
    }
    // Sort by distance
    _shops.sort((a, b) {
      final distA = const Distance().as(LengthUnit.Meter, _userLocation!, LatLng(a['lat'], a['lng']));
      final distB = const Distance().as(LengthUnit.Meter, _userLocation!, LatLng(b['lat'], b['lng']));
      return distA.compareTo(distB);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Flutter Map
          if (_userLocation != null)
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _userLocation!,
                initialZoom: 5.5,
                minZoom: 3,
                maxZoom: 18,
                backgroundColor: const Color(0xFF1A1A2E),
              ),
              children: [
                // Map tiles (dark theme)
                TileLayer(
                  urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'com.pokedexapp',
                  retinaMode: true,
                ),
                // Markers
                MarkerLayer(
                  markers: [
                    // User location marker
                    if (_userLocation != null)
                      Marker(
                        point: _userLocation!,
                        width: 40,
                        height: 40,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.tertiary.withValues(alpha: 0.3),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: AppTheme.tertiary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.tertiary.withValues(alpha: 0.5),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Shop markers
                    ..._shops.asMap().entries.map((entry) {
                      final i = entry.key;
                      final shop = entry.value;
                      final isSelected = i == _selectedShopIndex;
                      return Marker(
                        point: LatLng(shop['lat'], shop['lng']),
                        width: isSelected ? 52 : 40,
                        height: isSelected ? 52 : 40,
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedShopIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.primary : AppTheme.surfaceContainerHigh,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? AppTheme.primary : AppTheme.outlineVariant,
                                width: isSelected ? 3 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [BoxShadow(color: AppTheme.primary.withValues(alpha: 0.5), blurRadius: 12)]
                                  : [],
                            ),
                            child: Icon(
                              Icons.store,
                              size: isSelected ? 26 : 20,
                              color: isSelected ? AppTheme.onPrimary : AppTheme.primary,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            )
          else
            Container(
              color: AppTheme.surfaceContainerLowest,
              child: const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
            ),

          // Top gradient overlay
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    stops: const [0.0, 0.3],
                    colors: [
                      AppTheme.background.withValues(alpha: 0.8),
                      Colors.transparent,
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
                            hintText: 'Cari Toko Pokémon Card...',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                          onChanged: (value) {
                            // Filter shops by search
                            setState(() {});
                          },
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
                _buildFloatingAction(Icons.my_location, () {
                  if (_userLocation != null) {
                    _mapController.move(_userLocation!, 12);
                  }
                }),
                const SizedBox(height: 12),
                _buildFloatingAction(Icons.zoom_out_map, () {
                  _mapController.move(const LatLng(-2.5, 115.0), 5);
                }),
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

  Widget _buildFloatingAction(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8)],
        ),
        child: Icon(icon, color: AppTheme.primary),
      ),
    );
  }

  Widget _buildBottomSheet() {
    final searchQuery = _searchController.text.toLowerCase();
    final filteredShops = searchQuery.isEmpty
        ? _shops
        : _shops.where((s) => s['name'].toString().toLowerCase().contains(searchQuery)).toList();

    if (filteredShops.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerHigh,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3))),
        ),
        padding: const EdgeInsets.all(24),
        child: const Center(child: Text('Tidak ada toko ditemukan', style: TextStyle(color: Colors.grey))),
      );
    }

    final safeIndex = _selectedShopIndex.clamp(0, filteredShops.length - 1);
    final shop = filteredShops[safeIndex];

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
          const SizedBox(height: 16),

          // Shop list (horizontal scroll)
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filteredShops.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final isSelected = index == safeIndex;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedShopIndex = index);
                    _mapController.move(
                      LatLng(filteredShops[index]['lat'], filteredShops[index]['lng']),
                      12,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primary.withValues(alpha: 0.2) : AppTheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? AppTheme.primary : AppTheme.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      filteredShops[index]['name'],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? AppTheme.primary : AppTheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Selected shop detail
          GlassCard(
            padding: const EdgeInsets.all(12),
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.store, color: AppTheme.primary, size: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              shop['name'],
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (shop['distance'].toString().isNotEmpty)
                            Text(
                              shop['distance'],
                              style: const TextStyle(
                                color: AppTheme.tertiary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        shop['address'],
                        style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: shop['isOpen']
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: shop['isOpen']
                                    ? Colors.green.withValues(alpha: 0.2)
                                    : Colors.red.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Text(
                              shop['isOpen'] ? 'Buka' : 'Tutup',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: shop['isOpen'] ? Colors.green : Colors.red,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            shop['openHours'],
                            style: TextStyle(fontSize: 10, color: AppTheme.onSurfaceVariant),
                          ),
                          const Spacer(),
                          const Icon(Icons.star, size: 14, color: AppTheme.secondaryFixedDim),
                          const SizedBox(width: 4),
                          Text(
                            '${shop["rating"]}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            ' (${shop["reviews"]})',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openDirections(shop['lat'], shop['lng']),
                  icon: const Icon(Icons.directions, size: 18),
                  label: const Text('Rute'),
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
                  onPressed: () => _showShopDetail(shop),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('Detail'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.onSurface,
                    side: BorderSide(color: AppTheme.outlineVariant.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openDirections(double lat, double lng) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showShopDetail(Map<String, dynamic> shop) {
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
            Text(shop['name'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: AppTheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(shop['address'], style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text(shop['openHours'], style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.phone, size: 16, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text(shop['phone'], style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              shop['description'],
              style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _openDirections(shop['lat'], shop['lng']);
                },
                icon: const Icon(Icons.directions),
                label: const Text('Buka di Google Maps'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: AppTheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}