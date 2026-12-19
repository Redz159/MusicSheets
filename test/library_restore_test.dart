import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_sheets/data/db.dart';
import 'package:music_sheets/data/providers.dart';

void main() {
  test('pausing library streams lets the database close for restore', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final songs = container.listen(songsProvider, (_, _) {});

    await container.read(songsProvider.future);
    container.read(libraryRestoreInProgressProvider.notifier).set(true);
    await Future<void>.delayed(Duration.zero);
    await db.close().timeout(const Duration(seconds: 2));

    songs.close();
    container.dispose();
  });
}
