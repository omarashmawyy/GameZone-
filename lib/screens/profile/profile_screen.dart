
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../widget/common_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _editProfile() async {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;

    if (user == null) return;

    final usernameController = TextEditingController(
      text: user.displayName ?? '',
    );
    final imageController = TextEditingController(
      text: user.photoURL ?? '',
    );

    final formKey = GlobalKey<FormState>();
    final messenger = ScaffoldMessenger.of(context);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                24,
                20,
                20 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Edit Profile',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: usernameController,
                        maxLength: 25,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Username cannot be empty';
                          }

                          if (value.trim().length < 3) {
                            return 'Username must be at least 3 characters';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: imageController,
                        keyboardType: TextInputType.url,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Profile Image URL',
                          prefixIcon: Icon(Icons.image_outlined),
                          hintText: 'https://example.com/image.jpg',
                        ),
                        validator: (value) {
                          final url = value?.trim() ?? '';

                          if (url.isEmpty) return null;

                          final uri = Uri.tryParse(url);

                          if (uri == null ||
                              !uri.hasScheme ||
                              (uri.scheme != 'https' &&
                                  uri.scheme != 'http') ||
                              uri.host.isEmpty) {
                            return 'Please enter a valid image URL';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) {
                                    return;
                                  }

                                  setSheetState(() {
                                    isSaving = true;
                                  });

                                  try {
                                    final username =
                                        usernameController.text.trim();
                                    final imageUrl =
                                        imageController.text.trim();

                                    await user.updateDisplayName(username);

                                    await user.updatePhotoURL(
                                      imageUrl.isEmpty ? null : imageUrl,
                                    );

                                    await _firestore
                                        .collection('users')
                                        .doc(user.uid)
                                        .set({
                                      'username': username,
                                      'profileImage': imageUrl,
                                    }, SetOptions(merge: true));

                                    await auth.refreshCurrentUser();

                                    if (!mounted ||
                                        !sheetContext.mounted) {
                                      return;
                                    }

                                    setState(() {});

                                    Navigator.pop(sheetContext);

                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Profile updated successfully!',
                                        ),
                                      ),
                                    );
                                  } catch (e) {
                                    if (!sheetContext.mounted) return;

                                    ScaffoldMessenger.of(sheetContext)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Could not update profile: $e',
                                        ),
                                      ),
                                    );
                                  } finally {
                                    if (sheetContext.mounted) {
                                      setSheetState(() {
                                        isSaving = false;
                                      });
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: Colors.black,
                            disabledBackgroundColor:
                                AppTheme.primary.withValues(alpha: 0.5),
                            padding: const EdgeInsets.all(15),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : const Text(
                                  'Save Changes',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    usernameController.dispose();
    imageController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    final name = user?.displayName?.isNotEmpty == true
        ? user!.displayName!
        : 'Gamer';

    final email = user?.email ?? 'No email available';
    final imageUrl = user?.photoURL ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MY PROFILE',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.3,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => _showSettings(context),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildProfileHeader(name, email, imageUrl),
            const SizedBox(height: 25),
            _buildStatistics(user?.uid),
            const SizedBox(height: 28),
            const GameSectionTitle(
              title: 'My Gaming Activity',
              subtitle: 'Your gaming overview',
              icon: Icons.bar_chart_rounded,
            ),
            const SizedBox(height: 15),
            _buildActivityCard(),
            const SizedBox(height: 28),
            const GameSectionTitle(
              title: 'Account',
              subtitle: 'Manage your account',
              icon: Icons.manage_accounts_outlined,
            ),
            const SizedBox(height: 15),
            _buildAccountOptions(context, auth),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(
    String name,
    String email,
    String imageUrl,
  ) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.primary,
                width: 2,
              ),
            ),
            child: _buildAvatar(imageUrl),
          ),
          const SizedBox(height: 15),
          Text(
            name,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            email,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit Profile'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(
                color: AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String imageUrl) {
    return CircleAvatar(
      radius: 43,
      backgroundColor: AppTheme.background,
      child: ClipOval(
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                width: 86,
                height: 86,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person,
                  size: 48,
                  color: AppTheme.primary,
                ),
              )
            : const Icon(
                Icons.person,
                size: 48,
                color: AppTheme.primary,
              ),
      ),
    );
  }

  Widget _buildStatistics(String? uid) {
    if (uid == null) {
      return Row(
        children: [
          Expanded(
            child: _buildStatCard(
              icon: Icons.sports_esports,
              value: '—',
              label: 'Games Played',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              icon: Icons.favorite,
              value: '—',
              label: 'Favorites',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatCard(
              icon: Icons.groups,
              value: '0',
              label: 'Posts',
            ),
          ),
        ],
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('posts')
          .where('userId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        String postCount;

        if (snapshot.hasError) {
          postCount = '—';
        } else if (snapshot.connectionState ==
            ConnectionState.waiting) {
          postCount = '...';
        } else {
          postCount = '${snapshot.data?.docs.length ?? 0}';
        }

        return Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.sports_esports,
                value: '—',
                label: 'Games Played',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.favorite,
                value: '—',
                label: 'Favorites',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.groups,
                value: postCount,
                label: 'Posts',
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 17,
        horizontal: 5,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppTheme.primary,
            size: 25,
          ),
          const SizedBox(height: 9),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.query_stats,
            size: 42,
            color: AppTheme.primary,
          ),
          SizedBox(height: 12),
          Text(
            'Your gaming journey starts here!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Explore games and build your gaming profile.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountOptions(
    BuildContext context,
    AuthProvider auth,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildOption(
            icon: Icons.person_outline,
            title: 'Personal Information',
            onTap: _editProfile,
          ),
          const Divider(height: 1, color: Colors.white10),
          _buildOption(
            icon: Icons.notifications_none,
            title: 'Notifications',
            onTap: () => _showMessage(context, 'Notifications'),
          ),
          const Divider(height: 1, color: Colors.white10),
          _buildOption(
            icon: Icons.help_outline,
            title: 'Help & Support',
            onTap: () => _showMessage(context, 'Help & Support'),
          ),
          const Divider(height: 1, color: Colors.white10),
          _buildOption(
            icon: Icons.logout,
            title: 'Logout',
            iconColor: Colors.redAccent,
            onTap: () => _logout(context, auth),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: const Text(
            'Logout',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Are you sure you want to logout?',
            style: TextStyle(color: AppTheme.secondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                false,
              ),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                true,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout != true || !context.mounted) return;

    final favoritesProvider = context.read<FavoritesProvider>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      await auth.logout();

      await favoritesProvider.clearFavorites();
    } catch (e) {
      if (!context.mounted) return;

      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not log out. Please try again.',
          ),
        ),
      );
    }
  }

  Widget _buildOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = AppTheme.primary,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: iconColor),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppTheme.textSecondary,
      ),
    );
  }

  void _showSettings(BuildContext context) {
    _showMessage(context, 'Settings');
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$message will be available soon.'),
        backgroundColor: AppTheme.cardColor,
      ),
    );
  }
}
