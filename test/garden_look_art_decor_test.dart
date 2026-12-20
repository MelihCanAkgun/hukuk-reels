import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_decor.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _upgradableKinds = [
  'lamp',
  'fountain',
  'catTree',
  'firePit',
  'stoneLantern',
  'birdBath',
];

const _directionalKinds = [
  'barrow',
  'sled',
  'picnic',
];

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumnDay = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _autumnNight =
    GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);

const _times = [
  _springDay,
  _summerDay,
  _autumnNight,
  _winterDay,
];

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
  test('seviyeli decor türleri: boyut, doluluk, 5 ayrı seviye, determinizm',
      () {
    for (final kind in _upgradableKinds) {
      final spec = gardenKind(kind);
      expect(spec, isNotNull, reason: kind);
      final box = lookBox(kind, 0);

      for (var v = 0; v < spec!.variants; v++) {
        // Yalnız yön 0 çizilir; yön 1 ve 2 null döner.
        expect(paintDecorLook(kind, v, 1, 1, _springDay), isNull,
            reason: '$kind dir 1 null olmalı');
        expect(paintDecorLook(kind, v, 2, 1, _springDay), isNull,
            reason: '$kind dir 2 null olmalı');

        for (final t in _times) {
          final canvases = <PixelCanvas>[];
          final sigs = <String>{};
          for (var lv = 1; lv <= kLookMaxLevel; lv++) {
            final c = paintDecorLook(kind, v, 0, lv, t);
            expect(c, isNotNull, reason: '$kind v$v lv$lv $t');
            expect((c!.width, c.height), (box.w, box.h),
                reason: '$kind v$v lv$lv boyutu lookBox ile aynı olmalı');
            expect(_opaqueCount(c), greaterThan(20),
                reason: '$kind v$v lv$lv boş olmamalı');

            // Determinizm kontrolü
            final again = paintDecorLook(kind, v, 0, lv, t)!;
            final s = _sig(c);
            expect(_sig(again), s, reason: '$kind v$v lv$lv deterministik');
            sigs.add(s);
            canvases.add(c);
          }

          // 5 seviyenin tamamı birbirinden farklı olmalı
          expect(sigs.length, kLookMaxLevel,
              reason: '$kind v$v $t 5 seviye farklı olmalı');

          // Seviye 5, seviye 1'den belirgin biçimde daha fazla opak piksele sahip
          final op1 = _opaqueCount(canvases.first);
          final op5 = _opaqueCount(canvases.last);
          expect(op5, greaterThan((op1 * 1.25).round()),
              reason:
                  '$kind v$v $t lv5 ($op5) lv1 ($op1) değerinden belirgin büyük olmalı');
        }
      }
    }
  });

  test('her seviyenin titreme maskesi yalnız yanan camları kaplar', () {
    for (var level = 1; level <= kLookMaxLevel; level++) {
      final night = paintLook('lamp', 0, 0, level, _autumnNight);
      final panes = lampGlass[level]!;
      expect(panes.length, [1, 1, 2, 3, 3][level - 1]);
      for (final pane in panes) {
        for (var y = pane.top.toInt(); y < pane.bottom; y++) {
          for (var x = pane.left.toInt(); x < pane.right; x++) {
            expect(night.pixel(x, y).r, greaterThan(.9),
                reason: 'L$level ($x,$y)');
          }
        }
      }
    }
  });

  test('lamp seviye 1 cam konumu eski (3,4) 3×4 ile ayak noktasına göre hizalı',
      () {
    // Eski 9×28'de ayak (4,27), cam (3,4) 3×4 -> yeni 15×36'da ayak (7,35), cam (6,12) 3×4.
    final night = paintDecorLook('lamp', 0, 0, 1, _autumnNight)!;
    final day = paintDecorLook('lamp', 0, 0, 1, _springDay)!;
    for (var y = 12; y < 16; y++) {
      for (var x = 6; x < 9; x++) {
        final np = night.pixel(x, y);
        final dp = day.pixel(x, y);
        // Gece parlak sarı/sıcak yanmalı, gündüz serin cam rengi olmalı
        expect(np.r, greaterThan(0.9), reason: 'lamp L1 gece cam ($x,$y)');
        expect(np, isNot(dp), reason: 'lamp L1 gece/gündüz cam farkı ($x,$y)');
      }
    }
  });

  test('yönlü decor türleri (barrow, sled, picnic): dir 0 null, dir 1 ve 2',
      () {
    for (final kind in _directionalKinds) {
      final spec = gardenKind(kind);
      expect(spec, isNotNull, reason: kind);

      for (var v = 0; v < spec!.variants; v++) {
        for (final t in _times) {
          // dir 0 null dönmeli (mevcut ön çizim kullanılır)
          expect(paintDecorLook(kind, v, 0, 1, t), isNull,
              reason: '$kind dir 0 null olmalı');

          for (final dir in const [1, 2]) {
            final box = lookBox(kind, dir);
            final c = paintDecorLook(kind, v, dir, 1, t);
            expect(c, isNotNull, reason: '$kind dir $dir $t');
            expect((c!.width, c.height), (box.w, box.h),
                reason: '$kind dir $dir boyutu lookBox ile aynı olmalı');
            expect(_opaqueCount(c), greaterThan(20),
                reason: '$kind dir $dir boş olmamalı');

            // Determinizm + seviye yoksayılır
            final again = paintDecorLook(kind, v, dir, 1, t)!;
            final lv5 = paintDecorLook(kind, v, dir, 5, t)!;
            final s = _sig(c);
            expect(_sig(again), s, reason: '$kind dir $dir deterministik');
            expect(_sig(lv5), s, reason: '$kind dir $dir seviye yoksayılmalı');
          }
        }
      }
    }
  });

  test('başka grubun türleri null döner', () {
    for (final other in const ['bench', 'catHouse', 'well', 'unknown']) {
      expect(paintDecorLook(other, 0, 0, 1, _springDay), isNull);
    }
  });

  test('PREVIEW=1: önizleme PNG sayfalarını üretir', () async {
    if (!previewEnabled) return;

    // 1) Seviyeli türler: satırlar = ilkbahar, yaz, kış(noel), gece; sütunlar = L1..L5
    for (final kind in _upgradableKinds) {
      final rows = <List<PixelCanvas>>[
        for (final t in const [
          _springDay,
          _summerDay,
          _winterDay,
          _autumnNight
        ])
          [
            for (var lv = 1; lv <= kLookMaxLevel; lv++)
              paintDecorLook(kind, 0, 0, lv, t)!,
          ],
      ];
      await writeSheet(
        'build/previews/look/decor_$kind.png',
        rows,
        scale: 5,
      );
    }

    // 2) Yönlü türler: satırlar = dir 0 (mevcut), dir 1, dir 2, dir 3 (ayna);
    //    sütunlar = ilkbahar, yaz, sonbahar, kış(noel), gece.
    for (final kind in _directionalKinds) {
      final rows = <List<PixelCanvas>>[
        for (final dir in const [0, 1, 2, 3])
          [
            for (final t in const [
              _springDay,
              _summerDay,
              _autumnDay,
              _winterDay,
              _autumnNight,
            ])
              paintLook(kind, 0, dir, 1, t),
          ],
      ];
      await writeSheet(
        'build/previews/look/decor_$kind.png',
        rows,
        scale: 5,
      );
    }
  });
}
