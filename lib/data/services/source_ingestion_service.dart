import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/source.dart';
import '../../domain/repositories/source_repository.dart';
import '../local/storage_paths.dart';
import 'text_extraction_service.dart';

/// Orchestrates adding a source: create the row, copy the file, extract the
/// text, then mark it ready or failed.
///
/// The row is written *before* extraction so the student immediately sees the
/// source appear with a spinner rather than staring at a frozen screen while
/// a 200-page PDF is parsed.
class SourceIngestionService {
  /// Callers pass these by their public names â€” `sources:`, `paths:`,
  /// `extractor:`, `uuid:` â€” the underscore is only the field's privacy.
  const SourceIngestionService({
    required this._sources,
    required this._paths,
    this._extractor = const TextExtractionService(),
    this._uuid = const Uuid(),
  });

  final SourceRepository _sources;
  final StoragePaths _paths;
  final TextExtractionService _extractor;
  final Uuid _uuid;

  /// Opens the system picker and returns the chosen files.
  ///
  /// Returns an empty list when the student cancels â€” cancellation is a
  /// normal outcome, not an error.
  Future<List<PlatformFile>> pickFiles() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      // FileType.custom is mandatory whenever allowedExtensions is set;
      // any other type throws at runtime rather than at compile time.
      type: FileType.custom,
      allowedExtensions: TextExtractionService.supportedExtensions,
      withData: false, // keep large files off the heap; we copy by path
      dialogTitle: 'Add study material',
    );
    return result?.files ?? const [];
  }

  /// Imports one picked file into a notebook and extracts its text.
  ///
  /// Never throws for content problems â€” a failure is recorded on the source
  /// itself so the student sees *which* file failed and why, and the rest of
  /// a multi-file import still completes.
  Future<Source> addFile({
    required String notebookId,
    required PlatformFile picked,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();

    // path is null only on web, which AFRIQ does not target.
    final sourcePath = picked.path;
    if (sourcePath == null) {
      final failed = Source(
        id: id,
        notebookId: notebookId,
        title: picked.name,
        kind: SourceKind.file,
        status: SourceStatus.failed,
        errorMessage: 'That file could not be read from this device.',
        sizeBytes: picked.size,
        createdAt: now,
        updatedAt: now,
      );
      await _sources.save(failed);
      return failed;
    }

    var source = Source(
      id: id,
      notebookId: notebookId,
      title: _titleFrom(picked.name),
      kind: SourceKind.file,
      status: SourceStatus.extracting,
      mimeType: picked.extension,
      sizeBytes: picked.size,
      createdAt: now,
      updatedAt: now,
    );
    await _sources.save(source);

    try {
      // Copy into AFRIQ's own storage: the picker hands back a path in a
      // temporary cache directory that Android reclaims without warning.
      final destination = _paths.destinationForSource(id, picked.name);
      await File(sourcePath).copy(destination.path);

      source = source.copyWith(
        storagePath: _paths.relativeFromAbsolute(destination.path),
      );

      final extracted = await _extractor.extractFromFile(destination.path);
      await _sources.writeText(id, extracted.text);

      source = source.copyWith(
        status: SourceStatus.ready,
        charCount: extracted.charCount,
        languageCode: extracted.languageHint ?? source.languageCode,
        updatedAt: DateTime.now(),
        clearError: true,
      );
    } on ExtractionException catch (e) {
      source = source.copyWith(
        status: SourceStatus.failed,
        errorMessage: e.message,
        updatedAt: DateTime.now(),
      );
    } on FileSystemException {
      source = source.copyWith(
        status: SourceStatus.failed,
        errorMessage: 'There is not enough free space to import this file.',
        updatedAt: DateTime.now(),
      );
    } catch (_) {
      source = source.copyWith(
        status: SourceStatus.failed,
        errorMessage: 'Something went wrong reading this file.',
        updatedAt: DateTime.now(),
      );
    }

    await _sources.save(source);
    return source;
  }

  /// Fetches a link and stores its readable text.
  Future<Source> addLink({
    required String notebookId,
    required String url,
    String? title,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();

    var source = Source(
      id: id,
      notebookId: notebookId,
      title: title?.trim().isNotEmpty == true ? title!.trim() : url,
      kind: SourceKind.link,
      status: SourceStatus.extracting,
      url: url,
      createdAt: now,
      updatedAt: now,
    );
    await _sources.save(source);

    try {
      final extracted = await _extractor.extractFromUrl(url);
      await _sources.writeText(id, extracted.text);

      source = source.copyWith(
        // Prefer the page's own title, unless the student named it.
        title: (title == null || title.trim().isEmpty)
            ? (extracted.title ?? source.title)
            : source.title,
        status: SourceStatus.ready,
        charCount: extracted.charCount,
        languageCode: extracted.languageHint ?? source.languageCode,
        updatedAt: DateTime.now(),
        clearError: true,
      );
    } on ExtractionException catch (e) {
      source = source.copyWith(
        status: SourceStatus.failed,
        errorMessage: e.message,
        updatedAt: DateTime.now(),
      );
    } catch (_) {
      source = source.copyWith(
        status: SourceStatus.failed,
        errorMessage: 'Could not read that link.',
        updatedAt: DateTime.now(),
      );
    }

    await _sources.save(source);
    return source;
  }

  /// Stores text the student typed or pasted directly.
  Future<Source> addText({
    required String notebookId,
    required String title,
    required String body,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();

    final trimmed = body.trim();
    final source = Source(
      id: id,
      notebookId: notebookId,
      title: title.trim().isEmpty ? 'Pasted note' : title.trim(),
      kind: SourceKind.text,
      status: trimmed.length >= 40 ? SourceStatus.ready : SourceStatus.failed,
      errorMessage: trimmed.length >= 40
          ? null
          : 'That is too short to study from â€” paste a bit more.',
      charCount: trimmed.length,
      createdAt: now,
      updatedAt: now,
    );

    await _sources.save(source);
    if (source.status == SourceStatus.ready) {
      await _sources.writeText(id, trimmed);
    }
    return source;
  }

  /// Retries a previously failed source.
  Future<Source> retry(Source source) async {
    if (source.kind == SourceKind.link && source.url != null) {
      await _sources.delete(source.id);
      return addLink(notebookId: source.notebookId, url: source.url!);
    }

    final relative = source.storagePath;
    if (relative == null) {
      return source;
    }

    var updated = source.copyWith(
      status: SourceStatus.extracting,
      clearError: true,
      updatedAt: DateTime.now(),
    );
    await _sources.save(updated);

    try {
      final absolute = _paths.absoluteFromRelative(relative);
      final extracted = await _extractor.extractFromFile(absolute);
      await _sources.writeText(source.id, extracted.text);
      updated = updated.copyWith(
        status: SourceStatus.ready,
        charCount: extracted.charCount,
        languageCode: extracted.languageHint ?? updated.languageCode,
        updatedAt: DateTime.now(),
      );
    } on ExtractionException catch (e) {
      updated = updated.copyWith(
        status: SourceStatus.failed,
        errorMessage: e.message,
        updatedAt: DateTime.now(),
      );
    }

    await _sources.save(updated);
    return updated;
  }

  String _titleFrom(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;
    return base.replaceAll('_', ' ').trim().isEmpty
        ? fileName
        : base.replaceAll('_', ' ').trim();
  }
}
