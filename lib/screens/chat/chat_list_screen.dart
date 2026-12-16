
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/chat_service.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  static const Color _background = Color(0xFF101014);
  static const Color _yellow = Color(0xFFFFD34E);

  final ChatService _chatService = ChatService();

  late Stream<QuerySnapshot<Map<String, dynamic>>> _chatsStream;

  @override
  void initState() {
    super.initState();
    _chatsStream = _chatService.getMyChats();
  }

  void _openNewChat() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NewChatScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) {
      return const Scaffold(
        backgroundColor: _background,
        body: _ChatState(
          icon: Icons.lock_outline,
          title: 'Login required',
          subtitle: 'Please login to view your conversations.',
        ),
      );
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        title: const Text(
          'Messages',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 23),
        ),
        actions: [
          IconButton(
            tooltip: 'New Chat',
            icon: const Icon(Icons.edit_square, color: _yellow),
            onPressed: _openNewChat,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _chatsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            debugPrint('CHAT LIST ERROR: ${snapshot.error}');

            return _ChatState(
              icon: Icons.error_outline,
              title: 'Could not load conversations',
              subtitle: _errorMessage(snapshot.error),
              action: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _chatsStream = _chatService.getMyChats();
                  });
                },
                icon: const Icon(Icons.refresh, color: _yellow),
                label: const Text(
                  'Try again',
                  style: TextStyle(color: _yellow),
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _yellow),
            );
          }

          final chats = snapshot.data?.docs ?? [];

          final currentUserId =
              FirebaseAuth.instance.currentUser?.uid;

          if (currentUserId == null) {
            return const _ChatState(
              icon: Icons.lock_outline,
              title: 'Login required',
              subtitle: 'Please login again.',
            );
          }

          final validChats = chats.where((doc) {
            final participants = doc.data()['participants'];

            return participants is List &&
                participants.contains(currentUserId);
          }).toList();

          if (validChats.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _ChatState(
                    icon: Icons.chat_bubble_outline,
                    title: 'No conversations yet',
                    subtitle: 'Add friends and start chatting!',
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _yellow,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: _openNewChat,
                    icon: const Icon(Icons.add_comment),
                    label: const Text('Start New Chat'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: validChats.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final chat = validChats[index].data();

              final participants =
                  List<String>.from(chat['participants'] ?? []);

              final otherUserId = participants.firstWhere(
                (id) => id != currentUserId,
                orElse: () => '',
              );

              if (otherUserId.isEmpty) {
                return const SizedBox.shrink();
              }

              final lastMessageAt = chat['lastMessageAt'] is Timestamp
                  ? chat['lastMessageAt'] as Timestamp
                  : null;

              return _ConversationTile(
                chatService: _chatService,
                otherUserId: otherUserId,
                lastMessage: chat['lastMessage']?.toString() ?? '',
                lastMessageAt: lastMessageAt,
              );
            },
          );
        },
      ),
    );
  }

  String _errorMessage(Object? error) {
    final value = error.toString();

    if (value.contains('permission-denied')) {
      return 'Firestore denied access. Check your Firestore Rules.';
    }

    if (value.contains('failed-precondition')) {
      return 'A Firestore index may be missing.';
    }

    if (value.contains('unavailable')) {
      return 'Firebase is unavailable. Check your internet connection.';
    }

    return 'An unexpected Firebase error occurred.';
  }
}

// NEW CHAT SCREEN - FRIENDS ONLY

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  static const Color _background = Color(0xFF101014);
  static const Color _card = Color(0xFF1B1B21);
  static const Color _yellow = Color(0xFFFFD34E);

  final ChatService _chatService = ChatService();
  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        title: const Text(
          'New Chat',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: uid == null
          ? const _ChatState(
              icon: Icons.lock_outline,
              title: 'Login required',
              subtitle: 'Please login first.',
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.trim().toLowerCase();
                      });
                    },
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search your friends...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: _yellow,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(
                                Icons.close,
                                color: Colors.grey,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: _card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<
                      QuerySnapshot<Map<String, dynamic>>>(
                    stream: _chatService.getMyFriends(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        debugPrint(
                          'FRIENDS STREAM ERROR: ${snapshot.error}',
                        );

                        return const _ChatState(
                          icon: Icons.error_outline,
                          title: 'Could not load friends',
                          subtitle: 'Check Firestore permissions.',
                        );
                      }

                      if (snapshot.connectionState ==
                              ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: _yellow,
                          ),
                        );
                      }

                      final friendships = snapshot.data?.docs ?? [];

                      final friendIds = friendships
                          .map((doc) {
                            final users =
                                List<String>.from(
                              doc.data()['users'] ?? [],
                            );

                            return users.firstWhere(
                              (id) => id != uid,
                              orElse: () => '',
                            );
                          })
                          .where((id) => id.isNotEmpty)
                          .toSet()
                          .toList();

                      if (friendIds.isEmpty) {
                        return const _ChatState(
                          icon: Icons.people_outline,
                          title: 'No friends yet',
                          subtitle:
                              'Add friends first to start chatting.',
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        itemCount: friendIds.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final friendId = friendIds[index];

                          return StreamBuilder<
                              DocumentSnapshot<Map<String, dynamic>>>(
                            stream: _chatService.getUser(friendId),
                            builder: (context, userSnapshot) {
                              if (userSnapshot.hasError) {
                                return const SizedBox.shrink();
                              }

                              if (!userSnapshot.hasData ||
                                  !userSnapshot.data!.exists) {
                                return const SizedBox.shrink();
                              }

                              final user =
                                  userSnapshot.data!.data() ?? {};

                              final username =
                                  user['username']?.toString() ?? 'Gamer';

                              final email =
                                  user['email']?.toString() ?? '';

                              final imageUrl =
                                  user['profileImage']?.toString() ?? '';

                              final matches =
                                  username.toLowerCase().contains(
                                        _searchQuery,
                                      ) ||
                                      email.toLowerCase().contains(
                                        _searchQuery,
                                      );

                              if (!matches) {
                                return const SizedBox.shrink();
                              }

                              return Card(
                                color: _card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ListTile(
                                  contentPadding:
                                      const EdgeInsets.all(12),
                                  leading: _UserAvatar(
                                    username: username,
                                    imageUrl: imageUrl,
                                    radius: 26,
                                  ),
                                  title: Text(
                                    username,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'Friend',
                                    style: TextStyle(color: _yellow),
                                  ),
                                  trailing: const Icon(
                                    Icons.chat_bubble_outline,
                                    color: _yellow,
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ChatConversationScreen(
                                          userName: username,
                                          receiverId: friendId,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

// CONVERSATION TILE

class _ConversationTile extends StatelessWidget {
  final ChatService chatService;
  final String otherUserId;
  final String lastMessage;
  final Timestamp? lastMessageAt;

  const _ConversationTile({
    required this.chatService,
    required this.otherUserId,
    required this.lastMessage,
    required this.lastMessageAt,
  });

  static const Color _card = Color(0xFF1B1B21);
  static const Color _yellow = Color(0xFFFFD34E);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: chatService.getUser(otherUserId),
      builder: (context, snapshot) {
        if (snapshot.hasError ||
            !snapshot.hasData ||
            !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final user = snapshot.data!.data() ?? {};
        final username = user['username']?.toString() ?? 'Gamer';
        final imageUrl = user['profileImage']?.toString() ?? '';

        return StreamBuilder<int>(
          stream: chatService.getUnreadCount(otherUserId),
          builder: (context, unreadSnapshot) {
            final unreadCount = unreadSnapshot.data ?? 0;
            final hasUnread = unreadCount > 0;

            return Card(
              color: _card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: Stack(
                  children: [
                    _UserAvatar(
                      username: username,
                      imageUrl: imageUrl,
                      radius: 27,
                    ),
                    if (hasUnread)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _yellow,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _card,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                title: Text(
                  username,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight:
                        hasUnread ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: hasUnread ? Colors.white : Colors.grey,
                    fontWeight:
                        hasUnread ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatDate(lastMessageAt),
                      style: const TextStyle(
                        color: _yellow,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (hasUnread)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: const BoxDecoration(
                          color: _yellow,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatConversationScreen(
                        userName: username,
                        receiverId: otherUserId,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '';

    final date = timestamp.toDate();
    final now = DateTime.now();

    final sameDay = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;

    if (sameDay) {
      return '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    }

    if (now.difference(date).inDays < 7 && date.isBefore(now)) {
      const weekdays = [
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
        'Sun',
      ];

      return weekdays[date.weekday - 1];
    }

    return '${date.day}/${date.month}/${date.year}';
  }
}

// CHAT CONVERSATION SCREEN

class ChatConversationScreen extends StatefulWidget {
  final String userName;
  final String receiverId;

  const ChatConversationScreen({
    super.key,
    required this.userName,
    required this.receiverId,
  });

  @override
  State<ChatConversationScreen> createState() =>
      _ChatConversationScreenState();
}

class _ChatConversationScreenState
    extends State<ChatConversationScreen> {
  static const Color _background = Color(0xFF101014);
  static const Color _yellow = Color(0xFFFFD34E);

  final ChatService _chatService = ChatService();
  final TextEditingController _messageController =
      TextEditingController();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _messagesStream;

  bool _isSending = false;
  bool _isMarkingSeen = false;

  @override
  void initState() {
    super.initState();
    _messagesStream = _chatService.getMessages(widget.receiverId);
  }

  Future<void> _markIncomingMessagesAsSeen() async {
    if (_isMarkingSeen) return;

    _isMarkingSeen = true;

    try {
      await _chatService.markMessagesAsSeen(widget.receiverId);
    } catch (error, stackTrace) {
      debugPrint('MARK AS SEEN ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isMarkingSeen = false;
    }
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await _chatService.sendMessage(
        receiverId: widget.receiverId,
        message: message,
      );
    } catch (error, stackTrace) {
      debugPrint('SEND MESSAGE SCREEN ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      _messageController.text = message;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not send message: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId =
        FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        title: Text(
          widget.userName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _messagesStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  debugPrint('MESSAGES STREAM ERROR: ${snapshot.error}');

                  return const _ChatState(
                    icon: Icons.error_outline,
                    title: 'Could not load messages',
                    subtitle:
                        'Check the Debug Console for the Firebase error.',
                  );
                }

                if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: _yellow,
                    ),
                  );
                }

                final messages = snapshot.data?.docs ?? [];

                if (messages.isEmpty) {
                  return const _ChatState(
                    icon: Icons.chat_bubble_outline,
                    title: 'Start the conversation!',
                    subtitle: 'Send your first message below.',
                  );
                }

                final hasUnreadIncoming = messages.any((message) {
                  final data = message.data();

                  return data['receiverId'] == currentUserId &&
                      data['isSeen'] != true;
                });

                if (hasUnreadIncoming) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _markIncomingMessagesAsSeen();
                    }
                  });
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();
                    final isMe = data['senderId'] == currentUserId;

                    final timestamp = data['createdAt'] is Timestamp
                        ? (data['createdAt'] as Timestamp).toDate()
                        : null;

                    final time = timestamp == null
                        ? ''
                        : TimeOfDay.fromDateTime(timestamp)
                            .format(context);

                    final isSeen = data['isSeen'] == true;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth:
                              MediaQuery.of(context).size.width * 0.75,
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? _yellow
                              : const Color(0xFF1B1B21),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              data['text']?.toString() ?? '',
                              style: TextStyle(
                                color:
                                    isMe ? Colors.black : Colors.white,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  time,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMe
                                        ? Colors.black54
                                        : Colors.white54,
                                  ),
                                ),
                                if (isMe) ...[
                                  const SizedBox(width: 5),
                                  Icon(
                                    isSeen
                                        ? Icons.done_all
                                        : Icons.done,
                                    size: 14,
                                    color: isSeen
                                        ? Colors.blue
                                        : Colors.black54,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: const Color(0xFF1B1B21),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle:
                            const TextStyle(color: Colors.grey),
                        filled: true,
                        fillColor: _background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: _isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _yellow,
                            ),
                          )
                        : const Icon(Icons.send),
                    color: _yellow,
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

// USER AVATAR

class _UserAvatar extends StatelessWidget {
  final String username;
  final String imageUrl;
  final double radius;

  const _UserAvatar({
    required this.username,
    required this.imageUrl,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFFFD34E),
      child: Text(
        username.isNotEmpty ? username[0].toUpperCase() : 'G',
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    if (imageUrl.trim().isEmpty) {
      return fallback;
    }

    return ClipOval(
      child: Image.network(
        imageUrl,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;

          return SizedBox(
            width: radius * 2,
            height: radius * 2,
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFFFFD34E),
              ),
            ),
          );
        },
      ),
    );
  }
}

// EMPTY / ERROR STATES

class _ChatState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const _ChatState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 58, color: Colors.grey),
            const SizedBox(height: 15),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
