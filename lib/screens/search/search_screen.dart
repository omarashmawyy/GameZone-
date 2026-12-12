import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/game_model.dart';
import '../../providers/game_provider.dart';
import '../details/game_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  // Pagination
  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<GameProvider>().loadMoreSearchResults();
    }
  }

  // Search with debounce
  void _onSearchChanged(String query) {
    setState(() {});

    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;

      context.read<GameProvider>().searchGames(query);
    });
  }

  // Clear search
  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();

    context.read<GameProvider>().searchGames('');

    setState(() {});
  }

  // Apply filters
  void _applyFilters({
    String? genre,
    String? platform,
    String? metacritic,
    String? ordering,
  }) {
    context.read<GameProvider>().applyFilters(
      genre: genre,
      platform: platform,
      metacritic: metacritic,
      ordering: ordering,
    );

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  // Clear filters
  void _clearFilters() {
    context.read<GameProvider>().clearFilters();
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Open game details
  void _openGameDetails(GameModel game) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameDetailsScreen(gameId: game.id)),
    );
  }

  // Game card
  Widget _buildGameCard(GameModel game) {
    return Card(
      color: AppTheme.cardColor,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openGameDetails(game),
        child: Row(
          children: [
            SizedBox(
              width: 115,
              height: 115,
              child:
                  game.backgroundImage != null &&
                      game.backgroundImage!.isNotEmpty
                  ? Image.network(
                      game.backgroundImage!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      game.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 18),
                        const SizedBox(width: 5),
                        Text(
                          game.rating.toStringAsFixed(1),
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (game.released != null && game.released!.isNotEmpty)
                      Text(
                        'Released: ${game.released}',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(
                Icons.arrow_forward_ios,
                color: Colors.white54,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppTheme.cardColor,
      child: const Center(
        child: Icon(Icons.videogame_asset, color: Colors.white38, size: 40),
      ),
    );
  }

  // Dropdown decoration
  InputDecoration _filterDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: AppTheme.cardColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primary),
      ),
    );
  }

  // Filter dropdowns
  Widget _buildFilters(GameProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.filter_list, color: AppTheme.secondary),
              SizedBox(width: 8),
              Text(
                'Filter Games',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Genre
          DropdownButtonFormField<String>(
            initialValue: provider.selectedGenre,
            isExpanded: true,
            dropdownColor: AppTheme.cardColor,
            decoration: _filterDecoration('Genre'),
            hint: const Text(
              'All Genres',
              style: TextStyle(color: Colors.white54),
            ),
            style: const TextStyle(color: Colors.white),
            items: const [
              DropdownMenuItem(value: 'action', child: Text('Action')),
              DropdownMenuItem(value: 'adventure', child: Text('Adventure')),
              DropdownMenuItem(
                value: 'role-playing-games-rpg',
                child: Text('RPG'),
              ),
              DropdownMenuItem(value: 'shooter', child: Text('Shooter')),
              DropdownMenuItem(value: 'strategy', child: Text('Strategy')),
              DropdownMenuItem(value: 'puzzle', child: Text('Puzzle')),
              DropdownMenuItem(value: 'sports', child: Text('Sports')),
              DropdownMenuItem(value: 'racing', child: Text('Racing')),
              DropdownMenuItem(value: 'simulation', child: Text('Simulation')),
            ],
            onChanged: (value) {
              _applyFilters(
                genre: value,
                platform: provider.selectedPlatform,
                metacritic: provider.selectedMetacritic,
                ordering: provider.selectedOrdering,
              );
            },
          ),

          const SizedBox(height: 12),

          // Platform
          DropdownButtonFormField<String>(
            initialValue: provider.selectedPlatform,
            isExpanded: true,
            dropdownColor: AppTheme.cardColor,
            decoration: _filterDecoration('Platform'),
            hint: const Text(
              'All Platforms',
              style: TextStyle(color: Colors.white54),
            ),
            style: const TextStyle(color: Colors.white),
            items: const [
              DropdownMenuItem(value: '4', child: Text('PC')),
              DropdownMenuItem(value: '187', child: Text('PlayStation 5')),
              DropdownMenuItem(value: '18', child: Text('PlayStation 4')),
              DropdownMenuItem(value: '1', child: Text('Xbox One')),
              DropdownMenuItem(value: '186', child: Text('Xbox Series S/X')),
              DropdownMenuItem(value: '7', child: Text('Nintendo Switch')),
              DropdownMenuItem(value: '21', child: Text('Android')),
              DropdownMenuItem(value: '3', child: Text('iOS')),
            ],
            onChanged: (value) {
              _applyFilters(
                genre: provider.selectedGenre,
                platform: value,
                metacritic: provider.selectedMetacritic,
                ordering: provider.selectedOrdering,
              );
            },
          ),

          const SizedBox(height: 12),

          // Metacritic
          DropdownButtonFormField<String>(
            initialValue: provider.selectedMetacritic,
            isExpanded: true,
            dropdownColor: AppTheme.cardColor,
            decoration: _filterDecoration('Metacritic Rating'),
            hint: const Text(
              'Any Rating',
              style: TextStyle(color: Colors.white54),
            ),
            style: const TextStyle(color: Colors.white),
            items: const [
              DropdownMenuItem(
                value: '90,100',
                child: Text('Excellent (90-100)'),
              ),
              DropdownMenuItem(
                value: '75,89',
                child: Text('Very Good (75-89)'),
              ),
              DropdownMenuItem(value: '50,74', child: Text('Average (50-74)')),
              DropdownMenuItem(
                value: '0,49',
                child: Text('Below Average (0-49)'),
              ),
            ],
            onChanged: (value) {
              _applyFilters(
                genre: provider.selectedGenre,
                platform: provider.selectedPlatform,
                metacritic: value,
                ordering: provider.selectedOrdering,
              );
            },
          ),

          const SizedBox(height: 12),

          // Sorting
          DropdownButtonFormField<String>(
            initialValue: provider.selectedOrdering,
            isExpanded: true,
            dropdownColor: AppTheme.cardColor,
            decoration: _filterDecoration('Sort By'),
            style: const TextStyle(color: Colors.white),
            items: const [
              DropdownMenuItem(value: '-rating', child: Text('Highest Rated')),
              DropdownMenuItem(
                value: '-released',
                child: Text('Newest Releases'),
              ),
              DropdownMenuItem(
                value: 'released',
                child: Text('Oldest Releases'),
              ),
              DropdownMenuItem(value: '-added', child: Text('Most Popular')),
              DropdownMenuItem(value: 'name', child: Text('Name (A-Z)')),
            ],
            onChanged: (value) {
              _applyFilters(
                genre: provider.selectedGenre,
                platform: provider.selectedPlatform,
                metacritic: provider.selectedMetacritic,
                ordering: value,
              );
            },
          ),

          const SizedBox(height: 10),

          // Clear filters
          if (provider.hasActiveFilters)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.clear, color: Colors.redAccent),
                label: const Text(
                  'Clear Filters',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Search body
  Widget _buildBody(GameProvider provider) {
    final query = _searchController.text.trim();

    if (query.isEmpty && !provider.hasActiveFilters) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 75, color: Colors.white24),
            SizedBox(height: 16),
            Text(
              'Search for your favorite games',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ],
        ),
      );
    }

    if (provider.isSearching && provider.searchResults.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (provider.errorMessage != null && provider.searchResults.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.redAccent,
                size: 50,
              ),
              const SizedBox(height: 12),
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  provider.searchGames(query);
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (!provider.isSearching && provider.searchResults.isEmpty) {
      return const Center(
        child: Text(
          'No games found. Try another filter or search.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 8, bottom: 20),
      itemCount:
          provider.searchResults.length + (provider.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == provider.searchResults.length) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            ),
          );
        }

        return _buildGameCard(provider.searchResults[index]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Search Games'),
        backgroundColor: AppTheme.background,
      ),
      body: Column(
        children: [
          // Search field
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search games...',
                hintStyle: const TextStyle(color: Colors.white54),
                prefixIcon: const Icon(Icons.search, color: AppTheme.secondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.close, color: Colors.white70),
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Filters
          _buildFilters(provider),

          // Results
          Expanded(child: _buildBody(provider)),
        ],
      ),
    );
  }
}
