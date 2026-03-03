import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import 'auth_service.dart';

/// Manages authentication state across the app using [ChangeNotifier].
class AuthProvider extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  User? _user;

  // ── Getters ────────────────────────────────────
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  User? get user => _user;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    // Check for existing session on startup
    _user = SupabaseService.currentUser;

    // Listen to auth state changes
    AuthService.onAuthStateChange.listen((AuthState state) {
      _user = state.session?.user;
      notifyListeners();
    });
  }

  /// Signs in with email and password.
  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    _clearError();
    try {
      final response = await AuthService.signIn(
        email: email,
        password: password,
      );
      _user = response.user;
      _setLoading(false);
      return true;
    } on AuthException catch (e) {
      _setError(_friendlyError(e.message));
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      _setLoading(false);
      return false;
    }
  }

  /// Creates a new account with email and password.
  ///
  /// Handles the case where Supabase has email confirmation enabled:
  /// signup succeeds but no session is returned until email is confirmed.
  Future<bool> signUp({required String email, required String password}) async {
    _setLoading(true);
    _clearError();
    try {
      final response = await AuthService.signUp(
        email: email,
        password: password,
      );

      // If email confirmation is disabled, user gets a session immediately
      if (response.session != null) {
        _user = response.user;
      }
      // If email confirmation is enabled, response.session is null
      // but the account was still created successfully.

      _setLoading(false);
      return true;
    } on AuthException catch (e) {
      _setError(_friendlyError(e.message));
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      _setLoading(false);
      return false;
    }
  }

  /// Signs out the current user.
  Future<void> logout() async {
    _setLoading(true);
    try {
      await AuthService.signOut();
      _user = null;
    } catch (e) {
      _setError('Failed to sign out. Please try again.');
    }
    _setLoading(false);
  }

  // ── Private helpers ────────────────────────────
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  /// Converts raw Supabase error messages to user-friendly text.
  String _friendlyError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Please confirm your email before logging in.';
    }
    if (lower.contains('user already registered')) {
      return 'An account with this email already exists.';
    }
    if (lower.contains('signup is disabled')) {
      return 'Sign-ups are currently disabled. Contact the admin.';
    }
    if (lower.contains('rate limit') || lower.contains('429')) {
      return 'Too many attempts. Please wait a moment.';
    }
    return message;
  }
}
