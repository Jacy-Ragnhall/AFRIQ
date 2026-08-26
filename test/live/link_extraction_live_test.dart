import 'package:afriq/data/services/text_extraction_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hits REAL web pages through the production [TextExtractionService].
///
/// Not part of the normal suite: it needs a live network. Run explicitly:
///   flutter test --dart-define=LIVE_NET=true test/live/link_extraction_live_test.dart
///
/// Its job is to confirm the "paste a link" reader survives the messy reality
/// of the links a Cameroonian student pastes — https-only, http-only, broken
/// TLS, accented French — so the prints matter as much as the assertions.
void main() {
  const live = bool.fromEnvironment('LIVE_NET');
  const skip = live ? false : 'network test; run with --dart-define=LIVE_NET=true';
  const service = TextExtractionService();

  test('reads a well-behaved page and keeps its text', () async {
    final r = await service.extractFromUrl('en.wikipedia.org/wiki/Cameroon');
    // ignore: avoid_print
    print('title="${r.title}" chars=${r.charCount} lang=${r.languageHint}');
    expect(r.charCount, greaterThan(1000));
  }, skip: skip, timeout: const Timeout(Duration(seconds: 60)));

  test('preserves accented French (no latin1 mojibake)', () async {
    final r = await service.extractFromUrl('https://fr.wikipedia.org/wiki/Cameroun');
    // ignore: avoid_print
    print('fr chars=${r.charCount} lang=${r.languageHint}');
    expect(r.text, matches(RegExp(r'[àâçéèêëîïôûùü]')));
    expect(r.text.contains('Ã'), isFalse, reason: 'sign of latin1 mojibake');
  }, skip: skip, timeout: const Timeout(Duration(seconds: 60)));

  test('junk-wrapped paste is normalized and still reads', () async {
    final r = await service
        .extractFromUrl('  URL: <https://en.wikipedia.org/wiki/Yaound%C3%A9>  ');
    // ignore: avoid_print
    print('junk-wrapped -> chars=${r.charCount}');
    expect(r.charCount, greaterThan(500));
  }, skip: skip, timeout: const Timeout(Duration(seconds: 60)));

  test('a broken-TLS / http-only .cm site recovers or fails clearly', () async {
    // www.gov.cm serves https with a chain that fails the handshake; the reader
    // falls back to http. If the host is simply down, the message must still be
    // one of the friendly, accurate ones — never a stack trace.
    try {
      final r = await service.extractFromUrl('https://www.gov.cm');
      // ignore: avoid_print
      print('gov.cm recovered: chars=${r.charCount}');
      expect(r.charCount, greaterThan(0));
    } on ExtractionException catch (e) {
      // ignore: avoid_print
      print('gov.cm failed cleanly: ${e.message}');
      expect(e.message, isNotEmpty);
    }
  }, skip: skip, timeout: const Timeout(Duration(seconds: 60)));

  test('a login/paywalled page gives an actionable message, not a crash',
      () async {
    // Medium is a JS app: the static HTML has almost no prose, so the reader
    // should raise the "needs a browser / paste the text" guidance.
    await expectLater(
      service.extractFromUrl('https://medium.com/@example/some-article'),
      throwsA(isA<ExtractionException>()),
    );
  }, skip: skip, timeout: const Timeout(Duration(seconds: 60)));
}
