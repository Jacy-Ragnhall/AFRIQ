import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../data/services/auth_service.dart';
import '../../l10n/app_localizations.dart';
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
  final _confirm = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _notice;

  /// 'student' or 'parent'. Admin roles are never offered here — they are
  /// granted by a super admin, and the database rejects them at sign-up.
  String _role = 'student';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authServiceProvider);
    if (auth == null) {
      setState(() => _error = l10n.serverUnavailable);
      return;
    }

    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l10n.askName);
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = l10n.enterValidEmail);
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = l10n.passwordTooShort);
      return;
    }
    if (_confirm.text != _password.text) {
      setState(() => _error = l10n.passwordsDontMatch);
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
        role: _role,
      );
      // Depending on the project's email-confirmation setting, sign-up either
      // signs the user straight in (router then redirects) or requires them to
      // confirm by email first. Cover the second case explicitly rather than
      // leaving them on a screen that looks like nothing happened.
      if (mounted && !auth.isSignedIn) {
        setState(() => _notice = l10n.accountCreatedNotice);
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthShell(
      title: l10n.signUpTitle,
      subtitle: l10n.signUpSubtitle,
      children: [
        if (_error != null) AuthError(message: _error!),
        if (_notice != null) _Notice(message: _notice!),
        _RoleChoice(
          role: _role,
          enabled: !_busy,
          onChanged: (r) => setState(() => _role = r),
        ),
        const SizedBox(height: 20),
        AuthField(
          controller: _name,
          label: l10n.yourName,
          hint: l10n.yourNameHint,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          enabled: !_busy,
        ),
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
          hint: l10n.passwordHint6,
          obscure: true,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          enabled: !_busy,
        ),
        AuthField(
          controller: _confirm,
          label: l10n.confirmPassword,
          hint: l10n.confirmPasswordHint,
          obscure: true,
          textInputAction: TextInputAction.done,
          // Deliberately no autofill hint: a password manager offering to fill
          // "confirm" from a saved login defeats the point of re-typing it.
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
              : Text(l10n.createAccount),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.alreadyHaveAccount,
              style: TextStyle(fontSize: 13.5, color: context.inkMutedColor),
            ),
            TextButton(
              onPressed: _busy ? null : () => context.pop(),
              child: Text(l10n.signIn),
            ),
          ],
        ),
      ],
    );
  }
}

/// The student-or-parent choice at sign-up.
///
/// A parent account is for following a child's progress; a student account is
/// for studying. Admin roles are deliberately absent — they are granted, not
/// chosen.
class _RoleChoice extends StatelessWidget {
  const _RoleChoice({
    required this.role,
    required this.enabled,
    required this.onChanged,
  });

  final String role;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.iAmA,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AfriqColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _RoleCard(
                icon: Icons.school_rounded,
                label: l10n.roleStudent,
                subtitle: l10n.roleStudentTagline,
                selected: role == 'student',
                onTap: enabled ? () => onChanged('student') : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _RoleCard(
                icon: Icons.family_restroom_rounded,
                label: l10n.roleParent,
                subtitle: l10n.roleParentTagline,
                selected: role == 'parent',
                onTap: enabled ? () => onChanged('parent') : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AfriqColors.purpleSoft : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AfriqColors.purple : AfriqColors.hairline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? AfriqColors.purple : AfriqColors.inkMuted,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? AfriqColors.purple : AfriqColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.3,
                  color: AfriqColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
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
