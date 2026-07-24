import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/past_paper.dart';

/// Shows a paper's PDF, downloading and caching it on first open.
///
/// Renders from a local file (native PDF rendering), so once cached it opens
/// offline. A paper never opened while online cannot be shown offline — there
/// is nothing on the device yet — and that case is stated plainly.
class PdfViewerScreen extends ConsumerStatefulWidget {
  const PdfViewerScreen({super.key, required this.paper});

  final PastPaper paper;

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  File? _file;
  bool _loading = true;
  bool _failed = false;
  int _pages = 0;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });

    final service = ref.read(paperPdfServiceProvider);
    final path = widget.paper.pdfPath;

    File? file;
    if (service != null && path != null) {
      file = await service.ensureLocal(widget.paper.id, path);
    } else if (service != null) {
      // No storage path but maybe an old cache exists.
      file = await service.cachedFile(widget.paper.id);
    }

    if (!mounted) return;
    setState(() {
      _file = file;
      _loading = false;
      _failed = file == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.paper.title),
        actions: [
          if (_pages > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  '${_current + 1} / $_pages',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AfriqColors.inkMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const _Loading()
          : _failed || _file == null
              ? _DownloadFailed(onRetry: _load)
              : PDFView(
                  filePath: _file!.path,
                  swipeHorizontal: false,
                  onRender: (pages) => setState(() => _pages = pages ?? 0),
                  onPageChanged: (page, total) =>
                      setState(() => _current = page ?? 0),
                ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Loading the paper…',
            style: TextStyle(color: AfriqColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _DownloadFailed extends StatelessWidget {
  const _DownloadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 48,
              color: AfriqColors.inkMuted,
            ),
            const SizedBox(height: 14),
            Text('Could not open the paper',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'This paper needs to be downloaded once while you are online. '
              'After that it opens offline.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AfriqColors.inkMuted,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
