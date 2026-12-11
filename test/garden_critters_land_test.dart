import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_critters_land.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumnDay = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);
const _summerNight =
    GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);

const _times = [_springDay, _summerDay, _autumnDay, _winterDay, _summerNight];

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

int _bottomOpaqueY(PixelCanvas c) {
  var bottom = -1;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) bottom = y;
    }
  }
  return bottom;
}

bool _hasOpaqueOnRow(PixelCanvas c, int y) {
  for (var x = 0; x < c.width; x++) {
    if (c.pixel(x, y).a > 0) return true;
  }
  return false;
}

void main() {
  test('tavşan sabitleri ve tüm kare boyutları tamdır', () {
    expect((kBunnyW, kBunnyH), (12, 11));
    expect(kBunnyAnchor, (6, 10));
    expect(kBunnyFrames, 6);

    for (final t in _times) {
      for (var f = 0; f < kBunnyFrames; f++) {
        final c = paintBunny(f, t);
        expect((c.width, c.height), (kBunnyW, kBunnyH), reason: 'bunny f$f $t');
      }
    }
  });

  test('sincap sabitleri ve tüm kare boyutları tamdır', () {
    expect((kSquirrelW, kSquirrelH), (12, 12));
    expect(kSquirrelAnchor, (6, 11));
    expect(kSquirrelFrames, 6);

    for (final t in _times) {
      for (var f = 0; f < kSquirrelFrames; f++) {
        final c = paintSquirrel(f, t);
        expect((c.width, c.height), (kSquirrelW, kSquirrelH),
            reason: 'squirrel f$f $t');
      }
    }
  });

  test('tavşan ve sincap karelerinin tümü birbirinden farklıdır', () {
    for (final t in [_summerDay, _winterDay]) {
      final bunnySigs = {
        for (var f = 0; f < kBunnyFrames; f++) _sig(paintBunny(f, t)),
      };
      expect(bunnySigs.length, kBunnyFrames, reason: 'tavşan kareleri $t');

      final squirrelSigs = {
        for (var f = 0; f < kSquirrelFrames; f++) _sig(paintSquirrel(f, t)),
      };
      expect(squirrelSigs.length, kSquirrelFrames,
          reason: 'sincap kareleri $t');
    }
  });

  test('yerde duran karelerin ayak pikselleri en alt satıra değer', () {
    for (final t in [_summerDay, _winterDay]) {
      // Tavşan: kare 3 (havada zıplama) hariç tüm karelerde ayaklar y=10'da.
      for (var f = 0; f < kBunnyFrames; f++) {
        final c = paintBunny(f, t);
        if (f == 3) {
          expect(_bottomOpaqueY(c), lessThan(kBunnyH - 1),
              reason: 'havada tavşan y=10 üstünde olmalı');
        } else {
          expect(_hasOpaqueOnRow(c, kBunnyH - 1), isTrue,
              reason: 'tavşan f$f ayakları y=10 satırına değmeli');
        }
      }

      // Sincap: tüm karelerde ayaklar y=11 satırına değer.
      for (var f = 0; f < kSquirrelFrames; f++) {
        final c = paintSquirrel(f, t);
        expect(_hasOpaqueOnRow(c, kSquirrelH - 1), isTrue,
            reason: 'sincap f$f ayakları y=11 satırına değmeli');
      }
    }
  });

  test('yaz ve kış kürkleri her karede birbirinden farklıdır', () {
    for (var f = 0; f < kBunnyFrames; f++) {
      final summer = paintBunny(f, _summerDay);
      final winter = paintBunny(f, _winterDay);
      expect(_sig(summer) == _sig(winter), isFalse, reason: 'tavşan f$f');
    }
    for (var f = 0; f < kSquirrelFrames; f++) {
      final summer = paintSquirrel(f, _summerDay);
      final winter = paintSquirrel(f, _winterDay);
      expect(_sig(summer) == _sig(winter), isFalse, reason: 'sincap f$f');
    }
  });

  test('gece gölgelemesi gündüzden farklıdır ve kare sarması güvenlidir', () {
    expect(
      _sig(paintBunny(0, _summerDay)) == _sig(paintBunny(0, _summerNight)),
      isFalse,
    );
    expect(
      _sig(paintSquirrel(0, _summerDay)) ==
          _sig(paintSquirrel(0, _summerNight)),
      isFalse,
    );
    expect(
      _sig(paintBunny(-1, _summerDay)),
      _sig(paintBunny(kBunnyFrames - 1, _summerDay)),
    );
    expect(
      _sig(paintSquirrel(kSquirrelFrames, _summerDay)),
      _sig(paintSquirrel(0, _summerDay)),
    );
  });

  test('PREVIEW=1: çimen ve kar zeminli önizleme sayfalarını yazar', () async {
    if (!previewEnabled) return;

    final rows = <List<PixelCanvas>>[
      [for (var f = 0; f < kBunnyFrames; f++) paintBunny(f, _summerDay)],
      [for (var f = 0; f < kBunnyFrames; f++) paintBunny(f, _winterDay)],
      [for (var f = 0; f < kSquirrelFrames; f++) paintSquirrel(f, _summerDay)],
      [for (var f = 0; f < kSquirrelFrames; f++) paintSquirrel(f, _winterDay)],
    ];

    await writeSheet(
      'build/previews/critters_land.png',
      rows,
      scale: 8,
    );
    await writeSheet(
      'build/previews/critters_land_snow.png',
      rows,
      scale: 8,
      bg: const ui.Color(0xFFE8EEF6),
    );
  });
}
