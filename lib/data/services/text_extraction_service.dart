import 'dart:async';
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

  /// Title discovered during extraction — the `<title>` of a page, say.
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

  /// Text shorter than this is treated as a failed extraction — almost
  /// always a scanned PDF with no text layer, which is common for
  /// photocopied Cameroonian past papers.
  static const int _minUsefulChars = 40;

  /// Reads a picked file and returns its cleaned-up text.
  ///
  /// Dispatches on the extension, not the bytes: the picker only offers
  /// [supportedExtensions], so the extension is trustworthy here and cheaper
  /// than sniffing. PDF and DOCX go to a background isolate; the lighter text
  /// and HTML formats are handled inline.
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

  /// A plain, non-browser User-Agent.
  ///
  /// Counter-intuitively this fetches *more* pages than a browser string: many
  /// sites (Britannica, Investopedia, several Cameroonian news sites) answer a
  /// simple agent with 200 but greet a browser UA with a 402/403 anti-scraping
  /// or paywall gate. A study app wants the readable text, so it asks plainly.
  static const String _userAgent = 'AFRIQ/1.0 (+study app; offline reader)';

  /// Fetches a URL and reduces the page to readable article text.
  ///
  /// Written for the links a Cameroonian student actually pastes: many local
  /// resources are http-only or served with a broken TLS chain, so a plain
  /// https GET is only the first attempt — see [_fetch].
  Future<ExtractionResult> extractFromUrl(String rawUrl) async {
    final uri = _normalizeUrl(rawUrl);
    final response = await _fetch(uri);

    if (response.statusCode != 200) {
      throw ExtractionException(_httpStatusMessage(response.statusCode));
    }

    final contentType =
        (response.headers['content-type'] ?? '').toLowerCase();
    if (contentType.contains('application/pdf') ||
        _looksLikePdf(response.bodyBytes)) {
      throw const ExtractionException(
        'That link points to a PDF. Download it, then add it here with '
        '"Upload files".',
      );
    }

    final html = _decodeBody(response.bodyBytes, contentType);
    final parsed = _readableTextFromHtml(html);
    final cleaned = _normalizeWhitespace(parsed.text);
    if (cleaned.length < _minUsefulChars) {
      throw const ExtractionException(
        'This page had almost no text to read. It probably needs a web browser '
        'to load, or is mostly images or video. Try opening it, copying the '
        'text, and using "Type or paste text" instead.',
      );
    }

    return ExtractionResult(
      text: cleaned,
      title: parsed.title ?? uri.host,
      languageHint: _guessLanguage(cleaned),
    );
  }

  /// Performs the GET, transparently retrying over http:// when an https://
  /// attempt fails to connect.
  ///
  /// Broken or self-signed certificates and https-less hosting are common on
  /// Cameroonian government and school sites; falling back to cleartext (which
  /// the app's network-security config permits) turns many "could not reach"
  /// failures into a successful read. The fallback only triggers on a *connect*
  /// failure, never on a real HTTP error response.
  Future<http.Response> _fetch(Uri uri) async {
    try {
      return await _get(uri);
    } on TimeoutException {
      throw const ExtractionException(
        'That link took too long to respond. Try again on a better connection.',
      );
    } on HandshakeException {
      if (uri.scheme == 'https') {
        final cleartext = await _tryGet(uri.replace(scheme: 'http'));
        if (cleartext != null) return cleartext;
      }
      throw const ExtractionException(
        'That site has a security problem and could not be opened safely. '
        'Open it in your browser, copy the text, and paste it here instead.',
      );
    } on SocketException {
      if (uri.scheme == 'https') {
        final cleartext = await _tryGet(uri.replace(scheme: 'http'));
        if (cleartext != null) return cleartext;
      }
      throw const ExtractionException(
        'Could not reach that link. Check your internet connection, or make '
        'sure the address is right.',
      );
    } on http.ClientException {
      throw const ExtractionException(
        'Could not read that link. Check the address and try again.',
      );
    }
  }

  Future<http.Response> _get(Uri uri) {
    return http.get(uri, headers: {
      'User-Agent': _userAgent,
      'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,'
          'text/plain;q=0.8,*/*;q=0.5',
      'Accept-Language': 'en,fr;q=0.9',
    }).timeout(const Duration(seconds: 25));
  }

  /// A best-effort GET that swallows connect-level failures, for the cleartext
  /// retry. Returns null when the fallback itself could not connect.
  Future<http.Response?> _tryGet(Uri uri) async {
    try {
      return await _get(uri);
    } on TimeoutException {
      return null;
    } on SocketException {
      return null;
    } on HandshakeException {
      return null;
    } on http.ClientException {
      return null;
    }
  }

  String _httpStatusMessage(int status) {
    return switch (status) {
      401 || 402 || 403 =>
        'That site would not let the app in (HTTP $status). It may require a '
            'login or block automated reading. Copy the text and use "Type or '
            'paste text" instead.',
      404 || 410 =>
        'That page was not found (HTTP $status). Check that the link is '
            'complete and correct.',
      >= 500 =>
        'That site is having problems right now (HTTP $status). Try again '
            'later.',
      _ => 'That link returned an error (HTTP $status).',
    };
  }

  Uri _normalizeUrl(String rawUrl) {
    var value = rawUrl.trim();
    if (value.isEmpty) {
      throw const ExtractionException('Enter a link first.');
    }
    // Strip a leading "URL:"/"link:" and any surrounding angle brackets or
    // quotes that come along when text is pasted from a chat message.
    value = value
        .replaceFirst(RegExp(r'^\s*(url|link)\s*:\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'''^[<"']+|[>"']+$'''), '')
        .trim();
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'https://$value';
    }
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
      throw const ExtractionException(
        'That does not look like a valid link. It should look like '
        'example.com/page.',
      );
    }
    return uri;
  }

  /// True when the bytes begin with the PDF magic number, so a link that
  /// serves a PDF without the right content-type is still caught.
  bool _looksLikePdf(List<int> bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x25 && // %
        bytes[1] == 0x50 && // P
        bytes[2] == 0x44 && // D
        bytes[3] == 0x46; // F
  }

  /// Decodes a fetched page to a string, honouring its real character set.
  ///
  /// [http.Response.body] decodes as latin1 whenever the HTTP header omits a
  /// charset, which quietly mangles the accented French of much concours
  /// material. This reads the charset from the header, then from the page's own
  /// `<meta>` tag, and only then falls back to UTF-8 (then latin1).
  String _decodeBody(List<int> bytes, String contentType) {
    final charset = _charsetFromContentType(contentType) ?? _charsetFromMeta(bytes);
    final codec = charset == null ? null : _codecForCharset(charset);
    if (codec != null) {
      try {
        return codec.decode(bytes);
      } catch (_) {
        // Declared charset lied; fall through to sniffing.
      }
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return const Latin1Codec(allowInvalid: true).decode(bytes);
    }
  }

  String? _charsetFromContentType(String contentType) {
    final match =
        RegExp(r'charset=["\x27]?([\w-]+)', caseSensitive: false)
            .firstMatch(contentType);
    return match?.group(1);
  }

  /// Reads a `<meta charset>` from the first part of the document, which many
  /// pages declare there instead of in the HTTP header. The head is decoded as
  /// latin1 first, which never throws and preserves the ASCII the tag is in.
  String? _charsetFromMeta(List<int> bytes) {
    final head = latin1.decode(
      bytes.length > 4096 ? bytes.sublist(0, 4096) : bytes,
      allowInvalid: true,
    );
    final direct =
        RegExp(r'''<meta[^>]+charset=["\x27]?([\w-]+)''', caseSensitive: false)
            .firstMatch(head);
    if (direct != null) return direct.group(1);
    final httpEquiv = RegExp(
      r'''content=["\x27][^"\x27]*charset=([\w-]+)''',
      caseSensitive: false,
    ).firstMatch(head);
    return httpEquiv?.group(1);
  }

  Codec<String, List<int>>? _codecForCharset(String charset) {
    switch (charset.toLowerCase().trim()) {
      case 'utf-8':
      case 'utf8':
        return const Utf8Codec(allowMalformed: true);
      case 'iso-8859-1':
      case 'latin1':
      case 'latin-1':
      case 'windows-1252':
      case 'cp1252':
      case 'us-ascii':
      case 'ascii':
        // Windows-1252 is a superset of latin1; latin1 with invalid bytes
        // allowed is a safe, dependency-free approximation.
        return const Latin1Codec(allowInvalid: true);
      default:
        return null; // unknown; let the caller sniff UTF-8
    }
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
  /// `Document.text` is always null in package:html — text has to be read
  /// from an [dom.Element]. Script and style bodies are ordinary text nodes
  /// there, so removing them first is mandatory, not cosmetic.
  ({String text, String? title}) _readableTextFromHtml(String html) {
    final dom.Document document = parse(html);

    final title = document.querySelector('title')?.text.trim();

    const junkSelector = 'script, style, noscript, nav, footer, header, '
        'aside, form, iframe, svg, template, button, select';
    // querySelectorAll returns a fresh list, so removing while iterating is
    // safe here — unlike Node.children, which is live.
    for (final dom.Element element in document.querySelectorAll(junkSelector)) {
      element.remove();
    }

    final root = document.body ?? document.documentElement;
    if (root == null) return (text: '', title: title);

    // Element.text concatenates descendants with no separators, so pull
    // block elements individually — otherwise headings run into paragraphs.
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
    final words = sample.toLowerCase().split(RegExp(r'[^a-zàâçéèêëîïôûùüÿœ]+'));

    const french = {
      'les', 'des', 'une', 'est', 'que', 'qui', 'pour', 'dans', 'pas',
      'avec', 'sur', 'plus', 'cette', 'sont', 'aux', 'par', 'ne', 'où',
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
  // Imported lazily inside the isolate body would not help — the import has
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
      document.dispose(); // sync, returns void — never await it
    }
  }
}
