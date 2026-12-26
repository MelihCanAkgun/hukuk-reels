// Tarlalar ve ekim yatakları yere sürülmüş topraktır: kutu ya da çerçeve
// yoktur, bitişik tarlalar tek tarla olur.
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_soil.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

const _day = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _snowy = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);

GardenItem _plot(String uid, int x, int y, {int dir = 0}) =>
    GardenItem(uid, 'cropPlot', x, y, dir: dir);

int _solid(PixelCanvas c, Iterable<(int, int)> at) =>
    at.where((p) => c.pixel(p.$1, p.$2).a > .95).length;

void main() {
  test('Komşuluk yalnız tam bitişik tarlalardan gelir', () {
    final a = _plot('a', 100, 100);
    final all = [
      a,
      _plot('n', 100, 88),
      _plot('e', 128, 100),
      _plot('yakin', 73, 100), // bir nokta içeride: bitişik değil
      const GardenItem('bench', 'bench', 100, 112),
    ];
    expect(plotLook(a, all) & 15, kPlotN | kPlotE);
    // Eldeki tarla komşu sayılmaz; kendisi de eldeyken yalnızdır.
    expect(plotLook(a, all, skip: (u) => u == 'n') & 15, kPlotE);
    expect(plotLook(a, all, skip: (u) => u == 'a') & 15, 0);
    for (final it in all) {
      expect(plotLook(it, all), inInclusiveRange(0, kPlotLooks - 1));
    }
  });

  test('Yan duran tarla kendi boyuyla ve yalnız aynı doğrultuyla birleşir', () {
    final a = _plot('a', 100, 100, dir: 1);
    final all = [
      a,
      _plot('n', 100, 72, dir: 3),
      _plot('e', 112, 100, dir: 1),
      _plot('s', 100, 128), // öne bakıyor: karıkları yatay
      _plot('w', 72, 100, dir: 1), // ön tarlanın aralığı, yanda uzak
    ];
    expect(plotLook(a, all) & 15, kPlotN | kPlotE);
    expect(plotLook(all[1], all) & 15, kPlotS);
    expect(plotLook(all[2], all) & 15, kPlotW);
    expect(plotLook(all[3], all) & 15, 0);
    // Ön ile arka aynı boydadır, birleşir.
    final f = _plot('f', 0, 0), b = _plot('b', 28, 0, dir: 2);
    expect(plotLook(f, [f, b]) & 15, kPlotE);
    expect(plotLook(b, [f, b]) & 15, kPlotW);
  });

  test('Yan ve arka toprak da bitişik kenarda kesintisizdir', () {
    for (final t in const [_day, _snowy]) {
      for (final (dir, x0, x1, y0, y1) in const [
        (1, 4, 15, 4, 31),
        (2, 3, 30, 6, 17),
      ]) {
        final box = lookBox('cropPlot', dir);
        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          for (var look = 0; look < kPlotLooks; look++) {
            final c = paintPlotSoil(look, lv, t, dir: dir);
            expect((c.width, c.height), (box.w, box.h));
            for (final (bit, inn, out, flat) in [
              (kPlotN, y0, y0 - 1, true),
              (kPlotS, y1, y1 + 1, true),
              (kPlotW, x0, x0 - 1, false),
              (kPlotE, x1, x1 + 1, false),
            ]) {
              if (look & bit == 0) continue;
              final at = 'yön $dir L$lv görünüş $look kenar $bit';
              // Uçlar açık kenara değebilir; ortası dolu olmalı.
              final mid = [
                for (var i = (flat ? x0 : y0) + 4;
                    i <= (flat ? x1 : y1) - 4;
                    i++)
                  flat ? (i, inn) : (inn, i)
              ];
              expect(_solid(c, mid), mid.length, reason: at);
              // Dışarıda ne toprak ne süs: orası komşunun.
              final over = [
                for (var i = 0; i < (flat ? c.width : c.height); i++)
                  flat ? (i, out) : (out, i)
              ].where((q) => c.pixel(q.$1, q.$2).a > 0);
              expect(over, isEmpty, reason: at);
            }
          }
        }
      }
    }
  });

  test('Yanda karıklar dikey iner', () {
    // Sırt sütunları hendeklerden açıktır.
    final c = paintPlotSoil(15, 1, _day, dir: 1);
    double light(int x) => [
          for (var y = 4; y <= 31; y++) c.pixel(x, y).computeLuminance()
        ].reduce((a, b) => a + b);
    for (final ridge in const [5, 9, 13]) {
      for (final furrow in const [8, 12]) {
        expect(light(ridge), greaterThan(light(furrow) * 1.3));
      }
    }
  });

  test('Bitişik kenarda toprak kesintisizdir, açık kenar seyrelir', () {
    for (final t in const [_day, _snowy]) {
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final alone = paintPlotSoil(0, lv, t);
        final mid = paintPlotSoil(15, lv, t);
        expect((alone.width, alone.height), (34, 20));
        final right = [for (var y = 6; y <= 17; y++) (30, y)];
        final below = [for (var x = 3; x <= 30; x++) (x, 17)];
        expect(_solid(mid, right), right.length, reason: 'L$lv');
        expect(_solid(mid, below), below.length, reason: 'L$lv');
        // Komşunun yerine taşmaz.
        expect(_solid(mid, [for (var y = 0; y < 20; y++) (31, y)]), 0);
        expect(_solid(mid, [for (var x = 0; x < 34; x++) (x, 5)]), 0);
        if (lv == 1) expect(_solid(alone, right), lessThan(right.length));
      }
    }
  });

  test('Ekim yatağı kasa değil, köşeleri boş bir toprak tümseğidir', () {
    final c = paintBedSoil(_day);
    expect((c.width, c.height), (28, 12));
    expect(_solid(c, const [(0, 0), (27, 0), (0, 11), (27, 11)]), 0);
    expect(_solid(c, [for (var x = 6; x < 22; x++) (x, 6)]), 16);
  });
}
