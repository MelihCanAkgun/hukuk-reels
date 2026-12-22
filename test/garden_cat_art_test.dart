import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/farm/farm_crops_art.dart';
import 'package:hukuk_reels/features/garden/garden_cat_art.dart';
import 'package:hukuk_reels/features/garden/garden_critters_water.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life_art.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_props.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _previewDir = 'build/previews/kedi';

ui.Color _identity(ui.Color c) => c;

Future<void> _savePicture(
    ui.PictureRecorder recorder, int w, int h, String path) async {
  final pic = recorder.endRecording();
  final out = await pic.toImage(w, h);
  pic.dispose();
  final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
  out.dispose();
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

Future<void> _writeSheet(
  String path,
  List<List<CatPose>> rows, {
  int scale = 10,
  int pad = 4,
  bool drawGuides = true,
}) async {
  final cols = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
  final cellW = (kCatW + pad * 2) * scale;
  final cellH = (kCatH + pad * 2) * scale;
  final w = cols * cellW;
  final h = rows.length * cellH;

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  // Yumuşak bahçe yeşili arka plan.
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF7CB868),
  );

  final gridPaint = ui.Paint()..color = const ui.Color(0x22000000);
  final groundPaint = ui.Paint()..color = const ui.Color(0x55365E2B);
  final axisPaint = ui.Paint()..color = const ui.Color(0x33FFFFFF);
  final imgPaint = ui.Paint()..filterQuality = ui.FilterQuality.none;

  for (var r = 0; r < rows.length; r++) {
    for (var c = 0; c < rows[r].length; c++) {
      final ox = (c * cellW + pad * scale).toDouble();
      final oy = (r * cellH + pad * scale).toDouble();
      if (drawGuides) {
        canvas.drawRect(
          ui.Rect.fromLTWH(
            c * cellW.toDouble(),
            oy + kCatH * scale,
            cellW.toDouble(),
            2,
          ),
          groundPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(
            ox + (kCatFootX + .5) * scale - 1,
            oy,
            2,
            kCatH * scale.toDouble(),
          ),
          axisPaint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(
            c * cellW.toDouble(),
            r * cellH.toDouble(),
            1,
            cellH.toDouble(),
          ),
          gridPaint,
        );
      }
      final pc = paintCat(rows[r][c], _identity);
      final img = await pc.toImage();
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, kCatW.toDouble(), kCatH.toDouble()),
        ui.Rect.fromLTWH(
          ox,
          oy,
          kCatW * scale.toDouble(),
          kCatH * scale.toDouble(),
        ),
        imgPaint,
      );
      img.dispose();
    }
  }

  await _savePicture(recorder, w, h, path);
}

/// Küçük ölçek (3×, 4×) okunurluk, döngü sürekliliği (0..7 + 0) ve oran
/// karşılaştırma şeridi.
Future<void> _writeAnimCheck(String path) async {
  const walkLoop = [
    CatPose.walk0,
    CatPose.walk1,
    CatPose.walk2,
    CatPose.walk3,
    CatPose.walk4,
    CatPose.walk5,
    CatPose.walk6,
    CatPose.walk7,
    CatPose.walk0,
  ];
  const upLoop = [
    CatPose.up0,
    CatPose.up1,
    CatPose.up2,
    CatPose.up3,
    CatPose.up4,
    CatPose.up5,
    CatPose.up6,
    CatPose.up7,
    CatPose.up0,
  ];
  const downLoop = [
    CatPose.down0,
    CatPose.down1,
    CatPose.down2,
    CatPose.down3,
    CatPose.down4,
    CatPose.down5,
    CatPose.down6,
    CatPose.down7,
    CatPose.down0,
  ];
  const idlePairs = [
    CatPose.sitBack,
    CatPose.sitBackTail,
    CatPose.sitBack,
    CatPose.loaf,
    CatPose.loafBlink,
    CatPose.loaf,
    CatPose.roll0,
    CatPose.roll1,
    CatPose.roll0,
  ];
  const compareRow = [
    CatPose.walk0,
    CatPose.up0,
    CatPose.up2,
    CatPose.down0,
    CatPose.down2,
    CatPose.sitLook,
    CatPose.sitBack,
    CatPose.loaf,
    CatPose.roll0,
  ];

  // Her bant (poz listesi, ölçek, boşluk, kılavuz çizgisi).
  final bands = <(List<CatPose>, int, int, bool)>[
    (upLoop, 6, 3, true),
    (downLoop, 6, 3, true),
    (walkLoop, 6, 3, true),
    (idlePairs, 6, 3, true),
    // Telefon ölçeği (3× ve 4×) — kılavuzsuz gerçekçi görünüm.
    (upLoop, 4, 4, false),
    (downLoop, 4, 4, false),
    (idlePairs, 4, 4, false),
    (upLoop, 3, 5, false),
    (downLoop, 3, 5, false),
    // Oran ve zemin hizası karşılaştırması (8×).
    (compareRow, 8, 2, true),
  ];

  const padY = 18;
  var totalH = padY;
  var maxW = 0;
  for (final (poses, sc, gap, _) in bands) {
    final rowW = poses.length * (kCatW + gap) * sc + 32;
    if (rowW > maxW) maxW = rowW;
    totalH += kCatH * sc + padY;
  }

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, maxW.toDouble(), totalH.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF7CB868),
  );

  final imgPaint = ui.Paint()..filterQuality = ui.FilterQuality.none;
  final groundPaint = ui.Paint()..color = const ui.Color(0x66365E2B);
  final bobPaint = ui.Paint()..color = const ui.Color(0x33FFFFFF);

  var y = padY.toDouble();
  for (final (poses, sc, gap, guides) in bands) {
    final stepX = (kCatW + gap) * sc.toDouble();
    final rowH = kCatH * sc.toDouble();
    if (guides) {
      canvas.drawRect(
        ui.Rect.fromLTWH(16, y + rowH, poses.length * stepX, 2),
        groundPaint,
      );
      // Baş üstü hiza çizgisi (yürüyüş salınımını görmek için).
      canvas.drawRect(
        ui.Rect.fromLTWH(16, y + 3 * sc, poses.length * stepX, 1),
        bobPaint,
      );
    }
    for (var i = 0; i < poses.length; i++) {
      final pc = paintCat(poses[i], _identity);
      final img = await pc.toImage();
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, kCatW.toDouble(), kCatH.toDouble()),
        ui.Rect.fromLTWH(
          16 + i * stepX,
          y,
          kCatW * sc.toDouble(),
          rowH,
        ),
        imgPaint,
      );
      img.dispose();
    }
    y += rowH + padY;
  }

  await _savePicture(recorder, maxW, totalH, path);
}

void main() {
  test('CatPose sırası korunur ve yeni pozlar sonda yer alır', () {
    expect(CatPose.walk0.index, 0);
    expect(CatPose.stretch1.index, 19);
    expect(CatPose.up0.index, 20);
    expect(CatPose.down0.index, 28);
    expect(CatPose.sitBack.index, 36);
    expect(CatPose.sitBackTail.index, 37);
    expect(CatPose.loaf.index, 38);
    expect(CatPose.loafBlink.index, 39);
    expect(CatPose.roll0.index, 40);
    expect(CatPose.roll1.index, 41);
  });

  test('her CatPose dolu piksel üretir ve zemine basar', () {
    for (final pose in CatPose.values) {
      final PixelCanvas pc = paintCat(pose, _identity);
      var opaque = 0;
      var maxRow = -1;
      for (var y = 0; y < kCatH; y++) {
        for (var x = 0; x < kCatW; x++) {
          if (pc.pixel(x, y).a > 0) {
            opaque++;
            if (y > maxRow) maxRow = y;
          }
        }
      }
      expect(opaque, greaterThan(0), reason: '${pose.name} boş');
      expect(
        maxRow,
        kCatH - 1,
        reason: '${pose.name} zemine basmıyor (en alt satır: $maxRow)',
      );
    }
  });

  test('yukarı/aşağı yürüyüşler ayak ekseninde ortalanır', () {
    const centered = [
      CatPose.up0,
      CatPose.up1,
      CatPose.up2,
      CatPose.up3,
      CatPose.up4,
      CatPose.up5,
      CatPose.up6,
      CatPose.up7,
      CatPose.down0,
      CatPose.down1,
      CatPose.down2,
      CatPose.down3,
      CatPose.down4,
      CatPose.down5,
      CatPose.down6,
      CatPose.down7,
      CatPose.loaf,
      CatPose.loafBlink,
    ];
    for (final pose in centered) {
      final pc = paintCat(pose, _identity);
      var minX = kCatW, maxX = -1;
      for (var y = 0; y < kCatH; y++) {
        for (var x = 0; x < kCatW; x++) {
          if (pc.pixel(x, y).a > 0) {
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
          }
        }
      }
      final mid = (minX + maxX) / 2;
      expect(
        (mid - kCatFootX).abs(),
        lessThanOrEqualTo(2.0),
        reason: '${pose.name} ortası $mid (min=$minX, max=$maxX)',
      );
    }
  });

  test('yeni yürüyüşler temas karelerinde zemine basar ve kareler farklıdır',
      () {
    bool differs(CatPose a, CatPose b) {
      final pa = paintCat(a, _identity), pb = paintCat(b, _identity);
      for (var y = 0; y < kCatH; y++) {
        for (var x = 0; x < kCatW; x++) {
          if (pa.pixel(x, y) != pb.pixel(x, y)) return true;
        }
      }
      return false;
    }

    int topRow(CatPose pose) {
      final pc = paintCat(pose, _identity);
      for (var y = 0; y < kCatH; y++) {
        for (var x = 0; x < kCatW; x++) {
          if (pc.pixel(x, y).a > 0) return y;
        }
      }
      return kCatH;
    }

    int bottomRow(CatPose pose) {
      final pc = paintCat(pose, _identity);
      for (var y = kCatH - 1; y >= 0; y--) {
        for (var x = 0; x < kCatW; x++) {
          if (pc.pixel(x, y).a > 0) return y;
        }
      }
      return -1;
    }

    // Temas kareleri zemine basar ve geçiş karelerine göre 1 piksel çöker.
    for (final pose in const [
      CatPose.up2,
      CatPose.up6,
      CatPose.down2,
      CatPose.down6,
    ]) {
      expect(bottomRow(pose), kCatH - 1, reason: pose.name);
    }
    expect(topRow(CatPose.up2), greaterThan(topRow(CatPose.up0)));
    expect(topRow(CatPose.down2), greaterThan(topRow(CatPose.down0)));

    // Döngü ve ikili poz kareleri birbirinden farklıdır.
    const up = [
      CatPose.up0,
      CatPose.up1,
      CatPose.up2,
      CatPose.up3,
      CatPose.up4,
      CatPose.up5,
      CatPose.up6,
      CatPose.up7,
    ];
    const down = [
      CatPose.down0,
      CatPose.down1,
      CatPose.down2,
      CatPose.down3,
      CatPose.down4,
      CatPose.down5,
      CatPose.down6,
      CatPose.down7,
    ];
    for (var i = 0; i < 8; i++) {
      expect(differs(up[i], up[(i + 1) % 8]), isTrue);
      expect(differs(down[i], down[(i + 1) % 8]), isTrue);
    }
    expect(differs(CatPose.sitBack, CatPose.sitBackTail), isTrue);
    expect(differs(CatPose.loaf, CatPose.loafBlink), isTrue);
    expect(differs(CatPose.roll0, CatPose.roll1), isTrue);
  });

  test('paintCat renk tonlama (tint) işlevini uygular', () {
    const marker = ui.Color(0xFF123456);
    for (final pose in const [
      CatPose.up0,
      CatPose.down0,
      CatPose.sitBack,
      CatPose.loaf,
      CatPose.roll0,
    ]) {
      final pc = paintCat(pose, (_) => marker);
      var matched = 0;
      for (var y = 0; y < kCatH; y++) {
        for (var x = 0; x < kCatW; x++) {
          final col = pc.pixel(x, y);
          if (col.a > 0) {
            expect(col, marker);
            matched++;
          }
        }
      }
      expect(matched, greaterThan(0));
    }
  });

  test('ölçek: tavuktan az büyük, koyundan küçük, kapıdan geçer', () {
    const t = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
    int area(PixelCanvas c) {
      var n = 0;
      for (var y = 0; y < c.height; y++) {
        for (var x = 0; x < c.width; x++) {
          if (c.pixel(x, y).a > .9) n++;
        }
      }
      return n;
    }

    final cat = area(paintCat(CatPose.walk0, t.soft));
    expect(cat, greaterThan(area(paintChicken(0, 0, t))));
    expect(cat, lessThan(area(paintSheep(0, 0, 2, t))));
    // Önden genişliği kulübe kapısının içine sığar (kapı 9-10 piksel).
    final front = paintCat(CatPose.up2, t.soft);
    var minX = kCatW, maxX = 0;
    for (var y = 9; y < kCatH; y++) {
      for (var x = 0; x < kCatW; x++) {
        if (front.pixel(x, y).a == 0) continue;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
      }
    }
    expect(maxX - minX + 1, lessThanOrEqualTo(10));
    expect(kCatShadowW, lessThan(kCatSleepShadowW));
  });

  test('önizleme: ölçek', () async {
    for (final (name, t) in const [
      (
        'olcek_yaz',
        GardenTime(GardenSeason.summer, GardenPhase.day, false, .5)
      ),
      (
        'olcek_kis_gece',
        GardenTime(GardenSeason.winter, GardenPhase.night, false, .5)
      ),
    ]) {
      await writeSheet(
          '$_previewDir/$name.png',
          [
            [
              paintCottage(t).c,
              paintCat(CatPose.walk0, t.soft),
              paintLook('barn', 0, 0, 1, t),
              paintCat(CatPose.sit, t.soft),
              paintLook('catHouse', 0, 0, 1, t),
            ],
            [
              paintCat(CatPose.down0, t.soft),
              paintLook('bench', 0, 0, 1, t),
              paintCat(CatPose.sleep0, t.soft),
              paintChicken(0, 0, t),
              paintDuck(0, t, drake: true),
              paintCat(CatPose.sitLook, t.soft),
              paintSheep(0, 0, 2, t),
              paintCow(0, 0, t),
            ],
          ],
          scale: 4,
          bg: t.shade(t.winter
              ? const ui.Color(0xFFDCE8F2)
              : const ui.Color(0xFF7FB069)));
    }
  }, skip: !previewEnabled);

  test('önizleme sayfaları üretilir', () async {
    if (!previewEnabled) return;
    await _writeSheet('$_previewDir/cat_sheet.png', [
      // Yan yürüyüş (8 kare)
      [
        CatPose.walk0,
        CatPose.walk1,
        CatPose.walk2,
        CatPose.walk3,
        CatPose.walk4,
        CatPose.walk5,
        CatPose.walk6,
        CatPose.walk7,
      ],
      // Yukarı / arkadan yürüyüş (8 kare)
      [
        CatPose.up0,
        CatPose.up1,
        CatPose.up2,
        CatPose.up3,
        CatPose.up4,
        CatPose.up5,
        CatPose.up6,
        CatPose.up7,
      ],
      // Aşağı / önden yürüyüş (8 kare)
      [
        CatPose.down0,
        CatPose.down1,
        CatPose.down2,
        CatPose.down3,
        CatPose.down4,
        CatPose.down5,
        CatPose.down6,
        CatPose.down7,
      ],
      // Oturuşlar ve arkadan oturuş
      [
        CatPose.sit,
        CatPose.sitBlink,
        CatPose.sitTail,
        CatPose.sitLook,
        CatPose.sitLookBlink,
        CatPose.sitBack,
        CatPose.sitBackTail,
      ],
      // Yeni bekleme pozları ve diğerleri
      [
        CatPose.loaf,
        CatPose.loafBlink,
        CatPose.roll0,
        CatPose.roll1,
        CatPose.groom0,
        CatPose.groom1,
        CatPose.meow,
        CatPose.sleep0,
      ],
      [
        CatPose.sleep1,
        CatPose.stretch0,
        CatPose.stretch1,
      ],
    ]);
    await _writeAnimCheck('$_previewDir/cat_anim_check.png');
  });
}
