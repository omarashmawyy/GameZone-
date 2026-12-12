import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/profile_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../core/theme/app_theme.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ProfileProvider>().loadProfile();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final favorites = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: profile.isLoading
            ? const Center(child: CircularProgressIndicator())
            : profile.errorMessage != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(profile.errorMessage!),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: profile.loadProfile,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : _buildProfile(profile, favorites.favoritesCount),
      ),
    );
  }

  Widget _buildProfile(ProfileProvider profile, int favoritesCount) {
    final user = profile.userProfile;

    if (user == null) {
      return const Center(child: Text('Profile not found.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: AppTheme.cardColor,
            child: user.profileImage.isEmpty
                ? const Icon(Icons.person, size: 55, color: AppTheme.primary)
                : ClipOval(
                    child: Image.network(
                      user.profileImage,
                      width: 110,
                      height: 110,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.person, size: 55),
                    ),
                  ),
          ),

          const SizedBox(height: 16),

          Text(
            user.username,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 6),

          Text(
            user.email,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),

          const SizedBox(height: 25),

          Card(
            color: AppTheme.cardColor,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat('Saved Games', '$favoritesCount', Icons.favorite),
                  _buildStat(
                    'Genres',
                    '${user.favoriteGenres.length}',
                    Icons.category,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 25),

          _buildSectionTitle('Account Information'),

          _buildInfoTile(Icons.person_outline, 'Username', user.username),

          _buildInfoTile(Icons.email_outlined, 'Email', user.email),

          _buildInfoTile(
            Icons.calendar_today_outlined,
            'Member Since',
            user.createdAt == null
                ? 'Not available'
                : '${user.createdAt!.day}/${user.createdAt!.month}/${user.createdAt!.year}',
          ),

          const SizedBox(height: 20),

          _buildSectionTitle('Favorite Genres'),

          if (user.favoriteGenres.isEmpty)
            const Text(
              'No favorite genres selected yet.',
              style: TextStyle(color: AppTheme.textSecondary),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: user.favoriteGenres.map((genre) {
                return Chip(
                  label: Text(genre),
                  backgroundColor: AppTheme.cardColor,
                );
              }).toList(),
            ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final profileProvider = context.read<ProfileProvider>();

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: profileProvider,
                      child: const EditProfileScreen(),
                    ),
                  ),
                );
              },

              icon: const Icon(Icons.edit),
              label: const Text('Edit Profile'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primary, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(title, style: const TextStyle(color: AppTheme.textSecondary)),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppTheme.primary),
      title: Text(title),
      subtitle: Text(value),
    );
  }
}
