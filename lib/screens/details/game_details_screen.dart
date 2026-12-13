import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/game_model.dart';
import '../../providers/game_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';

class GameDetailsScreen extends StatefulWidget {
  final int gameId;

  const GameDetailsScreen({super.key, required this.gameId});

  @override
  State<GameDetailsScreen> createState() => _GameDetailsScreenState();
}

class _GameDetailsScreenState extends State<GameDetailsScreen> {
  late Future<GameModel?> _gameFuture;

  @override
  void initState() {
    super.initState();
    _loadGame();

    // Load the current user's favorites
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().currentUser;

      if (user != null) {
        context.read<FavoritesProvider>().loadFavorites(user.uid);
      }
    });
  }

  void _loadGame() {
    _gameFuture = context.read<GameProvider>().getGameDetails(widget.gameId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Game Details')),
      body: FutureBuilder<GameModel?>(
        future: _gameFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 55,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(height: 12),
                  const Text('Failed to load game details'),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () {
                      setState(_loadGame);
                    },
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          final game = snapshot.data!;

          return _buildDetails(game);
        },
      ),
    );
  }

  Widget _buildDetails(GameModel game) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Game image
          SizedBox(
            width: double.infinity,
            height: 280,
            child:
                game.backgroundImage != null && game.backgroundImage!.isNotEmpty
                ? Image.network(
                    game.backgroundImage!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _imagePlaceholder(),
                  )
                : _imagePlaceholder(),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Game name and Favorite button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        game.name,
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    Consumer<FavoritesProvider>(
                      builder: (context, favoritesProvider, child) {
                        final isFavorite = favoritesProvider.isFavorite(
                          game.id,
                        );

                        return IconButton(
                          tooltip: isFavorite
                              ? 'Remove from favorites'
                              : 'Add to favorites',
                          onPressed: () async {
                            final user = context
                                .read<AuthProvider>()
                                .currentUser;

                            if (user == null) return;

                            try {
                              await context
                                  .read<FavoritesProvider>()
                                  .toggleFavorite(user.uid, game);

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isFavorite
                                        ? 'Removed from favorites'
                                        : 'Added to favorites',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            } catch (e) {
                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to update favorites'),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.redAccent : Colors.grey,
                            size: 30,
                          ),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Rating and release date
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber),
                    const SizedBox(width: 6),
                    Text(
                      game.rating.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 25),
                    const Icon(Icons.calendar_month, color: AppTheme.secondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        game.released ?? 'Release date unknown',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // Genres
                const Text(
                  'Genres',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                if (game.genres.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: game.genres.map((genre) {
                      return Chip(
                        label: Text(genre),
                        backgroundColor: AppTheme.cardColor,
                        side: const BorderSide(color: AppTheme.primary),
                      );
                    }).toList(),
                  )
                else
                  const Text(
                    'No genres available',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),

                const SizedBox(height: 28),

                // Description
                const Text(
                  'About This Game',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                Text(
                  game.description?.trim().isNotEmpty == true
                      ? game.description!
                      : 'No description available.',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.7,
                    color: AppTheme.textSecondary,
                  ),
                ),

                const SizedBox(height: 35),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppTheme.cardColor,
      child: const Center(
        child: Icon(
          Icons.sports_esports,
          size: 70,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }
}
