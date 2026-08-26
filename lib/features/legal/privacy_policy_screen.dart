import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import '../common/afriq_surfaces.dart';

/// The privacy policy, shown in-app.
///
/// The same text is kept as `docs/privacy_policy.md` for hosting at the public
/// URL Google Play requires. Keep the two in sync when either changes.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: AfriqCanvas(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: const [
            _Updated('Last updated: 30 July 2026'),
            SizedBox(height: 16),
            _Para(
              'AFRIQ is a study app by the Academic Foundation for Rising '
              'Intellectuals in Africa that helps students in Cameroon prepare '
              'for the GCE and entrance examinations. This policy explains what '
              'we collect, why, and the choices you have.',
            ),

            _Heading('Children'),
            _Para(
              'AFRIQ is intended for exam candidates, some of whom are minors. '
              'We do not serve behavioural advertising and do not knowingly '
              'build advertising profiles of children. Parents can create a '
              'parent account to follow a linked child. If you are under the '
              'age of majority, please use AFRIQ with a parent or guardian.',
            ),

            _Heading('What we collect'),
            _Para(
              'Account information: your email, the display name you choose, and '
              'whether you are a student or a parent.',
            ),
            _Para(
              'Study content you create: notebooks and the material you add '
              '(files you upload, text you paste, links you add), and the '
              'flashcards, quizzes, audio, quiz attempts and progress generated '
              'from it.',
            ),
            _Para(
              'Family links: if you use a parent account, the approved '
              'connection between you and a student you follow.',
            ),
            _Para(
              'We do not collect your location, contacts, photo library, or '
              'advertising identifiers.',
            ),

            _Heading('Where your data lives'),
            _Para(
              'AFRIQ is offline-first. Most of your study content is stored on '
              'your device and works without a network. Your account and a '
              'limited amount of sync data are stored with our backend provider.',
            ),

            _Heading('How we use your data'),
            _Bullet('To create and secure your account and sign you in.'),
            _Bullet('To store and show your study material.'),
            _Bullet('To generate flashcards, quizzes and audio from your sources.'),
            _Bullet("To show your progress, and share a child's progress with a "
                'linked parent.'),
            _Bullet('To respond when you contact support.'),
            _Para('We do not sell your personal data.'),

            _Heading('Third-party services'),
            _Para(
              'Supabase hosts our authentication, database and storage. '
              'When you generate study material, the text of the source you '
              'selected is sent to Google’s Gemini API to produce it — '
              'so avoid adding sources with sensitive personal information. If '
              'you contact support, your message is handled by WhatsApp under '
              'its own policy.',
            ),

            _Heading('Your choices'),
            _Bullet('Edit your display name in the app at any time.'),
            _Bullet(
              'Delete your account under Profile → Delete account. This '
              'permanently removes your account and its data on our backend and '
              'cannot be undone.',
            ),
            _Bullet('Contact us to request a copy of your account data.'),

            _Heading('Data retention'),
            _Para(
              'We keep your account data until you delete your account. '
              'On-device content remains until you remove it or uninstall.',
            ),

            _Heading('Security'),
            _Para(
              'We use encrypted connections and database-level access rules to '
              'protect your data. No system is completely secure, so we cannot '
              'guarantee absolute security.',
            ),

            _Heading('Contact'),
            _Para('Questions or requests: atangahein@gmail.com'),
          ],
        ),
      ),
    );
  }
}

class _Updated extends StatelessWidget {
  const _Updated(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: context.inkMutedColor,
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AfriqColors.ink,
          ),
        ),
      );
}

class _Para extends StatelessWidget {
  const _Para(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: context.inkColor,
          ),
        ),
      );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 6, right: 10),
              child: Icon(Icons.circle, size: 5, color: AfriqColors.purple),
            ),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: context.inkColor,
                ),
              ),
            ),
          ],
        ),
      );
}
