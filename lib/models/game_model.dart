class GameModel {
  final int id;
  final String name;
  final String? backgroundImage;
  final double rating;
  final String? released;
  final String? description;
  final List<String> genres;

  GameModel({
    required this.id,
    required this.name,
    this.backgroundImage,
    required this.rating,
    this.released,
    this.description,
    this.genres = const [],
  });

  // Convert RAWG JSON into GameModel
  factory GameModel.fromJson(Map<String, dynamic> json) {
    return GameModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? 'Unknown Game',
      backgroundImage: json['background_image'],
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      released: json['released'],
      description: json['description_raw'],
      genres:
          (json['genres'] as List<dynamic>?)
              ?.map((genre) => genre['name'] as String)
              .toList() ??
          [],
    );
  }

  // Convert GameModel into Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'backgroundImage': backgroundImage,
      'rating': rating,
      'released': released,
      'description': description,
      'genres': genres,
    };
  }

  // Convert Firestore Map into GameModel
  factory GameModel.fromMap(Map<String, dynamic> map) {
    return GameModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: map['name'] as String? ?? 'Unknown Game',
      backgroundImage: map['backgroundImage'] as String?,
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      released: map['released'] as String?,
      description: map['description'] as String?,
      genres:
          (map['genres'] as List<dynamic>?)
              ?.map((genre) => genre.toString())
              .toList() ??
          [],
    );
  }
}
