import 'package:flutter/foundation.dart';

import '../models/game_model.dart';
import '../services/rawg_service.dart';

class GameProvider extends ChangeNotifier {
  final RawgService _rawgService;

  GameProvider({required String apiKey})
    : _rawgService = RawgService(apiKey: apiKey);

  List<GameModel> popularGames = [];
  List<GameModel> trendingGames = [];
  List<GameModel> upcomingGames = [];
  List<GameModel> searchResults = [];

  bool isLoading = false;
  bool isSearching = false;
  bool isLoadingMore = false;

  String? errorMessage;

  int _currentPage = 1;
  bool hasMore = true;
  String _currentSearch = '';

  String? selectedGenre;
  String? selectedPlatform;
  String? selectedMetacritic;
  String selectedOrdering = '-rating';

  int _requestId = 0;

  bool get hasActiveFilters {
    return selectedGenre != null ||
        selectedPlatform != null ||
        selectedMetacritic != null ||
        selectedOrdering != '-rating';
  }

  bool get hasActiveSearch => _currentSearch.isNotEmpty || hasActiveFilters;

  Future<void> loadPopularGames() async {
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      final games = await _rawgService.getGames(ordering: '-rating');

      // Exclude unwanted games from Popular Games
      popularGames = games.where((game) {
        return !game.name.toLowerCase().contains('hentai clicker');
      }).toList();
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTrendingGames() async {
    try {
      trendingGames = await _rawgService.getGames(ordering: '-added');
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadUpcomingGames() async {
    try {
      upcomingGames = await _rawgService.getUpcomingGames();
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      notifyListeners();
    }
  }

  Future<void> searchGames(String query) async {
    _currentSearch = query.trim();
    await _fetchSearchResults();
  }

  Future<void> applyFilters({
    String? genre,
    String? platform,
    String? metacritic,
    String? ordering,
  }) async {
    selectedGenre = genre;
    selectedPlatform = platform;
    selectedMetacritic = metacritic;
    selectedOrdering = ordering ?? '-rating';

    await _fetchSearchResults();
  }

  Future<void> clearFilters() async {
    selectedGenre = null;
    selectedPlatform = null;
    selectedMetacritic = null;
    selectedOrdering = '-rating';

    await _fetchSearchResults();
  }

  Future<void> _fetchSearchResults() async {
    final requestId = ++_requestId;

    _currentPage = 1;
    hasMore = true;
    searchResults = [];
    errorMessage = null;

    if (!hasActiveSearch) {
      isSearching = false;
      notifyListeners();
      return;
    }

    isSearching = true;
    isLoadingMore = false;
    notifyListeners();

    try {
      final results = await _rawgService.getGames(
        search: _currentSearch.isEmpty ? null : _currentSearch,
        page: 1,
        ordering: selectedOrdering,
        genres: selectedGenre,
        platforms: selectedPlatform,
        metacritic: selectedMetacritic,
      );

      if (requestId != _requestId) return;

      searchResults = results;
      hasMore = results.length >= 20;
    } catch (e) {
      if (requestId != _requestId) return;

      errorMessage = e.toString();
    } finally {
      if (requestId == _requestId) {
        isSearching = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreSearchResults() async {
    if (isLoadingMore || isSearching || !hasMore || !hasActiveSearch) {
      return;
    }

    final requestId = _requestId;
    final nextPage = _currentPage + 1;

    try {
      isLoadingMore = true;
      notifyListeners();

      final newGames = await _rawgService.getGames(
        search: _currentSearch.isEmpty ? null : _currentSearch,
        page: nextPage,
        ordering: selectedOrdering,
        genres: selectedGenre,
        platforms: selectedPlatform,
        metacritic: selectedMetacritic,
      );

      if (requestId != _requestId) return;

      searchResults.addAll(newGames);
      _currentPage = nextPage;
      hasMore = newGames.length >= 20;
    } catch (e) {
      if (requestId == _requestId) {
        errorMessage = e.toString();
      }
    } finally {
      if (requestId == _requestId) {
        isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<GameModel?> getGameDetails(int id) async {
    try {
      return await _rawgService.getGameDetails(id);
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }
}
