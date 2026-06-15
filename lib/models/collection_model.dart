import 'package:hive/hive.dart';

part 'collection_model.g.dart';

@HiveType(typeId: 1)
class CollectionModel extends HiveObject {
  @HiveField(0)
  int pokemonId;

  @HiveField(1)
  String name;

  @HiveField(2)
  String imageUrl;

  @HiveField(3)
  List<String> types;

  @HiveField(4)
  DateTime addedAt;

  @HiveField(5)
  String ownerUsername;

  @HiveField(6)
  bool isFavorite;

  CollectionModel({
    required this.pokemonId,
    required this.name,
    required this.imageUrl,
    required this.types,
    required this.ownerUsername,
    this.isFavorite = false,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();
}