import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../providers/favorites_provider.dart';
import '../../core/theme/app_theme.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<FavoritesProvider>().loadFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('My Favorites (${provider.favoritesCount})')),

      body: SafeArea(child: _buildBody(provider)),
    );
  }

  Widget _buildBody(FavoritesProvider provider) {
    // Loading state
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Error state
    if (provider.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 60,
                color: Colors.redAccent,
              ),

              const SizedBox(height: 16),

              Text(provider.errorMessage!, textAlign: TextAlign.center),

              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: provider.loadFavorites,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    // Empty favorites state
    if (provider.favorites.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.favorite_border, size: 90, color: AppTheme.primary),

              SizedBox(height: 20),

              Text(
                'No favorite games yet',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 10),

              Text(
                'Save games to see them here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    // Display favorite games
    return ListView.builder(
      padding: const EdgeInsets.all(16),

      itemCount: provider.favorites.length,

      itemBuilder: (context, index) {
        final game = provider.favorites[index];

        return Card(
          color: AppTheme.cardColor,
          margin: const EdgeInsets.only(bottom: 15),

          child: ListTile(
            contentPadding: const EdgeInsets.all(12),

            // Game image
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),

              child: SizedBox(
                width: 65,
                height: 65,

                child: game.imageUrl.isEmpty
                    ? const Icon(Icons.sports_esports)
                    : CachedNetworkImage(
                        imageUrl: game.imageUrl,
                        fit: BoxFit.cover,

                        placeholder: (context, url) =>
                            const Center(child: CircularProgressIndicator()),

                        errorWidget: (context, url, error) =>
                            const Icon(Icons.sports_esports),
                      ),
              ),
            ),

            // Game name
            title: Text(
              game.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),

            // Game rating
            subtitle: Text('Rating: ${game.rating.toStringAsFixed(1)}'),

            // Remove favorite button
            trailing: IconButton(
              tooltip: 'Remove from favorites',

              icon: const Icon(Icons.favorite, color: Colors.redAccent),

              onPressed: () async {
                final success = await provider.removeFavorite(game.gameId);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Game removed from favorites'
                          : 'Failed to remove game',
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
