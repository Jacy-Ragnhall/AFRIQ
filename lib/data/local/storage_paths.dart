import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Resolves AFRIQ's on-device storage locations.
///
/// Every path stored in the database is **relative** to one of these roots.
/// iOS rewrites the application container's absolute path on reinstall and on
/// OS upgrade, so persisting an absolute path would leave dangling references
/// after a routine update. Resolve to absolute only at the moment of use.
class StoragePaths {
  StoragePaths._(this._root);

  /// Builds an instance rooted at [root], for tests that need real file paths
  /// without the platform's documents directory. Mirrors [AppDatabase.forTesting].
  StoragePaths.forTesting(this._root);

  final Directory _root;

  static StoragePaths? _instance;

  /// Initialise once at startup, before any repository touches the disk.
  static Future<StoragePaths> initialize() async {
    if (_instance != null) return _instance!;

    // Documents, not cache: user-imported sources and generated audio must
    // survive the OS reclaiming disk space.
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory(p.join(docs.path, 'afriq'));
    if (!await root.exists()) {
      await root.create(recursive: true);
    }

    final instance = StoragePaths._(root);
    await Future.wait([
      instance._ensure(instance.sourcesDir),
      instance._ensure(instance.audioDir),
    ]);

    _instance = instance;
    return instance;
  }

  /// The already-initialised instance.
  ///
  /// Throws if [initialize] has not completed — that is a programming error,
  /// not a runtime condition to handle.
  static StoragePaths get instance {
    final i = _instance;
    if (i == null) {
      throw StateError(
        'StoragePaths.initialize() must be awaited during app startup '
        'before any file access.',
      );
    }
    return i;
  }

  /// Imported source files, copied out of the OS picker's temp location.
  Directory get sourcesDir => Directory(p.join(_root.path, 'sources'));

  /// Generated audio overviews. Device-only until a server exists.
  Directory get audioDir => Directory(p.join(_root.path, 'audio'));

  Future<void> _ensure(Directory dir) async {
    if (!await dir.exists()) await dir.create(recursive: true);
  }

  /// Converts a stored relative path into a usable absolute one.
  String absoluteFromRelative(String relativePath) =>
      p.normalize(p.join(_root.path, relativePath));

  /// Converts an absolute path under the AFRIQ root into the relative form
  /// that is safe to persist.
  String relativeFromAbsolute(String absolutePath) =>
      p.relative(absolutePath, from: _root.path).replaceAll(r'\', '/');

  /// Builds a collision-proof destination for an imported file.
  ///
  /// The source id prefixes the name so two files called `notes.pdf` from
  /// different imports cannot overwrite each other, and the original
  /// extension is preserved so the OS can still open it.
  File destinationForSource(String sourceId, String originalFileName) {
    final ext = p.extension(originalFileName);
    final safeBase = p
        .basenameWithoutExtension(originalFileName)
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final trimmed =
        safeBase.length > 60 ? safeBase.substring(0, 60) : safeBase;
    return File(p.join(sourcesDir.path, '${sourceId}_$trimmed$ext'));
  }

  /// Deletes a file referenced by a stored relative path, tolerating a file
  /// that is already gone — deletion must be idempotent because the database
  /// row and the file are not written in one transaction.
  Future<void> deleteRelative(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return;
    final file = File(absoluteFromRelative(relativePath));
    if (await file.exists()) {
      await file.delete();
    }
  }
}
