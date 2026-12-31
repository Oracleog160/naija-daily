import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';

/// Thin wrapper over Supabase Auth. Guest browsing is allowed everywhere;
/// signing in is only required to submit, save, budget-sync or moderate.
class AuthService {
  AuthService(this._client);
  final SupabaseClient? _client;

  bool get backendConfigured => AppConfig.hasBackend && _client != null;
  User? get currentUser => _client?.auth.currentUser;
  bool get isSignedIn => currentUser != null;
  Stream<AuthState>? get authChanges => _client?.auth.onAuthStateChange;

  SupabaseClient get _require {
    final c = _client;
    if (c == null) {
      throw StateError(
          'Backend not configured. Run with --dart-define=SUPABASE_URL=… '
          'and --dart-define=SUPABASE_ANON_KEY=…');
    }
    return c;
  }

  Future<void> signIn({required String email, required String password}) =>
      _require.auth.signInWithPassword(email: email.trim(), password: password);

  /// Returns true when a session starts immediately, false when the user
  /// must confirm their email first (Supabase default for new projects).
  Future<bool> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final res = await _require.auth.signUp(
      email: email.trim(),
      password: password,
      data: {if (displayName != null && displayName.isNotEmpty)
        'display_name': displayName.trim()},
    );
    return res.session != null;
  }

  Future<void> sendPasswordReset(String email) =>
      _require.auth.resetPasswordForEmail(email.trim());

  Future<void> signOut() async => _client?.auth.signOut();
}
