// Gelip gidenler: kamyon, tüccarın arabası ve tezgâhı, elde taşınanlar. Oyun
// bunları ilk çizimin sayılarıyla yerine koyar; ölçü ve taban satırı aynı
// kalmalı.
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life_art.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/carry.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart' show newLook;
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

const _who = [
  'hakim', 'katip', 'postaci', 'teyze', 'cocuk', 'asci', 'ressam', 'kaptan', //
  'ari', kMerchantWho,
];

/// Anahtar → (ilk çizim, yan yana kare sayısı).
final _firsts = <String, (PixelCanvas Function(GardenTime), int)>{
  'truck1': ((t) => paintTruckSheet(true, t), 4),
  'truck0': ((t) => paintTruckSheet(false, t), 4),
  'cart': (paintCartSheet, 3),
  'stall': (paintStallBase, 1),
  for (var f = 0; f < kStallTopFrames; f++)
    'awn$f': ((t) => paintStallTop(f, t), 1),
  'env': (paintEnvelope, 1),
  'basket': (paintBasket, 1),
  'crate': (paintCrate, 1),
  'bag': (paintBag, 1),
  'churn': (paintChurn, 1),
  'lantern': (paintLantern, 1),
  for (final w in _who) 'u:$w': ((t) => paintUmbrella(w, t), 1),
};

GardenTime _at(GardenSeason s) => GardenTime(s, GardenPhase.day, false, .5);

Art _frame(Art sheet, int f, int frames) {
  final w = sheet.w ~/ frames;
  return Art(w, sheet.h)..blit(sheet, -f * w, 0);
}

int _bottom(Art a) {
  for (var y = a.h - 1; y >= 0; y--) {
    for (var x = 0; x < a.w; x++) {
      if (a.at(x, y) != Tone.none) return y;
    }
  }
  return -1;
}

String _cells(Art a) => String.fromCharCodes(a.cells);

void main() {
  testWidgets('ölçü ve taban satırı ilk çizimle aynı', (tester) async {
    await tester.runAsync(() async {
      // İlk çizim istenir; yeni görünümde kendisi de değişen olmasın.
      newLook.value = false;
      for (final s in [GardenSeason.summer, GardenSeason.winter]) {
        for (final MapEntry(:key, value: (first, frames)) in _firsts.entries) {
          final old = first(_at(s));
          final a = carryArt(key, old.width, old.height, s);
          expect(a, isNotNull, reason: key);
          expect((a!.w, a.h), (old.width, old.height), reason: '$key ölçüsü');
          final img = await old.toImage();
          final d = (await img.toByteData())!;
          final w = old.width ~/ frames;
          for (var f = 0; f < frames; f++) {
            var base = -1;
            for (var y = 0; y < old.height; y++) {
              for (var x = 0; x < w; x++) {
                if (d.getUint8((y * old.width + f * w + x) * 4 + 3) > 200) {
                  base = y;
                }
              }
            }
            expect(_bottom(_frame(a, f, frames)), base,
                reason: '$key kare $f ${s.name} tabanı');
          }
          img.dispose();
        }
      }
    });
  });

  test('yeni dilin kuralları: az ton, benek ve kara çizgi yok', () {
    for (final s in GardenSeason.values) {
      for (final MapEntry(:key, value: (first, frames)) in _firsts.entries) {
        final old = first(_at(s));
        final a = carryArt(key, old.width, old.height, s)!;
        for (var f = 0; f < frames; f++) {
          final one = _frame(a, f, frames);
          checkPiece('$key kare $f ${s.name}', Piece(one, ay: _bottom(one)),
              one.w, one.h,
              tones: 26, lone: .09);
        }
      }
    }
  });

  test('kişiler, hayvanlar ve ufak işaretler ilk çizimde kalır', () {
    for (final key in ['flame0', 'flame1', 'heart', 'zz0', 'v:ari', 'cow:0']) {
      expect(carryArt(key, 16, 16, GardenSeason.summer), isNull, reason: key);
    }
  });

  test('tezgâhta satıcının yeri boş, tekerler aynı yerde', () {
    final base = carryArt('stall', 48, 48, GardenSeason.summer)!;
    // Satıcı ayağı (24, 46 - kStallStand) olan 18 piksellik resimdir.
    for (var y = 0; y < 30; y++) {
      for (var x = 15; x < 33; x++) {
        expect(base.at(x, y), Tone.none, reason: 'tezgâhın ortası ($x, $y)');
      }
    }
    for (final x in [10, 38]) {
      expect(base.at(x, 42), isNot(Tone.none), reason: 'tezgâh tekeri $x');
    }
    final truck =
        _frame(carryArt('truck0', 120, 24, GardenSeason.summer)!, 2, 4);
    for (final x in [6, 22]) {
      expect(truck.at(x, 19), isNot(Tone.none), reason: 'kamyon tekeri $x');
    }
    final cart = _frame(carryArt('cart', 144, 34, GardenSeason.summer)!, 1, 3);
    for (final x in [11, 33]) {
      expect(cart.at(x, 28), isNot(Tone.none), reason: 'araba tekeri $x');
    }
  });

  test('yük, mevsim ve esinti görünür', () {
    Art of(String key, int w, int h, [GardenSeason s = GardenSeason.summer]) =>
        carryArt(key, w, h, s)!;
    expect(_cells(of('truck1', 120, 24)), isNot(_cells(of('truck0', 120, 24))));
    for (final (key, w, h) in [
      ('truck1', 120, 24),
      ('cart', 144, 34),
      ('stall', 48, 48),
      ('awn0', 48, 48),
      ('env', 44, 54),
    ]) {
      expect(_cells(of(key, w, h, GardenSeason.winter)),
          isNot(_cells(of(key, w, h))),
          reason: '$key kışın aynı');
    }
    expect({for (var f = 0; f < 3; f++) _cells(of('awn$f', 48, 48))},
        hasLength(3));
    expect({for (final w in _who) _cells(of('u:$w', 21, 30))},
        hasLength(greaterThan(6)));
  });
}
