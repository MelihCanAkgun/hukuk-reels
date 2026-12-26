// Süslerin yan ve arka görünümleri: kutu ölçüsü, dört yönün ayrılığı ve
// (istenirse) göz denetimi için büyütülmüş resimler:
//   flutter test test/garden_side_decor_test.dart --dart-define=PREVIEW=1
//     --dart-define=OUT=/geçici/klasör --dart-define=KINDS=lamp,well
import 'dart:ui';

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_side_decor.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:flutter_test/flutter_test.dart';

import 'preview_sheet.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/side_decor');
const _only = String.fromEnvironment('KINDS');
const _scale = int.fromEnvironment('SCALE', defaultValue: 6);
const _mode = String.fromEnvironment('MODE', defaultValue: 'levels');

const _summer = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _spring = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _autumn = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);
const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);
const _xmasNight = GardenTime(GardenSeason.winter, GardenPhase.night, true, .5);

const _allTimes = [_spring, _summer, _autumn, _winter, _night, _xmasNight];

const _kinds = [
  'lamp', 'snowman', 'well', 'gardenArch', 'gazebo', 'fountain', //
  'signpost', 'barrel', 'crates', 'haystack', 'scarecrow', 'woodpile',
  'catTree', 'catBed', 'foodBowl', 'gnome', 'flamingo', 'birdBath',
  'sundial', 'stoneLantern', 'catStatue', 'pinwheel', 'birdFeeder',
  'firePit', 'bunting', 'snowCat', 'jackLantern', 'parasol', 'kiddiePool',
];

int _levels(String kind) => kTieredKinds.contains(kind) ? kLookMaxLevel : 1;

/// İki resmin ayrı düşen piksel sayısı (boyutu farklıysa hepsi).
int _diff(PixelCanvas a, PixelCanvas b) {
  if (a.width != b.width || a.height != b.height) return a.width * a.height;
  var n = 0;
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (a.pixel(x, y) != b.pixel(x, y)) n++;
    }
  }
  return n;
}

PixelCanvas _mirror(PixelCanvas src) {
  final out = PixelCanvas(src.width, src.height);
  for (var y = 0; y < src.height; y++) {
    for (var x = 0; x < src.width; x++) {
      final p = src.pixel(x, y);
      if (p.a > 0) {
        out.fillRect(Rect.fromLTWH(src.width - 1.0 - x, y.toDouble(), 1, 1), p);
      }
    }
  }
  return out;
}

void main() {
  test('süslerin hepsi dört yöne döner', () {
    expect(kDecorSides.keys.toSet(), _kinds.toSet());
    for (final kind in _kinds) {
      expect(facingCycle(kind), [0, 1, 2, 3], reason: kind);
    }
  });

  test('yan ve arka resim kutusunu doldurur, taşmaz', () {
    for (final kind in _kinds) {
      for (final dir in const [1, 2]) {
        final box = lookBox(kind, dir);
        for (var lv = 1; lv <= _levels(kind); lv++) {
          for (var v = 0; v < gardenKind(kind)!.variants; v++) {
            for (final t in _allTimes) {
              final c = paintDecorSide(kind, v, dir, lv, t)!;
              final why = '$kind#$v sv$lv yön$dir';
              expect((c.width, c.height), (box.w, box.h), reason: why);
              // Eşya yere basar: son iki satırda çizim var.
              var foot = 0;
              for (var x = 0; x < c.width; x++) {
                if (c.pixel(x, c.height - 1).a > 0) foot++;
                if (c.pixel(x, c.height - 2).a > 0) foot++;
              }
              expect(foot, greaterThan(0), reason: '$why havada');
            }
          }
        }
      }
    }
  });

  test('dört yön ayrı çizimdir, ayna ya da renk oyunu değil', () {
    for (final kind in _kinds) {
      for (var lv = 1; lv <= _levels(kind); lv++) {
        for (var v = 0; v < gardenKind(kind)!.variants; v++) {
          for (final t in _allTimes) {
            final d = [
              for (var dir = 0; dir < 4; dir++) paintLook(kind, v, dir, lv, t)
            ];
            for (var a = 0; a < 4; a++) {
              for (var b = a + 1; b < 4; b++) {
                expect(_diff(d[a], d[b]), greaterThan(5),
                    reason: '$kind#$v sv$lv yön $a ile $b aynı');
              }
            }
            expect(_diff(_mirror(d[0]), d[2]), greaterThan(5),
                reason: '$kind#$v sv$lv arka, önün aynası');
            expect(_diff(_mirror(d[0]), d[1]), greaterThan(5),
                reason: '$kind#$v sv$lv yan, önün aynası');
          }
        }
      }
    }
  });

  test('her seviyenin yanı ve arkası ötekilerden ayrı', () {
    for (final kind in _kinds.where(kTieredKinds.contains)) {
      for (final dir in const [1, 2]) {
        final c = [
          for (var lv = 1; lv <= kLookMaxLevel; lv++)
            paintLook(kind, 0, dir, lv, _summer)
        ];
        for (var i = 1; i < c.length; i++) {
          expect(_diff(c[i - 1], c[i]), greaterThan(5),
              reason: '$kind yön$dir sv$i ile ${i + 1} aynı');
        }
      }
    }
  });

  test('lamba camları gece yanan piksellerin üstündedir', () {
    for (final MapEntry(key: dir, value: levels) in lampSideGlass.entries) {
      for (final MapEntry(key: lv, value: rects) in levels.entries) {
        final day = paintLook('lamp', 0, dir, lv, _summer);
        final night = paintLook('lamp', 0, dir, lv, _night);
        for (final r in rects) {
          for (var y = r.top.toInt(); y < r.bottom; y++) {
            for (var x = r.left.toInt(); x < r.right; x++) {
              final c = night.pixel(x, y);
              expect(c.r, greaterThan(.85), reason: 'yön$dir sv$lv ($x,$y)');
              expect(c, isNot(day.pixel(x, y)));
            }
          }
        }
      }
    }
  });

  test('Önizleme', () async {
    for (final kind in _only.split(',').where((k) => k.isNotEmpty)) {
      final rows = <List<PixelCanvas>>[];
      final levels = kTieredKinds.contains(kind) ? 5 : 1;
      if (_mode == 'levels') {
        for (var lv = 1; lv <= levels; lv++) {
          for (var v = 0; v < gardenKind(kind)!.variants; v++) {
            rows.add([
              for (final t in [_summer, if (levels == 1) _winter])
                for (final d in const [0, 1, 2, 3]) paintLook(kind, v, d, lv, t)
            ]);
          }
        }
      } else {
        for (var lv = 1; lv <= levels; lv++) {
          rows.add([
            for (final t in [_spring, _autumn, _winter, _night, _xmasNight])
              for (final d in const [1, 2]) paintLook(kind, 0, d, lv, t)
          ]);
        }
      }
      await writeSheet('$_out/${kind}_$_mode.png', rows, scale: _scale);
    }
  }, skip: !previewEnabled);
}
