import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CommunityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get _posts =>
      _firestore.collection('posts');

  Stream<QuerySnapshot<Map<String, dynamic>>> getPosts() {
    return _posts.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> createPost({
    required String content,
    required String game,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must login first.');
    }

    final text = content.trim();

    if (text.isEmpty) {
      throw Exception('Post content cannot be empty.');
    }

    final userDoc = await _firestore.collection('users').doc(user.uid).get();

    final userData = userDoc.data() ?? {};

    await _posts.add({
      'userId': user.uid,
      'username': userData['username'] ?? user.displayName ?? 'Gamer',
      'profileImage': userData['profileImage'] ?? '',
      'content': text,
      'game': game.trim().isEmpty ? 'Gaming' : game.trim(),
      'likesCount': 0,
      'commentsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> toggleLike(String postId) async {
    final uid = currentUserId;

    if (uid == null) {
      throw Exception('You must login first.');
    }

    final postRef = _posts.doc(postId);
    final likeRef = postRef.collection('likes').doc(uid);

    await _firestore.runTransaction((transaction) async {
      final postSnapshot = await transaction.get(postRef);

      if (!postSnapshot.exists) {
        throw Exception('Post not found.');
      }

      final likeSnapshot = await transaction.get(likeRef);

      if (likeSnapshot.exists) {
        transaction.delete(likeRef);

        transaction.update(postRef, {'likesCount': FieldValue.increment(-1)});
      } else {
        transaction.set(likeRef, {
          'userId': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.update(postRef, {'likesCount': FieldValue.increment(1)});
      }
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getLikeStatus(String postId) {
    final uid = currentUserId;

    if (uid == null) {
      return const Stream.empty();
    }

    return _posts.doc(postId).collection('likes').doc(uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getComments(String postId) {
    return _posts
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt')
        .snapshots();
  }

  Future<void> addComment({
    required String postId,
    required String content,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must login first.');
    }

    final text = content.trim();

    if (text.isEmpty) {
      throw Exception('Comment cannot be empty.');
    }

    final userDoc = await _firestore.collection('users').doc(user.uid).get();

    final userData = userDoc.data() ?? {};

    final postRef = _posts.doc(postId);
    final commentRef = postRef.collection('comments').doc();

    await _firestore.runTransaction((transaction) async {
      final postSnapshot = await transaction.get(postRef);

      if (!postSnapshot.exists) {
        throw Exception('Post not found.');
      }

      transaction.set(commentRef, {
        'userId': user.uid,
        'username': userData['username'] ?? user.displayName ?? 'Gamer',
        'content': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(postRef, {'commentsCount': FieldValue.increment(1)});
    });
  }
}
