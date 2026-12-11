import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user's profile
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

  // Update username and favorite genres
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

    // Synchronize Firebase Authentication display name
    await user.updateDisplayName(username);
  }

  // Update profile picture URL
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
