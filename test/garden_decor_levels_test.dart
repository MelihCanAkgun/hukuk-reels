import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_decor_any.dart';
import 'package:hukuk_reels/features/garden/garden_decor_levels.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _times = [
  GardenTime(GardenSeason.spring, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.winter, GardenPhase.day, true, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5),
];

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

int _opaqueCount(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if ((c.pixel(x, y).a * 255).round() == 255) n++;
    }
  }
  return n;
}

int _nonTransparentCount(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

PixelCanvas _composite(String kind, int variant, int level, GardenTime t) {
  final base = paintAnyKind(kind, variant, t);
  final overlay = paintLevelOverlay(kind, variant, level, t);
  return PixelCanvas(base.width, base.height)
    ..blit(base, 0, 0)
    ..blit(overlay, 0, 0);
}

void main() {
  test('her yükseltilebilir türde boyut, şeffaflık, doluluk ve seviye farkı',
      () {
    expect(kMaxItemLevel, 3);
    for (final kind in kUpgradableKinds) {
      final spec = gardenKind(kind);
      expect(spec, isNotNull, reason: kind);
      final minOpaque = max(6.0, spec!.w * spec.h / 40.0);

      for (var v = 0; v < spec.variants; v++) {
        for (final t in _times) {
          final lv1 = paintLevelOverlay(kind, v, 1, t);
          final lv2 = paintLevelOverlay(kind, v, 2, t);
          final lv3 = paintLevelOverlay(kind, v, 3, t);

          for (final (lv, c) in [(1, lv1), (2, lv2), (3, lv3)]) {
            expect((c.width, c.height), (spec.w, spec.h),
                reason: '$kind v$v lv$lv');
          }

          expect(_nonTransparentCount(lv1), 0,
              reason: '$kind v$v lv1 tamamen şeffaf olmalı');
          expect(_opaqueCount(lv2), greaterThanOrEqualTo(minOpaque),
              reason: '$kind v$v lv2 en az $minOpaque opak piksel içermeli');
          expect(_opaqueCount(lv3), greaterThanOrEqualTo(minOpaque),
              reason: '$kind v$v lv3 en az $minOpaque opak piksel içermeli');
          expect(_sig(lv3), isNot(_sig(lv2)),
              reason: '$kind v$v lv3, lv2 ile farklı olmalı');
        }
      }
    }
  });

  test('mevsim ve gece görünümü her türde değişir', () {
    for (final kind in kUpgradableKinds) {
      final summer2 = paintLevelOverlay(kind, 0, 2, _times[1]);
      final winter2 = paintLevelOverlay(kind, 0, 2, _times[3]);
      expect(_sig(summer2), isNot(_sig(winter2)),
          reason: '$kind lv2 kışın yazdan farklı olmalı');

      final day3 = paintLevelOverlay(kind, 0, 3, _times[2]);
      final night3 = paintLevelOverlay(kind, 0, 3, _times[4]);
      expect(_sig(day3), isNot(_sig(night3)),
          reason: '$kind lv3 gece gündüzden farklı olmalı');
    }
  });

  test('PREVIEW=1: seviye yükseltme önizleme sayfası', () async {
    if (!previewEnabled) return;
    final rows = <List<PixelCanvas>>[];
    final previewTimes = [
      _times[1], // yaz gündüz
      _times[3], // kış gündüz
      _times[4], // sonbahar gece
    ];
    for (final kind in kUpgradableKinds) {
      final spec = gardenKind(kind)!;
      for (var v = 0; v < spec.variants; v++) {
        rows.add([
          for (final t in previewTimes)
            for (var lv = 1; lv <= kMaxItemLevel; lv++)
              _composite(kind, v, lv, t),
        ]);
      }
    }
    await writeSheet(
      '/private/tmp/claude-501/s/303793203869/scratchpad/preview/levels.png',
      rows,
      scale: 4,
    );
  });
}
