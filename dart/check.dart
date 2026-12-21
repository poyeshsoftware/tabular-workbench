import 'package:tabular_profile/tabular_profile.dart';

void main() {
  final p = TableProfile(['x'], distinctLimit: 2);
  for (final s in ['01', '1', '1', 'NaN', 'Infinity', '-2', null, ' ']) {
    p.add([s]);
  }
  try {
    p.add([]);
    throw StateError('bad width');
  } on FormatException {}
  final x = (p.toJson()['columns'] as Map)['x'] as Map;
  if (p.rows != 8 ||
      x['missing'] != 2 ||
      x['numeric'] != 4 ||
      x['min'] != -2 ||
      x['max'] != 1 ||
      x['distinct'] != 2 ||
      x['truncated'] != true) throw StateError('bad profile');
  final q = TableProfile(['id'], distinctLimit: 0)..add(['1']);
  if ((q.toJson()['columns'] as Map)['id'].containsKey('distinct'))
    throw StateError('tracking enabled');
  try {
    TableProfile(['id', 'id']);
    throw StateError('duplicate');
  } on ArgumentError {}
}
