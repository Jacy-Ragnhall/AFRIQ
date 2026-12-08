import 'package:flutter/foundation.dart';

/// Where a source came from.
enum SourceKind {
  /// A file the student picked from their device, copied into AFRIQ's own
  /// storage so it survives the original being moved or deleted.
  file('file'),

  /// A web page AFRIQ fetched and reduced to readable text.
  link('link'),

  /// Text the student typed or pasted directly.
  text('text');

  const SourceKind(this.wireName);
  final String wireName;

  /// Parses a persisted [wireName]; an unrecognised value falls back to
  /// [file] rather than throwing on unexpected stored data.
  static SourceKind fromWire(String value) => SourceKind.values.firstWhere(
        (k) => k.wireName == value,
        orElse: () => SourceKind.file,
      );
}

/// Progress of the ingestion pipeline for a source.
enum SourceStatus {
  /// Row exists; extraction has not started.
  pending('pending'),

  /// Extraction is running.
  extracting('extracting'),

  /// Text extracted and ready to generate from.
  ready('ready'),

  /// Extraction failed — see [Source.errorMessage].
  failed('failed');

  const SourceStatus(this.wireName);
  final String wireName;

  /// Parses a persisted [wireName]; an unrecognised value falls back to
  /// [pending] rather than throwing on unexpected stored data.
  static SourceStatus fromWire(String value) => SourceStatus.values.firstWhere(
        (s) => s.wireName == value,
        orElse: () => SourceStatus.pending,
      );

  /// True once ingestion has finished, whether it succeeded or failed. Lets
  /// the UI stop polling or spinning without caring which end state it hit.
  bool get isTerminal => this == ready || this == failed;
}

/// A single piece of study material inside a notebook.
///
/// Deliberately excludes the extracted body text: that lives in its own table
/// so listing a notebook never loads megabytes of text on a low-end device.
/// Fetch the body with `SourceRepository.readText`.
@immutable
class Source {
  const Source({
    required this.id,
    required this.notebookId,
    required this.title,
    required this.kind,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.storagePath,
    this.url,
    this.mimeType,
    this.sizeBytes,
    this.charCount = 0,
    this.errorMessage,
    this.languageCode = 'en',
  });

  final String id;
  final String notebookId;
  final String title;
  final SourceKind kind;
  final SourceStatus status;

  /// Path *relative* to AFRIQ's source directory, for [SourceKind.file].
  ///
  /// Stored relative because iOS changes the app container's absolute path
  /// on every reinstall and OS upgrade — an absolute path would dangle.
  final String? storagePath;

  /// Origin URL, for [SourceKind.link].
  final String? url;

  final String? mimeType;
  final int? sizeBytes;

  /// Number of characters extracted. Drives "is there enough here to
  /// generate from?" checks without loading the text.
  final int charCount;

  final String? errorMessage;

  /// BCP-47 language tag of the *content*, independent of UI language.
  final String languageCode;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Enough text to be worth generating flashcards or a quiz from.
  bool get hasUsableText => status == SourceStatus.ready && charCount >= 200;

  Source copyWith({
    String? title,
    SourceStatus? status,
    String? storagePath,
    String? url,
    String? mimeType,
    int? sizeBytes,
    int? charCount,
    String? errorMessage,
    // A nullable arg can't tell "leave as-is" (null) from "set to null", so
    // clearing an old error on a retry needs its own explicit flag.
    bool clearError = false,
    String? languageCode,
    DateTime? updatedAt,
  }) {
    return Source(
      id: id,
      notebookId: notebookId,
      title: title ?? this.title,
      kind: kind,
      status: status ?? this.status,
      storagePath: storagePath ?? this.storagePath,
      url: url ?? this.url,
      mimeType: mimeType ?? this.mimeType,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      charCount: charCount ?? this.charCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      languageCode: languageCode ?? this.languageCode,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Equality is deliberately partial: it ignores the file-metadata fields
  // (storagePath, url, mimeType, sizeBytes, errorMessage) and compares only
  // identity plus the fields a source list actually renders. updatedAt already
  // moves on any real change, so this stays cheap while still letting widgets
  // that hold a Source detect one that matters to them.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Source &&
          other.id == id &&
          other.status == status &&
          other.title == title &&
          other.charCount == charCount &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, status, title, charCount, updatedAt);
}
