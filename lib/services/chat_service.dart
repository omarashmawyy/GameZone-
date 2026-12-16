
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  String _chatId(String user1, String user2) {
    final users = [user1, user2]..sort();
    return '${users[0]}_${users[1]}';
  }

  // Get all chats belonging to the current user.
  Stream<QuerySnapshot<Map<String, dynamic>>> getMyChats() {
    final uid = currentUserId;

    if (uid == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('chats')
        .where('participants', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .handleError((error, stackTrace) {
      debugPrint('Get chats error: $error');
      debugPrintStack(stackTrace: stackTrace);
    });
  }

  // Get a user's profile.
  Stream<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) {
    if (uid.trim().isEmpty) {
      return const Stream.empty();
    }

    return _firestore.collection('users').doc(uid).snapshots();
  }

  // Send a message and update the chat document.
  Future<void> sendMessage({
    required String receiverId,
    required String message,
  }) async {
    final senderId = currentUserId;
    final text = message.trim();
    final targetId = receiverId.trim();

    if (senderId == null) {
      throw Exception('You must be logged in.');
    }

    if (targetId.isEmpty) {
      throw Exception('Invalid receiver.');
    }

    if (senderId == targetId) {
      throw Exception('You cannot message yourself.');
    }

    if (text.isEmpty) return;

    if (text.length > 5000) {
      throw Exception('Message is too long.');
    }

    try {
      final chatId = _chatId(senderId, targetId);
      final participants = [senderId, targetId]..sort();

      final chatRef = _firestore.collection('chats').doc(chatId);
      final messageRef = chatRef.collection('messages').doc();

      final batch = _firestore.batch();

      batch.set(
        chatRef,
        {
          'participants': participants,
          'lastMessage': text,
          'lastMessageAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      batch.set(messageRef, {
        'senderId': senderId,
        'receiverId': targetId,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
        'isSeen': false,
      });

      await batch.commit();
    } catch (error, stackTrace) {
      debugPrint('Send message error: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // Get messages between the current user and another user.
  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(
    String receiverId,
  ) {
    final senderId = currentUserId;
    final targetId = receiverId.trim();

    if (senderId == null || targetId.isEmpty || senderId == targetId) {
      return const Stream.empty();
    }

    final chatId = _chatId(senderId, targetId);

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .handleError((error, stackTrace) {
      debugPrint('Get messages error: $error');
      debugPrintStack(stackTrace: stackTrace);
    });
  }

  // Get unread messages count.
  Stream<int> getUnreadCount(String otherUserId) {
    final uid = currentUserId;
    final targetId = otherUserId.trim();

    if (uid == null || targetId.isEmpty || uid == targetId) {
      return Stream<int>.value(0);
    }

    final chatId = _chatId(uid, targetId);

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('receiverId', isEqualTo: uid)
        .where('isSeen', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length)
        .handleError((error, stackTrace) {
      debugPrint('Unread count error: $error');
      debugPrintStack(stackTrace: stackTrace);
    });
  }

  // Mark received messages as seen.
  Future<void> markMessagesAsSeen(String senderId) async {
    final currentId = currentUserId;
    final targetId = senderId.trim();

    if (currentId == null ||
        targetId.isEmpty ||
        currentId == targetId) {
      return;
    }

    try {
      final chatId = _chatId(currentId, targetId);

      final messages = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('receiverId', isEqualTo: currentId)
          .where('isSeen', isEqualTo: false)
          .get();

      if (messages.docs.isEmpty) return;

      const batchLimit = 450;

      for (var i = 0; i < messages.docs.length; i += batchLimit) {
        final batch = _firestore.batch();

        final end = (i + batchLimit < messages.docs.length)
            ? i + batchLimit
            : messages.docs.length;

        for (var j = i; j < end; j++) {
          batch.update(
            messages.docs[j].reference,
            {'isSeen': true},
          );
        }

        await batch.commit();
      }
    } catch (error, stackTrace) {
      debugPrint('Mark messages as seen error: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }
}
