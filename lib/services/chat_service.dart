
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

  String _friendshipId(String user1, String user2) {
    final users = [user1, user2]..sort();
    return '${users[0]}_${users[1]}';
  }

  // FRIEND REQUESTS

  Future<void> sendFriendRequest(String receiverId) async {
    final uid = currentUserId;
    final target = receiverId.trim();

    if (uid == null) throw Exception('You must be logged in.');
    if (target.isEmpty || target == uid) {
      throw Exception('Invalid user.');
    }

    final friendshipId = _friendshipId(uid, target);
    final requestId = '${uid}_$target';

    final friendshipRef =
        _firestore.collection('friendships').doc(friendshipId);

    final requestRef =
        _firestore.collection('friendRequests').doc(requestId);

    await _firestore.runTransaction((transaction) async {
      final friendship = await transaction.get(friendshipRef);
      final request = await transaction.get(requestRef);

      if (friendship.exists) {
        throw Exception('You are already friends.');
      }

      if (request.exists) {
        throw Exception('Request already sent.');
      }

      transaction.set(requestRef, {
        'senderId': uid,
        'receiverId': target,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getIncomingRequests() {
    final uid = currentUserId;
    if (uid == null) return const Stream.empty();

    return _firestore
        .collection('friendRequests')
        .where('receiverId', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getOutgoingRequests() {
    final uid = currentUserId;
    if (uid == null) return const Stream.empty();

    return _firestore
        .collection('friendRequests')
        .where('senderId', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  Future<void> acceptFriendRequest(String requestId) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('You must be logged in.');

    final requestRef =
        _firestore.collection('friendRequests').doc(requestId);

    await _firestore.runTransaction((transaction) async {
      final request = await transaction.get(requestRef);

      if (!request.exists) {
        throw Exception('Request not found.');
      }

      final data = request.data()!;
      final senderId = data['senderId'] as String?;
      final receiverId = data['receiverId'] as String?;

      if (receiverId != uid ||
          data['status'] != 'pending' ||
          senderId == null ||
          senderId.isEmpty) {
        throw Exception('Invalid friend request.');
      }

      final friendshipRef = _firestore
          .collection('friendships')
          .doc(_friendshipId(uid, senderId));

      transaction.set(friendshipRef, {
        'users': [uid, senderId]..sort(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(requestRef, {
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> rejectFriendRequest(String requestId) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('You must be logged in.');

    final ref = _firestore.collection('friendRequests').doc(requestId);

    await _firestore.runTransaction((transaction) async {
      final request = await transaction.get(ref);

      if (!request.exists) throw Exception('Request not found.');

      final data = request.data()!;

      if (data['receiverId'] != uid || data['status'] != 'pending') {
        throw Exception('Invalid friend request.');
      }

      transaction.update(ref, {'status': 'rejected'});
    });
  }

  Future<void> cancelFriendRequest(String receiverId) async {
    final uid = currentUserId;
    if (uid == null) throw Exception('You must be logged in.');

    final ref = _firestore
        .collection('friendRequests')
        .doc('${uid}_${receiverId.trim()}');

    await _firestore.runTransaction((transaction) async {
      final request = await transaction.get(ref);

      if (!request.exists) return;

      if (request.data()?['senderId'] != uid ||
          request.data()?['status'] != 'pending') {
        throw Exception('Cannot cancel this request.');
      }

      transaction.delete(ref);
    });
  }

  // FRIENDS

  Stream<QuerySnapshot<Map<String, dynamic>>> getMyFriends() {
    final uid = currentUserId;
    if (uid == null) return const Stream.empty();

    return _firestore
        .collection('friendships')
        .where('users', arrayContains: uid)
        .snapshots();
  }

  Future<bool> areFriends(String otherUserId) async {
    final uid = currentUserId;
    final target = otherUserId.trim();

    if (uid == null || target.isEmpty || uid == target) return false;

    final doc = await _firestore
        .collection('friendships')
        .doc(_friendshipId(uid, target))
        .get();

    return doc.exists;
  }

  Future<void> removeFriend(String otherUserId) async {
    final uid = currentUserId;
    final target = otherUserId.trim();

    if (uid == null || target.isEmpty || uid == target) {
      throw Exception('Invalid user.');
    }

    await _firestore
        .collection('friendships')
        .doc(_friendshipId(uid, target))
        .delete();
  }

  // CHATS

  Stream<QuerySnapshot<Map<String, dynamic>>> getMyChats() {
    final uid = currentUserId;
    if (uid == null) return const Stream.empty();

    return _firestore
        .collection('chats')
        .where('participants', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .handleError((error) {
      debugPrint('Get chats error: $error');
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) {
    if (uid.trim().isEmpty) return const Stream.empty();

    return _firestore.collection('users').doc(uid).snapshots();
  }

  Future<void> sendMessage({
    required String receiverId,
    required String message,
  }) async {
    final senderId = currentUserId;
    final text = message.trim();
    final targetId = receiverId.trim();

    if (senderId == null) throw Exception('You must be logged in.');
    if (targetId.isEmpty || senderId == targetId) {
      throw Exception('Invalid receiver.');
    }

    if (text.isEmpty) return;
    if (text.length > 5000) throw Exception('Message is too long.');

    final friendshipId = _friendshipId(senderId, targetId);

    final friendship = await _firestore
        .collection('friendships')
        .doc(friendshipId)
        .get();

    if (!friendship.exists) {
      throw Exception('You must be friends before chatting.');
    }

    final chatId = _chatId(senderId, targetId);
    final participants = [senderId, targetId]..sort();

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
      'receiverId': targetId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'isSeen': false,
    });

    await batch.commit();
  }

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
        .snapshots();
  }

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
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markMessagesAsSeen(String senderId) async {
    final currentId = currentUserId;
    final targetId = senderId.trim();

    if (currentId == null ||
        targetId.isEmpty ||
        currentId == targetId) {
      return;
    }

    final chatId = _chatId(currentId, targetId);

    final messages = await _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentId)
        .where('isSeen', isEqualTo: false)
        .get();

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
