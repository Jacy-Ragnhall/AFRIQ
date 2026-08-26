import 'package:flutter/foundation.dart';

import 'exam_type.dart';

/// The exam a student is counting down to.
///
/// One target at a time — most students are preparing for a single sitting —
/// stored on the device. Drives the countdown on the Progress screen and, later,
/// timed mock papers and a study plan.
@immutable
class ExamTarget {
  const ExamTarget({required this.examType, required this.date, this.label});

  /// The examination type's wire (`gce_o`, `ens`, or a custom one).
  final String examType;

  /// The exam date. Only the calendar day matters; any time component is
  /// ignored by [daysRemaining].
  final DateTime date;

  /// An optional label the student typed, e.g. "GCE O/L — June". Falls back to
  /// the exam type's short name.
  final String? label;

  String get displayLabel => (label != null && label!.trim().isNotEmpty)
      ? label!.trim()
      : ExamTypeRegistry.shortLabelFor(examType);

  /// Whole days from today until the exam, in local time. 0 on the day itself,
  /// negative once it has passed.
  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final examDay = DateTime(date.year, date.month, date.day);
    return examDay.difference(today).inDays;
  }

  bool get isToday => daysRemaining == 0;
  bool get isPast => daysRemaining < 0;
}
