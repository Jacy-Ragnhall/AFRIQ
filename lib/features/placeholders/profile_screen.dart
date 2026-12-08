import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/locale_controller.dart';
import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/models/user_role.dart';
import '../../data/services/auth_service.dart';
import '../../l10n/app_localizations.dart';
import '../admin/admin_exams_screen.dart';
import '../admin/admin_papers_screen.dart';
import '../admin/admin_users_screen.dart';
import '../common/afriq_surfaces.dart';
import '../legal/privacy_policy_screen.dart';
import '../parent/family_screen.dart';
import '../settings/reminders_screen.dart';
import '../support/help_support_screen.dart';

/// The signed-in account: who you are, your role, and sign out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).profileTitle)),
      body: AfriqCanvas(
        child: switch (profileAsync) {
          AsyncData(:final value?) =>
            _ProfileBody(profile: value),
          AsyncData() => const _SignedOutNote(),
          AsyncError() => const _SignedOutNote(),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeControllerProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        Center(
          child: Column(
            children: [
              _Avatar(name: profile.shortName),
              const SizedBox(height: 14),
              // Tapping the name edits it — the affordance most people reach
              // for first, with the pencil making it discoverable.
              InkWell(
                onTap: () => _editName(context, ref, profile),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          profile.shortName,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.edit_rounded,
                        size: 17,
                        color: context.inkMutedColor,
                      ),
                    ],
                  ),
                ),
              ),
              if (profile.email != null) ...[
                const SizedBox(height: 4),
                Text(
                  profile.email!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _RoleBadge(role: profile.role),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Admins get the content tools; a super admin also gets the user
        // console. The doors are shown only to those who can use them.
        if (profile.canManageContent) ...[
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const AfriqIconTile(
                    icon: Icons.admin_panel_settings_rounded,
                    size: 40,
                  ),
                  title: Text(l10n.managePastPapers),
                  subtitle: Text(l10n.managePastPapersSub),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdminPapersScreen(),
                    ),
                  ),
                ),
                if (profile.canManageUsers) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const AfriqIconTile(
                      icon: Icons.manage_accounts_rounded,
                      tone: TileTone.gold,
                      size: 40,
                    ),
                    title: Text(l10n.manageUsers),
                    subtitle: Text(l10n.manageUsersSub),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdminUsersScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const AfriqIconTile(
                      icon: Icons.school_rounded,
                      tone: TileTone.gold,
                      size: 40,
                    ),
                    title: Text(l10n.manageExams),
                    subtitle: Text(l10n.manageExamsSub),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AdminExamsScreen(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Family is offered to everyone, not just the parent role: a parent
        // account and a student account are the same kind of account, and a
        // student needs this screen to answer requests about themselves.
        Card(
          child: ListTile(
            leading: const AfriqIconTile(
              icon: Icons.family_restroom_rounded,
              size: 40,
            ),
            title: Text(l10n.family),
            subtitle: Text(l10n.familySub),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FamilyScreen()),
            ),
          ),
        ),
        const SizedBox(height: 16),

        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(l10n.studyReminders),
                subtitle: Text(l10n.studyRemindersSub),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RemindersScreen(),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: Text(l10n.accountType),
                trailing: Text(
                  profile.role.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.language_rounded),
                title: Text(l10n.language),
                trailing: Text(
                  locale.languageCode == 'fr'
                      ? l10n.languageFrench
                      : l10n.languageEnglish,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => _chooseLanguage(context, ref, l10n),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Support and the legal pages Google Play looks for.
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.support_agent_rounded),
                title: Text(l10n.helpAndSupport),
                subtitle: Text(l10n.helpAndSupportSub),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HelpSupportScreen(),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(l10n.privacyPolicy),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPolicyScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        OutlinedButton.icon(
          onPressed: () => _confirmSignOut(context, ref),
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: Text(l10n.signOut),
        ),
        const SizedBox(height: 8),

        // Destructive and irreversible, so it is set apart from sign-out and
        // wears the error colour rather than sitting as an equal option.
        TextButton.icon(
          onPressed: () => _confirmDeleteAccount(context, ref),
          icon: Icon(
            Icons.delete_forever_rounded,
            size: 18,
            color: theme.colorScheme.error,
          ),
          label: Text(
            l10n.deleteAccount,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
      ],
    );
  }

  /// Language picker: switches the whole app between English and French and
  /// remembers the choice.
  Future<void> _chooseLanguage(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final current = ref.read(localeControllerProvider);
    final chosen = await showModalBottomSheet<Locale>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.chooseLanguage,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
            ),
            for (final locale in LocaleController.supported)
              RadioListTile<Locale>(
                value: locale,
                // ignore: deprecated_member_use
                groupValue: current,
                // ignore: deprecated_member_use
                onChanged: (l) => Navigator.of(sheetContext).pop(l),
                title: Text(
                  locale.languageCode == 'fr'
                      ? l10n.languageFrench
                      : l10n.languageEnglish,
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (chosen != null) {
      await ref.read(localeControllerProvider.notifier).setLocale(chosen);
    }
  }

  /// Confirms behind a dialog, then permanently deletes the account. Kept
  /// separate and dangerous-looking because it cannot be undone.
  Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountQuestion),
        content: Text(l10n.deleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final auth = ref.read(authServiceProvider);
    if (auth == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.deletingAccount)),
    );

    try {
      // On success the session clears and the router returns to sign-in; this
      // screen unmounts, so there is nothing to navigate here.
      await auth.deleteAccount();
    } on AuthFailure catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  /// Renames the account from a small dialog, then refreshes the profile.
  ///
  /// Skips the write when the name is blank or unchanged, so a stray tap on the
  /// name never files a no-op update.
  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: profile.displayName ?? '');
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.yourName),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: l10n.yourNameDialogHint),
          onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );

    if (newName == null || newName.trim().isEmpty) return;
    if (newName.trim() == profile.displayName) return;

    final repo = ref.read(profileRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.updateDisplayName(newName);
      // Re-read the profile so the name updates everywhere at once.
      ref.invalidate(currentProfileProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your name: $e')),
        );
      }
    }
  }

  /// Confirms behind a dialog, then clears the session.
  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.signOutQuestion),
        content: Text(l10n.signOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      final auth = ref.read(authServiceProvider);
      // The router's auth listener takes over and returns to the sign-in
      // screen once the session clears.
      await auth?.signOut();
    }
  }
}

/// Initial-letter avatar in the brand purple.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return Container(
      height: 84,
      width: 84,
      decoration: const BoxDecoration(
        gradient: AfriqColors.purpleField,
        shape: BoxShape.circle,
        boxShadow: AfriqColors.softShadow,
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: const TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// The coloured role chip shown under the name (STUDENT, ADMIN, and so on).
class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    // Admin roles wear gold — the same signal used everywhere for elevated,
    // earned status. Students wear the calm purple.
    final elevated = role.canManageContent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: elevated ? AfriqColors.goldSoft : AfriqColors.purpleSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        role.label.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
          color: elevated ? AfriqColors.goldInk : AfriqColors.purple,
        ),
      ),
    );
  }
}

/// Shown only in the degraded case where there is no session but the profile
/// resolved to null — e.g. Supabase never started. Normally the router keeps a
/// signed-out user on the sign-in screen and this is never seen.
class _SignedOutNote extends StatelessWidget {
  const _SignedOutNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_off_outlined,
              size: 44,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 14),
            Text(
              AppLocalizations.of(context).notSignedIn,
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
