import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_sheets/data/db.dart';
import 'package:music_sheets/data/providers.dart';
import 'package:music_sheets/services/metadata/lookup_service.dart';

void main() {
  test('lookup restore barrier waits for active lookup work', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final service = LookupService.create(db, AppPaths(root: '', cache: ''));
    var completed = false;
    final operation = service.track(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      completed = true;
    });
    var idle = false;
    service.waitForIdle().then((_) => idle = true);

    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(completed, isFalse);
    expect(idle, isFalse);

    await operation;
    await service.waitForIdle();
    expect(completed, isTrue);
    expect(idle, isTrue);

    await db.close();
  });
  test(
    'restoring pauses the songs stream before closing the database',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      final updates = <List<Song>>[];
      final songs = container.listen(songsProvider, (_, next) {
        if (next.hasValue) updates.add(next.value!);
      }, fireImmediately: true);

      await db.insertSong(
        SongsCompanion.insert(
          title: 'Before restore',
          fileName: 'before.pdf',
          fileHash: 'before',
          createdAt: DateTime(2026),
        ),
      );
      await container.read(songsProvider.future);
      expect(updates.last.map((song) => song.title), ['Before restore']);

      container.read(libraryRestoreInProgressProvider.notifier).set(true);
      container.invalidate(songsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      updates.clear();

      await db.insertSong(
        SongsCompanion.insert(
          title: 'During restore',
          fileName: 'during.pdf',
          fileHash: 'during',
          createdAt: DateTime(2026),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(updates, isEmpty);
      await db.close().timeout(const Duration(seconds: 2));

      songs.close();
      container.dispose();
    },
  );
}
