import 'dart:io';

import 'package:afriq/app/providers.dart';
import 'package:afriq/data/local/database.dart';
import 'package:afriq/data/local/mappers.dart';
import 'package:afriq/data/local/storage_paths.dart';
import 'package:afriq/domain/models/notebook.dart';
import 'package:afriq/features/notebooks/notebook_screen.dart';
import 'package:afriq/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Drives the real "add a source" flow through the real [NotebookScreen],
/// backed by a real in-memory database and real repositories/services — no
/// fakes. The link uses a dead local address so the real fetch fails fast
/// instead of hitting the network; the point is the widget lifecycle, which is
/// where the `_dependents.isEmpty` red-screen assertion lives.
void main() {
  late AppDatabase db;
  late Directory tempRoot;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tempRoot = Directory.systemTemp.createTempSync('afriq_add_source');
    // Seed one notebook so the screen has somewhere to add sources.
    final now = DateTime(2026, 7, 30);
    await db.into(db.notebooks).insert(
          Notebook(
            id: 'nb-1',
            title: 'Biology',
            createdAt: now,
            updatedAt: now,
          ).toCompanion(),
        );
  });

  tearDown(() async {
    await db.close();
    if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
  });

  Widget host() => ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          storagePathsProvider
              .overrideWithValue(StoragePaths.forTesting(tempRoot)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const NotebookScreen(notebookId: 'nb-1'),
        ),
      );

  testWidgets('adding the first source via a link does not crash on teardown',
      (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // Open the add-source sheet from the FAB.
    await tester.tap(find.text('Add source').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Paste a link'));
    await tester.pumpAndSettle();

    // A dead local port: the real fetch fails immediately, no network needed.
    await tester.enterText(find.byType(TextField), 'http://127.0.0.1:9/x');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await _drainTransientTimers(tester);
  });

  testWidgets('adding a source via typed text does not crash on teardown',
      (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add source').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Type or paste text'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'My note');
    await tester.enterText(
      fields.last,
      'This is a long enough body of notes to be worth saving as a source.',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await _drainTransientTimers(tester);
  });
}

/// Tears the tree down inside the test body and advances time, so transient
/// timers — the SnackBar's auto-dismiss and Drift's stream-close — fire before
/// the harness's end-of-test pending-timer guard runs. Neither is an app defect.
Future<void> _drainTransientTimers(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}
