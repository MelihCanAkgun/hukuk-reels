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

GardenItem _plot(String uid, int x, int y) => GardenItem(uid, 'cropPlot', x, y);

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
