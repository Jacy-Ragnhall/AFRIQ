import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import '../../data/services/past_paper_seed.dart';
import '../../domain/models/exam_track.dart';
import '../../domain/models/past_paper.dart';
import 'paper_practice_screen.dart';

/// Browse the admin-curated bank of past questions.
class PastPapersScreen extends StatefulWidget {
  const PastPapersScreen({super.key});

  @override
  State<PastPapersScreen> createState() => _PastPapersScreenState();
}

class _PastPapersScreenState extends State<PastPapersScreen> {
  /// null means "all exams".
  ExamTrack? _filter;

  @override
  Widget build(BuildContext context) {
    final all = PastPaperSeed.papers;
    final papers = _filter == null
        ? all
        : all.where((p) => p.examTrack == _filter).toList();

    // Only offer filters for exams that actually have papers.
    final tracks = all.map((p) => p.examTrack).toSet().toList();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AfriqColors.canvasWash),
        child: CustomScrollView(
          slivers: [
            const _PastPapersHeader(),
            SliverToBoxAdapter(
              child: _FilterBar(
                tracks: tracks,
                selected: _filter,
                onSelect: (t) => setState(() => _filter = t),
              ),
            ),
            if (papers.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _NoPapers(),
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
    return SliverAppBar(
      pinned: true,
      expandedHeight: 148,
      backgroundColor: AfriqColors.purple,
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        title: const Text(
          'Past questions',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Colors.white,
            fontSize: 19,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(gradient: AfriqColors.purpleField),
          child: Stack(
            children: [
              // Gold arc bleeding off the corner: the brand accent used as
              // shape rather than another coloured block.
              Positioned(
                top: -50,
                right: -40,
                child: Container(
                  height: 170,
                  width: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AfriqColors.gold.withValues(alpha: 0.42),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 46,
                child: Text(
                  'Real exam questions with worked answers',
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

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.tracks,
    required this.selected,
    required this.onSelect,
  });

  final List<ExamTrack> tracks;
  final ExamTrack? selected;
  final void Function(ExamTrack?) onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        children: [
          _Chip(
            label: 'All',
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final track in tracks) ...[
            const SizedBox(width: 8),
            _Chip(
              label: track.shortLabel,
              selected: selected == track,
              onTap: () => onSelect(track),
            ),
          ],
        ],
      ),
    );
  }
}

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
              color: selected ? Colors.white : AfriqColors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _PaperCard extends StatelessWidget {
  const _PaperCard({required this.paper});

  final PastPaper paper;

  @override
  Widget build(BuildContext context) {
    final count = PastPaperSeed.questionCountFor(paper.id);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AfriqColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PaperPracticeScreen(paper: paper),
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
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AfriqColors.ink,
                              ),
                            ),
                          ),
                          if (paper.isDemo) ...[
                            const SizedBox(width: 8),
                            const _DemoTag(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        paper.subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AfriqColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$count ${count == 1 ? 'question' : 'questions'} · '
                        'with answers',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AfriqColors.purpleMid,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AfriqColors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks sample content, so demo papers are never mistaken for real ones.
class _DemoTag extends StatelessWidget {
  const _DemoTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AfriqColors.purpleSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'SAMPLE',
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          color: AfriqColors.purple,
        ),
      ),
    );
  }
}

class _NoPapers extends StatelessWidget {
  const _NoPapers();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 48,
              color: AfriqColors.inkMuted,
            ),
            SizedBox(height: 14),
            Text(
              'No papers for this exam yet',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AfriqColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
