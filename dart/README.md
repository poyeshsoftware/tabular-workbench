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

## Read the report before choosing a type

For the stock example, the profile contains the following information.

| Field | Stock value | Interpretation |
|---|---:|---|
| rows | 3 | All three records had the expected number of cells |
| missing | 1 | One value was empty |
| numeric | 1 | One value was a finite number |
| min and max | 12 | Only numeric values contribute to the range |
| distinct | 2 | Both 12 and pending are present |
| truncated | false | The distinct count is exact |

A column with no numeric entries has null for both endpoints. To count values that were present but could not be parsed as finite numbers, subtract missing and numeric from the total record count. The following helper works with any column in a completed profile.

```dart
int nonNumeric(TableProfile profile, String name) {
  final columns = profile.toJson()['columns'] as Map;
  final stats = columns[name] as Map;
  return profile.rows - (stats['missing'] as int) - (stats['numeric'] as int);
}
```

## Large and sensitive inputs

Create one profile per file and call add as each parsed row arrives. For a long import, show a snapshot every few thousand rows. An earlier snapshot is independent of subsequent updates.

For identifiers, the strings 01 and 1 are distinct even though both have a numeric value of one. A limit of 100 stores up to 100 distinct nonblank strings per column. Seeing a 101st unique value changes truncated to true. At that point the exact cardinality is unknown. Set distinctLimit to zero when the values should never be retained for this purpose. The result then omits both distinct and truncated. Review the numeric ranges and column names before sharing a report.
