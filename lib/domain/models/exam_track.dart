/// The Cameroonian examinations AFRIQ targets.
///
/// Used now to tag notebooks, and reused by the past-questions bank in a
/// later slice so a student's own material and the official papers share one
/// vocabulary.
enum ExamTrack {
  gceOrdinary('gce_o', 'GCE Ordinary Level', 'GCE O/L'),
  gceAdvanced('gce_a', 'GCE Advanced Level', 'GCE A/L'),
  ens('ens', 'ENS â€” Ã‰cole Normale SupÃ©rieure', 'ENS'),
  enam('enam', 'ENAM â€” Ã‰cole Nationale d\'Administration et de Magistrature', 'ENAM'),
  polytechnique('ensp', 'Polytechnique / ENSP', 'ENSP'),
  medicine('fmsb', 'Medicine â€” FMSB / FMBS', 'Medicine'),
  enset('enset', 'ENSET', 'ENSET'),
  iric('iric', 'IRIC', 'IRIC'),
  security('security', 'Police / Military / Customs', 'Security'),
  other('other', 'Other', 'Other');

  const ExamTrack(this.wireName, this.label, this.shortLabel);

  /// Stable persisted identifier â€” see the note on `UserRole.wireName`.
  final String wireName;

  /// Full name, for pickers and detail screens.
  final String label;

  /// Compact name, for chips and dense lists.
  final String shortLabel;

  static ExamTrack fromWire(String value) => ExamTrack.values.firstWhere(
        (t) => t.wireName == value,
        orElse: () => ExamTrack.other,
      );

  /// GCE papers are set in English; most concours are francophone or
  /// bilingual. Drives the default language tag on new notebooks â€” v1 ships
  /// an English UI but content is language-tagged from day one.
  bool get isAnglophoneByDefault =>
      this == gceOrdinary || this == gceAdvanced;
}
