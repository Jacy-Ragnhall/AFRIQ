import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/services/ai_service.dart';
import '../common/study_pattern_background.dart';
import 'support_launcher.dart';

/// A plain-language guide to AFRIQ, used to ground the support bot so it answers
/// from what the app actually does rather than guessing. Keep it in step with
/// the app's features.
const String kAfriqHelpGuide = '''
AFRIQ is an offline-first study app for Cameroonian students preparing for the
GCE (Ordinary and Advanced Level) and entrance examinations (concours) such as
ENS, ENAM, ENSP, FMSB and others. Most study material stays on the phone and
works without internet; generating new material and signing in need a connection.

NOTEBOOKS AND SOURCES
- A notebook holds the material for one subject. Create one from the Library tab
  with the "New notebook" button.
- Inside a notebook, tap "Add source" to add material three ways: upload files
  (PDF, Word, text, markdown), paste a web link, or type/paste your own notes.
- AFRIQ reads the text out of each source once and keeps it on the device.
- Scanned PDFs or photos of pages have no text layer, so they cannot be turned
  into flashcards or quizzes — type or paste that content instead.

GENERATING STUDY MATERIAL (needs at least one readable source)
- Flashcards: tap Flashcards in the notebook. They use spaced repetition, so
  review sessions resurface cards just before you would forget them.
- Quiz: tap Quiz, choose how many questions and a difficulty. During a quiz the
  answers stay hidden; you see every question with its correct answer only on
  the results screen at the end.
- Audio overview: tap Audio to get a spoken explainer you can listen to; once
  made it plays offline.
- Ask AFRIQ: the AI tutor inside a notebook. It answers questions ONLY from the
  sources you added to that notebook, so it stays on your syllabus.
- These need enough readable text. If a button is greyed out, add a source or
  wait for one to finish reading. Better results need an AI key configured on
  the build; without one, an offline generator makes basic material.

PAST PAPERS (Past papers tab)
- An admin-curated bank of real exam papers. Open one to read the original PDF;
  the PDF downloads once while online and then opens offline. It stays inside
  the app — it is not saved to the phone's Files app.
- If a paper has questions, the quiz icon at the top-right offers two modes:
  "Practise" (untimed, see each answer as you go) or "Timed mock" (a countdown,
  answers hidden until you submit, then a score and full review).

EXAM MODE AND REVIEW (Progress tab)
- Set your exam date to see a countdown to the big day.
- "Review your weak spots" appears once you have missed some quiz questions; it
  re-tests you on them until you master them.
- Progress shows your streak, totals, best score and recent quizzes.

REMINDERS, LANGUAGE, ACCOUNT (Profile tab)
- Study reminders nudge you when cards are due.
- Language: switch the whole app between English and French.
- Account type shows your role (student or parent). A parent account follows a
  child's progress after the child approves the request, under "Family".
- Sign up with email and a password; confirm your email from the link sent to
  you, then sign in. You can delete your account under Profile, which removes it
  and its synced data permanently.

COMMON PROBLEMS
- Can't sign in / "no address" error: it is usually the phone's connection — try
  again, switch between Wi-Fi and mobile data, or toggle airplane mode.
- A link won't load: pages that need a login, and most PDFs and videos, cannot be
  read — upload them as a file or paste the text instead.
- Nothing shows offline: past papers and generation need one online visit first;
  after that they work offline.
''';

/// The in-app help centre: an AI support bot, a way to reach a person, and a way
/// to request a tutor for a specific subject.
class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  // Two lists on purpose. [_messages] is everything painted on screen,
  // including error bubbles; [_history] is only the clean question/answer
  // pairs fed back to the model as context, so a failed turn never poisons
  // the next prompt.
  final List<_Msg> _messages = [];
  final List<TutorExchange> _history = [];
  bool _sending = false;

  // --- Lifecycle ---

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // --- Actions ---

  /// Sends [preset] (a tapped FAQ) or the composer text to the support bot and
  /// appends the reply. Ignores empty input and re-entrant taps while sending.
  Future<void> _send([String? preset]) async {
    final question = (preset ?? _input.text).trim();
    if (question.isEmpty || _sending) return;
    _input.clear();
    setState(() {
      _messages.add(_Msg.user(question));
      _sending = true;
    });
    _scrollToEnd();
    try {
      // Only the last six turns go back as context: enough for a follow-up to
      // make sense, while keeping the prompt (and its cost) bounded.
      final answer = await ref.read(aiServiceProvider).answerSupport(
            appInfo: kAfriqHelpGuide,
            question: question,
            history: _history.length > 6
                ? _history.sublist(_history.length - 6)
                : _history,
          );
      if (!mounted) return;
      setState(() {
        _messages.add(_Msg.bot(answer));
        _history.add(TutorExchange(question: question, answer: answer));
      });
    } on AiException catch (e) {
      if (mounted) setState(() => _messages.add(_Msg.error(e.message)));
    } catch (_) {
      if (mounted) {
        setState(() =>
            _messages.add(_Msg.error('Something went wrong. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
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

  Future<void> _messagePerson() async {
    final opened = await Support.openWhatsApp(
      message: 'Hello AFRIQ support, I need help with the app.',
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open WhatsApp. Reach us at +${Support.whatsAppNumber}.',
          ),
        ),
      );
    }
  }

  Future<void> _requestTutor() async {
    final request = await showModalBottomSheet<({String subject, String doubt})>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _TutorRequestSheet(),
    );
    if (request == null) return;
    final opened = await Support.openWhatsApp(
      message: 'AFRIQ tutor request.\n'
          'Subject: ${request.subject}\n'
          'My question: ${request.doubt}',
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open WhatsApp. Reach us at +${Support.whatsAppNumber}.',
          ),
        ),
      );
    }
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    // No configured model means no bot: the composer and FAQ chips are hidden
    // and the screen becomes a plain "reach a person" page.
    final botAvailable = ref.watch(aiServiceProvider).isReal;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & support'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.headset_mic_rounded),
            tooltip: 'Talk to a person',
            onSelected: (v) => v == 'tutor' ? _requestTutor() : _messagePerson(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'person', child: Text('Message support')),
              PopupMenuItem(value: 'tutor', child: Text('Get a subject tutor')),
            ],
          ),
        ],
      ),
      body: StudyPatternBackground(
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? _Welcome(
                      botAvailable: botAvailable,
                      onPick: botAvailable ? _send : null,
                      onMessagePerson: _messagePerson,
                      onRequestTutor: _requestTutor,
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount: _messages.length + (_sending ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == _messages.length) return const _Thinking();
                        return _Bubble(msg: _messages[i]);
                      },
                    ),
            ),
            if (botAvailable)
              _Composer(
                controller: _input,
                sending: _sending,
                onSend: () => _send(),
              ),
          ],
        ),
      ),
    );
  }
}

/// One line in the transcript: the text plus who (or what) it came from, which
/// decides how the bubble is styled.
class _Msg {
  const _Msg(this.text, this.kind);
  _Msg.user(String t) : this(t, _K.user);
  _Msg.bot(String t) : this(t, _K.bot);
  _Msg.error(String t) : this(t, _K.error);
  final String text;
  final _K kind;
}

enum _K { user, bot, error }

/// A single chat bubble. Right-aligned and purple for the student; left-aligned
/// and surface-coloured for the bot; red-tinted for an error notice.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.msg});
  final _Msg msg;

  @override
  Widget build(BuildContext context) {
    final isUser = msg.kind == _K.user;
    final isError = msg.kind == _K.error;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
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
          msg.text,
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
                  hintText: 'Ask about using AFRIQ…',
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
  const _Welcome({
    required this.botAvailable,
    required this.onPick,
    required this.onMessagePerson,
    required this.onRequestTutor,
  });

  final bool botAvailable;
  final ValueChanged<String>? onPick;
  final VoidCallback onMessagePerson;
  final VoidCallback onRequestTutor;

  static const _faqs = [
    'How do I make flashcards?',
    'Why can\'t I generate a quiz?',
    'How do I add a past paper?',
    'How do I switch to French?',
    'How do I set my exam date?',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      children: [
        Center(
          child: Container(
            height: 60,
            width: 60,
            decoration: const BoxDecoration(
              gradient: AfriqColors.purpleField,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.support_agent_rounded,
                color: Colors.white, size: 28),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          botAvailable ? 'How can we help?' : 'Help & support',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: context.inkColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          botAvailable
              ? 'Ask the support bot about using the app, or reach a person.'
              : 'Reach us on WhatsApp, or ask for a tutor for your subject.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: context.inkMutedColor,
          ),
        ),
        const SizedBox(height: 22),
        if (botAvailable && onPick != null) ...[
          Text('Common questions', style: _label(context)),
          const SizedBox(height: 10),
          for (final q in _faqs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: () => onPick!(q),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                ),
                child: Text(q, textAlign: TextAlign.left),
              ),
            ),
          const SizedBox(height: 20),
        ],
        Text('Reach a person', style: _label(context)),
        const SizedBox(height: 10),
        _ContactTile(
          icon: Icons.chat_rounded,
          title: 'Message support',
          subtitle: 'Chat with us on WhatsApp',
          onTap: onMessagePerson,
        ),
        const SizedBox(height: 10),
        _ContactTile(
          icon: Icons.school_rounded,
          title: 'Get a subject tutor',
          subtitle: 'Stuck on a topic? Reach a real teacher',
          onTap: onRequestTutor,
        ),
      ],
    );
  }

  TextStyle _label(BuildContext context) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: context.inkColor,
      );
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.surfaceColor,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: AfriqColors.purpleSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: AfriqColors.purple, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: context.inkColor,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(
                          fontSize: 12, color: context.inkMutedColor),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.open_in_new_rounded, size: 17),
            ],
          ),
        ),
      ),
    );
  }
}

/// Collects a subject and the doubt, to send to a tutor over WhatsApp.
class _TutorRequestSheet extends StatefulWidget {
  const _TutorRequestSheet();

  @override
  State<_TutorRequestSheet> createState() => _TutorRequestSheetState();
}

class _TutorRequestSheetState extends State<_TutorRequestSheet> {
  final _subject = TextEditingController();
  final _doubt = TextEditingController();

  @override
  void dispose() {
    _subject.dispose();
    _doubt.dispose();
    super.dispose();
  }

  void _submit() {
    final subject = _subject.text.trim();
    final doubt = _doubt.text.trim();
    if (subject.isEmpty) return;
    Navigator.of(context).pop((subject: subject, doubt: doubt));
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + viewInsets),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Get a tutor',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Tell us the subject and what you are stuck on. We will connect '
              'you with a tutor on WhatsApp.',
              style: TextStyle(fontSize: 13, color: context.inkMutedColor),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _subject,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Subject',
                hintText: 'e.g. Biology, Maths, Physics',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _doubt,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What do you need help with?',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: const Text('Connect on WhatsApp'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
