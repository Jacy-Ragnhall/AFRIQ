import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Downloads, caches and (for admins) uploads paper PDFs.
///
/// Offline-first like everything else: once a student opens a paper's PDF it is
/// cached on the device, so it opens again with no connection. A PDF that has
/// never been opened simply cannot be shown offline — there is nothing to show.
class PaperPdfService {
  PaperPdfService(this._client);

  final SupabaseClient _client;

  static const String bucket = 'paper-pdfs';

  /// The on-device folder that holds cached paper PDFs, created on first use.
  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'paper_pdfs'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// The cache path a paper's PDF lives at, named by its paper id.
  Future<File> _cacheFile(String paperId) async {
    final dir = await _dir();
    return File(p.join(dir.path, '$paperId.pdf'));
  }

  /// The cached file for a paper, or null if it has not been downloaded.
  Future<File?> cachedFile(String paperId) async {
    final file = await _cacheFile(paperId);
    return await file.exists() ? file : null;
  }

  /// Ensures the PDF for [paperId] (stored at [storagePath]) is on the device,
  /// downloading it if needed. Returns the local file, or null when offline
  /// with nothing cached.
  Future<File?> ensureLocal(String paperId, String storagePath) async {
    final existing = await cachedFile(paperId);
    if (existing != null) return existing;

    try {
      final bytes = await _client.storage
          .from(bucket)
          .download(storagePath)
          // Generous, because paper PDFs are large and rural connections slow,
          // but bounded so a stalled request still fails into the offline path.
          .timeout(const Duration(seconds: 45));
      final file = await _cacheFile(paperId);
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } catch (_) {
      // Offline, or the object is missing. The caller shows a download prompt.
      return null;
    }
  }

  /// Admin: uploads a paper's PDF, replacing any existing one, and returns its
  /// storage path. Also refreshes the local cache so the admin sees it at once.
  Future<String> upload(String paperId, Uint8List bytes) async {
    final storagePath = '$paperId.pdf';
    await _client.storage.from(bucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'application/pdf',
            upsert: true,
          ),
        );
    final file = await _cacheFile(paperId);
    await file.writeAsBytes(bytes, flush: true);
    return storagePath;
  }
}
