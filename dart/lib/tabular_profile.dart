/// Incremental profiling of parsed records without retaining entire rows.
class TableProfile {
  /// Maximum number of distinct strings kept per column.
  final int distinctLimit;
  final Map<String, _Column> _columns = {};
  int _rows = 0;

  /// Use zero to disable distinct tracking.
  TableProfile(Iterable<String> headers, {this.distinctLimit = 1000}) {
    if (distinctLimit < 0) throw ArgumentError('Negative distinctLimit');
    for (final h in headers) {
      if (h.trim().isEmpty || _columns.containsKey(h)) {
        throw ArgumentError('Expected unique, nonblank headers');
      }
      _columns[h] = _Column();
    }
    if (_columns.isEmpty) throw ArgumentError('Missing headers');
  }

  /// Number of complete records seen.
  int get rows => _rows;

  /// Add one row in header order. Incorrect widths leave the profile unchanged.
  void add(List<String?> values) {
    if (values.length != _columns.length)
      throw FormatException('Expected ${_columns.length} cells');
    int i = 0;
    for (final c in _columns.values) {
      c.add(values[i++], distinctLimit);
    }
    _rows++;
  }

  /// Return a fresh JSON-compatible report. Distinct counts exclude blanks.
  Map<String, Object> toJson() => {
        'rows': rows,
        'columns': {
          for (final e in _columns.entries)
            e.key: e.value.describe(distinctLimit)
        }
      };
}

class _Column {
  int missing = 0, numeric = 0;
  double? low, high;
  bool overflow = false;
  final distinct = <String>{};

  void add(String? value, int limit) {
    if (value == null || value.trim().isEmpty) {
      missing++;
      return;
    }
    if (limit > 0 && !overflow && !distinct.contains(value)) {
      if (distinct.length == limit) {
        overflow = true;
      } else {
        distinct.add(value);
      }
    }
    final n = double.tryParse(value);
    if (n == null || !n.isFinite) return;
    numeric++;
    if (low == null || n < low!) low = n;
    if (high == null || n > high!) high = n;
  }

  Map<String, Object?> describe(int limit) => {
        'missing': missing,
        'numeric': numeric,
        'min': low,
        'max': high,
        if (limit > 0) ...{'distinct': distinct.length, 'truncated': overflow}
      };
}
