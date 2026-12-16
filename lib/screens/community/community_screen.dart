
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/community_service.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final CommunityService _service = CommunityService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _postsStream;

  @override
  void initState() {
    super.initState();
    _postsStream = _service.getPosts();
  }

  void _showCreatePost() {
    final contentController = TextEditingController();
    final gameController = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        bool isPublishing = false;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                24,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Create a Post',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: gameController,
                      maxLength: 40,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Game name (optional)',
                        prefixIcon: Icon(Icons.sports_esports),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contentController,
                      maxLines: 4,
                      maxLength: 300,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'What are you playing today?',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isPublishing
                            ? null
                            : () async {
                                final content =
                                    contentController.text.trim();

                                if (content.isEmpty) {
                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please write something first.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                setSheetState(() {
                                  isPublishing = true;
                                });

                                try {
                                  await _service.createPost(
                                    content: content,
                                    game: gameController.text.trim(),
                                  );

                                  if (!sheetContext.mounted) return;

                                  Navigator.pop(sheetContext);

                                  if (mounted) {
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Post published successfully!',
                                        ),
                                      ),
                                    );
                                  }
                                } catch (e, stackTrace) {
                                  debugPrint('CREATE POST ERROR: $e');
                                  debugPrintStack(
                                    stackTrace: stackTrace,
                                  );

                                  if (!sheetContext.mounted) return;

                                  ScaffoldMessenger.of(sheetContext)
                                      .showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Could not publish post: $e',
                                      ),
                                    ),
                                  );

                                  setSheetState(() {
                                    isPublishing = false;
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.black,
                          disabledBackgroundColor:
                              AppTheme.primary.withValues(alpha: 0.5),
                          padding: const EdgeInsets.all(14),
                        ),
                        child: isPublishing
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black,
                                ),
                              )
                            : const Text(
                                'Publish Post',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      contentController.dispose();
      gameController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'COMMUNITY',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.3,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Create Post',
            onPressed: _showCreatePost,
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _postsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              debugPrint(
                'COMMUNITY POSTS ERROR: ${snapshot.error}',
              );
              debugPrintStack(
                stackTrace: snapshot.stackTrace,
              );

              return _CommunityState(
                icon: Icons.error_outline,
                title: 'Could not load posts',
                subtitle: snapshot.error.toString(),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppTheme.primary,
                ),
              );
            }

            final posts = snapshot.data?.docs ?? [];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildCommunityHeader(posts.length),
                const SizedBox(height: 22),
                _buildCreatePostButton(),
                const SizedBox(height: 24),
                const Text(
                  'Latest Posts',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                if (posts.isEmpty)
                  const _CommunityState(
                    icon: Icons.forum_outlined,
                    title: 'No posts yet',
                    subtitle: 'Be the first to share something!',
                  )
                else
                  ...posts.map(_buildPostCard),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCommunityHeader(int postCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.groups,
            size: 38,
            color: AppTheme.primary,
          ),
          const SizedBox(height: 12),
          const Text(
            'Welcome to the Community',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Connect with gamers, share your experiences and discover new games.',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStat('Posts', '$postCount'),
              const SizedBox(width: 24),
              _buildStat('Platform', 'GAME ZONE'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.primary,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildCreatePostButton() {
    return InkWell(
      onTap: _showCreatePost,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white10),
        ),
        child: const Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.primary,
              child: Icon(
                Icons.person,
                color: AppTheme.background,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Share something with gamers...',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
            Icon(
              Icons.add_circle,
              color: AppTheme.primary,
              size: 27,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPostCard(
    QueryDocumentSnapshot<Map<String, dynamic>> postDoc,
  ) {
    final post = postDoc.data();
    final postId = postDoc.id;

    final username = post['username']?.toString() ?? 'Gamer';
    final imageUrl = post['profileImage']?.toString() ?? '';
    final content = post['content']?.toString() ?? '';

    final gameValue = post['game']?.toString() ?? '';
    final game = gameValue.trim().isEmpty
        ? 'Gaming'
        : gameValue.trim();

    final likesCount =
        (post['likesCount'] as num?)?.toInt() ?? 0;
    final commentsCount =
        (post['commentsCount'] as num?)?.toInt() ?? 0;

    final timestamp = post['createdAt'] is Timestamp
        ? (post['createdAt'] as Timestamp).toDate()
        : null;

    final timeText =
        timestamp == null ? 'Just now' : _formatTime(timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CommunityAvatar(
                username: username,
                imageUrl: imageUrl,
                radius: 23,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      timeText,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.public,
                color: AppTheme.textSecondary,
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              game,
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          Row(
            children: [
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: _service.getLikeStatus(postId),
                builder: (context, likeSnapshot) {
                  final liked =
                      likeSnapshot.data?.exists ?? false;

                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      try {
                        await _service.toggleLike(postId);
                      } catch (e, stackTrace) {
                        debugPrint('TOGGLE LIKE ERROR: $e');
                        debugPrintStack(
                          stackTrace: stackTrace,
                        );

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not update like: $e',
                            ),
                          ),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            liked
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: liked
                                ? Colors.redAccent
                                : AppTheme.textSecondary,
                            size: 21,
                          ),
                          const SizedBox(width: 6),
                          Text('$likesCount'),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 25),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CommentsScreen(
                        postId: postId,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        color: AppTheme.textSecondary,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text('$commentsCount'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime date) {
    final difference = DateTime.now().difference(date);

    if (difference.inSeconds < 60) return 'Just now';

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    }

    return '${date.day}/${date.month}/${date.year}';
  }
}

// =====================================
// COMMENTS SCREEN
// =====================================

class CommentsScreen extends StatefulWidget {
  final String postId;

  const CommentsScreen({
    super.key,
    required this.postId,
  });

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final CommunityService _service = CommunityService();
  final TextEditingController _controller =
      TextEditingController();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _commentsStream;

  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _commentsStream = _service.getComments(widget.postId);
  }

  Future<void> _sendComment() async {
    final content = _controller.text.trim();

    if (content.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
    });

    _controller.clear();

    try {
      await _service.addComment(
        postId: widget.postId,
        content: content,
      );
    } catch (e, stackTrace) {
      debugPrint('SEND COMMENT ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      _controller.text = content;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not send comment: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Comments',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _commentsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  debugPrint(
                    'GET COMMENTS ERROR: ${snapshot.error}',
                  );

                  return _CommunityState(
                    icon: Icons.error_outline,
                    title: 'Could not load comments',
                    subtitle: snapshot.error.toString(),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primary,
                    ),
                  );
                }

                final comments = snapshot.data?.docs ?? [];

                if (comments.isEmpty) {
                  return const _CommunityState(
                    icon: Icons.chat_bubble_outline,
                    title: 'No comments yet',
                    subtitle: 'Be the first to comment!',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.length,
                  separatorBuilder: (_, _) =>
                      const Divider(
                    color: Colors.white10,
                    height: 16,
                  ),
                  itemBuilder: (context, index) {
                    final comment = comments[index].data();

                    final username =
                        comment['username']?.toString() ?? 'Gamer';
                    final content =
                        comment['content']?.toString() ?? '';

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _CommunityAvatar(
                          username: username,
                          imageUrl: '',
                          radius: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                username,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                content,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: AppTheme.cardColor,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 3,
                      maxLength: 300,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Write a comment...',
                        counterText: '',
                        filled: true,
                        fillColor: AppTheme.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Send comment',
                    onPressed: _isSending ? null : _sendComment,
                    icon: _isSending
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.primary,
                            ),
                          )
                        : const Icon(Icons.send),
                    color: AppTheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================
// COMMUNITY AVATAR
// =====================================

class _CommunityAvatar extends StatelessWidget {
  final String username;
  final String imageUrl;
  final double radius;

  const _CommunityAvatar({
    required this.username,
    required this.imageUrl,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.primary,
      child: ClipOval(
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackAvatar(),
              )
            : _fallbackAvatar(),
      ),
    );
  }

  Widget _fallbackAvatar() {
    return Center(
      child: Text(
        username.isNotEmpty
            ? username[0].toUpperCase()
            : 'G',
        style: const TextStyle(
          color: AppTheme.background,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// =====================================
// EMPTY / ERROR STATE
// =====================================

class _CommunityState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _CommunityState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 55,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 15),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
