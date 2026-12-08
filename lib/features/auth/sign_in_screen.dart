import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../data/services/auth_service.dart';
import '../../l10n/app_localizations.dart';
import 'auth_widgets.dart';

/// Signs an existing student in. The login wall's landing screen.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Validates the fields locally, then attempts an email/password sign-in.
  /// Failures land in the [_error] slot; success is handled by the router.
  Future<void> _signIn() async {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authServiceProvider);
    if (auth == null) {
      setState(() => _error = l10n.serverUnavailable);
      return;
    }
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = l10n.enterEmailAndPassword);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await auth.signInWithEmail(
        email: _email.text,
        password: _password.text,
      );
      // On success the router's auth listener redirects to the library; no
      // manual navigation needed here.
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Surfaces a message in the error slot. Handed to child widgets (e.g. the
  /// secondary sign-in options) so they can report a problem up on this screen.
  void _showMessage(String message) {
    setState(() => _error = message);
  }

  /// Runs the Google OAuth flow. Same error/success handling as [_signIn].
  Future<void> _signInWithGoogle() async {
    final auth = ref.read(authServiceProvider);
    if (auth == null) {
      setState(() => _error = AppLocalizations.of(context).serverUnavailable);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await auth.signInWithGoogle();
      // The router's auth listener takes it from here.
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Set by the email-verification deep link (see main.dart), so a user who
    // just confirmed their address is told it worked and invited to sign in.
    final justVerified =
        GoRouterState.of(context).uri.queryParameters['verified'] == '1';
    final l10n = AppLocalizations.of(context);

    return AuthShell(
      title: l10n.signInTitle,
      subtitle: l10n.signInSubtitle,
      children: [
        if (justVerified) AuthNotice(message: l10n.emailConfirmedBanner),
        if (_error != null) AuthError(message: _error!),
        AuthField(
          controller: _email,
          label: l10n.emailLabel,
          hint: l10n.emailHint,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          enabled: !_busy,
        ),
        AuthField(
          controller: _password,
          label: l10n.passwordLabel,
          obscure: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          enabled: !_busy,
          onSubmitted: (_) => _signIn(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _busy ? null : _forgotPassword,
            child: Text(l10n.forgotPassword),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _busy ? null : _signIn,
          child: _busy ? const _ButtonSpinner() : Text(l10n.signIn),
        ),
        const SizedBox(height: 20),
        SecondaryAuthOptions(
          onUnavailable: _showMessage,
          onGoogle: _busy ? null : _signInWithGoogle,
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.newToAfriq,
              style: TextStyle(fontSize: 13.5, color: context.inkMutedColor),
            ),
            TextButton(
              onPressed: _busy ? null : () => context.push('/sign-up'),
              child: Text(l10n.createAnAccount),
            ),
          ],
        ),
      ],
    );
  }

  /// Sends a reset link to whatever address is in the email field.
  ///
  /// Reuses the sign-in email box rather than prompting separately, so the
  /// field has to be filled first. Success is a snackbar; the flow stays on
  /// this screen either way.
  Future<void> _forgotPassword() async {
    final l10n = AppLocalizations.of(context);
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error = l10n.enterEmailFirst);
      return;
    }
    final auth = ref.read(authServiceProvider);
    if (auth == null) return;

    try {
      await auth.sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.resetLinkSentTo(email))),
        );
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }
}

/// Small white spinner sized to sit inside a filled button while a request
/// is in flight, standing in for the button's label.
class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 20,
      width: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
    );
  }
}
