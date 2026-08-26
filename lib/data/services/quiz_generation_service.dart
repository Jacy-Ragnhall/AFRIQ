import 'package:uuid/uuid.dart';

import '../../domain/models/exam_type.dart';
import '../../domain/models/notebook.dart';
import '../../domain/models/quiz.dart';
import '../../domain/models/quiz_difficulty.dart';
import '../../domain/models/quiz_question.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../../domain/repositories/source_repository.dart';
import '../../domain/services/ai_service.dart';

/// Builds a quiz from a notebook's sources.
class QuizGenerationService {
  const QuizGenerationService({
    required this.sources,
    required this.quizzes,
    required this.ai,
    this.uuid = const Uuid(),
  });

  final SourceRepository sources;
  final QuizRepository quizzes;
  final AiService ai;
  final Uuid uuid;

  static const int minSourceChars = 400;

  Future<Quiz> generate({
    required Notebook notebook,
    int count = 10,
    String? title,
    QuizDifficulty difficulty = QuizDifficulty.medium,
  }) async {
    final text = await sources.readNotebookText(notebook.id);

    if (text.trim().length < minSourceChars) {
      throw const AiException(
        'There is not enough readable text in this notebook yet. Add more '
        'sources, or wait for the ones you added to finish.',
      );
    }

    final generated = await ai.generateQuiz(
      sourceText: text,
      count: count,
      subject: notebook.subject,
      examLabel: ExamTypeRegistry.labelFor(notebook.examType),
      languageCode: notebook.languageCode,
      difficulty: difficulty,
    );

    final usable = generated.where((q) => q.isUsable).toList();
    if (usable.isEmpty) {
      throw const AiException(
        'No usable questions came back. Try again, or add clearer sources.',
      );
    }

    final now = DateTime.now();
    final quizId = uuid.v4();

    final quiz = Quiz(
      id: quizId,
      notebookId: notebook.id,
      title: title?.trim().isNotEmpty ?? false
          ? title!.trim()
          : _defaultTitle(notebook, now),
      generatedBy: ai.displayName,
      languageCode: notebook.languageCode,
      createdAt: now,
      updatedAt: now,
    );

    final questions = <QuizQuestion>[];
    for (var i = 0; i < usable.length; i++) {
      final g = usable[i];
      questions.add(
        QuizQuestion(
          id: uuid.v4(),
          quizId: quizId,
          notebookId: notebook.id,
          prompt: g.prompt,
          // Two options means the generator produced a true/false item.
          type: g.options.length == 2
              ? QuestionType.trueFalse
              : QuestionType.multipleChoice,
          options: g.options,
          correctIndex: g.correctIndex,
          explanation: g.explanation,
          sourceTitle: g.sourceTitle,
          position: i,
          createdAt: now,
        ),
      );
    }

    await quizzes.createWithQuestions(quiz, questions);
    return quiz;
  }

  String _defaultTitle(Notebook notebook, DateTime now) {
    final subject = notebook.subject ?? notebook.title;
    return '$subject quiz — ${now.day}/${now.month}';
  }
}
