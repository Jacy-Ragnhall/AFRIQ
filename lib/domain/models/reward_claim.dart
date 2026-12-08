import 'package:flutter/foundation.dart';

/// The two mobile networks a data reward can be sent on in Cameroon.
enum MobileNetwork {
  mtn('mtn', 'MTN'),
  orange('orange', 'Orange');

  const MobileNetwork(this.wire, this.label);

  /// The value stored in the backend; kept stable across releases.
  final String wire;

  /// What the student sees on the claim sheet and reward card.
  final String label;

  /// Parses a stored [wire] value, defaulting to [mtn] for anything
  /// unrecognised so an odd row never breaks the claim flow.
  static MobileNetwork fromWire(String value) =>
      values.firstWhere((n) => n.wire == value, orElse: () => mtn);
}

/// Where a reward claim sits in fulfilment: filed, sent, or turned down.
enum ClaimStatus {
  pending,
  sent,
  rejected;

  /// Parses a stored status, treating anything unknown as still [pending] so a
  /// claim is never mistakenly counted as resolved.
  static ClaimStatus fromWire(String value) => switch (value) {
        'sent' => sent,
        'rejected' => rejected,
        _ => pending,
      };
}

/// A student's request to receive a streak data reward, fulfilled by an admin.
@immutable
class RewardClaim {
  const RewardClaim({
    required this.id,
    required this.phone,
    required this.network,
    required this.streakDays,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String phone;
  final MobileNetwork network;
  final int streakDays;
  final ClaimStatus status;
  final DateTime createdAt;

  /// Still awaiting fulfilment — the student should not open a second claim.
  bool get isOpen => status == ClaimStatus.pending;

  /// Builds a claim from a Supabase row, or null when the row is missing its
  /// identifying fields — a malformed row is dropped rather than crashing the
  /// list it belongs to.
  static RewardClaim? fromRow(Map<String, dynamic> row) {
    final id = row['id'];
    final phone = row['phone'];
    if (id is! String || phone is! String) return null;
    return RewardClaim(
      id: id,
      phone: phone,
      network: MobileNetwork.fromWire('${row['network']}'),
      streakDays: (row['streak_days'] as num?)?.toInt() ?? 0,
      status: ClaimStatus.fromWire('${row['status']}'),
      createdAt:
          DateTime.tryParse('${row['created_at']}')?.toLocal() ?? DateTime.now(),
    );
  }
}
