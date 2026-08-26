import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/parent_link.dart';
import '../../domain/models/user_role.dart';
import '../common/afriq_surfaces.dart';
import 'child_progress_screen.dart';

/// Family links: children this account follows, and requests awaiting an
/// answer.
///
/// One screen for both sides deliberately. A parent may also be a student, and
/// splitting it would mean guessing which role someone is acting in.
class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = ref.watch(myChildrenProvider);
    final requests = ref.watch(parentRequestsProvider);
    // Only a parent, admin or super admin may follow a child; a student can
    // only approve requests about themselves. The database enforces this too,
    // so hiding the button is convenience, not the security boundary.
    final canFollow = ref.watch(currentRoleProvider) != UserRole.student;

    return Scaffold(
      appBar: AppBar(title: const Text('Family')),
      floatingActionButton: canFollow
          ? FloatingActionButton.extended(
              onPressed: () => _linkChild(context, ref),
              icon: const Icon(Icons.person_add_alt_rounded),
              label: const Text('Follow a child'),
            )
          : null,
      body: AfriqCanvas(
        child: RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(myChildrenProvider)
              ..invalidate(parentRequestsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              // Requests come first: someone is waiting on an answer.
              ...switch (requests) {
                AsyncData(:final value)
                    when value.any((r) => r.isPending) =>
                  [
                    const AfriqSectionHeader(title: 'Waiting for your answer'),
                    const SizedBox(height: 12),
                    for (final r in value.where((r) => r.isPending)) ...[
                      _RequestCard(
                        link: r,
                        onRespond: (accept) =>
                            _respond(context, ref, r, accept: accept),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 20),
                  ],
                _ => const <Widget>[],
              },

              // A student does not follow anyone; they only answer requests.
              if (!canFollow)
                const _StudentNote()
              else ...[
                const AfriqSectionHeader(title: 'Children you follow'),
                const SizedBox(height: 12),
                ...switch (children) {
                  AsyncData(:final value) when value.isEmpty => const [
                      _NoChildren(),
                    ],
                  AsyncData(:final value) => [
                      for (final link in value) ...[
                        _ChildCard(
                          link: link,
                          onTap: link.isApproved
                              ? () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          ChildProgressScreen(link: link),
                                    ),
                                  )
                              : null,
                          onRemove: () => _remove(context, ref, link),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  AsyncError() => const [
                      _LoadError(),
                    ],
                  _ => const [
                      Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ],
                },
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _linkChild(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Follow a child'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the email they use for AFRIQ. They have to approve the '
              'request before you can see anything.',
              style: TextStyle(fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'name@example.com'),
              onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Send request'),
          ),
        ],
      ),
    );

    if (email == null || email.trim().isEmpty) return;
    final repo = ref.read(parentLinkRepositoryProvider);
    if (repo == null) return;

    try {
      await repo.requestLink(email);
      ref.invalidate(myChildrenProvider);
      if (context.mounted) {
        // Worded so it reveals nothing about whether that address has an
        // account — the same message either way.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Request sent. It appears once they approve it on their phone.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send the request: $e')),
        );
      }
    }
  }

  Future<void> _respond(
    BuildContext context,
    WidgetRef ref,
    ParentLink link, {
    required bool accept,
  }) async {
    final repo = ref.read(parentLinkRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.respondToRequest(link.parentId, accept: accept);
      ref.invalidate(parentRequestsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              accept
                  ? 'Approved. They can now see your study progress.'
                  : 'Declined. They cannot see anything.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not respond: $e')),
        );
      }
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    ParentLink link,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Stop following?'),
        content: Text(
          'You will no longer see ${link.label}\'s progress. You can ask '
          'again later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Stop'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;

    final repo = ref.read(parentLinkRepositoryProvider);
    if (repo == null) return;
    await repo.removeLink(link.parentId, link.studentId);
    ref.invalidate(myChildrenProvider);
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.link, required this.onRespond});

  final ParentLink link;
  final ValueChanged<bool> onRespond;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AfriqIconTile(
                  icon: Icons.family_restroom_rounded,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        link.label,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: context.inkColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'wants to follow your study progress',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.inkMutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'They would see how much you study and your quiz scores — never '
              'your notes or your material.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: context.inkMutedColor,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => onRespond(false),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => onRespond(true),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.link,
    required this.onTap,
    required this.onRemove,
  });

  final ParentLink link;
  final VoidCallback? onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final pending = link.isPending;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AfriqIconTile(
                icon: Icons.person_rounded,
                tone: link.isApproved ? TileTone.gold : TileTone.purple,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      link.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.inkColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      switch (link.status) {
                        LinkStatus.approved => 'Tap to see their progress',
                        LinkStatus.pending => 'Waiting for them to approve',
                        LinkStatus.declined => 'They declined',
                      },
                      style: TextStyle(
                        fontSize: 12.5,
                        color: pending
                            ? AfriqColors.goldInk
                            : context.inkMutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 19),
                tooltip: 'Stop following',
                onPressed: onRemove,
              ),
              if (link.isApproved)
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.inkMutedColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown to a student, who cannot follow anyone — they only approve requests.
class _StudentNote extends StatelessWidget {
  const _StudentNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Column(
        children: [
          const Icon(
            Icons.family_restroom_rounded,
            size: 36,
            color: AfriqColors.purpleMid,
          ),
          const SizedBox(height: 12),
          Text(
            'Parents can follow your progress',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'If a parent asks to follow you, their request appears here for you '
            'to approve or decline. Only parents can send these — students '
            'cannot follow anyone.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: context.inkMutedColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoChildren extends StatelessWidget {
  const _NoChildren();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Column(
        children: [
          Icon(
            Icons.family_restroom_rounded,
            size: 36,
            color: context.inkMutedColor,
          ),
          SizedBox(height: 12),
          Text(
            'Not following anyone yet',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.inkColor,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Send a request with your child\'s AFRIQ email. They approve it on '
            'their own phone before you see anything.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: context.inkMutedColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(24),
      child: Text(
        'Could not load your family links. Pull down to try again.',
        textAlign: TextAlign.center,
        style: TextStyle(color: context.inkMutedColor),
      ),
    );
  }
}
