import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/homes.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

/// Parçaları alt kenarlarından hizalayıp çimen (kışın kar) üstünde dizer.
Art _row(List<Piece> pieces, GardenSeason s, {int extra = 24}) {
  final h = pieces.map((p) => p.art.h).reduce((a, b) => a > b ? a : b) + 14;
  final w = pieces.fold(8, (v, p) => v + p.art.w + extra);
  final ground = s == GardenSeason.winter ? Tone.stone4 : Tone.grass3;
  final scene = Scene(Art(w, h)..rect(0, 0, w, h, ground));
  var x = 8;
  for (final p in pieces) {
    scene.put(p, x + p.ax, h - 8);
    x += p.art.w + extra;
  }
  return scene.paint();
}

Art _stack(List<Art> rows) {
  final out = Art(rows.map((r) => r.w).reduce((a, b) => a > b ? a : b),
      rows.fold(0, (v, r) => v + r.h));
  var y = 0;
  for (final r in rows) {
    out.blit(r, 0, y);
    y += r.h;
  }
  return out;
}

Piece _hut(String kind, int dir, int level,
        [GardenSeason s = GardenSeason.summer]) =>
    homesPiece(kind, 0, dir, level, s)!;

void main() {
  test('evin beş seviyesi kurala uyar', () {
    for (var lv = 1; lv <= 5; lv++) {
      final look = homeLook(lv);
      for (final s in GardenSeason.values) {
        final p = homePiece(lv, s);
        checkPiece('ev $lv ${s.name}', p, look.w, look.h, tones: 27);
        expect((p.ax, p.ay), (look.door, look.h - 1));
        expect(p.ax, lessThanOrEqualTo(47));
      }
      final summer = homePiece(lv, GardenSeason.summer).art;
      expect(homePiece(lv, GardenSeason.winter).art.cells, isNot(summer.cells));
      expect(homePiece(lv, GardenSeason.autumn).art.cells, isNot(summer.cells));
    }
    final sizes = [for (var lv = 1; lv <= 5; lv++) homeLook(lv)];
    for (var i = 1; i < sizes.length; i++) {
      expect(sizes[i].w, greaterThan(sizes[i - 1].w));
      expect(sizes[i].h, greaterThan(sizes[i - 1].h));
    }
  });

  test('baca, pencere ve saçak resimle tutar', () {
    for (var lv = 1; lv <= 5; lv++) {
      final look = homeLook(lv), a = homePiece(lv, GardenSeason.summer).art;
      // Duman baca ağzından çıkar.
      expect(a.at(look.chimney.x, look.chimney.y), isNot(Tone.none),
          reason: 'ev $lv baca');
      // Işık havuzu yanan bir pencerenin altına düşer.
      for (final x in look.windows) {
        expect([for (var y = look.h ~/ 2; y < look.h; y++) a.at(x - 2, y)],
            anyElement(anyOf(Tone.glow0, Tone.glow1)),
            reason: 'ev $lv pencere $x');
      }
      final (x0, x1, up) = look.eave;
      expect(x0, lessThan(x1));
      expect(a.at((x0 + x1) ~/ 2, look.h - 1 - up), isNot(Tone.none),
          reason: 'ev $lv saçak');
    }
  });

  test('kulübeler her seviyede ve yönde aynı kutuda', () {
    const boxes = {
      'catHouse': (38, 36, 19),
      'toolShed': (46, 46, 23),
      'builderHut': (26, 32, 13),
    };
    for (final MapEntry(key: kind, value: (w, h, ax)) in boxes.entries) {
      for (var dir = 0; dir < 3; dir++) {
        for (var lv = 1; lv <= 5; lv++) {
          for (final s in GardenSeason.values) {
            final p = _hut(kind, dir, lv, s);
            checkPiece('$kind $dir $lv ${s.name}', p, w, h, tones: 24);
            expect((p.ax, p.ay), (ax, h - 1));
          }
        }
      }
    }
    expect(homesPiece('bench', 0, 0, 1, GardenSeason.summer), isNull);
  });

  test('kulübeler oyunun kapısından dört yönde de gelir', () {
    for (final kind in const ['catHouse', 'toolShed', 'builderHut']) {
      for (final dir in facingCycle(kind)) {
        final first = look2(kind, 0, dir, 1, GardenSeason.summer)!;
        for (var lv = 1; lv <= 5; lv++) {
          for (final s in GardenSeason.values) {
            final p = look2(kind, 0, dir, lv, s)!;
            final at = '$kind yön $dir seviye $lv ${s.name}';
            expect((
              p.art.w,
              p.art.h,
              p.ax,
              p.ay
            ), (
              first.art.w,
              first.art.h,
              first.ax,
              first.ay
            ), reason: at);
            expect([
              for (var x = 0; x < p.art.w; x++)
                if (p.art.at(x, p.ay) != Tone.none) x
            ], isNotEmpty, reason: '$at yere basmıyor');
          }
        }
      }
    }
  });

  test('kedinin kapısı ax-3 üstünde, gözleri karanlığa düşer', () {
    for (var lv = 1; lv <= 5; lv++) {
      for (final s in GardenSeason.values) {
        for (var dir = 0; dir < 3; dir++) {
          final p = _hut('catHouse', dir, lv, s);
          // Oyun içerideki kedinin gözlerini buralara çizer.
          for (final x in [p.ax - 5, p.ax - 1]) {
            expect(p.art.at(x, p.ay - 5), Tone.wood0,
                reason: 'kedi evi $lv yön $dir ${s.name}');
          }
        }
      }
    }
  });

  test('önizlemeler', () async {
    for (final (name, seasons) in const [
      ('ev_seviyeler', [GardenSeason.summer, GardenSeason.winter]),
      ('ev_mevsimler', [GardenSeason.spring, GardenSeason.autumn]),
    ]) {
      await savePng(
          'build/previews/yeni/$name.png',
          _stack([
            for (final s in seasons)
              _row([for (var lv = 1; lv <= 5; lv++) homePiece(lv, s)], s)
          ]),
          4);
    }
    // Tür başına: satırlar ön, yan, arka; sütunlar seviye.
    for (final (name, kind, levels) in const [
      ('ev_kedi', 'catHouse', 5),
      ('ev_alet', 'toolShed', 5),
      ('ev_usta', 'builderHut', 1),
    ]) {
      for (final (suffix, s) in const [
        ('', GardenSeason.summer),
        ('_kis', GardenSeason.winter),
      ]) {
        await savePng(
            'build/previews/yeni/$name$suffix.png',
            _stack([
              for (var dir = 0; dir < 3; dir++)
                _row([
                  for (var lv = 1; lv <= levels; lv++) _hut(kind, dir, lv, s)
                ], s, extra: 16)
            ]),
            6);
      }
    }
  });
}
