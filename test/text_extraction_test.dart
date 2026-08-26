import 'package:afriq/data/services/text_extraction_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Deterministic, offline tests for the link reader's front door.
///
/// [TextExtractionService.extractFromUrl] normalizes and validates the pasted
/// text *before* it ever touches the network, so these cases exercise real
/// behaviour without a connection: they all reject the input up front. Because
/// the method is async, the rejection surfaces as a failed Future, hence
/// [expectLater].
void main() {
  const service = TextExtractionService();

  Matcher throwsMessage(String fragment) => throwsA(
        isA<ExtractionException>()
            .having((e) => e.message, 'message', contains(fragment)),
      );

  group('extractFromUrl rejects bad input before fetching', () {
    test('blank input asks for a link', () {
      expectLater(service.extractFromUrl('    '), throwsMessage('Enter a link'));
    });

    test('a host with no dot is not a link', () {
      expectLater(service.extractFromUrl('notahost'), throwsMessage('valid link'));
    });

    test('chat-pasted "URL: <...>" wrapping is stripped, then validated', () {
      // The angle brackets and the "URL:" label are removed; what remains has
      // no dot, so it is still rejected — proving the strip runs first.
      expectLater(
        service.extractFromUrl('URL: <notahost>'),
        throwsMessage('valid link'),
      );
    });

    test('bracket-only junk collapses to nothing and is rejected', () {
      expectLater(
        service.extractFromUrl('<<>>'),
        throwsA(isA<ExtractionException>()),
      );
    });
  });
}
