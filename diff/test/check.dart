import 'package:sorted_row_diff/sorted_row_diff.dart';

void check(bool ok) {
  if (!ok) throw StateError('unexpected result');
}

void main() {
  Iterable<RowDiff<int, int>> run(Iterable<int> a, Iterable<int> b) =>
      diffSortedRows(a, b,
          keyOf: (x) => x,
          compare: (a, b) => a.compareTo(b),
          includeUnchanged: true);
  List<int> keys(int mask) => [
        for (var i = 0; i < 6; i++)
          if (mask & (1 << i) != 0) i
      ];
  for (var i = 0; i < 64; i++) {
    for (var j = 0; j < 64; j++) {
      final a = keys(i), b = keys(j);
      final events = run(a, b).toList();
      check(events.map((e) => e.key).join() == keys(i | j).join());
      for (final e in events) {
        check(e.before == (a.contains(e.key) ? e.key : null));
        check(e.after == (b.contains(e.key) ? e.key : null));
        check(e.change ==
            (e.before == null
                ? RowChange.added
                : e.after == null
                    ? RowChange.removed
                    : RowChange.unchanged));
      }
    }
  }
  for (final invalid in [
    [1, 1],
    [2, 1]
  ]) {
    for (final side in [true, false]) {
      try {
        run(side ? invalid : [], side ? [] : invalid).toList();
        throw StateError('expected rejection');
      } on FormatException catch (e) {
        check(e.message.contains(side ? 'before row 2' : 'after row 2'));
      }
    }
  }
  check(run([1, 1], []).first.key == 1);
  final edits = diffSortedRows(['a1', 'b2'], ['a2', 'B2'],
      keyOf: (s) => s[0].toLowerCase(),
      compare: (a, b) => a.compareTo(b),
      equals: (a, b) => a[1] == b[1]);
  check(edits.single.change == RowChange.changed &&
      edits.single.before == 'a1' &&
      edits.single.after == 'a2');
  print('4096 key pairs, ordering, laziness and custom equality passed');
}
