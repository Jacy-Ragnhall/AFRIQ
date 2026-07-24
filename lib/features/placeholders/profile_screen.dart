import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/models/user_role.dart';
import '../admin/admin_papers_screen.dart';
import '../common/afriq_surfaces.dart';
import '../parent/family_screen.dart';
import '../settings/reminders_screen.dart';

/// The signed-in account: who you are, your role, and sign out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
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

        // Admins get an entry point to the content tools. The screen behind it
        // is still to build; the door is shown only to those who will use it.
        if (profile.canManageContent) ...[
          Card(
            child: ListTile(
              leading: const AfriqIconTile(
                icon: Icons.admin_panel_settings_rounded,
                size: 40,
              ),
              title: const Text('Manage past papers'),
              subtitle: const Text('Publish and edit the question bank'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AdminPapersScreen(),
                ),
              ),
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
            title: const Text('Family'),
            subtitle: const Text('Follow a child, or approve a request'),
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
                title: const Text('Study reminders'),
                subtitle: const Text('Get nudged when cards are due'),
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
                title: const Text('Account type'),
                trailing: Text(
                  profile.role.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.language_rounded),
                title: Text('Language'),
                trailing: Text('English'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        OutlinedButton.icon(
          onPressed: () => _confirmSignOut(context, ref),
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Sign out'),
        ),
      ],
    );
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) async {
    final controller = TextEditingController(text: profile.displayName ?? '');
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'First name is fine'),
          onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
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

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your notebooks and study material stay on this device. You can sign '
          'back in any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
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
            Text('Not signed in', style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
