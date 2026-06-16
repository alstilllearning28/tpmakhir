import 'dart:convert';

class GradedCardModel {
  final String id;
  final String cardId;
  final String vendor; // PSA, CGC, TAG, ACE, Beckett
  final double grade; // 10, 9.5, 9, 8.5, 8
  final String variant; // Holofoil, Reverse Holofoil, Normal, 1st Edition
  final String condition; // Gem Mint, Mint, NM-MT, NM
  final double estimatedPrice;
  final DateTime addedAt;
  final String ownerUsername;

  GradedCardModel({
    required this.id,
    required this.cardId,
    required this.vendor,
    required this.grade,
    required this.variant,
    required this.condition,
    required this.estimatedPrice,
    required this.ownerUsername,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();

  /// Vendor display names
  static const List<String> vendors = ['PSA', 'CGC', 'TAG', 'ACE', 'Beckett'];

  /// Available variants
  static const List<String> variants = [
    'Holofoil',
    'Reverse Holofoil',
    'Normal',
    '1st Edition Holofoil',
    '1st Edition Normal',
  ];

  /// Grade-condition mapping
  static final Map<double, String> gradeConditions = {
    10: 'Gem Mint',
    9.5: 'Gem Mint',
    9: 'Mint',
    8.5: 'NM-MT+',
    8: 'NM-MT',
  };

  /// Price multipliers for graded cards by vendor and grade
  static double getPriceMultiplier(String vendor, double grade) {
    final multipliers = <String, Map<double, double>>{
      'PSA': {10: 3.5, 9.5: 2.5, 9: 1.8, 8.5: 1.4, 8: 1.2},
      'CGC': {10: 3.0, 9.5: 2.2, 9: 1.6, 8.5: 1.3, 8: 1.1},
      'TAG': {10: 2.5, 9.5: 1.9, 9: 1.4, 8.5: 1.2, 8: 1.05},
      'ACE': {10: 2.8, 9.5: 2.0, 9: 1.5, 8.5: 1.25, 8: 1.1},
      'Beckett': {10: 3.2, 9.5: 2.3, 9: 1.7, 8.5: 1.35, 8: 1.15},
    };
    return multipliers[vendor]?[grade] ?? 1.0;
  }

  /// Estimate population based on rarity, vendor, and grade
  static int estimatePopulation(String? rarity, String vendor, double grade) {
    // Base population by rarity
    int basePop;
    switch (rarity?.toLowerCase()) {
      case 'common':
        basePop = 5000;
        break;
      case 'uncommon':
        basePop = 3000;
        break;
      case 'rare':
        basePop = 1500;
        break;
      case 'rare holo':
      case 'rare holo ex':
      case 'rare holo gx':
      case 'rare holo v':
        basePop = 800;
        break;
      case 'rare ultra':
      case 'rare rainbow':
      case 'rare secret':
        basePop = 300;
        break;
      case 'rare holo vmax':
      case 'rare holo vstar':
        basePop = 400;
        break;
      case 'illustration rare':
      case 'special art rare':
        basePop = 150;
        break;
      case 'hyper rare':
        basePop = 80;
        break;
      default:
        basePop = 1000;
    }

    // Adjust by grade (higher grades = fewer copies)
    final gradeMultiplier = <double, double>{
      10: 0.08,
      9.5: 0.15,
      9: 0.30,
      8.5: 0.25,
      8: 0.22,
    };

    // Adjust by vendor popularity
    final vendorMultiplier = <String, double>{
      'PSA': 1.0,
      'CGC': 0.4,
      'Beckett': 0.6,
      'TAG': 0.15,
      'ACE': 0.2,
    };

    final pop = (basePop *
            (gradeMultiplier[grade] ?? 0.2) *
            (vendorMultiplier[vendor] ?? 0.3))
        .round();
    return pop.clamp(1, 99999);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cardId': cardId,
        'vendor': vendor,
        'grade': grade,
        'variant': variant,
        'condition': condition,
        'estimatedPrice': estimatedPrice,
        'addedAt': addedAt.toIso8601String(),
        'ownerUsername': ownerUsername,
      };

  factory GradedCardModel.fromJson(Map<String, dynamic> json) {
    return GradedCardModel(
      id: json['id'] as String,
      cardId: json['cardId'] as String,
      vendor: json['vendor'] as String,
      grade: (json['grade'] as num).toDouble(),
      variant: json['variant'] as String,
      condition: json['condition'] as String,
      estimatedPrice: (json['estimatedPrice'] as num).toDouble(),
      ownerUsername: json['ownerUsername'] as String,
      addedAt: DateTime.parse(json['addedAt'] as String),
    );
  }

  static List<GradedCardModel> listFromJson(String jsonString) {
    if (jsonString.isEmpty) return [];
    final List<dynamic> list = json.decode(jsonString);
    return list.map((e) => GradedCardModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  static String listToJson(List<GradedCardModel> cards) {
    return json.encode(cards.map((c) => c.toJson()).toList());
  }
}
