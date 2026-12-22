import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/farm/farm_crops_art.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/garden/garden_extras.dart' show paintBird;
import 'package:hukuk_reels/features/garden/garden_px.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumnNight =
    GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);

const _times = [_springDay, _summerDay, _autumnNight, _winterDay];

final _crops = [
  for (final r in kFarmRecipes)
    if (r.building == kCropPlot) r.id,
];

int _opaqueCount(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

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

bool _hasOpaqueOnRow(PixelCanvas c, int y) {
  for (var x = 0; x < c.width; x++) {
    if (c.pixel(x, y).a > 0) return true;
  }
  return false;
}

/// Önizleme için basit 30×16 kahverengi sürülmüş tarla (yalnız testte).
PixelCanvas _previewSoilPlot(GardenTime t) {
  final px = GPx.size(30, 16, t.soft);
  const woodDk = ui.Color(0xFF5A3720);
  const woodMd = ui.Color(0xFF8C5B36);
  const woodLt = ui.Color(0xFFB47D4E);
  const soilDp = ui.Color(0xFF3E2414);
  const soilDk = ui.Color(0xFF5A3620);
  const soilMd = ui.Color(0xFF72482C);
  const soilLt = ui.Color(0xFF8C5B38);
  const ol = ui.Color(0xFF2E2018);

  // Ahşap kenarlı 30×16 toprak yatağı.
  px.r(1, 1, 28, 14, woodMd);
  px.r(1, 1, 28, 1, woodLt);
  px.r(1, 13, 28, 2, woodDk);
  px.r(2, 2, 26, 11, soilMd);

  // 3 yatay karık (y = 4, 8, 12) + sırtlar.
  for (final fy in const [4, 8, 12]) {
    px.r(2, fy, 26, 1, soilDp);
    px.r(2, fy - 1, 26, 1, soilLt);
    if (fy < 12) px.r(2, fy + 1, 26, 1, soilDk);
  }
  // Hafif toprak dokusu.
  for (var x = 3; x < 27; x += 3) {
    px.p(x, 3, soilMd);
    px.p(x + 1, 7, soilMd);
    px.p(x, 11, soilMd);
  }
  if (t.winter) {
    // Kışın ahşap üst kenarda ince kar çizgisi.
    px.r(2, 1, 26, 1, const ui.Color(0xFFEAF4FD));
  }
  px.outline(ol);
  return px.c;
}

/// 28×24 ekin katmanını 30×16 tarlanın üstüne sözleşmedeki konumda birleştirir:
/// alt kenar tarlanın alt kenarından kCropArtLift (2px) yukarıda, yatayda ortalı.
PixelCanvas _compositeOnPlot(PixelCanvas crop, GardenTime t) {
  const plotW = 30, plotH = 16;
  const totalH = kCropArtH + kCropArtLift; // 26
  final out = PixelCanvas(plotW, totalH);
  final plot = _previewSoilPlot(t);
  out.blit(plot, 0, totalH - plotH); // y = 10..25
  out.blit(crop, (plotW - kCropArtW) ~/ 2, 0); // x = 1..28, y = 0..23
  return out;
}

void main() {
  test('tüm ekinlerin boyutu tam, boş değil, deterministik ve büyür', () {
    expect(_crops, const [
      'wheat',
      'carrot',
      'corn',
      'tomato',
      'strawberry',
      'pumpkin',
    ]);

    for (final crop in [..._crops, 'unknownCrop']) {
      for (final t in _times) {
        final counts = <int>[];
        final sigs = <String>{};
        for (var stage = 0; stage <= 3; stage++) {
          final c = paintCrop(crop, stage, t);
          expect((c.width, c.height), (kCropArtW, kCropArtH),
              reason: '$crop s$stage $t');
          final count = _opaqueCount(c);
          expect(count, greaterThan(0), reason: '$crop s$stage boş olmamalı');
          expect(_sig(c), _sig(paintCrop(crop, stage, t)),
              reason: '$crop s$stage deterministik olmalı');
          counts.add(count);
          sigs.add(_sig(c));
        }
        expect(sigs.length, 4,
            reason: '$crop 4 aşaması birbirinden farklı olmalı ($t)');
        for (var i = 0; i < 3; i++) {
          expect(counts[i + 1], greaterThan(counts[i]),
              reason:
                  '$crop s${i + 1} (${counts[i + 1]}) > s$i (${counts[i]}) ($t)');
        }
      }
    }
  });

  test('tüm 6 ekin olgun aşamada birbirinden belirgin biçimde farklıdır', () {
    final ripeSigs = {
      for (final crop in _crops) _sig(paintCrop(crop, 3, _summerDay)),
    };
    expect(ripeSigs.length, _crops.length);

    // Gece ve kış gündüzden farklı görünür.
    for (final crop in _crops) {
      expect(
        _sig(paintCrop(crop, 3, _summerDay)) ==
            _sig(paintCrop(crop, 3, _autumnNight)),
        isFalse,
        reason: '$crop gece gölgelenmeli',
      );
      expect(
        _sig(paintCrop(crop, 3, _summerDay)) ==
            _sig(paintCrop(crop, 3, _winterDay)),
        isFalse,
        reason: '$crop kış kırağısı olmalı',
      );
    }

    // Sınır dışı aşamalar güvenli biçimde kırpılır.
    expect(_sig(paintCrop('wheat', -2, _summerDay)),
        _sig(paintCrop('wheat', 0, _summerDay)));
    expect(_sig(paintCrop('wheat', 9, _summerDay)),
        _sig(paintCrop('wheat', 3, _summerDay)));
  });

  test('tavuk sabitleri, boyut, determinizm, kare ve varyant ayrımı', () {
    expect((kChickenW, kChickenH), (10, 9));

    for (final t in _times) {
      final variantSigs = <String>{};
      for (var v = 0; v < 3; v++) {
        final frameSigs = <String>{};
        for (var f = 0; f < 5; f++) {
          final c = paintChicken(f, v, t);
          expect((c.width, c.height), (kChickenW, kChickenH),
              reason: 'chicken v$v f$f $t');
          expect(_opaqueCount(c), greaterThan(0));
          expect(_sig(c), _sig(paintChicken(f, v, t)));
          // Ayaklar veya oturan taban en alt satıra (y=8) değmeli.
          expect(_hasOpaqueOnRow(c, kChickenH - 1), isTrue,
              reason: 'chicken v$v f$f en alt satıra değmeli');
          frameSigs.add(_sig(c));
        }
        expect(frameSigs.length, 5,
            reason: 'chicken v$v 5 karesi farklı olmalı ($t)');
        variantSigs.add(_sig(paintChicken(0, v, t)));
      }
      expect(variantSigs.length, 3,
          reason: '3 tavuk varyantı farklı olmalı ($t)');
    }

    // Civciv yetişkin tavuktan daha küçüktür.
    expect(
      _opaqueCount(paintChicken(0, 2, _summerDay)),
      lessThan(_opaqueCount(paintChicken(0, 0, _summerDay))),
    );

    // Gece gölgelemesi ve sarmalama güvenli.
    expect(
      _sig(paintChicken(0, 0, _summerDay)) ==
          _sig(paintChicken(0, 0, _autumnNight)),
      isFalse,
    );
    expect(_sig(paintChicken(-1, 0, _summerDay)),
        _sig(paintChicken(4, 0, _summerDay)));
    expect(_sig(paintChicken(5, 3, _summerDay)),
        _sig(paintChicken(0, 0, _summerDay)));
  });

  // Bir karenin [i]. salınım resmi.
  PixelCanvas frameOf(PixelCanvas strip, int i) {
    final out = PixelCanvas(kCropArtW, kCropArtH);
    for (var y = 0; y < kCropArtH; y++) {
      for (var x = 0; x < kCropArtW; x++) {
        final c = strip.pixel(i * kCropArtW + x, y);
        if (c.a > 0) {
          out.fillRect(ui.Rect.fromLTWH(x + 0.0, y + 0.0, 1, 1), c);
        }
      }
    }
    return out;
  }

  test('salınım: kök sabit, kare kareye en çok bir piksel, dış hat kapalı', () {
    for (final crop in _crops) {
      for (final (stage, gust) in kCropSwaySets) {
        for (final t in _times) {
          final strip = paintCropSway(crop, stage, t, gust: gust);
          expect(strip.width, kCropArtW * kCropSwayFrames);
          final frames = [
            for (var i = 0; i < kCropSwayFrames; i++) frameOf(strip, i)
          ];
          expect({for (final f in frames) _sig(f)}.length, greaterThan(1),
              reason: '$crop $stage $gust kımıldamıyor');
          final still = _opaqueCount(paintCrop(crop, stage, t));
          for (final (i, f) in frames.indexed) {
            // Hiçbir karede parça kopmaz ya da kaybolmaz.
            expect(_opaqueCount(f), closeTo(still, still * .1),
                reason: '$crop $stage $gust kare $i');
            // Toprak hizası (en alt iki satır) hiç oynamaz.
            for (var y = kCropArtH - 2; y < kCropArtH; y++) {
              for (var x = 0; x < kCropArtW; x++) {
                expect(f.pixel(x, y), frames[0].pixel(x, y),
                    reason: '$crop $stage kare $i ($x,$y)');
              }
            }
            // Ardışık karelerde dolu her piksel, sonraki karede en çok bir
            // yanındadır (son kare başa bağlanır).
            final next = frames[(i + 1) % kCropSwayFrames];
            for (var y = 0; y < kCropArtH; y++) {
              for (var x = 1; x < kCropArtW - 1; x++) {
                if (f.pixel(x, y).a == 0) continue;
                expect(
                    next.pixel(x - 1, y).a +
                        next.pixel(x, y).a +
                        next.pixel(x + 1, y).a,
                    greaterThan(0),
                    reason: '$crop $stage $gust kare $i ($x,$y)');
              }
            }
          }
        }
      }
    }
    // Komşu tarlada dalga sürer: 28 birim sağdaki tarla geriden gelir.
    expect(cropSwayFrame(3, 0), isNot(cropSwayFrame(3, 28)));
    for (var t = 0.0; t < 40; t += .7) {
      expect(cropSwayFrame(t, 412), inInclusiveRange(0, kCropSwayFrames - 1));
    }
  });

  test('PREVIEW=1: ekin ve tavuk önizleme sayfalarını yazar', () async {
    if (!previewEnabled) return;

    await writeSheet(
      'build/previews/farm/crops_sway.png',
      [
        for (final crop in _crops)
          for (final gust in const [false, true])
            [
              for (var i = 0; i < kCropSwayFrames; i++)
                _compositeOnPlot(
                    frameOf(paintCropSway(crop, 3, _summerDay, gust: gust), i),
                    _summerDay),
            ],
      ],
      scale: 5,
    );

    // 1) Ekinler × aşamalar (30×16 tarlanın üstünde, yaz gündüz).
    final cropRowsDay = <List<PixelCanvas>>[
      for (final crop in [..._crops, 'unknown'])
        [
          for (var s = 0; s <= 3; s++)
            _compositeOnPlot(paintCrop(crop, s, _summerDay), _summerDay),
        ],
    ];
    await writeSheet(
      'build/previews/farm/crops_day.png',
      cropRowsDay,
      scale: 5,
    );

    // 2) Ekinler olgun hâl: ilkbahar-gündüz, yaz-gündüz, sonbahar-gece, kış-gündüz.
    final cropSeasons = <List<PixelCanvas>>[
      for (final crop in _crops)
        [
          for (final t in _times) _compositeOnPlot(paintCrop(crop, 3, t), t),
        ],
    ];
    await writeSheet(
      'build/previews/farm/crops_times.png',
      cropSeasons,
      scale: 5,
      bg: const ui.Color(0xFF5D8A56),
    );

    // 3) Tavuklar: satırlar = varyantlar (beyaz, kahverengi, civciv), sütunlar = kareler (0..4)
    // + karşılaştırma için mevcut 10×9 kızılgerdan kuşu son satırda.
    final chickenRows = <List<PixelCanvas>>[
      for (var v = 0; v < 3; v++)
        [for (var f = 0; f < 5; f++) paintChicken(f, v, _summerDay)],
      [for (var f = 0; f < 5; f++) paintBird(f, _summerDay)],
    ];
    await writeSheet(
      'build/previews/farm/chickens_day.png',
      chickenRows,
      scale: 8,
    );

    // 4) Tavuklar gece ve kış zemini.
    final chickenNightWinter = <List<PixelCanvas>>[
      for (var v = 0; v < 3; v++)
        [for (var f = 0; f < 5; f++) paintChicken(f, v, _autumnNight)],
      for (var v = 0; v < 3; v++)
        [for (var f = 0; f < 5; f++) paintChicken(f, v, _winterDay)],
    ];
    await writeSheet(
      'build/previews/farm/chickens_times.png',
      chickenNightWinter,
      scale: 8,
      bg: const ui.Color(0xFFD6E2F0),
    );
  });
}
