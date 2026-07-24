import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/afriq_config.dart';

/// Raised when sign-in or sign-up fails, with a message written for a student.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Wraps Supabase Auth.
///
/// Not behind a repository interface like the data stores are: authentication
/// is inherently server-side here, there is no offline implementation to swap
/// to, and Supabase persists the session on the device itself — so a student
/// who has signed in once stays signed in with no further network calls, which
/// is what lets a required-account app still open offline.
class AuthService {
  const AuthService(this._client);

  final SupabaseClient _client;

  /// Emits on every sign-in, sign-out and token refresh.
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  Session? get currentSession => _client.auth.currentSession;
  User? get currentUser => _client.auth.currentUser;
  bool get isSignedIn => currentSession != null;

  /// Creates an account and signs it in.
  ///
  /// The display name is passed as metadata; a database trigger reads it when
  /// it creates the matching profile row. New accounts are always students —
  /// the role cannot be chosen at sign-up.
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': displayName.trim()},
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    } catch (_) {
      throw const AuthFailure(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    } catch (_) {
      throw const AuthFailure(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    } catch (_) {
      throw const AuthFailure('Could not send the reset email right now.');
    }
  }

  // --- Not yet configured ----------------------------------------------

  /// Google sign-in. Blocked until OAuth credentials and the native dependency
  /// are set up — see [AfriqConfig.googleAuthEnabled].
  Future<void> signInWithGoogle() async {
    if (!AfriqConfig.googleAuthEnabled) {
      throw const AuthFailure(
        'Google sign-in is not set up yet. Use your email and password for '
        'now.',
      );
    }
    // Intentionally not implemented until enabled: the native google_sign_in
    // flow and OAuth client IDs are configured together, and wiring a call
    // that cannot succeed would only produce a confusing server error.
    throw const AuthFailure('Google sign-in is not available on this build.');
  }

  /// Sends an SMS code to [phone]. Blocked until an SMS provider is connected
  /// to Supabase — see [AfriqConfig.phoneAuthEnabled]. SMS costs money.
  Future<void> startPhoneSignIn(String phone) async {
    if (!AfriqConfig.phoneAuthEnabled) {
      throw const AuthFailure(
        'Phone sign-in is not set up yet. Use your email and password for now.',
      );
    }
    try {
      await _client.auth.signInWithOtp(phone: phone.trim());
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    }
  }

  /// Verifies the SMS code and signs in.
  Future<void> verifyPhoneCode({
    required String phone,
    required String token,
  }) async {
    try {
      await _client.auth.verifyOTP(
        phone: phone.trim(),
        token: token.trim(),
        type: OtpType.sms,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Turns a raw auth error into something a student can act on.
  String _friendly(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login')) {
      return 'That email or password is not right.';
    }
    if (msg.contains('already registered') ||
        msg.contains('already been registered')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (msg.contains('password') && msg.contains('should be')) {
      return 'Please choose a longer password (at least 6 characters).';
    }
    if (msg.contains('email') && msg.contains('confirm')) {
      return 'Check your email to confirm your account before signing in.';
    }
    if (msg.contains('rate') || msg.contains('too many')) {
      return 'Too many attempts. Wait a minute and try again.';
    }
    return e.message;
  }
}
