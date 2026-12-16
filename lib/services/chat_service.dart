import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  String _chatId(String user1, String user2) {
    final users = [user1, user2]..sort();
    return '${users[0]}_${users[1]}';
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMyChats() {
    final uid = currentUserId;

    if (uid == null) return const Stream.empty();

    return _firestore
        .collection('chats')
        .where('participants', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  Future<void> sendMessage({
    required String receiverId,
    required String message,
  }) async {
    final senderId = currentUserId;

    if (senderId == null) {
      throw Exception('You must be logged in.');
    }

    final text = message.trim();

    if (text.isEmpty) return;

    if (receiverId.trim().isEmpty) {
      throw Exception('Invalid receiver.');
    }

    if (senderId == receiverId) {
      throw Exception('You cannot message yourself.');
    }

    final chatId = _chatId(senderId, receiverId);
    final participants = [senderId, receiverId]..sort();
    final chatRef = _firestore.collection('chats').doc(chatId);
    final messageRef = chatRef.collection('messages').doc();

    final batch = _firestore.batch();

    batch.set(chatRef, {
      'participants': participants,
      'lastMessage': text,
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    batch.set(messageRef, {
      'senderId': senderId,
      'receiverId': receiverId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'isSeen': false,
    });

    await batch.commit();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(String receiverId) {
    final senderId = currentUserId;

    if (senderId == null || receiverId.isEmpty) {
      return const Stream.empty();
    }

    final chatId = _chatId(senderId, receiverId);

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<int> getUnreadCount(String otherUserId) {
    final uid = currentUserId;

    if (uid == null || otherUserId.isEmpty) {
      return Stream<int>.value(0);
    }

    final chatId = _chatId(uid, otherUserId);

    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('receiverId', isEqualTo: uid)
        .where('isSeen', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markMessagesAsSeen(String senderId) async {
    final currentId = currentUserId;

    if (currentId == null || senderId.isEmpty || currentId == senderId) {
      return;
    }

    final chatId = _chatId(currentId, senderId);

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
        batch.update(messages.docs[j].reference, {'isSeen': true});
      }

      await batch.commit();
    }
  }
}
