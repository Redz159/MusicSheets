import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_sheets/core/random_pick.dart';

void main() {
  test('nothing to pick from gives null', () {
    expect(pickRandomIndex(0), isNull);
    expect(pickRandomIndex(0, avoid: 0), isNull);
  });

  test('a single item is always picked, even when it should be avoided', () {
    expect(pickRandomIndex(1), 0);
    expect(pickRandomIndex(1, avoid: 0), 0);
  });

  test('stays in range and reaches every index', () {
    final rng = Random(1);
    final seen = <int>{};
    for (var i = 0; i < 500; i++) {
      final p = pickRandomIndex(5, rng: rng)!;
      expect(p, inInclusiveRange(0, 4));
      seen.add(p);
    }
    expect(seen, {0, 1, 2, 3, 4});
  });

  test('never returns the avoided index but reaches all others', () {
    for (final avoid in [0, 2, 4]) {
      final rng = Random(avoid);
      final seen = <int>{};
      for (var i = 0; i < 500; i++) {
        final p = pickRandomIndex(5, avoid: avoid, rng: rng)!;
        expect(p, inInclusiveRange(0, 4));
        expect(p, isNot(avoid));
        seen.add(p);
      }
      expect(seen, {0, 1, 2, 3, 4}..remove(avoid));
    }
  });

  test('two items with one avoided always give the other', () {
    for (var i = 0; i < 50; i++) {
      expect(pickRandomIndex(2, avoid: 0), 1);
      expect(pickRandomIndex(2, avoid: 1), 0);
    }
  });

  test('an out-of-range avoid is ignored', () {
    final rng = Random(3);
    for (var i = 0; i < 50; i++) {
      expect(pickRandomIndex(3, avoid: -1, rng: rng), inInclusiveRange(0, 2));
      expect(pickRandomIndex(3, avoid: 9, rng: rng), inInclusiveRange(0, 2));
    }
  });
}
