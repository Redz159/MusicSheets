import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:music_sheets/core/settings.dart';
import 'package:music_sheets/data/db.dart';
import 'package:music_sheets/data/providers.dart';
import 'package:music_sheets/features/library/library_screen.dart';
import 'package:music_sheets/features/viewer/viewer_screen.dart';
import 'package:music_sheets/widgets/song_actions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

class _Harness extends StatefulWidget {
  const _Harness(this.songs, {this.setlistName});
  final List<Song> songs;
  final String? setlistName;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      actions: [
        if (widget.songs.isNotEmpty)
          RandomSongButton(
            songs: widget.songs,
            setlistName: widget.setlistName,
          ),
      ],
    ),
  );
}

void main() {
  final opened = <ViewerArgs>[];

  Future<void> pump(WidgetTester tester, _Harness home) async {
    opened.clear();
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => home),
        GoRoute(
          path: '/viewer',
          builder: (_, state) {
            opened.add(state.extra! as ViewerArgs);
            return const Scaffold(body: Text('viewer'));
          },
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  }

  testWidgets('openRandomSong returns null and does nothing without songs', (
    tester,
  ) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(openRandomSong(ctx, const []), isNull);
  });

  testWidgets('opens the viewer in context with a valid random start song', (
    tester,
  ) async {
    final songs = [for (var i = 1; i <= 5; i++) song(i, 'Song $i')];
    await pump(tester, _Harness(songs, setlistName: 'Gig'));

    await tester.tap(find.byTooltip(randomSongTooltip));
    await tester.pumpAndSettle();

    expect(opened, hasLength(1));
    expect(opened.single.songIds, [1, 2, 3, 4, 5]);
    expect(opened.single.startSong, inInclusiveRange(0, 4));
    expect(opened.single.setlistName, 'Gig');
    expect(
      opened.single.resumeLastPage,
      isFalse,
    ); // always page 1, never the last viewed page
  });

  testWidgets('never opens the same song twice in a row', (tester) async {
    await pump(tester, _Harness([song(1, 'A'), song(2, 'B')]));

    var last = -1;
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byTooltip(randomSongTooltip));
      await tester.pumpAndSettle();
      final start = opened.last.startSong;
      expect(start, isNot(last));
      last = start;
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('avoids every duplicate position in a setlist', (tester) async {
    final songs = [song(1, 'A'), song(2, 'B'), song(1, 'A')];
    await pump(tester, _Harness(songs, setlistName: 'Gig'));

    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip(randomSongTooltip));
      await tester.pumpAndSettle();

      final args = opened.last;
      final start = args.startSong;
      if (i > 0) {
        final previousId = songs[opened[opened.length - 2].startSong].id;
        if (previousId == 1) {
          expect(start, 1, reason: 'Both A positions must be avoided');
        }
      }

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('LibraryScreen shuffle uses only currently filtered songs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    final alphaId = await db.insertSong(
      SongsCompanion.insert(
        title: 'Alpha',
        fileName: 'alpha.pdf',
        fileHash: 'alpha',
        createdAt: DateTime(2026),
      ),
    );
    await db.insertSong(
      SongsCompanion.insert(
        title: 'Beta',
        fileName: 'beta.pdf',
        fileHash: 'beta',
        createdAt: DateTime(2026),
      ),
    );

    ViewerArgs? opened;
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const LibraryScreen()),
        GoRoute(
          path: '/viewer',
          builder: (_, state) {
            opened = state.extra! as ViewerArgs;
            return const Scaffold(body: Text('viewer'));
          },
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedPrefsProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Alpha');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(randomSongTooltip));
    await tester.pumpAndSettle();

    expect(opened, isNotNull);
    expect(opened!.songIds, [alphaId]);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
