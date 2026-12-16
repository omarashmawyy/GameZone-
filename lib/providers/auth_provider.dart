
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  StreamSubscription<User?>? _authSubscription;

  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  AuthProvider() {
    _currentUser = _authService.currentUser;

    _authSubscription = _authService.authStateChanges.listen(
      (user) {
        if (_isDisposed) return;

        _currentUser = user;
        _notifySafely();
      },
      onError: (Object error) {
        if (_isDisposed) return;

        _errorMessage =
            'Could not refresh authentication state.';

        _notifySafely();
      },
    );
  }

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  User? get currentUser => _currentUser;

  Stream<User?> get authStateChanges =>
      _authService.authStateChanges;

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) {
    return _execute(
      () => _authService.login(
        email: email,
        password: password,
      ),
    );
  }

  Future<bool> register(
    String username,
    String email,
    String password,
  ) {
    return _execute(
      () => _authService.register(
        username: username,
        email: email,
        password: password,
      ),
    );
  }

  Future<bool> resetPassword(String email) {
    return _execute(
      () => _authService.resetPassword(email),
    );
  }

  Future<void> refreshCurrentUser() async {
    if (_isDisposed) return;

    final user = await _authService.reloadCurrentUser();

    if (_isDisposed) return;

    _currentUser = user;
    _notifySafely();
  }

  Future<void> logout() async {
    if (_isDisposed) return;

    _errorMessage = null;

    try {
      await _authService.logout();

      if (_isDisposed) return;

      _currentUser = null;
    } on FirebaseAuthException catch (e) {
      if (!_isDisposed) {
        _errorMessage =
            e.message ?? 'Could not sign out. Please try again.';
      }

      rethrow;
    } finally {
      _notifySafely();
    }
  }

  Future<bool> _execute(
    Future<void> Function() action,
  ) async {
    if (_isDisposed) return false;

    _isLoading = true;
    _errorMessage = null;
    _notifySafely();

    try {
      await action();

      if (_isDisposed) return false;

      _currentUser = _authService.currentUser;

      return true;
    } on FirebaseAuthException catch (e) {
      if (_isDisposed) return false;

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
          _errorMessage =
              e.message ?? 'Authentication failed.';
      }

      return false;
    } catch (e) {
      if (_isDisposed) return false;

      _errorMessage =
          'Something went wrong. Please try again.';

      return false;
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        _notifySafely();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;

    _authSubscription?.cancel();
    _authSubscription = null;

    super.dispose();
  }
}
