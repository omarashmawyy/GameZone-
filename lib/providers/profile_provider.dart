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

  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userProfile = await _service.getUserProfile().timeout(
        const Duration(seconds: 15),
      );

      if (_userProfile == null) {
        _errorMessage = 'Profile not found.';
      }
    } catch (e) {
      _errorMessage = 'Failed to load profile: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String username,
    required List<String> favoriteGenres,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service
          .updateProfile(username: username, favoriteGenres: favoriteGenres)
          .timeout(const Duration(seconds: 15));

      await loadProfile();
      return _errorMessage == null;
    } catch (e) {
      _errorMessage = 'Failed to update profile: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfileImage(String imageUrl) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service
          .updateProfileImage(imageUrl)
          .timeout(const Duration(seconds: 15));

      await loadProfile();
      return _errorMessage == null;
    } catch (e) {
      _errorMessage = 'Failed to update profile picture: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearProfile() {
    _userProfile = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
