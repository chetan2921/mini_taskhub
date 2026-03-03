import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';

/// Handles all Supabase authentication operations.
class AuthService {
  AuthService._();

  // Use a getter instead of static final to avoid accessing
  // Supabase.instance before initialization completes.
  static GoTrueClient get _auth => SupabaseService.auth;

  /// Registers a new user with email and password.
  ///
  /// Returns the [AuthResponse] on success.
  /// Throws an [AuthException] on failure.
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    return await _auth.signUp(email: email, password: password);
  }

  /// Signs in an existing user with email and password.
  ///
  /// Returns the [AuthResponse] on success.
  /// Throws an [AuthException] on failure.
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithPassword(email: email, password: password);
  }

  /// Signs out the current user.
  static Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Stream of auth state changes (e.g., sign-in, sign-out, token refresh).
  static Stream<AuthState> get onAuthStateChange => _auth.onAuthStateChange;

  /// The current session, or `null` if not authenticated.
  static Session? get currentSession => _auth.currentSession;
}
