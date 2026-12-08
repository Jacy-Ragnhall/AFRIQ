import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/exam_type.dart';
import '../../domain/models/notebook.dart';
import '../../domain/services/ai_service.dart';
import '../common/study_pattern_background.dart';

/// A study tutor that answers questions grounded in one notebook's sources.
///
/// Every answer is drawn only from the material the student added, so it stays
/// on-syllabus and does not wander into invented facts. Offered only when a real
/// model is configured; the offline generator cannot reason over a question.
class TutorScreen extends ConsumerStatefulWidget {
  const TutorScreen({super.key, required this.notebook});

  final Notebook notebook;

  @override
  ConsumerState<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends ConsumerState<TutorScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  final List<_ChatMessage> _messages = [];
  final List<TutorExchange> _history = [];

  String? _sourceText;
  bool _loadingSources = true;
  bool _sending = false;

  /// Below this the notebook has too little for the tutor to answer from.
  static const int _minChars = 200;

  @override
  void initState() {
    super.initState();
    _loadSources();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadSources() async {
    final text =
        await ref.read(sourceRepositoryProvider).readNotebookText(widget.notebook.id);
    if (!mounted) return;
    setState(() {
      _sourceText = text;
      _loadingSources = false;
    });
  }

  Future<void> _send() async {
    final question = _input.text.trim();
    if (question.isEmpty || _sending) return;

    _input.clear();
    setState(() {
      _messages.add(_ChatMessage.user(question));
      _sending = true;
    });
    _scrollToEnd();

    try {
      final answer = await ref.read(aiServiceProvider).answerFromSources(
            // Non-null is safe: the composer only exists once `enoughText`
            // held, which requires source text to have loaded.
            sourceText: _sourceText!,
            question: question,
            // Keep the last few turns so follow-ups have context without
            // ballooning the prompt.
            history: _history.length > 6
                ? _history.sublist(_history.length - 6)
                : _history,
            subject: widget.notebook.subject,
            examLabel: ExamTypeRegistry.labelFor(widget.notebook.examType),
            languageCode: widget.notebook.languageCode,
          );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage.tutor(answer));
        _history.add(TutorExchange(question: question, answer: answer));
      });
    } on AiException catch (e) {
      if (mounted) setState(() => _messages.add(_ChatMessage.error(e.message)));
    } catch (_) {
      if (mounted) {
        setState(() => _messages.add(
              _ChatMessage.error('Something went wrong. Try again.'),
            ));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    // Wait a frame: the new bubble must be laid out before its height counts
    // toward maxScrollExtent, otherwise the scroll stops short of the bottom.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final enoughText =
        (_sourceText?.trim().length ?? 0) >= _minChars;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ask AFRIQ',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.notebook.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: context.inkMutedColor,
              ),
            ),
          ],
        ),
      ),
      body: StudyPatternBackground(
        // Gate in order of what the student can do about it: wait for sources
        // to load, then the build-level "no AI key" wall, then the fixable
        // "add a source" prompt, and only then the chat itself.
        child: _loadingSources
            ? const Center(child: CircularProgressIndicator())
            : !ai.isReal
                ? const _Unavailable()
                : !enoughText
                    ? const _NotEnough()
                    : _chat(context),
      ),
    );
  }

  Widget _chat(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? _Welcome(onPick: (q) {
                  _input.text = q;
                  _send();
                })
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: _messages.length + (_sending ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == _messages.length) return const _Thinking();
                    return _Bubble(message: _messages[i]);
                  },
                ),
        ),
        _Composer(
          controller: _input,
          sending: _sending,
          onSend: _send,
        ),
      ],
    );
  }
}

class _ChatMessage {
  const _ChatMessage(this.text, this.kind);
  _ChatMessage.user(String text) : this(text, _Kind.user);
  _ChatMessage.tutor(String text) : this(text, _Kind.tutor);
  _ChatMessage.error(String text) : this(text, _Kind.error);

  final String text;
  final _Kind kind;
}

enum _Kind { user, tutor, error }

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.kind == _Kind.user;
    final isError = message.kind == _Kind.error;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? AfriqColors.purple
              : isError
                  ? const Color(0xFFFDECEA)
                  : context.surfaceColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          boxShadow: isUser ? null : AfriqColors.softShadow,
        ),
        child: Text(
          message.text,
          style: TextStyle(
            fontSize: 14.5,
            height: 1.4,
            color: isUser
                ? Colors.white
                : isError
                    ? AfriqColors.danger
                    : context.inkColor,
          ),
        ),
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AfriqColors.softShadow,
        ),
        child: const SizedBox(
          height: 16,
          width: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: 'Ask about this notebook…',
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: sending ? null : onSend,
              style: FilledButton.styleFrom(
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(14),
              ),
              child: const Icon(Icons.arrow_upward_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onPick});

  final ValueChanged<String> onPick;

  static const _prompts = [
    'Explain the main idea simply',
    'Give me a worked example',
    'What am I most likely to be tested on?',
    'Summarise this in 5 points',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      children: [
        Center(
          child: Container(
            height: 64,
            width: 64,
            decoration: const BoxDecoration(
              gradient: AfriqColors.purpleField,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 30),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Ask about anything in this notebook',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: context.inkColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'The tutor answers only from the sources you added, so it stays on '
          'your syllabus. Try one of these:',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: context.inkMutedColor,
          ),
        ),
        const SizedBox(height: 20),
        for (final p in _prompts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              onPressed: () => onPick(p),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              child: Text(p, textAlign: TextAlign.left),
            ),
          ),
      ],
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_outlined,
                size: 48, color: context.inkMutedColor),
            const SizedBox(height: 14),
            Text('The tutor is not set up',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'This build has no AI key, so the tutor is off. The flashcards, '
              'quizzes and audio you generate offline still work.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: context.inkMutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotEnough extends StatelessWidget {
  const _NotEnough();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.note_add_outlined,
                size: 48, color: context.inkMutedColor),
            const SizedBox(height: 14),
            Text('Add a source first',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'The tutor answers from your notebook, so add some notes, a past '
              'paper or a link — then come back and ask away.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: context.inkMutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
