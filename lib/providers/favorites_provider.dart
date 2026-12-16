import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/game_model.dart';
import '../services/favorites_service.dart';

class FavoritesProvider extends ChangeNotifier {
  final FavoritesService _favoritesService = FavoritesService();

  List<GameModel> _favorites = [];

  bool _isLoading = false;
  String? _errorMessage;

  String? _currentUserId;

  StreamSubscription<List<GameModel>>? _subscription;

  final Set<int> _processingGames = {};

  int _requestId = 0;
  bool _isDisposed = false;

  List<GameModel> get favorites => List.unmodifiable(_favorites);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool isFavorite(int gameId) {
    return _favorites.any((game) => game.id == gameId);
  }

  bool isProcessing(int gameId) {
    return _processingGames.contains(gameId);
  }

  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  Future<void> loadFavorites(String userId) async {
    if (userId.trim().isEmpty || _isDisposed) return;

    // Avoid creating duplicate subscriptions.
    if (_currentUserId == userId && _subscription != null) {
      return;
    }

    final requestId = ++_requestId;

    // Cancel the previous user's subscription.
    await _subscription?.cancel();

    if (_isDisposed || requestId != _requestId) return;

    _subscription = null;
    _currentUserId = userId;

    // Clear previous user's data.
    _favorites = [];
    _isLoading = true;
    _errorMessage = null;

    _notify();

    _subscription = _favoritesService
        .getFavorites(userId)
        .listen(
          (games) {
            if (_isDisposed ||
                requestId != _requestId ||
                _currentUserId != userId) {
              return;
            }

            _favorites = games;
            _isLoading = false;
            _errorMessage = null;

            _notify();
          },
          onError: (Object error) {
            if (_isDisposed || requestId != _requestId) return;

            _isLoading = false;
            _errorMessage = 'Failed to load favorites.';

            _subscription = null;

            _notify();
          },
        );
  }

  Future<void> addFavorite(String userId, GameModel game) async {
    _validateUser(userId);

    if (game.id <= 0) {
      throw ArgumentError('Invalid game ID.');
    }

    if (_processingGames.contains(game.id)) return;

    _processingGames.add(game.id);
    _errorMessage = null;
    _notify();

    try {
      await _favoritesService.addFavorite(userId, game);
    } catch (e) {
      _errorMessage = 'Failed to add favorite.';
      _notify();
      rethrow;
    } finally {
      _processingGames.remove(game.id);
      _notify();
    }
  }

  Future<void> removeFavorite(String userId, int gameId) async {
    _validateUser(userId);

    if (gameId <= 0) {
      throw ArgumentError('Invalid game ID.');
    }

    if (_processingGames.contains(gameId)) return;

    _processingGames.add(gameId);
    _errorMessage = null;
    _notify();

    try {
      await _favoritesService.removeFavorite(userId, gameId);
    } catch (e) {
      _errorMessage = 'Failed to remove favorite.';
      _notify();
      rethrow;
    } finally {
      _processingGames.remove(gameId);
      _notify();
    }
  }

  Future<void> toggleFavorite(String userId, GameModel game) async {
    _validateUser(userId);

    if (isFavorite(game.id)) {
      await removeFavorite(userId, game.id);
    } else {
      await addFavorite(userId, game);
    }
  }

  void _validateUser(String userId) {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID cannot be empty.');
    }

    if (_isDisposed) {
      throw StateError('FavoritesProvider has been disposed.');
    }
  }

  Future<void> clearFavorites() async {
    ++_requestId;

    await _subscription?.cancel();

    _subscription = null;
    _currentUserId = null;
    _favorites = [];
    _processingGames.clear();
    _isLoading = false;
    _errorMessage = null;

    _notify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    ++_requestId;

    _subscription?.cancel();
    _subscription = null;

    super.dispose();
  }
}
