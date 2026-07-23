import 'package:flutter/material.dart';

import '../../domain/models/user_role.dart';
import '../common/afriq_logo.dart';

/// Placeholder profile screen.
///
/// Sign-in is deliberately the last thing built, so this states the current
/// mode plainly instead of showing a fake account.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  /// Until auth exists, everyone is a student on their own device.
  static const currentRole = UserRole.student;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Center(
            child: Column(
              children: [
                const AfriqLogo(size: 52),
                const SizedBox(height: 14),
                Text(
                  'Studying offline',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Everything you add stays on this device. Sign-in and '
                  'syncing arrive in a later update.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Account type'),
                  trailing: Text(
                    currentRole.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Divider(),
                const ListTile(
                  leading: Icon(Icons.language_rounded),
                  title: Text('Language'),
                  trailing: Text('English'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
