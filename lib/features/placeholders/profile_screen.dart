import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/models/user_role.dart';
import '../admin/admin_papers_screen.dart';
import '../common/afriq_surfaces.dart';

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
              Text(
                profile.shortName,
                style: theme.textTheme.headlineSmall,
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

        Card(
          child: Column(
            children: [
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
