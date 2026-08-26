import 'package:uuid/uuid.dart';

import '../../domain/models/audio_overview.dart';
import '../../domain/models/exam_type.dart';
import '../../domain/models/notebook.dart';
import '../../domain/repositories/audio_repository.dart';
import '../../domain/repositories/source_repository.dart';
import '../../domain/services/ai_service.dart';

/// Builds an audio overview script from a notebook's sources.
class AudioGenerationService {
  const AudioGenerationService({
    required this.sources,
    required this.audio,
    required this.ai,
    this.uuid = const Uuid(),
  });

  final SourceRepository sources;
  final AudioRepository audio;
  final AiService ai;
  final Uuid uuid;

  static const int minSourceChars = 400;

  Future<AudioOverview> generate({
    required Notebook notebook,
    int targetMinutes = 5,
    String? title,
  }) async {
    final text = await sources.readNotebookText(notebook.id);

    if (text.trim().length < minSourceChars) {
      throw const AiException(
        'There is not enough readable text in this notebook yet. Add more '
        'sources, or wait for the ones you added to finish.',
      );
    }

    final generated = await ai.generateAudioScript(
      sourceText: text,
      targetMinutes: targetMinutes,
      subject: notebook.subject,
      examLabel: ExamTypeRegistry.labelFor(notebook.examType),
      languageCode: notebook.languageCode,
    );

    final usable = generated.where((s) => s.isUsable).toList();
    if (usable.isEmpty) {
      throw const AiException(
        'No usable script came back. Try again, or add clearer sources.',
      );
    }

    final now = DateTime.now();
    final overviewId = uuid.v4();

    final segments = <AudioSegment>[];
    for (var i = 0; i < usable.length; i++) {
      segments.add(
        AudioSegment(
          id: uuid.v4(),
          overviewId: overviewId,
          position: i,
          text: usable[i].text,
          label: usable[i].label,
        ),
      );
    }

    final overview = AudioOverview(
      id: overviewId,
      notebookId: notebook.id,
      title: title?.trim().isNotEmpty ?? false
          ? title!.trim()
          : _defaultTitle(notebook, now),
      generatedBy: ai.displayName,
      languageCode: notebook.languageCode,
      segments: segments,
      createdAt: now,
      updatedAt: now,
    );

    await audio.createWithSegments(overview);
    return overview;
  }

  String _defaultTitle(Notebook notebook, DateTime now) {
    final subject = notebook.subject ?? notebook.title;
    return '$subject overview — ${now.day}/${now.month}';
  }
}
