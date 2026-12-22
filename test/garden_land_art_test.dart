import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_land_art.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/garden/garden_px.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

import 'preview_sheet.dart';

const _seasons = [
  GardenTime(GardenSeason.spring, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.winter, GardenPhase.day, false, .5),
];

const _nightWinter =
    GardenTime(GardenSeason.winter, GardenPhase.night, true, .5);
const _duskAutumn =
    GardenTime(GardenSeason.autumn, GardenPhase.dusk, false, .5);
const _dawnSpring =
    GardenTime(GardenSeason.spring, GardenPhase.dawn, false, .5);

List<int> _snapshot(PixelCanvas c) {
  final out = <int>[];
  for (var y = 0; y < c.height; y += 3) {
    for (var x = 0; x < c.width; x += 3) {
      out.add(c.pixel(x, y).toARGB32());
    }
  }
  return out;
}

Future<void> _writePng(PixelCanvas src, int scale, String path) async {
  final PixelCanvas out;
  if (scale <= 1) {
    out = src;
  } else {
    out = PixelCanvas(src.width * scale, src.height * scale);
    for (var y = 0; y < src.height; y++) {
      for (var x = 0; x < src.width; x++) {
        out.fillRect(
          ui.Rect.fromLTWH(
            (x * scale).toDouble(),
            (y * scale).toDouble(),
            scale.toDouble(),
            scale.toDouble(),
          ),
          src.pixel(x, y),
        );
      }
    }
  }
  final img = await out.toImage();
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('tüm araziler × tüm mevsimler ve gün evreleri hata fırlatmaz', () {
    final times = [..._seasons, _nightWinter, _duskAutumn, _dawnSpring];
    for (final land in kGardenLands) {
      for (final t in times) {
        final canvas = PixelCanvas(180, 190);
        final px = GPx(canvas, t.shade);
        const rect = Rectangle(10, 8, 160, 160);
        expect(
          () => paintLandGround(px, land, rect, t, oy: 12, seed: 42),
          returnsNormally,
          reason: 'ground ${land.id} $t',
        );
        expect(
          () => paintLandLocked(px, land, rect, t, oy: 12, seed: 42),
          returnsNormally,
          reason: 'locked ${land.id} $t',
        );

        for (final affordable in const [true, false]) {
          final signPx = GPx.size(kLandSignW, kLandSignH, t.soft);
          expect(
            () => paintLandSign(signPx, land, t, affordable: affordable),
            returnsNormally,
            reason: 'sign ${land.id} $t affordable=$affordable',
          );
        }
      }
    }
  });

  test('boş veya küçük dikdörtgenlerde güvenli çalışır ve dışına taşmaz', () {
    final land = kGardenLands.first;
    final t = _seasons[0];

    final emptyPx = GPx.size(10, 10, t.shade);
    paintLandGround(emptyPx, land, const Rectangle(0, 0, 0, 0), t,
        oy: 0, seed: 1);
    paintLandLocked(emptyPx, land, const Rectangle(0, 0, 0, 0), t,
        oy: 0, seed: 1);

    // 160×160 dikdörtgen (10, 20) konumunda çizildiğinde etraf boş kalmalı.
    final canvas = PixelCanvas(180, 190);
    final px = GPx(canvas, t.shade);
    const rect = Rectangle(10, 10, 160, 160);
    paintLandGround(px, land, rect, t, oy: 10, seed: 7);
    paintLandLocked(px, land, rect, t, oy: 10, seed: 7);

    for (var x = 0; x < 180; x++) {
      expect(canvas.pixel(x, 0).a, 0, reason: 'üst kenar dışı ($x,0)');
      expect(canvas.pixel(x, 19).a, 0, reason: 'üst kenar dışı ($x,19)');
      expect(canvas.pixel(x, 180).a, 0, reason: 'alt kenar dışı ($x,180)');
    }
    for (var y = 0; y < 190; y++) {
      expect(canvas.pixel(9, y).a, 0, reason: 'sol kenar dışı (9,$y)');
      expect(canvas.pixel(170, y).a, 0, reason: 'sağ kenar dışı (170,$y)');
    }
  });

  test('aynı seed ile deterministik, farklı seed ile farklı pikseller üretir',
      () {
    const rect = Rectangle(0, 0, 160, 160);
    for (final land in kGardenLands) {
      for (final t in _seasons) {
        final a = PixelCanvas(160, 160);
        final b = PixelCanvas(160, 160);
        final c = PixelCanvas(160, 160);

        paintLandGround(GPx(a, t.shade), land, rect, t, oy: 0, seed: 123);
        paintLandLocked(GPx(a, t.shade), land, rect, t, oy: 0, seed: 123);

        paintLandGround(GPx(b, t.shade), land, rect, t, oy: 0, seed: 123);
        paintLandLocked(GPx(b, t.shade), land, rect, t, oy: 0, seed: 123);

        paintLandGround(GPx(c, t.shade), land, rect, t, oy: 0, seed: 999);
        paintLandLocked(GPx(c, t.shade), land, rect, t, oy: 0, seed: 999);

        expect(_snapshot(a), equals(_snapshot(b)),
            reason: '${land.id} $t deterministik olmalı');
        expect(_snapshot(a), isNot(equals(_snapshot(c))),
            reason: '${land.id} $t farklı seed ile değişmeli');
      }
    }
  });

  test(
      'kışın zemin gerçekten karlıdır ve tabela durumları görsel olarak ayrılır',
      () {
    final winter = _seasons[3];
    final l = GardenLayout(2, owned: {for (final x in kGardenLands) x.id});
    final canvas = paintGardenBackground(l, winter);
    for (final land in kGardenLands) {
      final r = land.rect(l.village.h);
      var brightSnowPx = 0;
      var total = 0;
      for (var y = r.top; y < r.bottom; y += 4) {
        for (var x = r.left; x < r.right; x += 4) {
          final col = canvas.pixel(x, l.ground + y);
          total++;
          if (col.r > 0.72 && col.g > 0.78 && col.b > 0.84) {
            brightSnowPx++;
          }
        }
      }
      // Kar öbek öbektir: kış belli olur ama arazinin ayrıntısı örtülmez.
      expect(brightSnowPx / total, inInclusiveRange(0.12, 0.7),
          reason: '${land.id} kışın öbek öbek karlı olmalı');
    }

    // Tabela: affordable/değil ve yaz/kış farklı pikseller üretir.
    final land = kGardenLands.first;
    final summerAff = GPx.size(kLandSignW, kLandSignH, _seasons[1].soft);
    final summerLock = GPx.size(kLandSignW, kLandSignH, _seasons[1].soft);
    final winterAff = GPx.size(kLandSignW, kLandSignH, _seasons[3].soft);
    paintLandSign(summerAff, land, _seasons[1], affordable: true);
    paintLandSign(summerLock, land, _seasons[1], affordable: false);
    paintLandSign(winterAff, land, _seasons[3], affordable: true);

    List<int> fullPx(PixelCanvas c) => [
          for (var y = 0; y < c.height; y++)
            for (var x = 0; x < c.width; x++) c.pixel(x, y).toARGB32(),
        ];

    expect(fullPx(summerAff.c), isNot(equals(fullPx(summerLock.c))));
    expect(fullPx(summerAff.c), isNot(equals(fullPx(winterAff.c))));
  });

  testWidgets('önizleme PNG üretimi (--dart-define=PREVIEW=1)', (tester) async {
    if (!previewEnabled) return;

    await tester.runAsync(() async {
      const tileW = 160;
      const tileH = 160;
      const pad = 4;
      const rect = Rectangle(0, 0, tileW, tileH);
      const borderBg = ui.Color(0xFF2B2420);

      for (final land in kGardenLands) {
        final sheetW = pad + 2 * (tileW + pad);
        final sheetH = pad + _seasons.length * (tileH + pad);
        final sheet = PixelCanvas(sheetW, sheetH)
          ..fillRect(
            ui.Rect.fromLTWH(0, 0, sheetW.toDouble(), sheetH.toDouble()),
            borderBg,
          );

        for (var r = 0; r < _seasons.length; r++) {
          final t = _seasons[r];
          final openTile = PixelCanvas(tileW, tileH);
          paintLandGround(GPx(openTile, t.shade), land, rect, t,
              oy: 0, seed: 42);

          final lockedTile = PixelCanvas(tileW, tileH);
          paintLandGround(GPx(lockedTile, t.shade), land, rect, t,
              oy: 0, seed: 42);
          paintLandLocked(GPx(lockedTile, t.shade), land, rect, t,
              oy: 0, seed: 42);

          final y = pad + r * (tileH + pad);
          sheet.blit(openTile, pad, y);
          sheet.blit(lockedTile, pad + tileW + pad, y);
        }

        final outPath = 'build/previews/lands_art/${land.id}.png';
        await _writePng(sheet, 2, outPath);
        expect(File(outPath).existsSync(), isTrue);
      }

      // Tabela önizlemesi: 4× büyütülmüş (satırlar: yaz/kış, sütunlar:
      // alınabilir/kilitli).
      final signSeasons = [
        (_seasons[1], const ui.Color(0xFF5AAE3B)), // yaz
        (_seasons[3], const ui.Color(0xFFF2F7FD)), // kış
      ];
      const sPad = 4;
      const cellW = kLandSignW + 8;
      const cellH = kLandSignH + 8;
      final sSheetW = sPad + 2 * (cellW + sPad);
      final sSheetH = sPad + signSeasons.length * (cellH + sPad);
      final signSheet = PixelCanvas(sSheetW, sSheetH)
        ..fillRect(
          ui.Rect.fromLTWH(0, 0, sSheetW.toDouble(), sSheetH.toDouble()),
          borderBg,
        );

      for (var r = 0; r < signSeasons.length; r++) {
        final (t, bg) = signSeasons[r];
        for (var c = 0; c < 2; c++) {
          final affordable = c == 0;
          final sx = sPad + c * (cellW + sPad);
          final sy = sPad + r * (cellH + sPad);
          signSheet.fillRect(
            ui.Rect.fromLTWH(
              sx.toDouble(),
              sy.toDouble(),
              cellW.toDouble(),
              cellH.toDouble(),
            ),
            bg,
          );
          final signPx = GPx.size(kLandSignW, kLandSignH, t.soft);
          paintLandSign(signPx, kGardenLands.first, t, affordable: affordable);
          signSheet.blit(signPx.c, sx + 4, sy + 4);
        }
      }

      const signPath = 'build/previews/lands_art/sign.png';
      await _writePng(signSheet, 4, signPath);
      expect(File(signPath).existsSync(), isTrue);
    });
  });
}
