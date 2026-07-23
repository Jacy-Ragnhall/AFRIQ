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
}
