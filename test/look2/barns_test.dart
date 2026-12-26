import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_ranch.dart'
    show penArea;
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/barns.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

const _kinds = ['barn', 'chickenCoop', 'cowShed', 'sheepPen'];
const _pens = ['cowShed', 'sheepPen'];

Piece _piece(String kind, int dir, int level,
        [GardenSeason s = GardenSeason.summer]) =>
    barnsPiece(kind, 0, dir, level, s)!;

int _differing(Art a, Art b) => [
      for (var i = 0; i < a.cells.length; i++)
        if (a.cells[i] != b.cells[i]) i
    ].length;

void main() {
  tearDown(() => newLook.value = false);

  test('her yön, seviye ve mevsim eski çizimin kutusunda, kurala uygun', () {
    for (final kind in _kinds) {
      for (var dir = 0; dir < 3; dir++) {
        newLook.value = false;
        final old = lookBox(kind, dir);
        for (var lv = 1; lv <= 5; lv++) {
          for (final s in GardenSeason.values) {
            final p = _piece(kind, dir, lv, s);
            final at = '$kind yön $dir seviye $lv ${s.name}';
            // Ağıl tek eşya değil, avlu + çit + sığınaktır: tonu boldur.
            checkPiece(at, p, old.w, old.h,
                tones: _pens.contains(kind) ? 34 : 30);
            expect((p.ax, p.ay), (old.ax, old.ay), reason: at);
          }
        }
      }
    }
  });

  test('motorun sorduğu dört yön de çizilir, sol yan sağın aynasıdır', () {
    newLook.value = true;
    for (final kind in _kinds) {
      expect(facingCycle(kind), [0, 1, 2, 3]);
      for (final dir in facingCycle(kind)) {
        expect(look2(kind, 0, dir, 3, GardenSeason.summer), isNotNull);
      }
      final right = look2(kind, 0, 1, 3, GardenSeason.summer)!.art;
      final left = look2(kind, 0, 3, 3, GardenSeason.summer)!.art;
      for (var y = 0; y < right.h; y++) {
        for (var x = 0; x < right.w; x++) {
          expect(left.at(x, y), right.at(right.w - 1 - x, y));
        }
      }
    }
    expect(barnsPiece('well', 0, 0, 1, GardenSeason.summer), isNull);
  });

  test('seviye ve mevsim biçimi değiştirir', () {
    for (final kind in _kinds) {
      for (var dir = 0; dir < 3; dir++) {
        for (var lv = 2; lv <= 5; lv++) {
          expect(
              _differing(
                  _piece(kind, dir, lv - 1).art, _piece(kind, dir, lv).art),
              greaterThan(100),
              reason: '$kind yön $dir: seviye $lv öncekine benziyor');
        }
        for (var lv = 1; lv <= 5; lv++) {
          expect(
              _differing(_piece(kind, dir, lv).art,
                  _piece(kind, dir, lv, GardenSeason.winter).art),
              greaterThan(60),
              reason: '$kind yön $dir seviye $lv: kışın kar yok');
        }
      }
    }
  });

  // Hayvanları motor avluya çizer. Avlu her yönde aynı yerde ve doludur;
  // saydam kalırsa motor yan yönlerde içini baştan başa gölgeler.
  test('avlu hayvanların bastığı yeri kaplar, yapılar gölge sözleşmesine uyar',
      () {
    for (final kind in _pens) {
      for (var dir = 0; dir < 3; dir++) {
        for (var lv = 1; lv <= 5; lv++) {
          for (final s in GardenSeason.values) {
            final p = _piece(kind, dir, lv, s);
            final area = penArea(kind, lv);
            expect((p.tall, p.wild), (0, true));
            for (var y = area.top.toInt(); y <= area.bottom.toInt(); y++) {
              for (var x = area.left.toInt(); x < area.right.toInt(); x++) {
                expect(p.art.at(p.ax + x, p.ay + y), isNot(Tone.none),
                    reason: '$kind yön $dir seviye $lv: avlu delik ($x, $y)');
              }
            }
          }
        }
      }
    }
    for (final kind in ['barn', 'chickenCoop']) {
      final p = _piece(kind, 0, 1);
      expect(p.tall, greaterThan(0));
      expect(p.wild, isFalse);
    }
  });

  // Ağıllar mevsimle renk değiştirir; baharda kiremidin açık tonları pembeye
  // döneceği için kullanılmaz.
  test('ağıllarda baharda pembeye dönen kiremit tonu kalmaz', () {
    for (final kind in _pens) {
      for (var dir = 0; dir < 3; dir++) {
        for (var lv = 1; lv <= 5; lv++) {
          final a = _piece(kind, dir, lv, GardenSeason.spring).art;
          for (var y = 0; y < a.h; y++) {
            for (var x = 0; x < a.w; x++) {
              expect(a.at(x, y), isNot(anyOf(Tone.roof3, Tone.roof4)));
            }
          }
        }
      }
    }
  });
}
