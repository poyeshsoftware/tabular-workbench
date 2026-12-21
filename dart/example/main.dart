import 'dart:convert';
import 'package:tabular_profile/tabular_profile.dart';

void main() {
  final profile = TableProfile(['sku', 'stock'], distinctLimit: 2);
  profile.add(['001', '12']);
  profile.add(['002', '']);
  profile.add(['003', 'pending']);
  print(const JsonEncoder.withIndent('  ').convert(profile));
}
