// Sunucunun köy eşyası tablosu (backend/src/village.js) istemcideki köyle
// aynı olmalı: /shop/adopt yalnız gerçekten köyde olan eşyayı, köydeki türü
// ve çeşidiyle sahiplendirir (uydurma kimlikle bedava eşya üretilemez).
//
// Köy değişince tabloyu yeniden üret:
//   UPDATE_VILLAGE=1 flutter test test/village_parity_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_village.dart';

String villageJs() {
  final m = <String, (String, int)>{};
  // Yatak sayısı tarla sırasını değiştirir; olası tüm köylerin birleşimi.
  for (var beds = 6; beds <= 120; beds += 3) {
    for (final it in buildVillage(beds: beds).items) {
      final prev = m[it.uid];
      if (prev != null && prev != (it.kind, it.variant)) {
        throw StateError('${it.uid}: köyler arasında tür/çeşit farklı');
      }
      m[it.uid] = (it.kind, it.variant);
    }
  }
  final keys = m.keys.toList()..sort();
  final b = StringBuffer()
    ..writeln('// ÜRETİLDİ: UPDATE_VILLAGE=1 flutter test '
        'test/village_parity_test.dart')
    ..writeln('// Köyle gelen eşyalar: kimlik -> [tür, çeşit].')
    ..writeln('export const VILLAGE_ITEMS = {');
  for (final k in keys) {
    final (kind, variant) = m[k]!;
    b.writeln("  '$k': ['$kind', $variant],");
  }
  b.writeln('};');
  return b.toString();
}

void main() {
  test('backend/src/village.js köyle aynı', () {
    final want = villageJs();
    final f = File('backend/src/village.js');
    if (Platform.environment['UPDATE_VILLAGE'] == '1') f.writeAsStringSync(want);
    expect(f.readAsStringSync(), want,
        reason: 'Köy değişti: UPDATE_VILLAGE=1 ile tabloyu yeniden üret.');
  });
}
