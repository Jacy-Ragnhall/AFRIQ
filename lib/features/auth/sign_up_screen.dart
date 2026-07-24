import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../data/services/auth_service.dart';
import 'auth_widgets.dart';

/// Creates a new student account.
///
/// Only students can be created here. Admin and super-admin roles are granted
/// deliberately by a super admin, never chosen at sign-up — enforced by the
/// database, not just hidden in the UI.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    final auth = ref.read(authServiceProvider);
    if (auth == null) {
      setState(() => _error = 'The server is unavailable right now.');
      return;
    }

    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'What should we call you?');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = 'Use a password of at least 6 characters.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });

    try {
      await auth.signUpWithEmail(
        email: email,
        password: _password.text,
        displayName: name,
      );
      // Depending on the project's email-confirmation setting, sign-up either
      // signs the user straight in (router then redirects) or requires them to
      // confirm by email first. Cover the second case explicitly rather than
      // leaving them on a screen that looks like nothing happened.
      if (mounted && !auth.isSignedIn) {
        setState(() {
          _notice = 'Account created. Check your email to confirm it, then '
              'sign in.';
        });
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Create your account',
      subtitle: 'Everything you study stays on your phone.',
      children: [
        if (_error != null) AuthError(message: _error!),
        if (_notice != null) _Notice(message: _notice!),
        AuthField(
          controller: _name,
          label: 'Your name',
          hint: 'First name is fine',
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          enabled: !_busy,
        ),
        AuthField(
          controller: _email,
          label: 'Email',
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          enabled: !_busy,
        ),
        AuthField(
          controller: _password,
          label: 'Password',
          hint: 'At least 6 characters',
          obscure: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          enabled: !_busy,
          onSubmitted: (_) => _signUp(),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _busy ? null : _signUp,
          child: _busy
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Create account'),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Already have an account?',
              style: TextStyle(fontSize: 13.5, color: AfriqColors.inkMuted),
            ),
            TextButton(
              onPressed: _busy ? null : () => context.pop(),
              child: const Text('Sign in'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AfriqColors.successSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.mark_email_read_outlined,
            size: 18,
            color: AfriqColors.successInk,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: AfriqColors.successInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
