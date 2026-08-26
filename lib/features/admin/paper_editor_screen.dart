import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/exam_type.dart';
import '../../domain/models/past_paper.dart';
import '../common/afriq_surfaces.dart';

/// Edit one paper: attach a PDF, manage its questions, and publish it.
class PaperEditorScreen extends ConsumerStatefulWidget {
  const PaperEditorScreen({super.key, required this.paper});

  final PastPaper paper;

  @override
  ConsumerState<PaperEditorScreen> createState() => _PaperEditorScreenState();
}

class _PaperEditorScreenState extends ConsumerState<PaperEditorScreen> {
  /// Mutable copy of the paper: its PDF and published state change here as the
  /// admin edits, so the UI reflects those without a full navigation reload.
  late PastPaper _paper = widget.paper;
  bool _uploadingPdf = false;

  Future<void> _refreshPaper() async {
    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) return;
    final fresh = await repo.getPaper(_paper.id);
    if (fresh != null && mounted) setState(() => _paper = fresh);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminPaperQuestionsProvider(_paper.id));
    final questions = async.value ?? const [];
    // A paper is publishable with questions OR an attached PDF.
    final canPublish = questions.isNotEmpty || _paper.hasPdf;

    return Scaffold(
      appBar: AppBar(
        title: Text(_paper.subject),
        actions: [
          PopupMenuButton<String>(
            onSelected: _onMenu,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit details')),
              PopupMenuItem(value: 'delete', child: Text('Delete paper')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addQuestion,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add question'),
      ),
      body: AfriqCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _PublishCard(
              paper: _paper,
              canPublish: canPublish,
              onToggle: _setPublished,
            ),
            const SizedBox(height: 16),
            _PdfCard(paper: _paper, busy: _uploadingPdf, onUpload: _uploadPdf),
            const SizedBox(height: 20),
            AfriqSectionHeader(title: 'Questions', count: questions.length),
            const SizedBox(height: 12),
            if (async.isLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (questions.isEmpty)
              _NoQuestions(hasPdf: _paper.hasPdf)
            else
              for (var i = 0; i < questions.length; i++) ...[
                _QuestionCard(
                  number: i + 1,
                  question: questions[i],
                  onEdit: () => _editQuestion(questions[i]),
                  onDelete: () => _deleteQuestion(questions[i].id),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _uploadPdf() async {
    final service = ref.read(paperPdfServiceProvider);
    final repo = ref.read(adminPaperRepositoryProvider);
    if (service == null || repo == null) return;

    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return;
    final bytes = picked.files.first.bytes;
    if (bytes == null) return;

    setState(() => _uploadingPdf = true);
    try {
      final path = await service.upload(_paper.id, bytes);
      await repo.setPdfPath(_paper.id, path);
      await _refreshPaper();
      ref.invalidate(adminPapersProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('PDF attached.')));
      }
    } catch (e) {
      if (mounted) _showError(e);
    } finally {
      if (mounted) setState(() => _uploadingPdf = false);
    }
  }

  Future<void> _setPublished(bool value) async {
    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.setPublished(_paper.id, published: value);
      await _refreshPaper();
      ref.invalidate(adminPapersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value
                  ? 'Published — students can see it now.'
                  : 'Unpublished — hidden from students.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _addQuestion() async {
    final added = await showQuestionEditorSheet(context, ref, _paper.id);
    if (added == true) ref.invalidate(adminPaperQuestionsProvider(_paper.id));
  }

  Future<void> _deleteQuestion(String questionId) async {
    final repo = ref.read(adminPaperRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.deleteQuestion(questionId);
      ref.invalidate(adminPaperQuestionsProvider(_paper.id));
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  Future<void> _onMenu(String value) async {
    switch (value) {
      case 'edit':
        await _editDetails();
      case 'delete':
        await _deletePaper();
    }
  }

  Future<void> _editDetails() async {
    final saved = await showEditPaperSheet(context, ref, _paper);
    if (saved == true) {
      await _refreshPaper();
      ref.invalidate(adminPapersProvider);
    }
  }

  Future<void> _editQuestion(PastPaperQuestion question) async {
    final saved = await showQuestionEditorSheet(
      context,
      ref,
      _paper.id,
      question: question,
    );
    if (saved == true) {
      ref.invalidate(adminPaperQuestionsProvider(_paper.id));
    }
  }

  Future<void> _deletePaper() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this paper?'),
        content: Text(
          'This removes "${_paper.subject} ${_paper.year}" and all its '
          'questions for everyone. This cannot be undone.',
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
      await repo.deletePaper(_paper.id);
      ref.invalidate(adminPapersProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Something went wrong: $error')));
  }
}

/// Attach or replace the paper's PDF.
class _PdfCard extends StatelessWidget {
  const _PdfCard({
    required this.paper,
    required this.busy,
    required this.onUpload,
  });

  final PastPaper paper;
  final bool busy;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Row(
        children: [
          Icon(
            paper.hasPdf
                ? Icons.picture_as_pdf_rounded
                : Icons.upload_file_rounded,
            size: 26,
            color: paper.hasPdf ? AfriqColors.danger : context.inkMutedColor,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paper.hasPdf ? 'PDF attached' : 'No PDF yet',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: context.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'The full scanned or exported paper, shown to students.',
                  style: TextStyle(fontSize: 12, color: context.inkMutedColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          busy
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : TextButton(
                  onPressed: onUpload,
                  child: Text(paper.hasPdf ? 'Replace' : 'Upload'),
                ),
        ],
      ),
    );
  }
}

/// The publish control, with a guard: a paper needs questions or a PDF before
/// it can go live.
class _PublishCard extends StatelessWidget {
  const _PublishCard({
    required this.paper,
    required this.canPublish,
    required this.onToggle,
  });

  final PastPaper paper;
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
            '${ExamTypeRegistry.shortLabelFor(paper.examType)} · ${paper.paperLabel} · ${paper.year}',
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
                          : 'Add a question or a PDF to publish.',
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
    required this.onEdit,
    required this.onDelete,
  });

  final int number;
  final PastPaperQuestion question;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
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
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    color: context.inkMutedColor,
                    tooltip: 'Edit',
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    color: Theme.of(context).colorScheme.error,
                    tooltip: 'Delete',
                    onPressed: onDelete,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                question.prompt,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: context.inkColor,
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
                            : context.inkMutedColor,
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
                                : context.inkColor,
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
      ),
    );
  }
}

class _NoQuestions extends StatelessWidget {
  const _NoQuestions({required this.hasPdf});

  /// A PDF-only paper is valid, so the message softens when one is attached.
  final bool hasPdf;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Column(
        children: [
          Icon(
            Icons.help_outline_rounded,
            size: 36,
            color: context.inkMutedColor,
          ),
          const SizedBox(height: 12),
          Text(
            'No questions yet',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasPdf
                ? 'This paper has a PDF, so you can publish it as is. Add '
                      'multiple-choice questions too if you want in-app practice.'
                : 'Add questions below, or attach a PDF above. Either one lets '
                      'you publish the paper.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: context.inkMutedColor,
            ),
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
    builder: (_) => const _PaperDetailsSheet(),
  );
}

/// Edits an existing paper's details. Returns true if changes were saved.
Future<bool?> showEditPaperSheet(
  BuildContext context,
  WidgetRef ref,
  PastPaper paper,
) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PaperDetailsSheet(paper: paper),
  );
}

/// Create-or-edit sheet for a paper's metadata (exam, subject, year, paper).
class _PaperDetailsSheet extends ConsumerStatefulWidget {
  const _PaperDetailsSheet({this.paper});

  /// Non-null when editing an existing paper; null when creating one.
  final PastPaper? paper;

  @override
  ConsumerState<_PaperDetailsSheet> createState() => _PaperDetailsSheetState();
}

class _PaperDetailsSheetState extends ConsumerState<_PaperDetailsSheet> {
  late String _examWire = widget.paper?.examType ?? 'gce_o';
  late final _subject = TextEditingController(
    text: widget.paper?.subject ?? '',
  );
  late final _year = TextEditingController(
    text: '${widget.paper?.year ?? 2024}',
  );
  late int _paperNumber = widget.paper?.paperNumber ?? 1;
  bool _busy = false;
  String? _error;

  bool get _editing => widget.paper != null;

  @override
  void dispose() {
    _subject.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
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
      if (_editing) {
        await repo.updateDetails(
          paperId: widget.paper!.id,
          examTypeWire: _examWire,
          subject: subject,
          year: year,
          paperNumber: _paperNumber,
        );
        if (mounted) Navigator.of(context).pop(true);
      } else {
        final id = await repo.createPaper(
          examTypeWire: _examWire,
          subject: subject,
          year: year,
          paperNumber: _paperNumber,
        );
        if (!mounted) return;
        Navigator.of(context).pop(
          PastPaper(
            id: id,
            examType: _examWire,
            subject: subject,
            year: year,
            paperNumber: _paperNumber,
            questionCount: 0,
            published: false,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save the paper: $e';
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
            Text(
              _editing ? 'Edit paper' : 'New paper',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 18),
            Text('Exam', style: _labelStyle(context)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in (ref.watch(examTypesProvider).value ??
                        ExamType.builtIns)
                    .where((t) => t.active))
                  ChoiceChip(
                    label: Text(t.shortLabel),
                    selected: _examWire == t.wire,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _examWire = t.wire),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Subject', style: _labelStyle(context)),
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
                      Text('Year', style: _labelStyle(context)),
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
                    Text('Paper', style: _labelStyle(context)),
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
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const _Spinner()
                    : Text(_editing ? 'Save changes' : 'Create draft'),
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

/// Adds a new question, or edits [question] when given. Returns true if saved.
Future<bool?> showQuestionEditorSheet(
  BuildContext context,
  WidgetRef ref,
  String paperId, {
  PastPaperQuestion? question,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _QuestionEditorSheet(paperId: paperId, question: question),
  );
}

class _QuestionEditorSheet extends ConsumerStatefulWidget {
  const _QuestionEditorSheet({required this.paperId, this.question});

  final String paperId;

  /// Non-null when editing an existing question; null when adding one.
  final PastPaperQuestion? question;

  @override
  ConsumerState<_QuestionEditorSheet> createState() =>
      _QuestionEditorSheetState();
}

class _QuestionEditorSheetState extends ConsumerState<_QuestionEditorSheet> {
  late final _prompt = TextEditingController(
    text: widget.question?.prompt ?? '',
  );
  // Always four slots; prefill the ones the question has.
  late final List<TextEditingController> _options = List.generate(
    4,
    (i) => TextEditingController(
      text: i < (widget.question?.options.length ?? 0)
          ? widget.question!.options[i]
          : '',
    ),
  );
  late final _explanation = TextEditingController(
    text: widget.question?.explanation ?? '',
  );
  late int _correct = widget.question?.correctIndex ?? 0;
  bool _busy = false;
  String? _error;

  bool get _editing => widget.question != null;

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
      if (_editing) {
        await repo.updateQuestion(
          questionId: widget.question!.id,
          prompt: prompt,
          options: options,
          correctIndex: correctIndex,
          explanation: _explanation.text,
        );
      } else {
        await repo.addQuestion(
          paperId: widget.paperId,
          prompt: prompt,
          options: options,
          correctIndex: correctIndex,
          explanation: _explanation.text,
        );
      }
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
            Text(
              _editing ? 'Edit question' : 'Add question',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Tap the circle to mark the correct answer.',
              style: TextStyle(fontSize: 13, color: context.inkMutedColor),
            ),
            const SizedBox(height: 18),
            Text('Question', style: _labelStyle(context)),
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
            Text('Options', style: _labelStyle(context)),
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
                            : context.inkMutedColor,
                      ),
                      onPressed: _busy
                          ? null
                          : () => setState(() => _correct = i),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _options[i],
                        enabled: !_busy,
                        decoration: InputDecoration(
                          hintText:
                              'Option ${String.fromCharCode(65 + i)}'
                              '${i >= 2 ? ' (optional)' : ''}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text('Explanation (optional)', style: _labelStyle(context)),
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
                child: _busy
                    ? const _Spinner()
                    : Text(_editing ? 'Save changes' : 'Add question'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Field label style. A function rather than a constant because its colour
/// follows the theme, which is only knowable from a context.
TextStyle _labelStyle(BuildContext context) => TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
  color: context.inkColor,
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
