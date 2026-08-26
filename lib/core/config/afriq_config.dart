/// Build-time configuration.
///
/// Secrets are supplied with `--dart-define` (or `--dart-define-from-file`)
/// and are never committed. See `dart_define.example.json` at the project
/// root for the expected shape.
abstract final class AfriqConfig {
  /// Google Gemini API key. Empty when not configured, in which case the app
  /// falls back to the offline generator rather than failing.
  static const String geminiApiKey =
      String.fromEnvironment('GEMINI_API_KEY');

  /// Model to generate with.
  ///
  /// Defaults to the current stable Flash model: flashcard generation is
  /// high-volume and latency-sensitive, and Flash is the right price point
  /// for students paying for their own mobile data.
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.6-flash',
  );

  static bool get hasGeminiKey => geminiApiKey.isNotEmpty;

  // --- Supabase ---------------------------------------------------------
  //
  // These two are committed on purpose, unlike the Gemini key above.
  //
  // A publishable key is designed to ship inside client apps: it grants
  // nothing on its own, and every row it can reach is decided by row-level
  // security in the database. Treating it as a secret would mean a build step
  // for no security benefit. The key that must never appear here is the
  // service-role key, which bypasses RLS entirely.

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://nntrmpsnvkqhhijacuzq.supabase.co',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_JYULMAi7bpl7-2H5sPJIEA_tvgmHTJ4',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  /// Deep link the email-confirmation message redirects back to.
  ///
  /// Supabase verifies the address server-side, then sends the browser here,
  /// which reopens AFRIQ on the sign-in screen. Must be added verbatim to
  /// Supabase → Authentication → URL Configuration → Redirect URLs, and is
  /// registered as an intent filter in the Android manifest.
  static const String emailRedirectUrl = 'afriq://verify-callback';

  // --- Sign-in methods --------------------------------------------------
  //
  // Email/password works out of the box. The other two need external setup
  // that cannot be done from code, so they default off and light up only when
  // switched on at build time once that setup exists.

  /// Google sign-in. Needs OAuth client IDs in Google Cloud and Supabase.
  /// Off until configured — see the README for the exact steps.
  static const bool googleAuthEnabled =
      bool.fromEnvironment('ENABLE_GOOGLE_AUTH');

  /// The **Web** OAuth client ID from Google Cloud.
  ///
  /// Counter-intuitively this is the web one even on Android: it is the
  /// "server" client that both Supabase and Google validate the ID token
  /// against. Using the Android client ID here makes sign-in fail with an
  /// audience mismatch that is hard to diagnose.
  static const String googleServerClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  /// Phone / SMS sign-in. Needs an SMS provider (e.g. Twilio) connected to
  /// Supabase Auth, which bills per message. Off until configured — never
  /// enable it without an SMS provider, or every attempt errors.
  static const bool phoneAuthEnabled =
      bool.fromEnvironment('ENABLE_PHONE_AUTH');
}
