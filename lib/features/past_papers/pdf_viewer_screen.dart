import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../domain/models/past_paper.dart';
import 'paper_practice_screen.dart';
import 'timed_mock_screen.dart';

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
  // Download state: the cached file, and whether we are still fetching it or
  // gave up. All three are set together at the end of _load.
  File? _file;
  bool _loading = true;
  bool _failed = false;

  // Render state: page count and current page, filled in by the PDF view's
  // callbacks and shown as the "3 / 12" counter in the app bar.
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
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.paper.title),
        actions: [
          if (_pages > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  '${_current + 1} / $_pages',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.inkMutedColor,
                  ),
                ),
              ),
            ),
          // The in-app questions for this paper: practise untimed, or sit a
          // timed mock. Only when the paper actually has questions.
          if (widget.paper.hasQuestions)
            PopupMenuButton<String>(
              icon: const Icon(Icons.quiz_rounded, size: 21),
              tooltip: l10n.ppqPractiseQuestions,
              onSelected: (value) {
                final Widget screen = value == 'mock'
                    ? TimedMockScreen(paper: widget.paper)
                    : PaperPracticeScreen(paper: widget.paper);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => screen),
                );
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'practice',
                  child: Text(l10n.ppqPractiseQuestions),
                ),
                PopupMenuItem(
                  value: 'mock',
                  child: Text(l10n.ppqTimedMock),
                ),
              ],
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
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            l10n.ppqLoadingPaper,
            style: TextStyle(color: context.inkMutedColor),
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
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 48,
              color: context.inkMutedColor,
            ),
            const SizedBox(height: 14),
            Text(l10n.ppqCouldNotOpenPaper,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.ppqPaperNeedsDownload,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: context.inkMutedColor,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: Text(l10n.ppqTryAgain)),
          ],
        ),
      ),
    );
  }
}
