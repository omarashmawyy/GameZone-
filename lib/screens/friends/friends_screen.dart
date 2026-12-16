
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../services/chat_service.dart'; 

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  final ChatService _service = ChatService();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppTheme.cardColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    try {
      await action();
      _showMessage(successMessage);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        elevation: 0,
        title: const Text(
          'Friends',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          indicatorWeight: 3,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          tabs: const [
            Tab(icon: Icon(Icons.people_alt_outlined), text: 'Friends'),
            Tab(icon: Icon(Icons.notifications_outlined), text: 'Requests'),
            Tab(icon: Icon(Icons.person_add_alt_1), text: 'Find'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFriendsTab(),
          _buildRequestsTab(),
          _buildFindTab(),
        ],
      ),
    );
  }

  // FRIENDS TAB

  Widget _buildFriendsTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.getMyFriends(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _stateMessage(
            Icons.error_outline,
            'Could not load friends.',
            subtitle: 'Check your connection and Firestore permissions.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loading();
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _stateMessage(
            Icons.people_outline,
            'No friends yet.',
            subtitle: 'Find players and send them a friend request.',
          );
        }

        final uid = _service.currentUserId;

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final users = List<String>.from(
              docs[index].data()['users'] ?? [],
            );

            final friendId = users.firstWhere(
              (id) => id != uid,
              orElse: () => '',
            );

            if (friendId.isEmpty) {
              return const SizedBox.shrink();
            }

            return _AnimatedCard(
              index: index,
              child: _UserCard(
                service: _service,
                uid: friendId,
                trailing: IconButton(
                  tooltip: 'Remove friend',
                  icon: const Icon(
                    Icons.person_remove_outlined,
                    color: Colors.redAccent,
                  ),
                  onPressed: () => _confirmRemoveFriend(friendId),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmRemoveFriend(String friendId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.cardColor,
        title: const Text(
          'Remove friend?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'This person will be removed from your friends list.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _runAction(
        () => _service.removeFriend(friendId),
        'Friend removed.',
      );
    }
  }

  // REQUESTS TAB

  Widget _buildRequestsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Incoming Requests',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        _buildIncomingRequests(),
        const SizedBox(height: 28),
        const Text(
          'Sent Requests',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        _buildOutgoingRequests(),
      ],
    );
  }

  Widget _buildIncomingRequests() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.getIncomingRequests(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _smallMessage('Could not load incoming requests.');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loading();
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _smallMessage('No incoming requests.');
        }

        return Column(
          children: docs.asMap().entries.map((entry) {
            final index = entry.key;
            final doc = entry.value;
            final senderId = doc.data()['senderId'] as String? ?? '';

            if (senderId.isEmpty) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AnimatedCard(
                index: index,
                child: _UserCard(
                  service: _service,
                  uid: senderId,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Accept',
                        onPressed: () => _runAction(
                          () => _service.acceptFriendRequest(doc.id),
                          'Friend request accepted.',
                        ),
                        icon: const Icon(
                          Icons.check_circle,
                          color: Colors.greenAccent,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Reject',
                        onPressed: () => _runAction(
                          () => _service.rejectFriendRequest(doc.id),
                          'Friend request rejected.',
                        ),
                        icon: const Icon(
                          Icons.cancel,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildOutgoingRequests() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.getOutgoingRequests(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _smallMessage('Could not load sent requests.');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loading();
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _smallMessage('No sent requests.');
        }

        return Column(
          children: docs.asMap().entries.map((entry) {
            final index = entry.key;
            final doc = entry.value;
            final receiverId =
                doc.data()['receiverId'] as String? ?? '';

            if (receiverId.isEmpty) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AnimatedCard(
                index: index,
                child: _UserCard(
                  service: _service,
                  uid: receiverId,
                  subtitle: 'Request pending',
                  trailing: TextButton(
                    onPressed: () => _runAction(
                      () => _service.cancelFriendRequest(receiverId),
                      'Request cancelled.',
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // FIND USERS TAB

  Widget _buildFindTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, usersSnapshot) {
        if (usersSnapshot.hasError) {
          return _stateMessage(
            Icons.error_outline,
            'Could not load users.',
            subtitle: 'Check your Firestore permissions.',
          );
        }

        if (usersSnapshot.connectionState == ConnectionState.waiting) {
          return _loading();
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _service.getMyFriends(),
          builder: (context, friendsSnapshot) {
            if (friendsSnapshot.hasError) {
              return _stateMessage(
                Icons.error_outline,
                'Could not load friends.',
              );
            }

            if (friendsSnapshot.connectionState ==
                ConnectionState.waiting) {
              return _loading();
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _service.getOutgoingRequests(),
              builder: (context, requestsSnapshot) {
                if (requestsSnapshot.hasError) {
                  return _stateMessage(
                    Icons.error_outline,
                    'Could not load requests.',
                  );
                }

                if (requestsSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return _loading();
                }

                final uid = _service.currentUserId;
                final friendIds = <String>{};

                for (final doc in friendsSnapshot.data?.docs ?? []) {
                  friendIds.addAll(
                    List<String>.from(doc.data()['users'] ?? []),
                  );
                }

                final outgoingIds = <String>{};

                for (final doc in requestsSnapshot.data?.docs ?? []) {
                  final id = doc.data()['receiverId'];
                  if (id is String) outgoingIds.add(id);
                }

                final users = usersSnapshot.data?.docs ?? [];

                final availableUsers = users.where((doc) {
                  return doc.id != uid && !friendIds.contains(doc.id);
                }).toList();

                return _FindUsersList(
                  users: availableUsers,
                  outgoingIds: outgoingIds,
                  onSend: (userId) => _runAction(
                    () => _service.sendFriendRequest(userId),
                    'Friend request sent.',
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // COMMON WIDGETS

  Widget _loading() {
    return Center(
      child: CircularProgressIndicator(
        color: AppTheme.primary,
      ),
    );
  }

  Widget _stateMessage(
    IconData icon,
    String title, {
    String? subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 60, color: AppTheme.primary),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _smallMessage(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        message,
        style: const TextStyle(color: Colors.white54),
      ),
    );
  }
}

// FIND USERS LIST

class _FindUsersList extends StatefulWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> users;
  final Set<String> outgoingIds;
  final Future<void> Function(String uid) onSend;

  const _FindUsersList({
    required this.users,
    required this.outgoingIds,
    required this.onSend,
  });

  @override
  State<_FindUsersList> createState() => _FindUsersListState();
}

class _FindUsersListState extends State<_FindUsersList> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  String _userName(Map<String, dynamic> data) {
    return (data['displayName'] ??
            data['name'] ??
            data['username'] ??
            'Player')
        .toString();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredUsers = widget.users.where((doc) {
      final data = doc.data();
      final name = _userName(data).toLowerCase();
      final username = (data['username'] ?? '').toString().toLowerCase();

      return name.contains(_query) || username.contains(_query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _query = value.trim().toLowerCase();
              });
            },
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search players...',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(
                Icons.search,
                color: Colors.white54,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white54,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: AppTheme.cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: filteredUsers.isEmpty
              ? const Center(
                  child: Text(
                    'No players found.',
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredUsers.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = filteredUsers[index];
                    final data = doc.data();
                    final name = _userName(data);
                    final username = (data['username'] ?? '').toString();
                    final alreadySent =
                        widget.outgoingIds.contains(doc.id);

                    return _AnimatedCard(
                      index: index,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cardColor,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            _Avatar(data: data),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    username.isNotEmpty
                                        ? '@$username'
                                        : 'GAME ZONE Player',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            alreadySent
                                ? const Text(
                                    'Pending',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  )
                                : IconButton(
                                    tooltip: 'Add friend',
                                    onPressed: () =>
                                        widget.onSend(doc.id),
                                    icon: Icon(
                                      Icons.person_add_alt_1,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// USER CARD

class _UserCard extends StatelessWidget {
  final ChatService service;
  final String uid;
  final Widget? trailing;
  final String? subtitle;

  const _UserCard({
    required this.service,
    required this.uid,
    this.trailing,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: service.getUser(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _userCardContainer(
            name: 'Player',
            data: const {},
            trailing: trailing,
            subtitle: 'Could not load profile',
          );
        }

        if (!snapshot.hasData) {
          return _userCardContainer(
            name: 'Loading...',
            data: const {},
            trailing: trailing,
          );
        }

        final data = snapshot.data?.data() ?? {};

        if (data.isEmpty) {
          return _userCardContainer(
            name: 'Player',
            data: const {},
            trailing: trailing,
            subtitle: 'Profile unavailable',
          );
        }

        final name = (data['displayName'] ??
                data['name'] ??
                data['username'] ??
                'Player')
            .toString();

        return _userCardContainer(
          name: name,
          data: data,
          trailing: trailing,
          subtitle: subtitle,
        );
      },
    );
  }

  Widget _userCardContainer({
    required String name,
    required Map<String, dynamic> data,
    Widget? trailing,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _Avatar(data: data),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

// AVATAR

class _Avatar extends StatelessWidget {
  final Map<String, dynamic> data;

  const _Avatar({required this.data});

  @override
  Widget build(BuildContext context) {
    final imageUrl = (data['photoUrl'] ??
            data['photoURL'] ??
            data['profileImage'] ??
            '')
        .toString();

    return CircleAvatar(
      radius: 23,
      backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
      backgroundImage:
          imageUrl.startsWith('http') ? NetworkImage(imageUrl) : null,
      child: imageUrl.startsWith('http')
          ? null
          : Icon(
              Icons.person,
              color: AppTheme.primary,
            ),
    );
  }
}

// CARD ANIMATION

class _AnimatedCard extends StatelessWidget {
  final int index;
  final Widget child;

  const _AnimatedCard({
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: 250 + (index * 35).clamp(0, 250),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
