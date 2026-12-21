import 'dart:math';

/// Picks a random index in `0..length-1`, or null when [length] is 0.
///
/// With two or more items the index [avoid] (e.g. the previous pick) is never returned,
/// so tapping a "random" button repeatedly doesn't land on the same item twice in a row.
int? pickRandomIndex(int length, {int? avoid, Random? rng}) {
  if (length <= 0) return null;
  if (length == 1) return 0;
  final random = rng ?? Random();
  if (avoid == null || avoid < 0 || avoid >= length) return random.nextInt(length);
  // Draw from the other length-1 slots and skip over [avoid].
  final i = random.nextInt(length - 1);
  return i >= avoid ? i + 1 : i;
}
