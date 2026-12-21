import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:music_sheets/data/db.dart';
import 'package:music_sheets/features/viewer/viewer_screen.dart';
import 'package:music_sheets/widgets/song_actions.dart';

import 'helpers.dart';

/// Mirrors how the screens use [openRandomSong]: a plain IconButton that remembers the last pick.
class _Harness extends StatefulWidget {
  const _Harness(this.songs, {this.setlistName});
  final List<Song> songs;
  final String? setlistName;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int? _last;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      actions: [
        if (widget.songs.isNotEmpty)
          IconButton(
            tooltip: randomSongTooltip,
            icon: const Icon(Icons.shuffle),
            onPressed: () => _last = openRandomSong(
              context,
              widget.songs,
              avoidId: _last,
              setlistName: widget.setlistName,
            ),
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

  testWidgets('openRandomSong returns null and does nothing without songs', (tester) async {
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

  testWidgets('opens the viewer in context with a valid random start song', (tester) async {
    final songs = [for (var i = 1; i <= 5; i++) song(i, 'Song $i')];
    await pump(tester, _Harness(songs, setlistName: 'Gig'));

    await tester.tap(find.byTooltip(randomSongTooltip));
    await tester.pumpAndSettle();

    expect(opened, hasLength(1));
    expect(opened.single.songIds, [1, 2, 3, 4, 5]);
    expect(opened.single.startSong, inInclusiveRange(0, 4));
    expect(opened.single.setlistName, 'Gig');
    expect(opened.single.resumeLastPage, isFalse); // always page 1, never the last viewed page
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
}
