import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../l10n/app_localizations.dart';
import '../common/study_pattern_background.dart';
import '../../domain/models/exam_type.dart';
import '../../domain/models/past_paper.dart';
import '../../domain/repositories/past_paper_repository.dart';
import 'paper_practice_screen.dart';
import 'pdf_viewer_screen.dart';

/// Browse the admin-curated bank of past questions.
class PastPapersScreen extends ConsumerStatefulWidget {
  const PastPapersScreen({super.key});

  @override
  ConsumerState<PastPapersScreen> createState() => _PastPapersScreenState();
}

class _PastPapersScreenState extends ConsumerState<PastPapersScreen> {
  /// null means "all exams".
  String? _filterWire;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(pastPapersProvider);

    return Scaffold(
      body: StudyPatternBackground(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(pastPapersProvider),
          child: CustomScrollView(
            slivers: [
              const _PastPapersHeader(),
              ...switch (async) {
                AsyncLoading() => [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                // A thrown error still means "no papers" to a student, so it
                // shares the offline empty state rather than showing a stack
                // trace.
                AsyncError() => [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _NoPapers(offline: true),
                    ),
                  ],
                AsyncValue(:final value?) => _buildContent(value),
              },
            ],
          ),
        ),
      ),
    );
  }

  /// Turns a loaded result into the body slivers: an optional offline banner,
  /// the exam-type filter bar, then either the filtered papers or an empty
  /// state. Kept out of [build] so the loading/error/data switch stays legible.
  List<Widget> _buildContent(PaperResult<PastPaper> result) {
    final all = result.items;
    final papers = _filterWire == null
        ? all
        : all.where((p) => p.examType == _filterWire).toList();
    // Only offer filters for exams that actually have papers.
    final wires = all.map((p) => p.examType).toSet().toList();

    return [
      if (result.isStale)
        SliverToBoxAdapter(child: _OfflineBanner(cachedAt: result.cachedAt)),
      if (all.isNotEmpty)
        SliverToBoxAdapter(
          child: _FilterBar(
            wires: wires,
            selected: _filterWire,
            onSelect: (w) => setState(() => _filterWire = w),
          ),
        ),
      if (papers.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: _NoPapers(
            offline: result.source == PaperSource.unavailable,
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          sliver: SliverList.separated(
            itemCount: papers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _PaperCard(paper: papers[i]),
          ),
        ),
    ];
  }
}

/// Tells the student they are on a cached copy, so an out-of-date bank is
/// never mistaken for the whole bank.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.cachedAt});

  final DateTime? cachedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AfriqColors.goldSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AfriqColors.goldLight.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 17,
              color: AfriqColors.goldInk,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.ppOfflineBanner,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: AfriqColors.goldInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gradient hero, so the section reads as official content rather than
/// another list of the student's own material.
class _PastPapersHeader extends StatelessWidget {
  const _PastPapersHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SliverAppBar(
      pinned: true,
      expandedHeight: 148,
      backgroundColor: AfriqColors.purple,
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        title: Text(
          l10n.ppTitle,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Colors.white,
            fontSize: 19,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(gradient: AfriqColors.purpleField),
          child: Stack(
            children: [
              Positioned(
                left: 20,
                right: 20,
                bottom: 46,
                child: Text(
                  l10n.ppSubtitle,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal strip of exam-type chips, led by an "All" chip that clears the
/// filter. Only the wires actually present in the bank get a chip.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.wires,
    required this.selected,
    required this.onSelect,
  });

  final List<String> wires;
  final String? selected;
  final void Function(String?) onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 62,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        children: [
          _Chip(
            label: l10n.ppAll,
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final wire in wires) ...[
            const SizedBox(width: 8),
            _Chip(
              label: ExamTypeRegistry.shortLabelFor(wire),
              selected: selected == wire,
              onTap: () => onSelect(wire),
            ),
          ],
        ],
      ),
    );
  }
}

/// A pill-shaped filter toggle: filled purple when selected, outlined
/// otherwise.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AfriqColors.purple : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AfriqColors.purple : AfriqColors.hairline,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : context.inkMutedColor,
            ),
          ),
        ),
      ),
    );
  }
}

/// One row in the bank: a gold year badge, the subject and its subtitle, and
/// a footer saying what the paper offers (in-app questions, a PDF, or both).
class _PaperCard extends StatelessWidget {
  const _PaperCard({required this.paper});

  final PastPaper paper;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = paper.questionCount;

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AfriqColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // Open to the original paper (the PDF) when there is one; the in-app
          // questions are reachable from a button in the viewer's top-right.
          // A questions-only paper opens straight to practice.
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => paper.hasPdf
                  ? PdfViewerScreen(paper: paper)
                  : PaperPracticeScreen(paper: paper),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Year block, gold-edged — the thing students scan for.
                Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    gradient: AfriqColors.goldField,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AfriqColors.goldLight.withValues(alpha: 0.7),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    "'${paper.year % 100}",
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: AfriqColors.goldInk,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              paper.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: context.inkColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        paper.subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.inkMutedColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            paper.hasQuestions
                                ? l10n.ppQuestionsWithAnswers(count)
                                : l10n.ppFullPaper,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AfriqColors.purpleMid,
                            ),
                          ),
                          if (paper.hasPdf) ...[
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 14,
                              color: AfriqColors.danger,
                            ),
                            const SizedBox(width: 2),
                            const Text(
                              'PDF',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AfriqColors.danger,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.inkMutedColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoPapers extends StatelessWidget {
  const _NoPapers({this.offline = false});

  /// True when nothing could be fetched and nothing is cached — a different
  /// problem from an exam simply having no papers yet, and worth saying so.
  final bool offline;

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
              offline ? Icons.wifi_off_rounded : Icons.inbox_rounded,
              size: 48,
              color: context.inkMutedColor,
            ),
            const SizedBox(height: 14),
            Text(
              offline ? l10n.ppNoConnection : l10n.ppNoPapersYet,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.inkColor,
              ),
            ),
            if (offline) ...[
              const SizedBox(height: 8),
              Text(
                l10n.ppNoConnectionMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: context.inkMutedColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
