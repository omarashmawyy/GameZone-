import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  User? get currentUser => _authService.currentUser;

  Stream<User?> get authStateChanges => _authService.authStateChanges;

  Future<bool> login(String email, String password) {
    return _execute(() => _authService.login(email: email, password: password));
  }

  Future<bool> register(String username, String email, String password) {
    return _execute(
      () => _authService.register(
        username: username,
        email: email,
        password: password,
      ),
    );
  }

  Future<bool> resetPassword(String email) {
    return _execute(() => _authService.resetPassword(email));
  }

  Future<void> logout() async {
    await _authService.logout();
  }

  Future<bool> _execute(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          _errorMessage = 'Email already registered.';
          break;

        case 'invalid-email':
          _errorMessage = 'Invalid email address.';
          break;

        case 'weak-password':
          _errorMessage = 'Password is too weak.';
          break;

        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          _errorMessage = 'Incorrect email or password.';
          break;

        case 'network-request-failed':
          _errorMessage = 'Check your internet connection.';
          break;

        default:
          _errorMessage = e.message ?? 'Authentication failed.';
      }

      return false;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
