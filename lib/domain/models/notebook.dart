import 'package:flutter/foundation.dart';

/// A study container: the unit a student generates flashcards, a quiz or an
/// audio overview *from*.
///
/// Mirrors the NotebookLM model — sources are grouped, and generated material
/// belongs to the group rather than to any single file, so a student can drop
/// in a syllabus, their class notes and a past paper and get one coherent set.
@immutable
class Notebook {
  const Notebook({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.subject,
    this.examType = 'other',
    this.languageCode = 'en',
    this.archived = false,
    this.sourceCount = 0,
    this.readySourceCount = 0,
  });

  final String id;
  final String title;
  final String? description;

  /// Free text rather than an enum: subject lists differ across GCE boards
  /// and each concours, and a wrong enum would block a student from naming
  /// their own subject.
  final String? subject;

  /// The examination type this notebook belongs to, stored as the type's wire
  /// (`gce_o`, `ens`, or a custom one an admin added). Resolve its label via
  /// [ExamTypeRegistry].
  final String examType;

  /// BCP-47 tag for the notebook's content. v1 ships an English UI but tags
  /// content from day one so francophone concours need no migration.
  final String languageCode;

  final bool archived;

  /// Denormalised counts, populated by the repository for list rendering.
  /// Not persisted — recomputed per query.
  final int sourceCount;
  final int readySourceCount;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// True once at least one source has usable extracted text, which is the
  /// precondition for every generate action.
  bool get canGenerate => readySourceCount > 0;

  bool get isEmpty => sourceCount == 0;

  Notebook copyWith({
    String? title,
    String? description,
    String? subject,
    String? examType,
    String? languageCode,
    bool? archived,
    int? sourceCount,
    int? readySourceCount,
    DateTime? updatedAt,
  }) {
    return Notebook(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      examType: examType ?? this.examType,
      languageCode: languageCode ?? this.languageCode,
      archived: archived ?? this.archived,
      sourceCount: sourceCount ?? this.sourceCount,
      readySourceCount: readySourceCount ?? this.readySourceCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Notebook &&
          other.id == id &&
          other.title == title &&
          other.sourceCount == sourceCount &&
          other.readySourceCount == readySourceCount &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, title, sourceCount, readySourceCount, updatedAt);
}
