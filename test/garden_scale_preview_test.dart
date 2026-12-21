import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_builders_art.dart';
import 'package:hukuk_reels/features/garden/garden_cat_art.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_props.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

/// `--dart-define=SCALE_PREVIEW=before` veya `after` verilirse
/// `build/previews/scale/<ad>.png` önizlemesini yazar.
const _scaleOut = String.fromEnvironment('SCALE_PREVIEW');

const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);

/// Aynı zemin çizgisinde hizalanmış 3× ölçekli karşılaştırma tablosu üretir.
Future<void> _writeGroundSheet(
  String path,
  List<List<(PixelCanvas, int ay)>> rows, {
  int scale = 3,
  int padX = 6,
  int padY = 8,
  ui.Color bg = const ui.Color(0xFF72A85A),
}) async {
  var maxW = 0;
  var totalH = padY;
  final rowTop = <int>[];
  final rowBot = <int>[];

  for (final row in rows) {
    var rw = padX + 12; // solda 10px cetvel payı
    var maxAbove = 0;
    var maxBelow = 0;
    for (final (c, ay) in row) {
      rw += c.width + padX;
      maxAbove = max(maxAbove, ay);
      maxBelow = max(maxBelow, c.height - 1 - ay);
    }
    maxW = max(maxW, rw);
    rowTop.add(maxAbove);
    rowBot.add(maxBelow);
    totalH += maxAbove + 1 + maxBelow + padY;
  }

  final sheet = PixelCanvas(maxW, totalH)
    ..fillRect(ui.Rect.fromLTWH(0, 0, maxW.toDouble(), totalH.toDouble()), bg);

  var yCursor = padY;
  for (var r = 0; r < rows.length; r++) {
    final baselineY = yCursor + rowTop[r];
    // Zemin çizgisi (ay hizası).
    sheet.fillRect(
      ui.Rect.fromLTWH(0, baselineY.toDouble(), maxW.toDouble(), 1),
      const ui.Color(0xFF4A7338),
    );
    // Solda her 10 pikselde bir yükseklik çentiği.
    for (var tick = 0; tick <= rowTop[r]; tick += 10) {
      final ty = baselineY - tick;
      sheet.fillRect(
        ui.Rect.fromLTWH(2, ty.toDouble(), tick % 20 == 0 ? 7 : 4, 1),
        const ui.Color(0xFF2B3F22),
      );
    }

    var xCursor = padX + 12;
    for (final (c, ay) in rows[r]) {
      sheet.blit(c, xCursor, baselineY - ay);
      xCursor += c.width + padX;
    }
    yCursor = baselineY + 1 + rowBot[r] + padY;
  }

  final big = PixelCanvas(maxW * scale, totalH * scale);
  for (var yy = 0; yy < totalH; yy++) {
    for (var xx = 0; xx < maxW; xx++) {
      big.fillRect(
        ui.Rect.fromLTWH(
          (xx * scale).toDouble(),
          (yy * scale).toDouble(),
          scale.toDouble(),
          scale.toDouble(),
        ),
        sheet.pixel(xx, yy),
      );
    }
  }
  final img = await big.toImage();
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

(PixelCanvas, int) _look(String kind,
    {int dir = 0, int lv = 1, GardenTime t = _summerDay}) {
  final box = lookBox(kind, dir);
  return (paintLook(kind, 0, dir, lv, t), box.ay);
}

void main() {
  test('ölçek önizlemesi ve temel tür kutuları tutarlıdır', () async {
    const checked = [
      'barn',
      'chickenCoop',
      'toolShed',
      'stoneOven',
      'gazebo',
      'well',
      'fountain',
      'catHouse',
      'builderHut',
      'bench',
      'heartBench',
      'swing',
      'cropPlot',
      'scarecrow',
    ];
    for (final kind in checked) {
      final spec = gardenKind(kind);
      expect(spec, isNotNull, reason: kind);
      final c = paintLook(kind, 0, 0, 1, _summerDay);
      final box = lookBox(kind, 0);
      expect((c.width, c.height), (box.w, box.h), reason: kind);
    }

    if (_scaleOut.isEmpty) return;

    final cottage = paintCottage(_summerDay).c;
    final builderW = paintBuilder(0, 0, _summerDay);
    final builderM = paintBuilder(0, 1, _summerDay);
    final cat = paintCat(CatPose.sit, _summerDay.soft);

    final row1 = <(PixelCanvas, int)>[
      (cottage, cottage.height - 1),
      _look('barn', lv: 1),
      _look('chickenCoop', lv: 1),
      _look('toolShed', lv: 1),
      _look('stoneOven', lv: 1),
      _look('gazebo', lv: 1),
      _look('well', lv: 1),
      _look('fountain', lv: 1),
      _look('catHouse', lv: 1),
      _look('builderHut', lv: 1),
      _look('bench', lv: 1),
      _look('heartBench', lv: 1),
      _look('swing', lv: 1),
      _look('cropPlot', lv: 1),
      _look('scarecrow', lv: 1),
      (builderW, kBuilderAnchor.$2),
      (builderM, kBuilderAnchor.$2),
      (cat, kCatH - 1),
    ];

    final row2 = <(PixelCanvas, int)>[
      (cottage, cottage.height - 1),
      _look('barn', lv: 5),
      _look('chickenCoop', lv: 5),
      _look('toolShed', lv: 5),
      _look('stoneOven', lv: 5),
      _look('gazebo', lv: 5),
      _look('well', lv: 5),
      _look('fountain', lv: 5),
      _look('catHouse', lv: 5),
      _look('bench', lv: 5),
      _look('bench', dir: 1, lv: 5),
      _look('heartBench', lv: 5),
      _look('heartBench', dir: 1, lv: 5),
      _look('swing', lv: 5),
      _look('cropPlot', lv: 5),
      _look('scarecrow', lv: 1, t: _winterDay),
      (builderW, kBuilderAnchor.$2),
      (cat, kCatH - 1),
    ];

    await _writeGroundSheet(
      'build/previews/scale/$_scaleOut.png',
      [row1, row2],
      scale: 3,
    );
  });
}
