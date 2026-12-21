enum FavoriteType { team, player }

class Favorite {
  const Favorite({
    required this.type,
    required this.targetId,
    required this.name,
    this.imageUrl,
  });

  final FavoriteType type;
  final int targetId;
  final String name;
  final String? imageUrl;

  factory Favorite.fromJson(Map<String, dynamic> json) => Favorite(
    type: FavoriteType.values.byName(json['type'] as String),
    targetId: json['targetId'] as int,
    name: json['name'] as String,
    imageUrl: json['imageUrl'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'targetId': targetId,
    'name': name,
    'imageUrl': imageUrl,
  };
}
