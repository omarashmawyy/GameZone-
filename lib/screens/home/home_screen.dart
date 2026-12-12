import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../models/game_model.dart';
import '../../core/theme/app_theme.dart';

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
        title: const Text(
          'GameZone',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          // Search Button
          IconButton(
            tooltip: 'Search Games',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
          ),

          // Favorites Button
          IconButton(
            tooltip: 'My Favorites',
            icon: const Icon(Icons.favorite, color: Colors.redAccent),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FavoritesScreen(),
                ),
              );
            },
          ),

          // Logout Button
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
        child: RefreshIndicator(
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
              // Welcome Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.sports_esports,
                      size: 55,
                      color: AppTheme.primary,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'Welcome, ${user?.displayName ?? 'Gamer'}!',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      user?.email ?? '',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Ready to explore the gaming world?',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Popular Games
              _buildGameSection(
                title: 'Popular Games',
                subtitle: 'Top rated games',
                icon: Icons.local_fire_department,
                games: games.popularGames,
                isLoading: games.isLoading,
                error: games.errorMessage,
                onRetry: games.loadPopularGames,
              ),

              const SizedBox(height: 28),

              // Trending Games
              _buildGameSection(
                title: 'Trending Games',
                subtitle: 'Most popular among players',
                icon: Icons.trending_up,
                games: games.trendingGames,
                isLoading: games.isLoading,
                error: games.errorMessage,
                onRetry: games.loadTrendingGames,
              ),

              const SizedBox(height: 28),

              // Upcoming Games
              _buildGameSection(
                title: 'Upcoming Games',
                subtitle: 'Games to look forward to',
                icon: Icons.calendar_month,
                games: games.upcomingGames,
                isLoading: games.isLoading,
                error: games.errorMessage,
                onRetry: games.loadUpcomingGames,
              ),

              const SizedBox(height: 30),
            ],
          ),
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
          child: Row(
            children: [
              Icon(icon, color: AppTheme.primary, size: 25),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
          const SizedBox(
            height: 180,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (error != null)
          SizedBox(
            height: 160,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 30,
                  ),

                  const SizedBox(height: 8),

                  const Text('Could not load games'),

                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          )
        else
          const SizedBox(
            height: 100,
            child: Center(child: Text('No games available')),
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
              builder: (context) => GameDetailsScreen(gameId: game.id),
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
