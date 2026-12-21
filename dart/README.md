# Tabular Profile

Inspect parsed CSV rows in Dart or Flutter before importing them. Find blank values, mixed numeric columns and unusual ranges. Runs locally with no runtime dependencies.

```dart
import 'dart:convert';
import 'package:tabular_profile/tabular_profile.dart';

void main() {
  final p = TableProfile(['sku', 'stock'], distinctLimit: 100);
  p.add(['001', '12']);
  p.add(['002', '']);
  p.add(['003', 'pending']);
  print(jsonEncode(p));
}
```

The stock column has one missing value and one numeric value across three records. The remaining cell is nonnumeric. Values are never rewritten. Use a CSV parser first so quoted delimiters remain in their original field.

- Pass unique, nonblank headers and rows of the same width. A width error throws FormatException before any counts change.
- Missing means null, empty or whitespace only. Numeric coverage uses finite Dart doubles, so identifiers with leading zeros can look numeric. Ranges are approximate for large integers.
- Distinct strings are exact, excluding blanks. When truncated is true the reported count is a lower bound. At most 1,000 values per column are retained by default. Set distinctLimit to zero to keep no distinct strings. The report contains headers and aggregate statistics, including numeric extrema.
- Results can be serialized at any point. Run `dart run check.dart` in the source checkout after `dart pub get`.

## Practice log example

Suppose you record minutes and exercise counts after each [backgammon](https://boardgammon.com/) session. If three sessions have minutes of 15, 20 and an empty cell, the range is 15–20 and one session is missing a duration. Fix that entry before computing an average. The same check works for a [chess](https://boardgammon.com/chess/) puzzle journal. An entry of “ten” will lower numeric coverage without counting as a blank.
