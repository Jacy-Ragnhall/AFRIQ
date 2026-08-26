import 'package:afriq/domain/models/exam_type.dart';
import 'package:afriq/domain/models/notebook.dart';
import 'package:afriq/domain/models/source.dart';
import 'package:afriq/domain/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserRole', () {
    test('wire names round-trip', () {
      for (final role in UserRole.values) {
        expect(UserRole.fromWire(role.wireName), role);
      }
    });

    test('unknown wire name falls back to student', () {
      // A role added by a future server build must not crash an old client.
      expect(UserRole.fromWire('galactic_overlord'), UserRole.student);
    });

    test('only admins manage content, only super admin manages users', () {
      expect(UserRole.admin.canManageContent, isTrue);
      expect(UserRole.superAdmin.canManageContent, isTrue);
      expect(UserRole.student.canManageContent, isFalse);
      expect(UserRole.parent.canManageContent, isFalse);

      expect(UserRole.superAdmin.canManageUsers, isTrue);
      expect(UserRole.admin.canManageUsers, isFalse);
    });
  });

  group('ExamType', () {
    test('built-ins include the core Cameroon exams', () {
      final wires = ExamType.builtIns.map((t) => t.wire).toSet();
      expect(wires, containsAll(['gce_o', 'gce_a', 'ens', 'enam', 'other']));
    });

    test('GCE exams default to English, concours do not', () {
      expect(ExamType.isAnglophone('gce_o'), isTrue);
      expect(ExamType.isAnglophone('gce_a'), isTrue);
      expect(ExamType.isAnglophone('enam'), isFalse);
      expect(ExamType.isAnglophone('ensp'), isFalse);
    });

    test('registry resolves built-in labels and tidies unknown wires', () {
      expect(ExamTypeRegistry.shortLabelFor('gce_o'), 'GCE O/L');
      // A custom wire not yet loaded from the server tidies to a readable form.
      expect(ExamTypeRegistry.shortLabelFor('new_concours'), 'new concours');
    });
  });

  group('Notebook', () {
    Notebook build({int sourceCount = 0, int readySourceCount = 0}) {
      final now = DateTime(2026, 7, 23);
      return Notebook(
        id: 'n1',
        title: 'Pure Maths',
        sourceCount: sourceCount,
        readySourceCount: readySourceCount,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('cannot generate until a source is ready', () {
      expect(build().canGenerate, isFalse);
      // A source still extracting must not unlock the generators.
      expect(build(sourceCount: 2).canGenerate, isFalse);
      expect(build(sourceCount: 2, readySourceCount: 1).canGenerate, isTrue);
    });

    test('isEmpty reflects source count only', () {
      expect(build().isEmpty, isTrue);
      expect(build(sourceCount: 1).isEmpty, isFalse);
    });

    test('copyWith preserves id and createdAt', () {
      final original = build();
      final renamed = original.copyWith(title: 'Mechanics');
      expect(renamed.id, original.id);
      expect(renamed.createdAt, original.createdAt);
      expect(renamed.title, 'Mechanics');
    });
  });

  group('Source', () {
    Source build({
      SourceStatus status = SourceStatus.ready,
      int charCount = 5000,
    }) {
      final now = DateTime(2026, 7, 23);
      return Source(
        id: 's1',
        notebookId: 'n1',
        title: 'Past paper 2024',
        kind: SourceKind.file,
        status: status,
        charCount: charCount,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('hasUsableText requires ready status and enough text', () {
      expect(build().hasUsableText, isTrue);
      expect(build(status: SourceStatus.extracting).hasUsableText, isFalse);
      // A near-empty extraction is usually a scan with no text layer.
      expect(build(charCount: 30).hasUsableText, isFalse);
    });

    test('clearError wipes the message, otherwise it is preserved', () {
      final failed = build(status: SourceStatus.failed)
          .copyWith(errorMessage: 'No text found');
      expect(failed.errorMessage, 'No text found');

      expect(failed.copyWith(title: 'Renamed').errorMessage, 'No text found');
      expect(failed.copyWith(clearError: true).errorMessage, isNull);
    });

    test('status wire names round-trip and terminal states are correct', () {
      for (final status in SourceStatus.values) {
        expect(SourceStatus.fromWire(status.wireName), status);
      }
      expect(SourceStatus.ready.isTerminal, isTrue);
      expect(SourceStatus.failed.isTerminal, isTrue);
      expect(SourceStatus.extracting.isTerminal, isFalse);
    });
  });
}
