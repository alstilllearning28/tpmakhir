class PokemonModel {
  final String id;
  final String name;
  final String supertype;
  final List<String> subtypes;
  final String? hp;
  final List<String> types;
  final String? rarity;
  final String? artist;
  final String number;
  final String setName;
  final String setSeries;
  final String setId;
  final String imageSmall;
  final String imageLarge;
  final double? marketPrice;
  final double? lowPrice;
  final double? midPrice;
  final double? highPrice;
  final String? flavorText;
  final String? evolvesFrom;

  PokemonModel({
    required this.id,
    required this.name,
    required this.supertype,
    required this.subtypes,
    this.hp,
    required this.types,
    this.rarity,
    this.artist,
    required this.number,
    required this.setName,
    required this.setSeries,
    required this.setId,
    required this.imageSmall,
    required this.imageLarge,
    this.marketPrice,
    this.lowPrice,
    this.midPrice,
    this.highPrice,
    this.flavorText,
    this.evolvesFrom,
  });

  /// Display name (already capitalized from API)
  String get displayName => name;

  /// Card number display (e.g. "25/185")
  String get paddedId => '#$number';

  /// Best image URL — prefer large, fallback small
  String get bestArtwork => imageLarge.isNotEmpty ? imageLarge : imageSmall;

  /// Get best available price
  double get bestPrice => marketPrice ?? midPrice ?? lowPrice ?? highPrice ?? 0.0;

  /// Price formatted as string
  String get priceDisplay {
    final p = bestPrice;
    if (p <= 0) return 'N/A';
    return '\$${p.toStringAsFixed(2)}';
  }

  factory PokemonModel.fromTcgJson(Map<String, dynamic> json) {
    // Parse types
    final types = json['types'] != null
        ? List<String>.from(json['types'])
        : <String>[];

    // Parse subtypes
    final subtypes = json['subtypes'] != null
        ? List<String>.from(json['subtypes'])
        : <String>[];

    // Parse images
    final images = json['images'] as Map<String, dynamic>? ?? {};
    final imageSmall = images['small'] as String? ?? '';
    final imageLarge = images['large'] as String? ?? '';

    // Parse set info
    final setData = json['set'] as Map<String, dynamic>? ?? {};
    final setName = setData['name'] as String? ?? '';
    final setSeries = setData['series'] as String? ?? '';
    final setId = setData['id'] as String? ?? '';

    // Parse TCGPlayer prices
    double? marketPrice, lowPrice, midPrice, highPrice;
    final tcgplayer = json['tcgplayer'] as Map<String, dynamic>?;
    if (tcgplayer != null) {
      final prices = tcgplayer['prices'] as Map<String, dynamic>?;
      if (prices != null) {
        // Try different price variants in order of preference
        for (final variant in ['holofoil', 'reverseHolofoil', 'normal', '1stEditionHolofoil', '1stEditionNormal']) {
          final variantPrices = prices[variant] as Map<String, dynamic>?;
          if (variantPrices != null) {
            marketPrice ??= (variantPrices['market'] as num?)?.toDouble();
            lowPrice ??= (variantPrices['low'] as num?)?.toDouble();
            midPrice ??= (variantPrices['mid'] as num?)?.toDouble();
            highPrice ??= (variantPrices['high'] as num?)?.toDouble();
          }
        }
      }
    }

    return PokemonModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      supertype: json['supertype'] as String? ?? '',
      subtypes: subtypes,
      hp: json['hp'] as String?,
      types: types,
      rarity: json['rarity'] as String?,
      artist: json['artist'] as String?,
      number: json['number'] as String? ?? '',
      setName: setName,
      setSeries: setSeries,
      setId: setId,
      imageSmall: imageSmall,
      imageLarge: imageLarge,
      marketPrice: marketPrice,
      lowPrice: lowPrice,
      midPrice: midPrice,
      highPrice: highPrice,
      flavorText: json['flavorText'] as String?,
      evolvesFrom: json['evolvesFrom'] as String?,
    );
  }
}
