import 'dart:async';

import 'package:flutter/material.dart';

import '../models/favorite_model.dart';
import '../services/favorites_service.dart';

class FavoritesProvider extends ChangeNotifier {
  final FavoritesService _service = FavoritesService();

  List<FavoriteModel> _favorites = [];

  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  StreamSubscription<List<FavoriteModel>>? _subscription;

  // Getters
  List<FavoriteModel> get favorites => List.unmodifiable(_favorites);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  int get favoritesCount => _favorites.length;

  // Safely update the UI
  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // Load favorite games
  void loadFavorites() {
    _subscription?.cancel();

    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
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
    } catch (e) {
      _errorMessage = 'Unable to access favorites.';
      _isLoading = false;
      _notify();
    }
  }

  // Check whether a game is saved
  bool isFavorite(int gameId) {
    return _favorites.any((game) => game.gameId == gameId);
  }

  // Add a favorite game
  Future<bool> addFavorite(FavoriteModel game) async {
    try {
      await _service.addFavorite(game);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Remove a favorite game
  Future<bool> removeFavorite(int gameId) async {
    try {
      await _service.removeFavorite(gameId);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Add or remove a favorite game
  Future<bool> toggleFavorite(FavoriteModel game) async {
    if (isFavorite(game.gameId)) {
      return removeFavorite(game.gameId);
    }

    return addFavorite(game);
  }

  // Clear favorites when changing accounts
  void clearFavorites() {
    _subscription?.cancel();
    _subscription = null;
    _favorites = [];
    _isLoading = false;
    _errorMessage = null;
    _notify();
  }

  // Release resources
  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
