import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/farm/farm_crops_art.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_ranch.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _spring = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summer = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumn = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);
const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);
const _times = [_spring, _summer, _autumn, _winter, _night];
const _lawn = ui.Color(0xFF5FAE3E);

String _sig(PixelCanvas c) => [
      for (var y = 0; y < c.height; y++)
        for (var x = 0; x < c.width; x++) c.pixel(x, y).toARGB32()
    ].join(',');

int _opaque(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

/// Sprite'ları (ve meyveleri) [scale] kat büyütüp PNG yazar.
Future<void> _scene(
    String name,
    int w,
    int h,
    int scale,
    ui.Color bg,
    void Function(ui.Canvas c, void Function(PixelCanvas, num, num) put)
        draw) async {
  final sprites = <(PixelCanvas, num, num)>[];
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)..scale(scale.toDouble());
  c.drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = bg);
  draw(c, (s, x, y) {
    sprites.add((s, x, y));
    c.drawImage(s.toImageSync(), ui.Offset(x.toDouble(), y.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.none);
  });
  final img = await rec.endRecording().toImage(w * scale, h * scale);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File('build/previews/ciftlik/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

Future<PixelCanvas> _fruit(String kind, int lv, double p) async {
  final b = lookBox(kind, 0);
  final rec = ui.PictureRecorder();
  paintFruitOverlay(ui.Canvas(rec), kind,
      x: b.ax.toDouble(), y: b.ay.toDouble(), level: lv, progress: p);
  final img = await rec.endRecording().toImage(b.w, b.h);
  final d = (await img.toByteData())!;
  final out = PixelCanvas(b.w, b.h);
  for (var y = 0; y < b.h; y++) {
    for (var x = 0; x < b.w; x++) {
      final i = (y * b.w + x) * 4;
      out.fillRect(
          ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          ui.Color.fromARGB(d.getUint8(i + 3), d.getUint8(i), d.getUint8(i + 1),
              d.getUint8(i + 2)));
    }
  }
  return out;
}

void main() {
  test('boyut, determinizm; seviye, mevsim ve gece ayrımı', () {
    expect(paintRanchLook('barn', 0, 0, 1, _summer), isNull);
    for (final kind in kRanchKinds) {
      final box = lookBox(kind, 0);
      for (final t in _times) {
        final sigs = <String>{};
        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          final c = paintRanchLook(kind, 0, 0, lv, t)!;
          expect((c.width, c.height), (box.w, box.h), reason: '$kind $lv');
          expect(_sig(paintRanchLook(kind, 0, 0, lv, t)!), _sig(c));
          sigs.add(_sig(c));
        }
        expect(sigs.length, kLookMaxLevel, reason: '$kind $t');
      }
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        expect({
          for (final t in _times) _sig(paintRanchLook(kind, 0, 0, lv, t)!)
        }, hasLength(_times.length), reason: '$kind $lv');
      }
      expect(_opaque(paintRanchLook(kind, 0, 0, 5, _summer)!),
          greaterThan(_opaque(paintRanchLook(kind, 0, 0, 1, _summer)!)));
    }
  });

  test('1. seviye temel kutuya sığar', () {
    for (final kind in kRanchKinds) {
      final k = kShopOnlyKinds[kind]!;
      for (final t in _times) {
        final base = paintRanchBase(kind, t);
        expect((base.width, base.height), (k.w, k.h));
        expect(_opaque(base), _opaque(paintRanchLook(kind, 0, 0, 1, t)!),
            reason: '$kind $t');
      }
    }
  });

  test('ağıl içi ayak izinde, simetrik ve çizimde zemin olarak dolu', () {
    for (final kind in const ['cowShed', 'sheepPen']) {
      final k = kShopOnlyKinds[kind]!;
      final box = lookBox(kind, 0);
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final a = penArea(kind, lv);
        expect(a.left, -a.right);
        expect(a.right, lessThanOrEqualTo(k.fw / 2));
        expect(a.top, greaterThanOrEqualTo(-k.fh.toDouble()));
        expect(a.bottom, lessThanOrEqualTo(0));
        final c = paintRanchLook(kind, 0, 0, lv, _summer)!;
        for (var y = a.top; y < a.bottom; y++) {
          for (var x = a.left; x < a.right; x++) {
            expect(c.pixel(box.ax + x.toInt(), box.ay + y.toInt()).a, 1.0);
          }
        }
      }
    }
  });

  test('meyveler tacın üstünde (aynada da), aşamalar farklı', () async {
    for (final kind in const ['appleTree', 'berryBush']) {
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        expect(_opaque(await _fruit(kind, lv, 0)), 0);
        final sigs = <String>{};
        for (final p in const [.2, .4, .6, .85, 1.0]) {
          sigs.add(_sig(await _fruit(kind, lv, p)));
        }
        expect(sigs, hasLength(5));
        final ripe = await _fruit(kind, lv, 1);
        for (final dir in const [0, 1, 2, 3]) {
          final look = paintLook(kind, 0, dir, lv, _summer);
          var out = 0;
          for (var y = 0; y < ripe.height; y++) {
            for (var x = 0; x < ripe.width; x++) {
              // Yön 3'te meyveler de resimle birlikte aynalanır.
              final fx = dir == 3 ? ripe.width - 1 - x : x;
              if (ripe.pixel(fx, y).a > 0 && look.pixel(x, y).a == 0) out++;
            }
          }
          expect(out, 0, reason: '$kind $lv yön $dir: taşan $out piksel');
        }
      }
    }
    // Tanınmayan tür sessizce boş kalır.
    paintFruitOverlay(ui.Canvas(ui.PictureRecorder()), 'x',
        x: 0, y: 0, level: 1, progress: 1);
  });

  test('dinlenen ağaç ve çalı: her seviyede ve mevsimde ayrı, boyut aynı', () {
    for (final kind in const ['appleTree', 'berryBush']) {
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        for (final t in _times) {
          final a = paintRanchLook(kind, 0, 0, lv, t)!;
          final r = paintRanchLook(kind, kRestingVariant, 0, lv, t)!;
          expect((r.width, r.height), (a.width, a.height));
          var diff = 0;
          for (var y = 0; y < a.height; y++) {
            for (var x = 0; x < a.width; x++) {
              if (a.pixel(x, y) != r.pixel(x, y)) diff++;
            }
          }
          expect(diff, greaterThan(40), reason: '$kind $lv ${t.season}');
        }
      }
    }
  });

  test('PREVIEW=1: dinlenen meyve', () async {
    await writeSheet(
        'build/previews/ciftlik/dinlenen_meyve.png',
        [
          for (final kind in const ['appleTree', 'berryBush'])
            for (final t in _times)
              [
                for (var lv = 1; lv <= kLookMaxLevel; lv++) ...[
                  paintRanchLook(kind, 0, 0, lv, t)!,
                  paintRanchLook(kind, kRestingVariant, 0, lv, t)!,
                ]
              ],
        ],
        scale: 3,
        bg: _lawn);
  }, skip: previewEnabled ? false : 'PREVIEW=1 ile');

  test('PREVIEW=1: önizlemeler', () async {
    if (!previewEnabled) return;
    for (final kind in kRanchKinds) {
      final b = lookBox(kind, 0);
      final fruit = kind == 'appleTree' || kind == 'berryBush';
      final cw = b.w + 4, ch = b.h + 4;
      final rows = _times.length;
      final scale = kind == 'berryBush' ? 7 : 4;
      await _scene(kind, cw * 5, ch * rows, scale, _lawn, (c, put) {
        for (var r = 0; r < rows; r++) {
          for (var lv = 1; lv <= 5; lv++) {
            final x = (lv - 1) * cw + 2, y = r * ch + 2;
            put(paintLook(kind, 0, 0, lv, _times[r]), x, y);
            if (fruit && r > 0) {
              paintFruitOverlay(c, kind,
                  x: (x + b.ax).toDouble(),
                  y: (y + b.ay).toDouble(),
                  level: lv,
                  progress: const [0, 1, .85, 1, 1][r].toDouble());
            }
          }
        }
      });
    }
    // 3 × 3 ekili tarla: her seviye, yan yana (28 × 12 aralık).
    const crops = [
      'wheat',
      'carrot',
      'corn',
      'tomato',
      'strawberry',
      'pumpkin'
    ];
    for (final (name, t) in const [
      ('gunduz', _summer),
      ('kis', _winter),
      ('gece', _night)
    ]) {
      await _scene('tarla_$name', 5 * 96, 150, 4, _lawn, (c, put) {
        final box = lookBox('cropPlot', 0);
        for (var lv = 1; lv <= 5; lv++) {
          for (var set = 0; set < 2; set++) {
            for (var row = 0; row < 3; row++) {
              for (var col = 0; col < 3; col++) {
                final fx = (lv - 1) * 96 + 20 + col * 28;
                final fy = 45 + set * 72 + row * 12;
                put(paintLook('cropPlot', 0, 0, lv, t), fx - box.ax,
                    fy - box.ay);
                if (set == 0 && row == 0) continue;
                final crop = crops[(row * 3 + col + lv) % 6];
                put(paintCrop(crop, set == 0 ? row : 3, t), fx - kCropArtW ~/ 2,
                    fy + 1 - kCropArtLift - kCropArtH);
              }
            }
          }
        }
      });
    }
    // Ekinler × aşamalar, 2. seviye parselde.
    await _scene('ekinler', 4 * 36 * 2, 3 * 34, 5, _lawn, (c, put) {
      final box = lookBox('cropPlot', 0);
      for (var i = 0; i < 6; i++) {
        for (var s = 0; s < 4; s++) {
          final fx = (i % 2) * 144 + s * 36 + 18, fy = (i ~/ 2) * 34 + 31;
          put(paintLook('cropPlot', 0, 0, 2, _summer), fx - box.ax,
              fy - box.ay);
          put(paintCrop(crops[i], s, _summer), fx - kCropArtW ~/ 2,
              fy + 1 - kCropArtLift - kCropArtH);
        }
      }
    });
  });
}
