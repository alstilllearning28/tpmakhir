/// Price data for a specific card variant (e.g. holofoil, normal)
class VariantPriceData {
  final double? market;
  final double? low;
  final double? mid;
  final double? high;

  const VariantPriceData({this.market, this.low, this.mid, this.high});

  double get bestPrice => market ?? mid ?? low ?? high ?? 0.0;

  String get priceDisplay {
    final p = bestPrice;
    if (p <= 0) return 'N/A';
    return '\$${p.toStringAsFixed(2)}';
  }

  factory VariantPriceData.fromJson(Map<String, dynamic> json) {
    return VariantPriceData(
      market: (json['market'] as num?)?.toDouble(),
      low: (json['low'] as num?)?.toDouble(),
      mid: (json['mid'] as num?)?.toDouble(),
      high: (json['high'] as num?)?.toDouble(),
    );
  }
}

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

  /// All variant prices from TCGPlayer (key = API variant name)
  final Map<String, VariantPriceData> variantPrices;

  /// List of available variant names from the API
  List<String> get availableVariants => variantPrices.keys.toList();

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
    this.variantPrices = const {},
  });

  /// Display name (already capitalized from API)
  String get displayName => name;

  /// Card number display (e.g. "25/185")
  String get paddedId => '#$number';

  /// Best image URL — prefer large, fallback small
  String get bestArtwork => imageLarge.isNotEmpty ? imageLarge : imageSmall;

  /// Get best available price (from primary variant)
  double get bestPrice => marketPrice ?? midPrice ?? lowPrice ?? highPrice ?? 0.0;

  /// Price formatted as string
  String get priceDisplay {
    final p = bestPrice;
    if (p <= 0) return 'N/A';
    return '\$${p.toStringAsFixed(2)}';
  }

  /// Get price data for a specific variant by display name
  /// Maps display names ('Holofoil', 'Reverse Holofoil', etc.) to API keys
  VariantPriceData? getVariantPrice(String displayVariant) {
    final apiKey = _variantDisplayToApiKey(displayVariant);
    return variantPrices[apiKey];
  }

  /// Get the base (ungraded) price for a specific variant
  double getVariantBasePrice(String displayVariant) {
    final data = getVariantPrice(displayVariant);
    if (data != null && data.bestPrice > 0) return data.bestPrice;
    return bestPrice; // fallback to primary
  }

  /// Map display variant names to API keys
  static String _variantDisplayToApiKey(String display) {
    switch (display) {
      case 'Holofoil':
        return 'holofoil';
      case 'Reverse Holofoil':
        return 'reverseHolofoil';
      case 'Normal':
        return 'normal';
      case '1st Edition Holofoil':
        return '1stEditionHolofoil';
      case '1st Edition Normal':
        return '1stEditionNormal';
      default:
        return display.toLowerCase().replaceAll(' ', '');
    }
  }

  /// Map API variant key to display name
  static String variantApiKeyToDisplay(String apiKey) {
    switch (apiKey) {
      case 'holofoil':
        return 'Holofoil';
      case 'reverseHolofoil':
        return 'Reverse Holofoil';
      case 'normal':
        return 'Normal';
      case '1stEditionHolofoil':
        return '1st Edition Holofoil';
      case '1stEditionNormal':
        return '1st Edition Normal';
      default:
        return apiKey;
    }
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

    // Parse ALL TCGPlayer variant prices
    double? marketPrice, lowPrice, midPrice, highPrice;
    final allVariantPrices = <String, VariantPriceData>{};

    final tcgplayer = json['tcgplayer'] as Map<String, dynamic>?;
    if (tcgplayer != null) {
      final prices = tcgplayer['prices'] as Map<String, dynamic>?;
      if (prices != null) {
        for (final entry in prices.entries) {
          final variantKey = entry.key;
          final variantData = entry.value as Map<String, dynamic>?;
          if (variantData != null) {
            allVariantPrices[variantKey] =
                VariantPriceData.fromJson(variantData);

            // Set primary prices from first available variant
            marketPrice ??= (variantData['market'] as num?)?.toDouble();
            lowPrice ??= (variantData['low'] as num?)?.toDouble();
            midPrice ??= (variantData['mid'] as num?)?.toDouble();
            highPrice ??= (variantData['high'] as num?)?.toDouble();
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
      variantPrices: allVariantPrices,
    );
  }
}
