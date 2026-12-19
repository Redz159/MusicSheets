import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'db.dart';

/// Directories used by the app. Resolved once in main() before runApp.
class AppPaths {
  AppPaths({required this.root, required this.cache});

  final String root;
  final String cache;

  String get libraryDir => p.join(root, 'library');
  String get dbPath => p.join(root, dbFileName);
  String get thumbDir => p.join(cache, 'thumbs');
  String pdf(String fileName) => p.join(libraryDir, fileName);

  /// Cover images live next to the PDFs but are not part of backups.
  static bool isCover(String fileName) => fileName.endsWith(coverSuffix);
  static const coverSuffix = '-cover.jpg';

  static Future<AppPaths> resolve() async {
    final docs = await getApplicationDocumentsDirectory();
    final cache = await getApplicationCacheDirectory();
    final paths = AppPaths(root: p.join(docs.path, 'MusicSheets'), cache: cache.path);
    Directory(paths.libraryDir).createSync(recursive: true);
    Directory(paths.thumbDir).createSync(recursive: true);
    return paths;
  }
}

final appPathsProvider = Provider<AppPaths>((ref) => throw UnimplementedError('overridden in main'));

/// Bumped after a backup restore so the database is reopened from the new file.
final libraryEpochProvider = NotifierProvider<LibraryEpoch, int>(LibraryEpoch.new);

class LibraryEpoch extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final libraryRestoreInProgressProvider =
    NotifierProvider<LibraryRestoreState, bool>(LibraryRestoreState.new);

class LibraryRestoreState extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final libraryRestoreCoordinatorProvider = Provider<LibraryRestoreCoordinator>(
  (ref) => LibraryRestoreCoordinator(),
);

class LibraryRestoreCoordinator {
  final _preparers = <Future<void> Function()>[];

  void Function() register(Future<void> Function() prepare) {
    _preparers.add(prepare);
    return () => _preparers.remove(prepare);
  }

  Future<void> prepare() async {
    await Future.wait([for (final prepare in List.of(_preparers)) prepare()]);
  }
}

final databaseProvider = Provider<AppDatabase>((ref) {
  ref.watch(libraryEpochProvider);
  final db = AppDatabase.open(ref.watch(appPathsProvider).dbPath);
  ref.onDispose(() async {
    try {
      await db.close();
    } catch (_) {
      // Already closed by a restore.
    }
  });
  return db;
});

Stream<T> _databaseStream<T>(Ref ref, Stream<T> Function(AppDatabase) create) {
  if (ref.watch(libraryRestoreInProgressProvider)) return const Stream.empty();
  return create(ref.watch(databaseProvider));
}

final songsProvider = StreamProvider<List<Song>>(
  (ref) => _databaseStream(ref, (db) => db.watchSongs()),
);

final songByIdProvider = Provider<Map<int, Song>>((ref) {
  final songs = ref.watch(songsProvider).value ?? const [];
  return {for (final s in songs) s.id: s};
});

final tagsProvider = StreamProvider<List<Tag>>(
  (ref) => _databaseStream(ref, (db) => db.watchTags()),
);

final songTagsProvider = StreamProvider<Map<int, List<Tag>>>(
  (ref) => _databaseStream(ref, (db) => db.watchSongTags()),
);

final foldersProvider = StreamProvider<List<Folder>>(
  (ref) => _databaseStream(ref, (db) => db.watchFolders()),
);

final folderCountsProvider = StreamProvider<Map<int, int>>(
  (ref) => _databaseStream(ref, (db) => db.watchFolderCounts()),
);

final folderProvider = StreamProvider.family<Folder?, int>(
  (ref, id) => _databaseStream(ref, (db) => db.watchFolder(id)),
);

final folderSongsProvider = StreamProvider.family<List<Song>, int>(
  (ref, id) => _databaseStream(ref, (db) => db.watchFolderSongs(id)),
);

final setlistsProvider = StreamProvider<List<Setlist>>(
  (ref) => _databaseStream(ref, (db) => db.watchSetlists()),
);

final setlistCountsProvider = StreamProvider<Map<int, int>>(
  (ref) => _databaseStream(ref, (db) => db.watchSetlistCounts()),
);

final setlistProvider = StreamProvider.family<Setlist?, int>(
  (ref, id) => _databaseStream(ref, (db) => db.watchSetlist(id)),
);

final setlistEntriesProvider = StreamProvider.family<List<SetlistEntry>, int>(
  (ref, id) => _databaseStream(ref, (db) => db.watchSetlistEntries(id)),
);
