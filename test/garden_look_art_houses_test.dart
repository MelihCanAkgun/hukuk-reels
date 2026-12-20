import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_houses.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _housesKinds = [
  'catHouse',
  'toolShed',
  'birdhouse',
  'mailbox',
  'apiary',
  'well',
  'gazebo',
];

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumnNight =
    GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);

const _times = [
  _springDay,
  _summerDay,
  _autumnNight,
  _winterDay,
];

List<int> _dirsFor(String kind) =>
    kFacingSides.containsKey(kind) ? const [0, 1, 2] : const [0];

String _sig(PixelCanvas c) {
  final b = StringBuffer();
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      b.write(c.pixel(x, y).toARGB32().toRadixString(16));
      b.write(',');
    }
  }
  return b.toString();
}

int _opaqueCount(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if ((c.pixel(x, y).a * 255).round() == 255) n++;
    }
  }
  return n;
}

void main() {
  test('paintHousesLook yalnız kendi türlerini çizer', () {
    expect(paintHousesLook('bench', 0, 0, 1, _springDay), isNull);
    expect(paintHousesLook('lamp', 0, 0, 3, _springDay), isNull);
    expect(paintHousesLook('unknown', 0, 0, 1, _springDay), isNull);
  });

  test('boyut, doluluk, determinizm ve 1..5 seviye gelişimi', () {
    for (final kind in _housesKinds) {
      final spec = gardenKind(kind);
      expect(spec, isNotNull, reason: kind);

      for (final dir in _dirsFor(kind)) {
        final box = lookBox(kind, dir);
        for (var v = 0; v < spec!.variants; v++) {
          for (final t in _times) {
            final canvases = <int, PixelCanvas>{};
            final sigs = <String>{};

            for (var lv = 1; lv <= kLookMaxLevel; lv++) {
              final c = paintHousesLook(kind, v, dir, lv, t);
              expect(c, isNotNull, reason: '$kind v$v d$dir lv$lv');
              expect((c!.width, c.height), (box.w, box.h),
                  reason:
                      '$kind v$v d$dir lv$lv boyut lookBox ile aynı olmalı');
              final op = _opaqueCount(c);
              expect(op, greaterThan(20),
                  reason: '$kind v$v d$dir lv$lv boş olmamalı');

              // Determinizm kontrolü.
              final again = paintHousesLook(kind, v, dir, lv, t)!;
              expect(_sig(again), _sig(c),
                  reason: '$kind v$v d$dir lv$lv deterministik olmalı');

              sigs.add(_sig(c));
              canvases[lv] = c;
            }

            expect(sigs.length, kLookMaxLevel,
                reason: '$kind v$v d$dir 5 seviyenin hepsi farklı olmalı');

            final op1 = _opaqueCount(canvases[1]!);
            final op5 = _opaqueCount(canvases[5]!);
            expect(op5, greaterThan((op1 * 1.15).round()),
                reason:
                    '$kind v$v d$dir lv5 ($op5) lv1 ($op1) değerinden belirgin fazla opak piksele sahip olmalı');
          }
        }
      }
    }
  });

  test('yönler, varyantlar, mevsim ve gece görünümleri farklıdır', () {
    for (final kind in _housesKinds) {
      final spec = gardenKind(kind)!;

      // Yön farkı.
      final dirs = _dirsFor(kind);
      if (dirs.length > 1) {
        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          final s0 = _sig(paintHousesLook(kind, 0, 0, lv, _summerDay)!);
          final s1 = _sig(paintHousesLook(kind, 0, 1, lv, _summerDay)!);
          final s2 = _sig(paintHousesLook(kind, 0, 2, lv, _summerDay)!);
          expect({s0, s1, s2}.length, 3,
              reason: '$kind lv$lv 0/1/2 yönleri birbirinden farklı olmalı');
        }
      }

      // Varyant farkı (birdhouse).
      if (spec.variants > 1) {
        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          final v0 = _sig(paintHousesLook(kind, 0, 0, lv, _summerDay)!);
          final v1 = _sig(paintHousesLook(kind, 1, 0, lv, _summerDay)!);
          expect(v1, isNot(v0),
              reason: '$kind lv$lv varyantları farklı olmalı');
        }
      }

      // Kış ve gece farkı.
      final sum5 = _sig(paintHousesLook(kind, 0, 0, 5, _summerDay)!);
      final win5 = _sig(paintHousesLook(kind, 0, 0, 5, _winterDay)!);
      final ngt5 = _sig(paintHousesLook(kind, 0, 0, 5, _autumnNight)!);
      expect(win5, isNot(sum5), reason: '$kind kışın yazdan farklı olmalı');
      expect(ngt5, isNot(sum5), reason: '$kind gece gündüzden farklı olmalı');
    }
  });

  test('catHouse ön kapısı kedi göz koordinatlarını (15,31) ve (19,31) kapsar',
      () {
    for (var lv = 1; lv <= kLookMaxLevel; lv++) {
      final c = paintHousesLook('catHouse', 0, 0, lv, _summerDay)!;
      for (final x in const [15, 19]) {
        final p = c.pixel(x, 31);
        expect((p.a * 255).round(), 255, reason: 'lv$lv ($x,31) opak olmalı');
        // Koyu kapı boşluğu (parlak değil).
        final lum = p.r * 0.3 + p.g * 0.6 + p.b * 0.1;
        expect(lum, lessThan(0.25),
            reason: 'lv$lv ($x,31) koyu kapı içi olmalı (lum=$lum)');
      }
    }
  });

  test('PREVIEW=1: her tür için önizleme PNG sayfaları', () async {
    if (!previewEnabled) return;

    for (final kind in _housesKinds) {
      final spec = gardenKind(kind)!;
      final dirs = _dirsFor(kind);
      final rows = <List<PixelCanvas>>[];

      // Her yön için yaz-gündüz satırı (sütunlar = seviye 1..5).
      for (final d in dirs) {
        rows.add([
          for (var lv = 1; lv <= kLookMaxLevel; lv++)
            paintHousesLook(kind, 0, d, lv, _summerDay)!,
        ]);
      }
      // Varyantlı türlerde (birdhouse) ikinci varyantın ön satırı.
      if (spec.variants > 1) {
        rows.add([
          for (var lv = 1; lv <= kLookMaxLevel; lv++)
            paintHousesLook(kind, 1, 0, lv, _summerDay)!,
        ]);
      }
      // Kış satırı (ön görünüm).
      rows.add([
        for (var lv = 1; lv <= kLookMaxLevel; lv++)
          paintHousesLook(kind, 0, 0, lv, _winterDay)!,
      ]);
      // Gece satırı (ön görünüm, karanlık zeminle parlamayı netleştirmek için).
      rows.add([
        for (var lv = 1; lv <= kLookMaxLevel; lv++)
          paintHousesLook(kind, 0, 0, lv, _autumnNight)!,
      ]);

      await writeSheet(
        'build/previews/look/houses_$kind.png',
        rows,
        scale: 5,
        bg: const Color(0xFF6B9E5A),
      );
    }
  });
}
