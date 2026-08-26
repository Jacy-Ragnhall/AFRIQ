import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/afriq_config.dart';

/// Raised when sign-in or sign-up fails, with a message written for a student.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.isConfigError = false, this.detail});

  /// Written for a student to read and act on.
  final String message;

  /// True when the cause is missing configuration rather than anything the
  /// student did — the difference between "check your password" and "this
  /// build was not set up".
  final bool isConfigError;

  /// Technical detail for logs. Never shown in the UI.
  final String? detail;

  @override
  String toString() => detail == null ? message : '$message ($detail)';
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
  /// The display name and chosen role are passed as metadata; a database
  /// trigger reads them when it creates the profile row. [role] may only be
  /// 'student' or 'parent' — the trigger clamps anything else to student, so
  /// admin roles can never be self-assigned here.
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    String role = 'student',
  }) async {
    try {
      await _client.auth.signUp(
        email: email.trim(),
        password: password,
        // After the address is confirmed, Supabase reopens the app on the
        // sign-in screen via this deep link rather than a dead Supabase web
        // page. The email is already verified server-side by the time the link
        // fires, so the app just needs to route there — see main.dart.
        emailRedirectTo: AfriqConfig.emailRedirectUrl,
        data: {
          'display_name': displayName.trim(),
          'role': role == 'parent' ? 'parent' : 'student',
        },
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

  /// Signs in with Google.
  ///
  /// Off until OAuth client IDs exist — see [AfriqConfig.googleAuthEnabled].
  /// The flow is native rather than a web redirect: Google requires the native
  /// sign-in on Android, and it is the only one that reuses the account
  /// already on the phone instead of asking for a password again.
  ///
  /// Supabase is handed the resulting ID token; it verifies it with Google and
  /// mints its own session, so the same profile trigger runs as for email
  /// sign-up and the account lands as a student like any other.
  Future<void> signInWithGoogle() async {
    if (!AfriqConfig.googleAuthEnabled) {
      throw const AuthFailure(
        'Google sign-in is not set up yet. Use your email and password for '
        'now.',
      );
    }
    if (AfriqConfig.googleServerClientId.isEmpty) {
      throw const AuthFailure(
        'Google sign-in is missing its server client ID on this build.',
        isConfigError: true,
      );
    }

    try {
      final google = GoogleSignIn.instance;
      await google.initialize(
        // The Android client ID is read from the google-services config; the
        // server (web) client ID is what Supabase validates the token against.
        serverClientId: AfriqConfig.googleServerClientId,
      );

      if (!google.supportsAuthenticate()) {
        throw const AuthFailure(
          'Google sign-in is not supported on this device.',
        );
      }

      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure('Google did not return a usable sign-in.');
      }

      // Supabase wants the access token too when it is available; it is issued
      // separately from the ID token in v7 of the plugin.
      final authorization = await account.authorizationClient
          .authorizationForScopes(const ['email', 'profile']);

      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: authorization?.accessToken,
      );
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(_friendly(e));
    } on GoogleSignInException catch (e) {
      // Cancelling is a normal action, not an error worth shouting about.
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('Sign-in cancelled.');
      }
      throw AuthFailure(
        'Google sign-in failed.',
        detail: '${e.code}: ${e.description}',
      );
    } catch (e) {
      throw AuthFailure('Google sign-in failed.', detail: '$e');
    }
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

  /// Permanently deletes the signed-in user's own account and all their data,
  /// then signs out. Backed by the `delete_own_account` SECURITY DEFINER
  /// function, which only ever deletes the caller. Required by Google Play for
  /// any app that lets users create an account.
  Future<void> deleteAccount() async {
    try {
      await _client.rpc('delete_own_account');
    } on PostgrestException catch (e) {
      throw AuthFailure(
        'Could not delete your account right now. Please try again.',
        detail: e.message,
      );
    } catch (_) {
      throw const AuthFailure(
        'Could not reach the server. Check your connection and try again.',
      );
    }
    // The session's user no longer exists; clear it locally so the app returns
    // to the sign-in screen.
    await _client.auth.signOut();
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
