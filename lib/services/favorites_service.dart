import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/favorite_model.dart';

class FavoritesService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get the current user's favorites collection
  CollectionReference<Map<String, dynamic>> _favoritesCollection() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated');
    }

    return _firestore.collection('users').doc(user.uid).collection('favorites');
  }

  // Add a game to favorites
  Future<void> addFavorite(FavoriteModel game) async {
    await _favoritesCollection().doc(game.gameId.toString()).set(game.toJson());
  }

  // Remove a game from favorites
  Future<void> removeFavorite(int gameId) async {
    await _favoritesCollection().doc(gameId.toString()).delete();
  }

  // Check whether a game is already saved
  Future<bool> isFavorite(int gameId) async {
    final document = await _favoritesCollection().doc(gameId.toString()).get();

    return document.exists;
  }

  // Retrieve favorite games in real time
  Stream<List<FavoriteModel>> getFavorites() {
    return _favoritesCollection()
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => FavoriteModel.fromJson(doc.data()))
              .toList(),
        );
  }
}
