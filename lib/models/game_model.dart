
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

  // Safely convert any value to String.
  static String? _toNullableString(dynamic value) {
    if (value == null) return null;

    final result = value.toString().trim();
    return result.isEmpty ? null : result;
  }

  // Safely convert values to int.
  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  // Safely convert values to double.
  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  // Safely parse RAWG genres.
  static List<String> _parseGenres(dynamic value) {
    if (value is! List) return [];

    return value
        .map((genre) {
          if (genre is Map) {
            return _toNullableString(genre['name']);
          }

          return null;
        })
        .whereType<String>()
        .toList();
  }

  // Convert RAWG JSON into GameModel.
  factory GameModel.fromJson(Map<String, dynamic> json) {
    return GameModel(
      id: _toInt(json['id']),
      name: _toNullableString(json['name']) ?? 'Unknown Game',
      backgroundImage: _toNullableString(json['background_image']),
      rating: _toDouble(json['rating']),
      released: _toNullableString(json['released']),
      description: _toNullableString(
        json['description_raw'] ?? json['description'],
      ),
      genres: _parseGenres(json['genres']),
    );
  }

  // Convert GameModel into Map for Firestore.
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

  // Convert Firestore Map into GameModel.
  factory GameModel.fromMap(Map<String, dynamic> map) {
    final genresData = map['genres'];

    return GameModel(
      id: _toInt(map['id']),
      name: _toNullableString(map['name']) ?? 'Unknown Game',
      backgroundImage: _toNullableString(map['backgroundImage']),
      rating: _toDouble(map['rating']),
      released: _toNullableString(map['released']),
      description: _toNullableString(map['description']),
      genres: genresData is List
          ? genresData
              .map(_toNullableString)
              .whereType<String>()
              .toList()
          : [],
    );
  }
}
