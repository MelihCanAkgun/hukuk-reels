import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/look2/garden/things.dart';
import 'package:hukuk_reels/features/look2/garden/things_live.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:hukuk_reels/features/look2/palette.dart';
import 'package:flutter_test/flutter_test.dart';

import 'check.dart';

/// Tür → (varyant sayısı, seviye sayısı, önden tuval, yandan tuval).
const _kinds = <String, (int, int, (int, int), (int, int))>{
  'bench': (1, 5, (26, 22), (16, 32)),
  'picketFence': (2, 5, (24, 20), (6, 36)),
  'lamp': (1, 5, (15, 42), (15, 42)),
  'mailbox': (1, 5, (15, 24), (15, 24)),
  'birdhouse': (2, 5, (16, 32), (16, 32)),
  'apiary': (1, 5, (18, 24), (18, 24)),
  'barrel': (2, 1, (13, 15), (13, 15)),
  'crates': (1, 1, (20, 18), (16, 28)),
  'haystack': (1, 1, (24, 19), (24, 19)),
  'barrow': (1, 1, (26, 17), (14, 28)),
  'woodpile': (1, 1, (26, 18), (18, 32)),
  'signpost': (1, 1, (22, 30), (16, 30)),
  'stump': (1, 1, (15, 12), (15, 12)),
  'log': (1, 1, (23, 11), (12, 28)),
  'rock': (2, 1, (16, 12), (16, 12)),
  'snowman': (1, 1, (20, 28), (20, 28)),
  'picnic': (1, 1, (32, 16), (16, 34)),
  'swing': (1, 5, (34, 36), (20, 48)),
  'well': (1, 5, (30, 40), (30, 40)),
  'fountain': (1, 5, (38, 32), (38, 32)),
};

Piece _piece(String kind, int variant, int dir, int level,
        [GardenSeason s = GardenSeason.summer]) =>
    thingsPiece(kind, variant, dir, level, s)!;

void main() {
  test('her tür, yön, seviye ve mevsim kurallara uyar', () {
    for (final MapEntry(key: kind, value: (variants, levels, front, side))
        in _kinds.entries) {
      for (var dir = 0; dir < 3; dir++) {
        final (w, h) = dir == 1 ? side : front;
        for (var v = 0; v < variants; v++) {
          for (var lv = 1; lv <= levels; lv++) {
            for (final s in GardenSeason.values) {
              checkPiece('$kind#$v>$dir@$lv ${s.name}',
                  _piece(kind, v, dir, lv, s), w, h,
                  lone: .12);
            }
          }
        }
      }
    }
  });

  test('seviyeler ve kış birbirinden ayrı çizilir', () {
    String sig(Piece p) => p.art.cells.join(',');
    for (final MapEntry(key: kind, value: (_, levels, _, _))
        in _kinds.entries) {
      for (var dir = 0; dir < 3; dir++) {
        final seen = <String>{
          for (var lv = 1; lv <= levels; lv++) sig(_piece(kind, 0, dir, lv))
        };
        expect(seen.length, levels, reason: '$kind yön $dir seviyeleri');
        // Kardan adam yalnız kışın görünür; ayrı bir yaz hâli yoktur.
        if (kind == 'snowman') continue;
        expect(sig(_piece(kind, 0, dir, 1, GardenSeason.winter)),
            isNot(sig(_piece(kind, 0, dir, 1))),
            reason: '$kind yön $dir karsız');
      }
    }
  });

  test('canlı kareler durağan resimden başlar ve aynı tuvalde kalır', () {
    for (final MapEntry(key: kind, value: n) in kLiveFrames.entries) {
      final (_, levels, front, side) = _kinds[kind]!;
      for (var dir = 0; dir < 3; dir++) {
        final (w, h) = dir == 1 ? side : front;
        for (var lv = 1; lv <= levels; lv++) {
          for (final s in GardenSeason.values) {
            final name = '$kind>$dir@$lv ${s.name}';
            if (kind == 'fountain' && s == GardenSeason.winter) {
              expect(livePiece(kind, 0, dir, lv, s, 1), isNull, reason: name);
              continue;
            }
            final still = _piece(kind, 0, dir, lv, s);
            final seen = <String>{};
            for (var f = 0; f < n; f++) {
              final p = livePiece(kind, 0, dir, lv, s, f)!;
              checkPiece('$name kare $f', p, w, h, lone: .12);
              expect((p.ax, p.ay, p.tall), (still.ax, still.ay, still.tall),
                  reason: name);
              seen.add(p.art.cells.join(','));
            }
            expect(
                livePiece(kind, 0, dir, lv, s, 0)!.art.cells, still.art.cells,
                reason: name);
            expect(seen.length, greaterThanOrEqualTo(n ~/ 2), reason: name);
          }
        }
      }
    }
    expect(livePiece('bench', 0, 0, 1, GardenSeason.summer, 0), isNull);
  });

  // ESYA=bench,lamp yalnız onları döker; EVRE=night gece hâlini.
  test('resim tabloları', () async {
    final env = Platform.environment;
    final only = env['ESYA']?.split(',');
    final phase = env['EVRE'] == 'night' ? GardenPhase.night : GardenPhase.day;
    for (final MapEntry(key: kind, value: (variants, levels, front, side))
        in _kinds.entries) {
      if (only != null && !only.contains(kind)) continue;
      for (final s in const [GardenSeason.summer, GardenSeason.winter]) {
        final cw = math.max(front.$1, side.$1) + 14;
        final ch = math.max(front.$2, side.$2) + 8;
        final cols = math.max(levels, variants);
        final rows = 3 * (levels > 1 ? variants : 1);
        final scene = Scene(Art(cols * cw, rows * ch)
          ..rect(0, 0, cols * cw, rows * ch, Tone.grass3));
        for (var r = 0; r < rows; r++) {
          final dir = r % 3, v = levels > 1 ? r ~/ 3 : 0;
          for (var c = 0; c < cols; c++) {
            final p = levels > 1
                ? _piece(kind, v, dir, c + 1, s)
                : _piece(kind, c, dir, 1, s);
            scene.put(p, c * cw + cw ~/ 2 - 3, r * ch + ch - 5);
          }
        }
        await _save('build/previews/kose/esya_${kind}_${s.name}.png', scene, s,
            phase, int.parse(env['KAT'] ?? '6'));
      }
    }
  });
}

Future<void> _save(
    String path, Scene scene, GardenSeason s, GardenPhase phase, int k) async {
  final a = scene.paint();
  final cells = Uint8List.fromList(a.cells);
  for (var i = 0; i < cells.length; i++) {
    if (cells[i] != 0 && scene.wild[i] == 1) cells[i] |= kWildBit;
  }
  final small = PixelCanvas(a.w, a.h)
    ..paintCells(cells, a.w, a.h, toneTable(GardenTime(s, phase, false, .5)));
  final big = PixelCanvas(a.w * k, a.h * k);
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      big.fillRect(ui.Rect.fromLTWH(x * k + .0, y * k + .0, k + .0, k + .0),
          small.pixel(x, y));
    }
  }
  final data =
      await (await big.toImage()).toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}
