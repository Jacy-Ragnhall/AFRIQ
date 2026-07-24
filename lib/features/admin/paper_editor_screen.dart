import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/exam_track.dart';
import '../../domain/models/past_paper.dart';
import '../common/afriq_surfaces.dart';

/// Edit one paper: its questions, and whether it is published.
class PaperEditorScreen extends ConsumerWidget {
  const PaperEditorScreen({super.key, required this.paper});

  final PastPaper paper;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminPaperQuestionsProvider(paper.id));
    final questions = async.value ?? const [];
    final canPublish = questions.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(paper.subject),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => _onMenu(context, ref, v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Delete paper')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addQuestion(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add question'),
      ),
      body: AfriqCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _PublishCard(
              paper: paper,
              questionCount: questions.length,
              canPublish: canPublish,
              onToggle: (value) => _setPublished(context, ref, value),
            ),
            const SizedBox(height: 20),
            AfriqSectionHeader(title: 'Questions', count: questions.length),
            const SizedBox(height: 12),
            if (async.isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (questions.isEmpty)
              const _NoQuestions()
            else
              for (var i = 0; i < questions.length; i++) ...[
                _QuestionCard(
                  number: i + 1,
                  question: questions[i],
                  onDelete: () => _deleteQuestion(context, ref, questions[i].id),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _setPublished(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.setPublished(paper.id, published: value);
      ref.invalidate(adminPapersProvider);
      // Rebuild this screen's paper flag by popping back and reopening is
      // heavy; instead just reflect the change through a fresh fetch upstream.
      ref.invalidate(adminPaperQuestionsProvider(paper.id));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(value
                ? 'Published — students can see it now.'
                : 'Unpublished — hidden from students.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }

  Future<void> _addQuestion(BuildContext context, WidgetRef ref) async {
    final added = await showQuestionEditorSheet(context, ref, paper.id);
    if (added == true) ref.invalidate(adminPaperQuestionsProvider(paper.id));
  }

  Future<void> _deleteQuestion(
    BuildContext context,
    WidgetRef ref,
    String questionId,
  ) async {
    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.deleteQuestion(questionId);
      ref.invalidate(adminPaperQuestionsProvider(paper.id));
    } catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }

  Future<void> _onMenu(BuildContext context, WidgetRef ref, String value) async {
    if (value != 'delete') return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this paper?'),
        content: Text(
          'This removes "${paper.subject} ${paper.year}" and all its questions '
          'for everyone. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!(confirmed ?? false)) return;
    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.deletePaper(paper.id);
      ref.invalidate(adminPapersProvider);
      if (context.mounted) Navigator.of(context).pop();
    } catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Something went wrong: $error')),
    );
  }
}

/// The publish control, with a guard: a paper with no questions cannot go live.
class _PublishCard extends StatelessWidget {
  const _PublishCard({
    required this.paper,
    required this.questionCount,
    required this.canPublish,
    required this.onToggle,
  });

  final PastPaper paper;
  final int questionCount;
  final bool canPublish;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AfriqColors.purpleField,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AfriqColors.liftedShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${paper.examTrack.shortLabel} · ${paper.paperLabel} · ${paper.year}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      paper.published ? 'Published' : 'Draft',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      canPublish
                          ? (paper.published
                              ? 'Visible to students.'
                              : 'Hidden until you publish.')
                          : 'Add at least one question to publish.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: paper.published,
                onChanged: canPublish ? onToggle : null,
                activeThumbColor: AfriqColors.goldLight,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.question,
    required this.onDelete,
  });

  final int number;
  final PastPaperQuestion question;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AfriqColors.purpleSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Q$number',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AfriqColors.purple,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  color: Theme.of(context).colorScheme.error,
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              question.prompt,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: AfriqColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < question.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      i == question.correctIndex
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 16,
                      color: i == question.correctIndex
                          ? AfriqColors.success
                          : AfriqColors.inkMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        question.options[i],
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.3,
                          color: i == question.correctIndex
                              ? AfriqColors.successInk
                              : AfriqColors.ink,
                          fontWeight: i == question.correctIndex
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoQuestions extends StatelessWidget {
  const _NoQuestions();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: const Column(
        children: [
          Icon(Icons.help_outline_rounded, size: 36, color: AfriqColors.inkMuted),
          SizedBox(height: 12),
          Text(
            'No questions yet',
            style: TextStyle(fontWeight: FontWeight.w700, color: AfriqColors.ink),
          ),
          SizedBox(height: 4),
          Text(
            'Add questions with the button below. Once there is at least one, '
            'you can publish the paper.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.4, color: AfriqColors.inkMuted),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// New-paper sheet
// ===========================================================================

/// Collects the metadata for a new paper. Returns the created paper, or null.
Future<PastPaper?> showNewPaperSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<PastPaper>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _NewPaperSheet(),
  );
}

class _NewPaperSheet extends ConsumerStatefulWidget {
  const _NewPaperSheet();

  @override
  ConsumerState<_NewPaperSheet> createState() => _NewPaperSheetState();
}

class _NewPaperSheetState extends ConsumerState<_NewPaperSheet> {
  ExamTrack _track = ExamTrack.gceOrdinary;
  final _subject = TextEditingController();
  final _year = TextEditingController(text: '2024');
  int _paperNumber = 1;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _subject.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final subject = _subject.text.trim();
    final year = int.tryParse(_year.text.trim());
    if (subject.isEmpty) {
      setState(() => _error = 'Enter a subject.');
      return;
    }
    if (year == null || year < 1960 || year > 2100) {
      setState(() => _error = 'Enter a valid year.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) {
      setState(() {
        _busy = false;
        _error = 'The server is unavailable.';
      });
      return;
    }

    try {
      final id = await repo.createPaper(
        examTrack: _track,
        subject: subject,
        year: year,
        paperNumber: _paperNumber,
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        PastPaper(
          id: id,
          examTrack: _track,
          subject: subject,
          year: year,
          paperNumber: _paperNumber,
          questionCount: 0,
          published: false,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not create the paper: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + viewInsets),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New paper', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 18),
            const Text('Exam', style: _labelStyle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in ExamTrack.values)
                  ChoiceChip(
                    label: Text(t.shortLabel),
                    selected: _track == t,
                    onSelected: _busy ? null : (_) => setState(() => _track = t),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const Text('Subject', style: _labelStyle),
            const SizedBox(height: 8),
            TextField(
              controller: _subject,
              enabled: !_busy,
              decoration: const InputDecoration(hintText: 'e.g. Biology'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Year', style: _labelStyle),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _year,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Paper', style: _labelStyle),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final n in [1, 2, 3])
                          ChoiceChip(
                            label: Text('$n'),
                            selected: _paperNumber == n,
                            onSelected: _busy
                                ? null
                                : (_) => setState(() => _paperNumber = n),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : _create,
                child: _busy
                    ? const _Spinner()
                    : const Text('Create draft'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// Question editor sheet
// ===========================================================================

/// Collects a new question. Returns true if one was added.
Future<bool?> showQuestionEditorSheet(
  BuildContext context,
  WidgetRef ref,
  String paperId,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _QuestionEditorSheet(paperId: paperId),
  );
}

class _QuestionEditorSheet extends ConsumerStatefulWidget {
  const _QuestionEditorSheet({required this.paperId});

  final String paperId;

  @override
  ConsumerState<_QuestionEditorSheet> createState() =>
      _QuestionEditorSheetState();
}

class _QuestionEditorSheetState extends ConsumerState<_QuestionEditorSheet> {
  final _prompt = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  final _explanation = TextEditingController();
  int _correct = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _prompt.dispose();
    for (final c in _options) {
      c.dispose();
    }
    _explanation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final prompt = _prompt.text.trim();
    final options = _options
        .map((c) => c.text.trim())
        .where((o) => o.isNotEmpty)
        .toList();

    if (prompt.length < 8) {
      setState(() => _error = 'Write a fuller question.');
      return;
    }
    if (options.length < 2) {
      setState(() => _error = 'Give at least two answer options.');
      return;
    }
    // The correct index points into the ORIGINAL rows; make sure the chosen
    // option was not one of the blanks that got filtered out.
    if (_options[_correct].text.trim().isEmpty) {
      setState(() => _error = 'The option marked correct is empty.');
      return;
    }
    final unique = options.map((o) => o.toLowerCase()).toSet();
    if (unique.length != options.length) {
      setState(() => _error = 'Two options are the same.');
      return;
    }

    // Recompute the correct index against the compacted list.
    final correctText = _options[_correct].text.trim();
    final correctIndex = options.indexOf(correctText);

    setState(() {
      _busy = true;
      _error = null;
    });

    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) {
      setState(() {
        _busy = false;
        _error = 'The server is unavailable.';
      });
      return;
    }

    try {
      await repo.addQuestion(
        paperId: widget.paperId,
        prompt: prompt,
        options: options,
        correctIndex: correctIndex,
        explanation: _explanation.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + viewInsets),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add question',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            const Text(
              'Tap the circle to mark the correct answer.',
              style: TextStyle(fontSize: 13, color: AfriqColors.inkMuted),
            ),
            const SizedBox(height: 18),
            const Text('Question', style: _labelStyle),
            const SizedBox(height: 8),
            TextField(
              controller: _prompt,
              enabled: !_busy,
              maxLines: null,
              decoration: const InputDecoration(
                hintText: 'What is the powerhouse of the cell?',
              ),
            ),
            const SizedBox(height: 16),
            const Text('Options', style: _labelStyle),
            const SizedBox(height: 8),
            for (var i = 0; i < _options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _correct == i
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: _correct == i
                            ? AfriqColors.success
                            : AfriqColors.inkMuted,
                      ),
                      onPressed:
                          _busy ? null : () => setState(() => _correct = i),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _options[i],
                        enabled: !_busy,
                        decoration: InputDecoration(
                          hintText: 'Option ${String.fromCharCode(65 + i)}'
                              '${i >= 2 ? ' (optional)' : ''}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            const Text('Explanation (optional)', style: _labelStyle),
            const SizedBox(height: 8),
            TextField(
              controller: _explanation,
              enabled: !_busy,
              maxLines: null,
              decoration: const InputDecoration(
                hintText: 'Why this answer is right — this is what teaches.',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy ? const _Spinner() : const Text('Add question'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _labelStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
  color: AfriqColors.ink,
);

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 20,
      width: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
    );
  }
}
