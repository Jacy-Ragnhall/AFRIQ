import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../data/services/auth_service.dart';
import '../../domain/models/managed_user.dart';
import '../../domain/models/user_role.dart';
import '../common/afriq_surfaces.dart';

/// Super-admin console for accounts: change roles and rename users.
///
/// Only reachable by a super admin (the profile screen gates the entry), and
/// every action is re-checked as super-admin by the database.
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(managedUsersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage users')),
      body: AfriqCanvas(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(managedUsersProvider),
          child: switch (async) {
            AsyncData(:final value) when value.isEmpty => const _Empty(),
            AsyncData(:final value) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: value.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _UserCard(user: value[i]),
              ),
            AsyncError(:final error) => _Error(message: '$error'),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

class _UserCard extends ConsumerWidget {
  const _UserCard({required this.user});

  final ManagedUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            _Avatar(name: user.label, role: user.role),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.inkColor,
                    ),
                  ),
                  if (user.email != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      user.email!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.inkMutedColor,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  _RolePill(role: user.role),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              onSelected: (v) => _onSelected(context, ref, v),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'role', child: Text('Change role')),
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(
                  value: 'reset',
                  child: Text('Send password reset'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onSelected(
    BuildContext context,
    WidgetRef ref,
    String value,
  ) async {
    if (value == 'role') {
      await _changeRole(context, ref);
    } else if (value == 'rename') {
      await _rename(context, ref);
    } else if (value == 'reset') {
      await _sendPasswordReset(context, ref);
    }
  }

  /// Emails the user a password-reset link. The admin never sees or sets the
  /// password — the user chooses their own from the link. Works for any account
  /// that has an email on file.
  Future<void> _sendPasswordReset(BuildContext context, WidgetRef ref) async {
    final email = user.email;
    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This account has no email on file.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Send password reset?'),
        content: Text(
          'AFRIQ will email a reset link to $email. They choose a new password '
          'from the link — you will not see it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final auth = ref.read(authServiceProvider);
    if (auth == null) return;
    try {
      await auth.sendPasswordReset(email);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reset link sent to $email.')),
        );
      }
    } on AuthFailure catch (e) {
      if (context.mounted) _showError(context, e.message);
    } catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }

  /// Opens a role picker and, on a real change, writes the new role. The
  /// database re-checks super-admin, so a rejected write surfaces an error.
  Future<void> _changeRole(BuildContext context, WidgetRef ref) async {
    final chosen = await showModalBottomSheet<UserRole>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                children: [
                  Text(
                    'Role for ${user.label}',
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            // The sheet returns the chosen role by popping on tap, so it uses
            // the per-tile groupValue/onChanged (now deprecated in favour of a
            // wrapping RadioGroup) rather than tracking selection in state.
            for (final role in UserRole.values)
              RadioListTile<UserRole>(
                value: role,
                // ignore: deprecated_member_use
                groupValue: user.role,
                // ignore: deprecated_member_use
                onChanged: (r) => Navigator.of(sheetContext).pop(r),
                title: Text(role.label),
                subtitle: Text(_roleHint(role)),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (chosen == null || chosen == user.role) return;
    final repo = ref.read(adminUserRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.setRole(user.id, chosen);
      ref.invalidate(managedUsersProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${user.label} is now ${chosen.label}.')),
        );
      }
    } catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }

  /// Edits the user's display name. An empty box is a valid answer (clears the
  /// name); only dismissing the dialog, which returns null, cancels.
  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: user.displayName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename user'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Display name'),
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

    if (name == null) return;
    final repo = ref.read(adminUserRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.setDisplayName(user.id, name);
      ref.invalidate(managedUsersProvider);
    } catch (e) {
      if (context.mounted) _showError(context, e);
    }
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not update: $error')),
    );
  }

  String _roleHint(UserRole role) => switch (role) {
        UserRole.superAdmin => 'Full control, including other admins',
        UserRole.admin => 'Manages the past-paper bank',
        UserRole.parent => 'Follows a child\'s progress',
        UserRole.student => 'Studies on their own account',
      };
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.role});

  final String name;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final elevated = role.canManageContent;
    return Container(
      height: 44,
      width: 44,
      decoration: BoxDecoration(
        gradient: elevated ? AfriqColors.goldField : AfriqColors.purpleField,
        shape: BoxShape.circle,
        border: elevated
            ? Border.all(color: AfriqColors.goldLight.withValues(alpha: 0.7))
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: elevated ? AfriqColors.goldInk : Colors.white,
        ),
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final elevated = role.canManageContent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: elevated ? AfriqColors.goldSoft : AfriqColors.purpleSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        role.label.toUpperCase(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          color: elevated ? AfriqColors.goldInk : AfriqColors.purple,
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(Icons.group_outlined, size: 48, color: context.inkMutedColor),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'No accounts to show',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.inkColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 100),
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Could not load accounts.\n$message',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.inkMutedColor),
          ),
        ),
      ],
    );
  }
}
