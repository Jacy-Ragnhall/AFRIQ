import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/reward_claim.dart';
import '../support/support_launcher.dart';

/// The study streak that earns a data reward.
const int kRewardStreakDays = 10;

/// Progress-screen card for the streak data reward.
///
/// Shows a teaser as the student climbs toward a 10-day streak, a claim button
/// once they reach it, and a "sent to you soon" state after they claim. Only for
/// signed-in students, since a claim is filed against their account.
class StreakRewardCard extends ConsumerWidget {
  const StreakRewardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authServiceProvider)?.isSignedIn ?? false;
    final hasBackend = ref.watch(rewardRepositoryProvider) != null;
    if (!signedIn || !hasBackend) return const SizedBox.shrink();

    final streak = ref.watch(progressProvider).value?.currentStreak ?? 0;
    final claim = ref.watch(myRewardClaimProvider).value;
    final eligible = streak >= kRewardStreakDays;

    // An open claim outranks everything: don't invite a second one.
    if (claim != null && claim.isOpen) {
      return _Card(
        tone: _Tone.calm,
        icon: Icons.local_shipping_rounded,
        title: '1 GB on the way',
        subtitle:
            'We\'ll send it to ${claim.phone} on ${claim.network.label} soon.',
      );
    }

    if (eligible) {
      return _Card(
        tone: _Tone.gold,
        icon: Icons.card_giftcard_rounded,
        title: 'You\'ve earned 1 GB!',
        subtitle: 'A $streak-day streak. Claim your free data.',
        actionLabel: 'Claim reward',
        onAction: () => _claim(context, ref, streak),
      );
    }

    // Teaser while climbing.
    final daysLeft = kRewardStreakDays - streak;
    return _Card(
      tone: _Tone.soft,
      icon: Icons.bolt_rounded,
      title: streak == 0
          ? 'Study 10 days, get 1 GB free'
          : '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} to your 1 GB reward',
      subtitle: 'Keep a $kRewardStreakDays-day streak to earn free MTN or '
          'Orange data.',
      progress: streak / kRewardStreakDays,
    );
  }

  /// Runs the claim flow: collect the phone and network, file the claim, then
  /// notify both the fulfilment team and the student.
  Future<void> _claim(BuildContext context, WidgetRef ref, int streak) async {
    final result = await showModalBottomSheet<({String phone, MobileNetwork net})>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ClaimSheet(),
    );
    if (result == null) return;

    final repo = ref.read(rewardRepositoryProvider);
    if (repo == null) return;
    final name = ref.read(currentProfileProvider).value?.displayName;

    try {
      await repo.submitClaim(
        phone: result.phone,
        network: result.net,
        streakDays: streak,
        displayName: name,
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not send your claim. Check your connection.'),
          ),
        );
      }
      return;
    }

    ref.invalidate(myRewardClaimProvider);

    // Also ping the team on WhatsApp so fulfilment is immediate, not only
    // visible in the dashboard.
    await Support.openWhatsApp(
      message: 'AFRIQ streak reward claim 🎉\n'
          '${name ?? 'A student'} reached a $streak-day streak.\n'
          'Please send 1 GB to ${result.phone} on ${result.net.label}.',
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reward claimed — we\'ll send your data soon.')),
      );
    }
  }
}

/// The mood a reward card wears, mapped to a colour trio inside [_Card].
enum _Tone { gold, calm, soft }

/// The shared presentation for every reward-card state.
///
/// One widget serves the teaser, the claim prompt and the "on the way"
/// confirmation so they stay visually identical apart from colour, icon, and
/// the optional progress bar or action button.
class _Card extends StatelessWidget {
  const _Card({
    required this.tone,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.progress,
  });

  final _Tone tone;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color iconBg) = switch (tone) {
      _Tone.gold => (AfriqColors.goldSoft, AfriqColors.goldInk, AfriqColors.gold),
      _Tone.calm => (AfriqColors.successSoft, AfriqColors.successInk, AfriqColors.success),
      _Tone.soft => (AfriqColors.purpleSoft, AfriqColors.purple, AfriqColors.purple),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: iconBg.withValues(alpha: tone == _Tone.gold ? 0.5 : 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: fg, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: fg.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress!.clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: Colors.white,
                  valueColor: AlwaysStoppedAnimation(iconBg),
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(backgroundColor: AfriqColors.gold),
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Collects the phone number and network for a reward claim.
class _ClaimSheet extends StatefulWidget {
  const _ClaimSheet();

  @override
  State<_ClaimSheet> createState() => _ClaimSheetState();
}

class _ClaimSheetState extends State<_ClaimSheet> {
  final _phone = TextEditingController();
  MobileNetwork _network = MobileNetwork.mtn;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    final phone = _phone.text.trim().replaceAll(' ', '');
    // Cameroon mobile numbers are 9 digits and start with 6.
    if (!RegExp(r'^6\d{8}$').hasMatch(phone)) {
      setState(() => _error = 'Enter a valid 9-digit number, e.g. 6XXXXXXXX.');
      return;
    }
    Navigator.of(context).pop((phone: phone, net: _network));
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + viewInsets),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Claim your 1 GB',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Enter the number to top up and its network. We send the data '
              'manually, usually within a day.',
              style: TextStyle(fontSize: 13, color: context.inkMutedColor),
            ),
            const SizedBox(height: 18),
            const Text('Network',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final n in MobileNetwork.values) ...[
                  ChoiceChip(
                    label: Text(n.label),
                    selected: _network == n,
                    onSelected: (_) => setState(() => _network = n),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '6XXXXXXXX',
                prefixText: '+237 ',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.card_giftcard_rounded, size: 18),
                label: const Text('Send my claim'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
