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
