class PokemonModel {
  final int id;
  final String name;
  final String imageUrl;
  final List<String> types;
  final int hp;
  final int attack;
  final int defense;
  final int specialAttack;
  final int specialDefense;
  final int speed;
  final double height;
  final double weight;
  final List<String> abilities;

  PokemonModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.types,
    required this.hp,
    required this.attack,
    required this.defense,
    required this.specialAttack,
    required this.specialDefense,
    required this.speed,
    required this.height,
    required this.weight,
    required this.abilities,
  });

  int get totalStats => hp + attack + defense + specialAttack + specialDefense + speed;
  String get paddedId => '#${id.toString().padLeft(3, '0')}';
  String get displayName => name[0].toUpperCase() + name.substring(1);
  String get bestArtwork => imageUrl;

  factory PokemonModel.fromJson(Map<String, dynamic> json) {
    final types = (json['types'] as List)
        .map((t) => t['type']['name'] as String)
        .toList();

    final stats = json['stats'] as List;
    int getStat(String name) => stats.firstWhere((s) => s['stat']['name'] == name)['base_stat'] as int;

    final abilities = (json['abilities'] as List)
        .map((a) => a['ability']['name'] as String)
        .toList();

    return PokemonModel(
      id: json['id'] as int,
      name: json['name'] as String,
      imageUrl: json['sprites']['other']['official-artwork']['front_default'] ?? json['sprites']['front_default'] ?? '',
      types: types,
      hp: getStat('hp'),
      attack: getStat('attack'),
      defense: getStat('defense'),
      specialAttack: getStat('special-attack'),
      specialDefense: getStat('special-defense'),
      speed: getStat('speed'),
      height: (json['height'] as int) / 10.0,
      weight: (json['weight'] as int) / 10.0,
      abilities: abilities,
    );
  }
}
