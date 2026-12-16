import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/game_model.dart';

class FavoritesService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _favoritesCollection(
    String userId,
  ) {
    final id = userId.trim();

    if (id.isEmpty) {
      throw ArgumentError('User ID cannot be empty.');
    }

    return _firestore.collection('users').doc(id).collection('favorites');
  }

  Future<void> addFavorite(String userId, GameModel game) async {
    if (game.id <= 0) {
      throw ArgumentError('Invalid game ID.');
    }

    await _favoritesCollection(userId)
        .doc(game.id.toString())
        .set(game.toMap(), SetOptions(merge: true));
  }

  Future<void> removeFavorite(String userId, int gameId) async {
    if (gameId <= 0) {
      throw ArgumentError('Invalid game ID.');
    }

    await _favoritesCollection(userId).doc(gameId.toString()).delete();
  }

  Stream<List<GameModel>> getFavorites(String userId) {
    return _favoritesCollection(userId).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return GameModel.fromMap(doc.data());
      }).toList();
    });
  }

  Future<bool> isFavorite(String userId, int gameId) async {
    if (gameId <= 0) {
      throw ArgumentError('Invalid game ID.');
    }

    final document = await _favoritesCollection(userId)
        .doc(gameId.toString())
        .get();

    return document.exists;
  }
}
