import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/game_model.dart';
import '../services/favorites_service.dart';

class FavoritesProvider extends ChangeNotifier {
  final FavoritesService _favoritesService = FavoritesService();

  List<GameModel> _favorites = [];
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<List<GameModel>>? _subscription;

  List<GameModel> get favorites => _favorites;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Check if a game is in favorites
  bool isFavorite(int gameId) {
    return _favorites.any((game) => game.id == gameId);
  }

  // Listen to the user's favorites
  Future<void> loadFavorites(String userId) async {
    await _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _favoritesService
        .getFavorites(userId)
        .listen(
          (games) {
            _favorites = games;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (error) {
            _isLoading = false;
            _errorMessage = 'Failed to load favorites.';
            notifyListeners();
          },
        );
  }

  // Add a game to favorites
  Future<void> addFavorite(String userId, GameModel game) async {
    try {
      await _favoritesService.addFavorite(userId, game);
    } catch (e) {
      _errorMessage = 'Failed to add favorite.';
      notifyListeners();
      rethrow;
    }
  }

  // Remove a game from favorites
  Future<void> removeFavorite(String userId, int gameId) async {
    try {
      await _favoritesService.removeFavorite(userId, gameId);
    } catch (e) {
      _errorMessage = 'Failed to remove favorite.';
      notifyListeners();
      rethrow;
    }
  }

  // Toggle favorite status
  Future<void> toggleFavorite(String userId, GameModel game) async {
    if (isFavorite(game.id)) {
      await removeFavorite(userId, game.id);
    } else {
      await addFavorite(userId, game);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
