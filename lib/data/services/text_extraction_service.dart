import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parse;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Result of pulling readable text out of a file or a web page.
@immutable
class ExtractionResult {
  const ExtractionResult({
    required this.text,
    this.title,
    this.languageHint,
  });

  final String text;

  /// Title discovered during extraction â€” the `<title>` of a page, say.
  /// Used only when the student has not named the source themselves.
  final String? title;

  /// Best-effort BCP-47 guess, so francophone concours material is tagged
  /// correctly even while the UI is English-only.
  final String? languageHint;

  int get charCount => text.length;
}

/// Raised when a source cannot be turned into text. The message is written
/// for a student to read, not for a log file.
class ExtractionException implements Exception {
  const ExtractionException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Turns files and links into the plain text every generator reads from.
///
/// Heavy parsing runs on a background isolate via [compute]: PDF and DOCX
/// extraction are synchronous and CPU-bound, and doing them on the UI thread
/// visibly freezes the low-end Android devices AFRIQ targets.
class TextExtractionService {
  const TextExtractionService();

  /// File extensions the picker should offer, without dots.
  static const List<String> supportedExtensions = [
    'pdf',
    'docx',
    'txt',
    'md',
    'markdown',
    'html',
    'htm',
    'csv',
  ];

  /// Text shorter than this is treated as a failed extraction â€” almost
  /// always a scanned PDF with no text layer, which is common for
  /// photocopied Cameroonian past papers.
  static const int _minUsefulChars = 40;

  Future<ExtractionResult> extractFromFile(String absolutePath) async {
    final file = File(absolutePath);
    if (!await file.exists()) {
      throw const ExtractionException('That file is no longer on this device.');
    }

    final ext = p.extension(absolutePath).toLowerCase().replaceFirst('.', '');

    final String text;
    switch (ext) {
      case 'pdf':
        text = await compute(_extractPdfIsolate, absolutePath);
        if (text.trim().length < _minUsefulChars) {
          throw const ExtractionException(
            'No text found in this PDF. It is probably a scan or photo of a '
            'page. Scanned documents need text recognition, which AFRIQ does '
            'not do yet.',
          );
        }
      case 'docx':
        text = await compute(_extractDocxIsolate, absolutePath);
      case 'html':
      case 'htm':
        final raw = await file.readAsString();
        final parsed = _readableTextFromHtml(raw);
        text = parsed.text;
      case 'txt':
      case 'md':
      case 'markdown':
      case 'csv':
        text = await _readTextFileLeniently(file);
      default:
        throw ExtractionException(
          'AFRIQ cannot read .$ext files yet. Supported: '
          '${supportedExtensions.map((e) => '.$e').join(', ')}.',
        );
    }

    final cleaned = _normalizeWhitespace(text);
    if (cleaned.length < _minUsefulChars) {
      throw const ExtractionException(
        'This file has almost no readable text in it.',
      );
    }

    return ExtractionResult(
      text: cleaned,
      title: p.basenameWithoutExtension(absolutePath),
      languageHint: _guessLanguage(cleaned),
    );
  }

  /// Fetches a URL and reduces the page to readable article text.
  Future<ExtractionResult> extractFromUrl(String rawUrl) async {
    final uri = _normalizeUrl(rawUrl);

    final http.Response response;
    try {
      response = await http
          .get(uri, headers: {'User-Agent': 'AFRIQ/1.0 (study app)'})
          .timeout(const Duration(seconds: 25));
    } on SocketException {
      throw const ExtractionException(
        'Could not reach that link. Check your internet connection.',
      );
    } catch (_) {
      throw const ExtractionException('That link took too long to respond.');
    }

    if (response.statusCode != 200) {
      throw ExtractionException(
        'That link returned an error (HTTP ${response.statusCode}).',
      );
    }

    final contentType = response.headers['content-type'] ?? '';
    if (contentType.contains('application/pdf')) {
      throw const ExtractionException(
        'That link points to a PDF. Download it first, then add it as a file.',
      );
    }

    final parsed = _readableTextFromHtml(response.body);
    final cleaned = _normalizeWhitespace(parsed.text);
    if (cleaned.length < _minUsefulChars) {
      throw const ExtractionException(
        'There was no readable article text on that page.',
      );
    }

    return ExtractionResult(
      text: cleaned,
      title: parsed.title ?? uri.host,
      languageHint: _guessLanguage(cleaned),
    );
  }

  Uri _normalizeUrl(String rawUrl) {
    var value = rawUrl.trim();
    if (value.isEmpty) {
      throw const ExtractionException('Enter a link first.');
    }
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
      throw const ExtractionException('That does not look like a valid link.');
    }
    return uri;
  }

  /// Reads a text file even when it is not valid UTF-8.
  ///
  /// Material shared around Cameroonian study groups is often Windows-1252,
  /// and a hard decode failure would reject a perfectly usable file.
  Future<String> _readTextFileLeniently(File file) async {
    final bytes = await file.readAsBytes();
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return const Latin1Codec(allowInvalid: true).decode(bytes);
    }
  }

  /// Strips a page down to its readable prose.
  ///
  /// `Document.text` is always null in package:html â€” text has to be read
  /// from an [dom.Element]. Script and style bodies are ordinary text nodes
  /// there, so removing them first is mandatory, not cosmetic.
  ({String text, String? title}) _readableTextFromHtml(String html) {
    final dom.Document document = parse(html);

    final title = document.querySelector('title')?.text.trim();

    const junkSelector = 'script, style, noscript, nav, footer, header, '
        'aside, form, iframe, svg, template, button, select';
    // querySelectorAll returns a fresh list, so removing while iterating is
    // safe here â€” unlike Node.children, which is live.
    for (final dom.Element element in document.querySelectorAll(junkSelector)) {
      element.remove();
    }

    final root = document.body ?? document.documentElement;
    if (root == null) return (text: '', title: title);

    // Element.text concatenates descendants with no separators, so pull
    // block elements individually â€” otherwise headings run into paragraphs.
    const blockSelector =
        'p, h1, h2, h3, h4, h5, h6, li, blockquote, pre, td, th, dd, dt';
    final blocks = root
        .querySelectorAll(blockSelector)
        .map((e) => e.text.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((s) => s.length > 1)
        .toList();

    if (blocks.isEmpty) {
      return (text: root.text, title: title);
    }
    return (text: blocks.join('\n\n'), title: title);
  }

  /// Collapses runaway whitespace while preserving paragraph breaks.
  String _normalizeWhitespace(String input) {
    return input
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .split('\n')
        .map((line) => line.trim())
        .join('\n')
        .trim();
  }

  /// Crude French/English detector based on high-frequency function words.
  ///
  /// Good enough to tag content so francophone concours material can be
  /// filtered later; it is never shown to the student as a claim.
  String? _guessLanguage(String text) {
    final sample = text.length > 4000 ? text.substring(0, 4000) : text;
    final words = sample.toLowerCase().split(RegExp(r'[^a-zÃ Ã¢Ã§Ã©Ã¨ÃªÃ«Ã®Ã¯Ã´Ã»Ã¹Ã¼Ã¿Å“]+'));

    const french = {
      'les', 'des', 'une', 'est', 'que', 'qui', 'pour', 'dans', 'pas',
      'avec', 'sur', 'plus', 'cette', 'sont', 'aux', 'par', 'ne', 'oÃ¹',
    };
    const english = {
      'the', 'and', 'that', 'this', 'with', 'for', 'are', 'was', 'from',
      'which', 'have', 'has', 'not', 'but', 'they', 'their', 'been',
    };

    var fr = 0;
    var en = 0;
    for (final w in words) {
      if (french.contains(w)) fr++;
      if (english.contains(w)) en++;
    }

    if (fr + en < 12) return null; // too little signal to call it
    return fr > en * 1.25 ? 'fr' : 'en';
  }
}

// --- Isolate entry points -------------------------------------------------
// Must be top-level (or static) functions so they can be sent to an isolate.

/// Extracts every page of a PDF. Runs on a background isolate.
String _extractPdfIsolate(String path) {
  // Imported lazily inside the isolate body would not help â€” the import has
  // to be top-level. Kept here so the isolate does the reading too, which
  // keeps large file bytes off the UI isolate's heap entirely.
  return _PdfSupport.extractAll(path);
}

/// Extracts the body text of a .docx. Runs on a background isolate.
///
/// A .docx is a zip whose `word/document.xml` holds the text in `<w:t>`
/// elements. Paragraph boundaries are `</w:p>`, which must become newlines
/// before tags are stripped or the whole document collapses into one line.
String _extractDocxIsolate(String path) {
  final bytes = File(path).readAsBytesSync();

  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const ExtractionException(
      'That .docx file appears to be damaged.',
    );
  }

  final entry = archive.findFile('word/document.xml');
  if (entry == null) {
    throw const ExtractionException(
      'That .docx file is missing its document body. If it is really a .doc '
      'file renamed to .docx, open it in Word and save it as .docx.',
    );
  }

  final xml = utf8.decode(entry.content as List<int>, allowMalformed: true);

  final withBreaks = xml
      .replaceAll(RegExp(r'</w:p>'), '\n')
      .replaceAll(RegExp(r'<w:br\s*/>'), '\n')
      .replaceAll(RegExp(r'<w:tab\s*/>'), '\t');

  // Strip every remaining tag; what is left is the run text.
  final stripped = withBreaks.replaceAll(RegExp(r'<[^>]+>'), '');

  return stripped
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'");
}

/// Keeps the syncfusion import isolated to one place.
abstract final class _PdfSupport {
  static String extractAll(String path) {
    // Deliberately synchronous: PdfDocument and extractText are both sync in
    // syncfusion 33.x, and this already runs on a background isolate.
    final document = PdfDocument(inputBytes: File(path).readAsBytesSync());
    try {
      return PdfTextExtractor(document).extractText();
    } finally {
      document.dispose(); // sync, returns void â€” never await it
    }
  }
}
