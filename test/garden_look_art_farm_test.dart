import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_decor.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_farm.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_houses.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _farmKinds = [
  'cropPlot',
  'chickenCoop',
  'barn',
  'stoneOven',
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
  test('kFarmLookKinds sabitleri ve diğer türlere null dönüşü', () {
    expect(kFarmLookKinds, {'cropPlot', 'chickenCoop', 'barn', 'stoneOven'});
    for (final other in const ['bench', 'catHouse', 'lamp', 'windmill', 'x']) {
      expect(paintFarmLook(other, 0, 0, 1, _springDay), isNull, reason: other);
    }
  });

  test('paintFarmLook: boyut, doluluk, determinizm ve 1..5 seviye gelişimi',
      () {
    for (final kind in _farmKinds) {
      final spec = kShopOnlyKinds[kind];
      expect(spec, isNotNull, reason: kind);
      final box = lookBox(kind, 0);
      final (top, side) = kTierHeadroom[kind]!;
      expect(box.w, spec!.w + 2 * side, reason: '$kind width');
      expect(box.h, spec.h + top, reason: '$kind height');

      for (final t in _times) {
        final canvases = <int, PixelCanvas>{};
        final sigs = <String>{};

        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          final c = paintFarmLook(kind, 0, 0, lv, t);
          expect(c, isNotNull, reason: '$kind lv$lv $t');
          expect((c!.width, c.height), (box.w, box.h),
              reason: '$kind lv$lv boyutu lookBox ile aynı olmalı');
          final op = _opaqueCount(c);
          expect(op, greaterThan(40), reason: '$kind lv$lv boş olmamalı');

          // Determinizm
          final again = paintFarmLook(kind, 0, 0, lv, t)!;
          final s = _sig(c);
          expect(_sig(again), s, reason: '$kind lv$lv deterministik olmalı');

          sigs.add(s);
          canvases[lv] = c;
        }

        // 5 seviyenin hepsi farklı olmalı
        expect(sigs.length, kLookMaxLevel,
            reason: '$kind $t 5 seviye farklı olmalı');

        // Seviye 5, seviye 1'den belirgin fazla opak piksele sahip olmalı
        final op1 = _opaqueCount(canvases[1]!);
        final op5 = _opaqueCount(canvases[5]!);
        // Tarla parselleri yan yana birleşsin diye her seviyede aynı boydadır.
        final grow = kind == 'cropPlot' ? 1.0 : 1.25;
        expect(op5, greaterThan((op1 * grow).round()),
            reason:
                '$kind $t lv5 ($op5) lv1 ($op1) değerinden belirgin fazla opak piksele sahip olmalı');
      }
    }
  });

  test('seviye 1 temel kutu içinde kalır ve paintFarmBase ile örtüşür', () {
    // Tarlanın kenarı kasten taşar: toprak çimene dağılarak biter.
    for (final kind in _farmKinds.where((k) => k != 'cropPlot')) {
      final spec = kShopOnlyKinds[kind]!;
      final (top, side) = kTierHeadroom[kind]!;
      for (final t in _times) {
        final lv1 = paintFarmLook(kind, 0, 0, 1, t)!;
        // Seviye 1 başlık/yan payına taşmamalı.
        for (var y = 0; y < lv1.height; y++) {
          for (var x = 0; x < lv1.width; x++) {
            final inBase =
                x >= side && x < side + spec.w && y >= top && y < top + spec.h;
            if (!inBase) {
              expect(lv1.pixel(x, y).a, 0,
                  reason: '$kind L1 ($x,$y) temel kutu dışına taşmamalı');
            }
          }
        }

        final base = paintFarmBase(kind, t);
        expect((base.width, base.height), (spec.w, spec.h),
            reason: '$kind paintFarmBase temel boyutta olmalı');
        expect(_opaqueCount(base), _opaqueCount(lv1),
            reason: '$kind paintFarmBase L1 ile aynı pikselleri taşımalı');
        expect(_sig(paintFarmBase(kind, t)), _sig(base),
            reason: '$kind paintFarmBase deterministik olmalı');
      }
    }
  });

  test('mevsim (kış) ve gece görünümleri gündüzden farklıdır', () {
    for (final kind in _farmKinds) {
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final sum = _sig(paintFarmLook(kind, 0, 0, lv, _summerDay)!);
        final win = _sig(paintFarmLook(kind, 0, 0, lv, _winterDay)!);
        final ngt = _sig(paintFarmLook(kind, 0, 0, lv, _autumnNight)!);
        expect(win, isNot(sum), reason: '$kind L$lv kış yazdan farklı olmalı');
        expect(ngt, isNot(sum),
            reason: '$kind L$lv gece gündüzden farklı olmalı');
      }
    }
  });

  test('PREVIEW=1: çiftlik yapıları önizleme PNG sayfaları', () async {
    if (!previewEnabled) return;

    // Her yapı için satırlar: ilkbahar-gündüz, yaz-gündüz, kış-gündüz, sonbahar-gece;
    // sütunlar: L1..L5.
    for (final kind in _farmKinds) {
      final rows = <List<PixelCanvas>>[
        for (final t in const [
          _springDay,
          _summerDay,
          _winterDay,
          _autumnNight,
        ])
          [
            for (var lv = 1; lv <= kLookMaxLevel; lv++)
              paintFarmLook(kind, 0, 0, lv, t)!,
          ],
      ];
      await writeSheet(
        'build/previews/farm/$kind.png',
        rows,
        scale: 5,
        bg: const Color(0xFF6B9E5A),
      );
    }

    // Market küçük resimleri (paintFarmBase): 4 yapı × 4 zaman.
    await writeSheet(
      'build/previews/farm/farm_base.png',
      [
        for (final t in const [
          _springDay,
          _summerDay,
          _winterDay,
          _autumnNight,
        ])
          [for (final kind in _farmKinds) paintFarmBase(kind, t)],
      ],
      scale: 5,
      bg: const Color(0xFF6B9E5A),
    );

    // Yan yana karşılaştırma (mevcut bahçe yapılarıyla stil uyumu).
    await writeSheet(
      'build/previews/farm/compare_with_existing.png',
      [
        [
          paintHousesLook('toolShed', 0, 0, 1, _summerDay)!,
          paintHousesLook('catHouse', 0, 0, 1, _summerDay)!,
          paintDecorLook('firePit', 0, 0, 1, _summerDay)!,
          paintFarmLook('cropPlot', 0, 0, 1, _summerDay)!,
          paintFarmLook('chickenCoop', 0, 0, 1, _summerDay)!,
          paintFarmLook('barn', 0, 0, 1, _summerDay)!,
          paintFarmLook('stoneOven', 0, 0, 1, _summerDay)!,
        ],
        [
          paintHousesLook('toolShed', 0, 0, 5, _summerDay)!,
          paintHousesLook('catHouse', 0, 0, 5, _summerDay)!,
          paintDecorLook('firePit', 0, 0, 5, _summerDay)!,
          paintFarmLook('cropPlot', 0, 0, 5, _summerDay)!,
          paintFarmLook('chickenCoop', 0, 0, 5, _summerDay)!,
          paintFarmLook('barn', 0, 0, 5, _summerDay)!,
          paintFarmLook('stoneOven', 0, 0, 5, _summerDay)!,
        ],
        [
          paintHousesLook('toolShed', 0, 0, 5, _autumnNight)!,
          paintHousesLook('catHouse', 0, 0, 5, _autumnNight)!,
          paintDecorLook('firePit', 0, 0, 5, _autumnNight)!,
          paintFarmLook('cropPlot', 0, 0, 5, _autumnNight)!,
          paintFarmLook('chickenCoop', 0, 0, 5, _autumnNight)!,
          paintFarmLook('barn', 0, 0, 5, _autumnNight)!,
          paintFarmLook('stoneOven', 0, 0, 5, _autumnNight)!,
        ],
      ],
      scale: 4,
      bg: const Color(0xFF6B9E5A),
    );
  });
}
