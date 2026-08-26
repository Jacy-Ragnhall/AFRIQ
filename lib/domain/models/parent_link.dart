import 'package:flutter/foundation.dart';

/// Where a parent↔student link stands.
enum LinkStatus {
  /// The parent has asked; the student has not answered.
  pending('pending'),

  /// The student agreed. Only now can the parent see anything.
  approved('approved'),

  /// The student said no.
  declined('declined');

  const LinkStatus(this.wireName);
  final String wireName;

  /// Parses a stored/wire status.
  ///
  /// Fail-safe by design: an unknown or future value maps to [pending], which
  /// grants no access, rather than risk defaulting to [approved].
  static LinkStatus fromWire(String value) => LinkStatus.values.firstWhere(
        (s) => s.wireName == value,
        orElse: () => LinkStatus.pending,
      );
}

/// A link between a parent account and a student they follow.
///
/// Consent is the whole point: a link exists as soon as a parent asks, but it
/// grants nothing until the student approves it. A parent knowing an email
/// must never be enough to watch a child.
@immutable
class ParentLink {
  const ParentLink({
    required this.parentId,
    required this.studentId,
    required this.status,
    this.displayName,
    this.email,
  });

  final String parentId;
  final String studentId;
  final LinkStatus status;

  /// Name of the other side of the link — the child when a parent is looking,
  /// the parent when a student is looking.
  final String? displayName;
  final String? email;

  bool get isApproved => status == LinkStatus.approved;
  bool get isPending => status == LinkStatus.pending;

  /// What to show when there is no name on the other account yet.
  String get label {
    if (displayName != null && displayName!.trim().isNotEmpty) {
      return displayName!.trim();
    }
    final mail = email;
    if (mail != null && mail.contains('@')) return mail.split('@').first;
    return 'Account';
  }
}

/// A child's study activity, as a parent sees it.
///
/// Deliberately a summary, not the child's material: a parent sees whether
/// their child is studying and how they are doing, never the contents of their
/// notebooks. Those never leave the student's device anyway.
@immutable
class ChildProgress {
  const ChildProgress({
    required this.studentId,
    required this.name,
    required this.cardsReviewed,
    required this.quizzesTaken,
    required this.averageScore,
    required this.currentStreak,
    required this.activeDays,
    this.lastActive,
  });

  final String studentId;
  final String name;
  final int cardsReviewed;
  final int quizzesTaken;

  /// Mean quiz score as a whole percentage, across all recorded attempts.
  final int averageScore;

  final int currentStreak;

  /// How many distinct days had any study activity.
  final int activeDays;

  final DateTime? lastActive;

  bool get hasActivity => cardsReviewed > 0 || quizzesTaken > 0;

  /// Whether the child has studied within the last three days — recent enough
  /// to count as keeping up.
  bool get isActive {
    final last = lastActive;
    if (last == null) return false;
    return DateTime.now().difference(last).inDays <= 3;
  }
}
