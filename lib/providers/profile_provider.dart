import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  final ProfileService _service = ProfileService();

  UserModel? _userProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Load user profile
  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userProfile = await _service.getUserProfile();

      if (_userProfile == null) {
        _errorMessage = 'Profile not found.';
      }
    } catch (e) {
      _errorMessage = 'Failed to load profile.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update username and favorite genres
  Future<bool> updateProfile({
    required String username,
    required List<String> favoriteGenres,
  }) async {
    try {
      await _service.updateProfile(
        username: username,
        favoriteGenres: favoriteGenres,
      );

      await loadProfile();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update profile.';
      notifyListeners();
      return false;
    }
  }

  // Update profile picture
  Future<bool> updateProfileImage(String imageUrl) async {
    try {
      await _service.updateProfileImage(imageUrl);

      await loadProfile();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update profile picture.';
      notifyListeners();
      return false;
    }
  }

  // Clear profile data on logout
  void clearProfile() {
    _userProfile = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
