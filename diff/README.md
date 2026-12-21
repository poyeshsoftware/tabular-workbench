# Sorted Row Diff

Find what changed between two snapshots without building a map of every row.
Give the library two iterables in the same key order. It walks both once and
yields one event per affected key. There are no runtime dependencies.

## Compare inventory exports

Keep SKU codes as strings so leading zeros survive. Here the stock count
changed for 001, 002 left the catalog and 003 appeared. The unchanged 005
does not enter the report.

```dart
import 'package:sorted_row_diff/sorted_row_diff.dart';

void main() {
  final yesterday = [('001', 8), ('002', 4), ('005', 7)];
  final today = [('001', 6), ('003', 9), ('005', 7)];
  for (final event in diffSortedRows(yesterday, today,
      keyOf: (r) => r.$1, compare: (a, b) => a.compareTo(b))) {
    print(
        '${event.key} ${event.change.name} ${event.before?.$2} -> ${event.after?.$2}');
  }
}
```

```text
001 changed 8 -> 6
002 removed 4 -> null
003 added null -> 9
```

## Choose the key and equality rule

Use a stable identifier shared by both snapshots. For example, to reconcile
two [backgammon](https://boardgammon.com/) tournament standings exports,
use the player ID as the key. Sorting by rank instead would make two players
swapping places look like replacements. Compare wins and losses if display
name edits should stay out of the report.

Dart records compare their fields by value. Lists and maps usually compare
by identity, so supply an equality function for parsed CSV rows. For
a player ID, wins, losses and display name in columns 0 through 3, use
`keyOf: (row) => row[0]` and
`equals: (a, b) => a[1] == b[1] && a[2] == b[2]`.
Validate column counts before calling the comparator.

## Ordering and failure behavior

- Use the same comparator for sorting and comparison. String order puts
  "10" before "2". Parse numeric IDs first if the export uses numeric order.
- Comparator equality defines a matching key. Two matching keys on the same
  side throw a FormatException with the input side and one-based row number.
  Aggregate repeated transactions first or choose a composite key.
- Set `includeUnchanged: true` to audit every key. Additions have a null
  before value and removals have a null after value.
- Validation is lazy. A short preview cannot detect errors later in the file.
  Stage writes in a transaction and commit only after exhausting the result.

## Resource use

For n old and m new rows, the merge takes O(n + m) steps and constant
extra space when comparisons cost constant time. Sorting, reading CSV,
and collecting results into a list have separate costs. This API accepts
synchronous iterables. It does not parse CSV or consume asynchronous streams.
Use immutable rows because the results retain references to the inputs.

Run `dart run example/example.dart` for the inventory report or
`dart run test/check.dart` for the dependency-free checks.
