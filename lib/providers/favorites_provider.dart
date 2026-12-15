import 'dart:async';

import 'package:flutter/material.dart';

import '../models/favorite_model.dart';
import '../models/game_model.dart';
import '../services/favorites_service.dart';

class FavoritesProvider extends ChangeNotifier {
  final FavoritesService _service = FavoritesService();

  List<FavoriteModel> _favorites = [];

  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  StreamSubscription<List<FavoriteModel>>? _subscription;

  List<FavoriteModel> get favorites => List.unmodifiable(_favorites);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  int get favoritesCount => _favorites.length;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void loadFavorites() {
    _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    _notify();

    _subscription = _service.getFavorites().listen(
      (games) {
        _favorites = games;
        _isLoading = false;
        _errorMessage = null;
        _notify();
      },
      onError: (Object error) {
        _errorMessage = 'Failed to load favorites.';
        _isLoading = false;
        _notify();
      },
    );
  }

  bool isFavorite(int gameId) {
    return _favorites.any((game) => game.gameId == gameId);
  }

  Future<bool> addFavorite(FavoriteModel game) async {
    try {
      await _service.addFavorite(game);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add favorite.';
      _notify();
      return false;
    }
  }

  // Add a RAWG game from Member 2 to Firebase Favorites.
  Future<bool> addGameToFavorites(GameModel game) async {
    final favorite = FavoriteModel(
      gameId: game.id,
      name: game.name,
      imageUrl: game.backgroundImage ?? '',
      rating: game.rating,
      addedAt: DateTime.now(),
    );

    return addFavorite(favorite);
  }

  Future<bool> removeFavorite(int gameId) async {
    try {
      await _service.removeFavorite(gameId);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to remove favorite.';
      _notify();
      return false;
    }
  }

  Future<bool> toggleFavorite(FavoriteModel game) async {
    if (isFavorite(game.gameId)) {
      return removeFavorite(game.gameId);
    }

    return addFavorite(game);
  }

  Future<bool> toggleGameFavorite(GameModel game) async {
    if (isFavorite(game.id)) {
      return removeFavorite(game.id);
    }

    return addGameToFavorites(game);
  }

  void clearFavorites() {
    _subscription?.cancel();
    _subscription = null;
    _favorites = [];
    _isLoading = false;
    _errorMessage = null;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
