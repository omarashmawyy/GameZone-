import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../models/game_model.dart';
import '../../core/theme/app_theme.dart';
import '../../widget/common_widgets.dart';

import '../details/game_details_screen.dart';
import '../search/search_screen.dart';
import '../favorites/favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final games = context.read<GameProvider>();

      games.loadPopularGames();
      games.loadTrendingGames();
      games.loadUpcomingGames();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final games = context.watch<GameProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sports_esports, color: AppTheme.primary),
            SizedBox(width: 10),
            Text(
              'GAME ZONE',
              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Search Games',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'My Favorites',
            icon: const Icon(Icons.favorite, color: Colors.redAccent),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritesScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final favorites = context.read<FavoritesProvider>();
              try {
                await auth.logout();
                await favorites.clearFavorites();
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not log out. Please try again.'),
                  ),
                );
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          onRefresh: () async {
            await Future.wait([
              games.loadPopularGames(),
              games.loadTrendingGames(),
              games.loadUpcomingGames(),
            ]);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              _buildWelcomeSection(
                user?.displayName ?? 'Gamer',
                user?.email ?? '',
              ),

              const SizedBox(height: 30),

              _buildGameSection(
                title: 'Popular Games',
                subtitle: 'Top rated games',
                icon: Icons.local_fire_department,
                games: games.popularGames,
                isLoading: games.isLoadingPopular,
                error: games.popularError,
                onRetry: games.loadPopularGames,
              ),

              const SizedBox(height: 28),

              _buildGameSection(
                title: 'Trending Games',
                subtitle: 'Most popular among players',
                icon: Icons.trending_up,
                games: games.trendingGames,
                isLoading: games.isLoadingTrending,
                error: games.trendingError,
                onRetry: games.loadTrendingGames,
              ),

              const SizedBox(height: 28),

              _buildGameSection(
                title: 'Upcoming Games',
                subtitle: 'Games to look forward to',
                icon: Icons.calendar_month,
                games: games.upcomingGames,
                isLoading: games.isLoadingUpcoming,
                error: games.upcomingError,
                onRetry: games.loadUpcomingGames,
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeSection(String name, String email) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.sports_esports, size: 45, color: AppTheme.primary),
            const SizedBox(height: 12),
            Text(
              'Welcome, $name!',
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            if (email.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                email,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Ready to explore the gaming world?',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<GameModel> games,
    required bool isLoading,
    required String? error,
    required Future<void> Function() onRetry,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GameSectionTitle(title: title, subtitle: subtitle, icon: icon),
        ),

        const SizedBox(height: 15),

        if (games.isNotEmpty)
          SizedBox(
            height: 235,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: games.length,
              itemBuilder: (context, index) {
                return _buildGameCard(games[index]);
              },
            ),
          )
        else if (isLoading)
          const SizedBox(height: 180, child: GameLoadingWidget())
        else if (error != null)
          SizedBox(
            height: 160,
            child: GameErrorWidget(message: error, onRetry: onRetry),
          )
        else
          const SizedBox(
            height: 120,
            child: GameEmptyWidget(message: 'No games available'),
          ),
      ],
    );
  }

  Widget _buildGameCard(GameModel game) {
    return Container(
      width: 155,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GameDetailsScreen(gameId: game.id),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 125,
              width: double.infinity,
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
                padding: const EdgeInsets.all(9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          game.rating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 12),
                        ),
                        const Spacer(),
                        if (game.released != null)
                          Flexible(
                            child: Text(
                              game.released!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: Colors.grey.shade800,
      child: const Center(
        child: Icon(Icons.sports_esports, size: 40, color: Colors.white54),
      ),
    );
  }
}
