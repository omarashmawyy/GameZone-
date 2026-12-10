import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteModel {
  final int gameId;
  final String name;
  final String imageUrl;
  final double rating;
  final DateTime? addedAt;

  const FavoriteModel({
    required this.gameId,
    required this.name,
    required this.imageUrl,
    required this.rating,
    this.addedAt,
  });

  factory FavoriteModel.fromJson(Map<String, dynamic> json) {
    return FavoriteModel(
      gameId: (json['gameId'] as num).toInt(),
      name: json['name'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      addedAt: (json['addedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'gameId': gameId,
      'name': name,
      'imageUrl': imageUrl,
      'rating': rating,
      'addedAt': addedAt != null
          ? Timestamp.fromDate(addedAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
