import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_weather.dart';

void main() {
  Iterable<DateTime> minutes(DateTime from, int days) sync* {
    for (var m = 0; m < days * 24 * 60; m += 5) {
      yield from.add(Duration(minutes: m));
    }
  }

  test('kışın yağmur ve gökkuşağı yok; ara sıra tipi olur', () {
    var storms = 0, total = 0;
    for (final d in minutes(DateTime(2026, 12, 1), 20)) {
      total++;
      final w = GardenWeather.at(d, GardenSeason.winter, day: true);
      expect(w.rain, 0);
      expect(w.rainbow, 0);
      expect(w.storm, inInclusiveRange(0, 1));
      if (w.storm > .05) storms++;
    }
    expect(storms / total, inInclusiveRange(.03, .3));
    // Başka mevsimde tipi olmaz.
    for (final d in minutes(DateTime(2027, 4, 1), 5)) {
      expect(GardenWeather.at(d, GardenSeason.spring, day: true).storm, 0);
    }
  });

  test('ilkbaharda ara sıra yağar, şiddet 0..1, gökkuşağı yalnız gündüz', () {
    var rainy = 0, bows = 0, total = 0;
    for (final d in minutes(DateTime(2027, 4, 1), 30)) {
      total++;
      final w = GardenWeather.at(d, GardenSeason.spring, day: true);
      expect(w.rain, inInclusiveRange(0, 1));
      expect(w.rainbow, inInclusiveRange(0, 1));
      expect(w.rain > 0 && w.rainbow > 0, isFalse);
      if (w.raining) rainy++;
      if (w.rainbow > 0) bows++;
      expect(GardenWeather.at(d, GardenSeason.spring, day: false).rainbow, 0);
    }
    final share = rainy / total;
    expect(share, greaterThan(.04));
    expect(share, lessThan(.3));
    expect(bows, greaterThan(0));
  });

  test('aynı an her zaman aynı hava (iki telefon aynı yağmuru görür)', () {
    final d = DateTime(2027, 10, 12, 14, 37);
    final a = GardenWeather.at(d, GardenSeason.autumn, day: true);
    final b = GardenWeather.at(d, GardenSeason.autumn, day: true);
    expect((a.rain, a.rainbow), (b.rain, b.rainbow));
  });

  test('yağmur yumuşak başlar (ani sıçrama yok)', () {
    double? last;
    for (final d in minutes(DateTime(2027, 4, 1), 10)) {
      final r = GardenWeather.at(d, GardenSeason.spring, day: true).rain;
      if (last != null && last > 0 && r > 0) {
        expect((r - last).abs(), lessThan(.95));
      }
      last = r;
    }
  });

  test('farklı saat dilimindeki iki telefon aynı anda aynı havayı görür', () {
    for (var m = 0; m < 3 * 24 * 60; m += 7) {
      final utc = DateTime.utc(2027, 4, 9).add(Duration(minutes: m));
      final a = GardenWeather.at(utc, GardenSeason.spring, day: true);
      final b = GardenWeather.at(utc.toLocal(), GardenSeason.spring, day: true);
      expect(a.rain, b.rain);
    }
  });
}
