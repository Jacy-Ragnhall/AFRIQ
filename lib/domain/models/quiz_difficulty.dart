/// How hard a generated quiz should be.
///
/// Chosen by the student before generation and passed to the AI, which shapes
/// both the questions and how tempting the wrong options are.
enum QuizDifficulty {
  easy('easy', 'Easy', 'Recall and definitions'),
  medium('medium', 'Medium', 'Applying the ideas'),
  hard('hard', 'Hard', 'Analysis and tricky options');

  const QuizDifficulty(this.wireName, this.label, this.blurb);

  final String wireName;
  final String label;

  /// One-line description shown under the label.
  final String blurb;

  static QuizDifficulty fromWire(String value) =>
      QuizDifficulty.values.firstWhere(
        (d) => d.wireName == value,
        orElse: () => QuizDifficulty.medium,
      );

  /// Guidance handed to the AI for this level.
  String get promptGuidance => switch (this) {
        QuizDifficulty.easy =>
          'Keep it straightforward: direct recall of definitions and stated '
              'facts. Wrong options should be clearly different from the right '
              'one.',
        QuizDifficulty.medium =>
          'Test understanding, not just memory: ask the student to apply an '
              'idea or tell two related things apart. Wrong options should be '
              'plausible.',
        QuizDifficulty.hard =>
          'Make it demanding: multi-step reasoning, common misconceptions, and '
              'distractors that a half-prepared student would fall for. Still '
              'fair — the answer must be defensible from the material.',
      };
}
