import 'package:flutter/foundation.dart';

/// An examination category (GCE O/L, ENS, a new concours…).
///
/// The single source of truth is the `exam_types` table, which super admins
/// manage. [builtIns] is only an offline bootstrap for a fresh install with no
/// connection; once the list has been fetched it is cached and used instead.
@immutable
class ExamType {
  const ExamType({
    required this.wire,
    required this.label,
    required this.shortLabel,
    this.sortOrder = 100,
    this.active = true,
  });

  /// Stable identifier stored on notebooks and papers (their `exam_track`).
  final String wire;
  final String label;
  final String shortLabel;
  final int sortOrder;
  final bool active;

  ExamType copyWith({
    String? label,
    String? shortLabel,
    int? sortOrder,
    bool? active,
  }) =>
      ExamType(
        wire: wire,
        label: label ?? this.label,
        shortLabel: shortLabel ?? this.shortLabel,
        sortOrder: sortOrder ?? this.sortOrder,
        active: active ?? this.active,
      );

  Map<String, dynamic> toJson() => {
        'wire': wire,
        'label': label,
        'short_label': shortLabel,
        'sort_order': sortOrder,
        'active': active,
      };

  static ExamType? fromRow(Map<String, dynamic> row) {
    final wire = row['wire'];
    final label = row['label'];
    if (wire is! String || label is! String || wire.trim().isEmpty) return null;
    final short = row['short_label'];
    return ExamType(
      wire: wire,
      label: label,
      shortLabel: (short is String && short.trim().isNotEmpty) ? short : label,
      sortOrder: (row['sort_order'] as num?)?.toInt() ?? 100,
      active: row['active'] as bool? ?? true,
    );
  }

  /// The offline bootstrap list, mirroring the `exam_types` seed in migration
  /// 011. Not an editable list — just what the pickers show before the real one
  /// has ever been fetched on a fresh install.
  static const List<ExamType> builtIns = [
    ExamType(wire: 'gce_o', label: 'GCE Ordinary Level', shortLabel: 'GCE O/L', sortOrder: 0),
    ExamType(wire: 'gce_a', label: 'GCE Advanced Level', shortLabel: 'GCE A/L', sortOrder: 10),
    ExamType(wire: 'ens', label: 'ENS — École Normale Supérieure', shortLabel: 'ENS', sortOrder: 20),
    ExamType(wire: 'enam', label: "ENAM — École Nationale d'Administration et de Magistrature", shortLabel: 'ENAM', sortOrder: 30),
    ExamType(wire: 'ensp', label: 'Polytechnique / ENSP', shortLabel: 'ENSP', sortOrder: 40),
    ExamType(wire: 'fmsb', label: 'Medicine — FMSB / FMBS', shortLabel: 'Medicine', sortOrder: 50),
    ExamType(wire: 'enset', label: 'ENSET', shortLabel: 'ENSET', sortOrder: 60),
    ExamType(wire: 'iric', label: 'IRIC', shortLabel: 'IRIC', sortOrder: 70),
    ExamType(wire: 'security', label: 'Police / Military / Customs', shortLabel: 'Security', sortOrder: 80),
    ExamType(wire: 'other', label: 'Other', shortLabel: 'Other', sortOrder: 90),
  ];

  /// The default fallback wire when nothing is chosen.
  static const String otherWire = 'other';

  /// GCE material is set in English; concours are francophone or bilingual.
  /// Drives the default language tag on a new notebook.
  static bool isAnglophone(String wire) => wire == 'gce_o' || wire == 'gce_a';
}

/// A process-wide, synchronous lookup of exam types by wire, so display code
/// (which runs in build) can resolve a label without awaiting the database.
///
/// Seeded with the built-ins at startup, then replaced when the server list
/// loads or the cache is read. Unknown wires fall back to a tidied wire.
abstract final class ExamTypeRegistry {
  static Map<String, ExamType> _byWire = {
    for (final t in ExamType.builtIns) t.wire: t,
  };

  static void replaceAll(List<ExamType> types) {
    if (types.isEmpty) return;
    _byWire = {for (final t in types) t.wire: t};
  }

  /// Every active type, ordered — for pickers when the async list is not handy.
  static List<ExamType> get active {
    final list = _byWire.values.where((t) => t.active).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  static String labelFor(String wire) =>
      _byWire[wire]?.label ?? _tidy(wire);

  static String shortLabelFor(String wire) =>
      _byWire[wire]?.shortLabel ?? _tidy(wire);

  static String _tidy(String wire) =>
      wire.isEmpty ? 'Other' : wire.replaceAll('_', ' ');
}
