import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/game_model.dart';

class FavoritesService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get the favorites collection for a specific user
  CollectionReference<Map<String, dynamic>> _favoritesCollection(
    String userId,
  ) {
    return _firestore.collection('users').doc(userId).collection('favorites');
  }

  // Add a game to favorites
  Future<void> addFavorite(String userId, GameModel game) async {
    await _favoritesCollection(userId)
        .doc(game.id.toString())
        .set(game.toMap());
  }

  // Remove a game from favorites
  Future<void> removeFavorite(String userId, int gameId) async {
    await _favoritesCollection(userId).doc(gameId.toString()).delete();
  }

  // Get all favorites as a real-time stream
  Stream<List<GameModel>> getFavorites(String userId) {
    return _favoritesCollection(userId).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return GameModel.fromMap(doc.data());
      }).toList();
    });
  }

  // Check whether a game is already a favorite
  Future<bool> isFavorite(String userId, int gameId) async {
    final doc = await _favoritesCollection(userId).doc(gameId.toString()).get();

    return doc.exists;
  }
}
