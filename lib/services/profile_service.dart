import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserModel?> getUserProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated');
    }

    final document = await _firestore.collection('users').doc(user.uid).get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return UserModel.fromMap(document.data()!);
  }

  Future<void> updateProfile({
    required String username,
    required List<String> favoriteGenres,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated');
    }

    await _firestore.collection('users').doc(user.uid).update({
      'username': username,
      'favoriteGenres': favoriteGenres,
    });

    await user.updateDisplayName(username);
  }

  Future<void> updateProfileImage(String imageUrl) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated');
    }

    await _firestore.collection('users').doc(user.uid).update({
      'profileImage': imageUrl,
    });
  }
}
