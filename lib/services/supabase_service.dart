import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Provides centralized access to the Supabase client.
///
/// Credentials are loaded from a `.env` file at the project root.
/// Initialize once via [SupabaseService.initialize] in `main.dart`,
/// then access the client anywhere via [SupabaseService.client].
class SupabaseService {
  SupabaseService._();

  /// Initializes the Supabase client using credentials from `.env`.
  ///
  /// The `.env` file must contain:
  /// ```
  /// SUPABASE_URL=https://your-project.supabase.co
  /// SUPABASE_ANON_KEY=your-anon-key
  /// ```
  static Future<void> initialize() async {
    await dotenv.load(fileName: '.env');

    final url = dotenv.env['SUPABASE_URL']?.trim() ?? '';
    final anonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';

    if (url.isEmpty || anonKey.isEmpty) {
      throw Exception(
        'Missing Supabase credentials in .env file.\n'
        'Please set SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }

    await Supabase.initialize(url: url, anonKey: anonKey);
  }

  /// The global Supabase client instance.
  static SupabaseClient get client => Supabase.instance.client;

  /// Shortcut to the GoTrue auth client.
  static GoTrueClient get auth => client.auth;

  /// The current authenticated user, or `null` if not signed in.
  static User? get currentUser => auth.currentUser;

  /// Whether a user is currently authenticated.
  static bool get isAuthenticated => currentUser != null;
}
