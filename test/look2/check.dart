import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/look2/kit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Parçanın kuralları: boyu tabloya uyar, ayağı yere basar, az ton kullanır,
/// tek başına kalmış benek ve kalın siyah çizgi yoktur.
void checkPiece(String name, Piece p, int w, int h,
    {int tones = 16, double lone = .07}) {
  final a = p.art;
  expect((a.w, a.h), (w, h), reason: '$name ölçüsü');
  final used = <Tone, int>{};
  var full = 0, single = 0, foot = 0;
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = a.at(x, y);
      if (t == Tone.none) continue;
      full++;
      used[t] = (used[t] ?? 0) + 1;
      if (y == p.ay) foot++;
      var same = false;
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          if ((dx != 0 || dy != 0) && a.at(x + dx, y + dy) == t) same = true;
        }
      }
      if (!same) single++;
    }
  }
  expect(full, greaterThan(0), reason: '$name boş');
  expect(foot, greaterThan(0), reason: '$name yere basmıyor');
  expect(used.length, lessThanOrEqualTo(tones),
      reason: '$name çok renkli: ${used.keys.map((t) => t.name)}');
  // Küçük parçada göz, düğme gibi birkaç tek piksel serbesttir.
  expect(single, lessThanOrEqualTo(math.max(6, (full * lone).round())),
      reason: '$name benekli: $single/$full');
  expect((used[Tone.ink] ?? 0) / full, lessThan(.12),
      reason: '$name siyah çizgili');
}

/// Parçaları çimen üstünde, gölgeleriyle yan yana 5 kat büyütüp yazar.
Future<void> sheet(String name, List<Piece> pieces, {int width = 200}) async {
  var x = 6, y = 0, row = 0;
  final spots = <(Piece, int, int)>[];
  for (final p in pieces) {
    if (x + p.art.w + 6 > width && x > 6) {
      y += row + 10;
      x = 6;
      row = 0;
    }
    spots.add((p, x + p.ax, y));
    row = math.max(row, p.art.h);
    x += p.art.w + 10 + (p.tall * .42).round();
    // Satırın tabanı sonradan bilinir.
  }
  final rows = <int, int>{};
  for (final (p, _, top) in spots) {
    rows[top] = math.max(rows[top] ?? 0, p.art.h);
  }
  final s = Scene(
      Art(width, y + row + 14)..rect(0, 0, width, y + row + 14, Tone.grass3));
  for (final (p, px, top) in spots) {
    s.put(p, px, top + rows[top]! + 4);
  }
  await savePng('build/previews/kose/$name.png', s.paint(), 5);
}

Future<void> savePng(String path, Art art, int scale) async {
  final big = PixelCanvas(art.w * scale, art.h * scale);
  for (var y = 0; y < art.h; y++) {
    for (var x = 0; x < art.w; x++) {
      final t = art.at(x, y);
      if (t == Tone.none) continue;
      big.fillRect(
          ui.Rect.fromLTWH(
              x * scale + .0, y * scale + .0, scale + .0, scale + .0),
          t.color);
    }
  }
  final data =
      await (await big.toImage()).toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}
