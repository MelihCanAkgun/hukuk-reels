// Köy-arazi ve arazi-arazi sınırlarının yumuşaklığı (garden_land_blend.dart).
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

import 'preview_sheet.dart';

const times = {
  'ilkbahar': GardenTime(GardenSeason.spring, GardenPhase.day, false, .5),
  'yaz': GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
  'sonbahar': GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5),
  'kis': GardenTime(GardenSeason.winter, GardenPhase.day, false, .5),
  'gece': GardenTime(GardenSeason.summer, GardenPhase.night, false, .5),
};

/// Bu değişiklikten önce 464 sınırı 1,7-3,6, 160 sınırı 1,6-1,7 idi.
const kSeam = 1.5;

final all = {for (final l in kGardenLands) l.id};
final sets = {
  'yok': <String>{},
  'kismi': {
    for (final (i, l) in kGardenLands.indexed)
      if (i.isEven) l.id
  },
  'hepsi': all,
};

Future<void> png(PixelCanvas c, String path) async {
  final img = await c.toImage();
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

/// Sınırın belirginliği: sınırı aşan komşu piksel farkının ortalaması, arazi
/// içindeki sıradan sütunların (ya da satırların) ortancasına bölünür. 1:
/// sınır sıradan bir sütundan ayırt edilmez; düz bir dikişte belirgin artar.
double seam(PixelCanvas c, int oy, int at, int from, int to,
    {required bool vertical}) {
  double step(int n) {
    var sum = 0.0;
    for (var s = from; s < to; s++) {
      final a = vertical ? c.pixel(n - 1, oy + s) : c.pixel(s, oy + n - 1);
      final b = vertical ? c.pixel(n, oy + s) : c.pixel(s, oy + n);
      sum += (a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs();
    }
    return sum / (to - from);
  }

  final usual = [
    for (var d = 24; d <= 72; d += 6) ...[
      step(at + d),
      if (at - d >= (vertical ? kLandBaseW : 0)) step(at - d)
    ]
  ]..sort();
  return step(at) / usual[usual.length ~/ 2];
}

void main() {
  test('hiçbir mevsim ve sahiplikte sınırda dikiş yok', () {
    final worst = <String, double>{};
    // 2^6 sahiplik birleşiminin hepsi: B sütunu yalnız komşusu alınınca.
    final combos = <Set<String>>[
      for (var m = 0; m < 64; m++)
        {
          for (final (i, l) in kGardenLands.indexed)
            if (m >> i & 1 == 1) l.id
        }
    ].where((s) => s.every((id) {
          final need = kGardenLandById[id]!.needs;
          return need == null || s.contains(need);
        }));
    expect(combos.length, 27);
    for (final t in times.entries) {
      for (final owned in combos) {
        final l = GardenLayout(18, owned: owned);
        final c = paintGardenBackground(l, t.value);
        final vh = l.village.h;
        for (final (at, from, to, vertical) in [
          (kLandBaseW, 8, vh - 8, true),
          (kLandBaseW + kLandColW, 8, vh - 8, true),
          (kLandRow1, kLandBaseW + 8, kLandWorldW - 8, false),
          (kLandRow2, kLandBaseW + 8, kLandWorldW - 8, false),
        ]) {
          final v = seam(c, l.ground, at, from, to, vertical: vertical);
          final key = '${t.key} $at';
          worst[key] = max(worst[key] ?? 0, v);
          expect(v, lessThan(kSeam), reason: '${t.key} $owned $at');
        }
      }
    }
    if (previewEnabled) {
      // ignore: avoid_print
      worst.forEach((k, v) => print('$k: ${v.toStringAsFixed(2)}'));
    }
  });

  test('aynı girdi aynı arka planı verir', () {
    List<int> bake() {
      final c = paintGardenBackground(
          GardenLayout(18, owned: sets['kismi']!), times['sonbahar']!);
      return [
        for (var y = 0; y < c.height; y++)
          for (var x = 380; x < c.width; x++) c.pixel(x, y).toARGB32()
      ];
    }

    expect(bake(), bake());
  });

  test('kilitli arazi alınmış olandan ayırt edilir', () {
    final t = times['yaz']!;
    final open = paintGardenBackground(GardenLayout(18, owned: all), t);
    final l = GardenLayout(18);
    final shut = paintGardenBackground(l, t);
    for (final land in kGardenLands) {
      final r = land.rect(l.village.h);
      var diff = 0;
      for (var y = r.top; y < r.bottom; y++) {
        for (var x = r.left; x < r.right; x++) {
          if (open.pixel(x, l.ground + y) != shut.pixel(x, l.ground + y)) {
            diff++;
          }
        }
      }
      expect(diff / (r.width * r.height), greaterThan(.08), reason: land.id);
    }
  });

  if (previewEnabled) {
    test('önizleme', () async {
      const tag = String.fromEnvironment('TAG', defaultValue: 'yeni');
      for (final t in times.entries) {
        for (final o in sets.entries) {
          await png(
              paintGardenBackground(GardenLayout(18, owned: o.value), t.value),
              'build/previews/arazi/$tag/${t.key}_${o.key}.png');
        }
      }
    });
    test('süre', () {
      for (var tur = 0; tur < 3; tur++) {
        final w = Stopwatch()..start();
        for (var i = 0; i < 4; i++) {
          for (final t in times.values) {
            paintGardenBackground(GardenLayout(18, owned: sets['kismi']!), t);
          }
        }
        // ignore: avoid_print
        print('süre ${w.elapsedMilliseconds / 20} ms');
      }
    });
  }
}
