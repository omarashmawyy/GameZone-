import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../models/favorite_model.dart';
import '../../core/theme/app_theme.dart';
import '../favorites/favorites_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GameZone'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
            },
          ),
        ],
      ),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.sports_esports,
                    size: 100,
                    color: AppTheme.primary,
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Welcome, ${user?.displayName ?? 'Gamer'}!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(user?.email ?? ''),

                  const SizedBox(height: 20),

                  const Text(
                    'Ready to explore the gaming world?',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),

                  const SizedBox(height: 30),

                  Text(
                    'Saved Games: ${favorites.favoritesCount}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Add test game
                  ElevatedButton.icon(
                    icon: const Icon(Icons.favorite_border),
                    label: const Text('Add Test Game'),

                    onPressed: () async {
                      final success = await favorites.addFavorite(
                        const FavoriteModel(
                          gameId: 3498,
                          name: 'Grand Theft Auto V',
                          imageUrl: '',
                          rating: 4.5,
                        ),
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? 'Game added to favorites'
                                : 'Failed to add game',
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 15),

                  // Open favorites screen
                  ElevatedButton.icon(
                    icon: const Icon(Icons.favorite),
                    label: const Text('View Favorites'),

                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: favorites,
                            child: const FavoritesScreen(),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
