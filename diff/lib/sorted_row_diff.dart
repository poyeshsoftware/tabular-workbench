/// Lazy merge comparison for keyed records.
library sorted_row_diff;

/// How a key differs between exports.
enum RowChange {
  /// Only in the newer export.
  added,

  /// Only in the older export.
  removed,

  /// The key matches but the values differ.
  changed,

  /// Equal according to the supplied equality function.
  unchanged
}

/// A comparison result. Only additions lack [before], only removals lack [after].
typedef RowDiff<K, T extends Object> = ({
  K key,
  RowChange change,
  T? before,
  T? after
});

/// Compare two strictly ordered, unique-key inputs in a single pass.
///
/// [compare] must define the same order used to sort both inputs.
/// A zero result means the keys match. [equals] defaults to operator ==.
/// Iterating throws [FormatException] on a duplicate or descending key.
/// Consume all results to validate both inputs. Output references original rows.
Iterable<RowDiff<K, T>> diffSortedRows<T extends Object, K>(
  Iterable<T> before,
  Iterable<T> after, {
  required K Function(T) keyOf,
  required Comparator<K> compare,
  bool Function(T, T)? equals,
  bool includeUnchanged = false,
}) sync* {
  Iterable<(K, T)> checked(Iterable<T> rows, String side) sync* {
    late K previous;
    var index = 0;
    for (final row in rows) {
      final key = keyOf(row);
      if (index++ > 0) {
        final order = compare(previous, key);
        if (order >= 0)
          throw FormatException(
              '$side row $index: ${order == 0 ? "duplicate" : "out-of-order"} key');
      }
      previous = key;
      yield (key, row);
    }
  }

  final a = checked(before, 'before').iterator,
      b = checked(after, 'after').iterator;
  var left = a.moveNext(), right = b.moveNext();
  while (left || right) {
    final order = !left
        ? 1
        : !right
            ? -1
            : compare(a.current.$1, b.current.$1);
    if (order < 0) {
      yield (
        key: a.current.$1,
        change: RowChange.removed,
        before: a.current.$2,
        after: null
      );
      left = a.moveNext();
    } else if (order > 0) {
      yield (
        key: b.current.$1,
        change: RowChange.added,
        before: null,
        after: b.current.$2
      );
      right = b.moveNext();
    } else {
      final x = a.current.$2, y = b.current.$2;
      final same = equals?.call(x, y) ?? (x == y);
      if (!same || includeUnchanged)
        yield (
          key: b.current.$1,
          change: same ? RowChange.unchanged : RowChange.changed,
          before: x,
          after: y
        );
      left = a.moveNext();
      right = b.moveNext();
    }
  }
}
