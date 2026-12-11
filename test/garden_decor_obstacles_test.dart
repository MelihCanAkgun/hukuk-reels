import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_decor_obstacles.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _times = [
  GardenTime(GardenSeason.spring, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.winter, GardenPhase.day, true, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5),
];

const _scaffoldSizes = [(8, 10), (24, 12), (46, 42), (60, 60)];
const _bubbleResources = ['honey', 'fruit', 'gold', 'heart'];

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

({int opaque, int bottom}) _stats(PixelCanvas c) {
  var opaque = 0;
  var bottom = -1;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) {
        opaque++;
        bottom = y;
      }
    }
  }
  return (opaque: opaque, bottom: bottom);
}

void main() {
  test('her engel tüm çeşitleme ve zamanlarda tam boyutta, alt 2 satıra değer',
      () {
    for (final e in kObstacleKinds.entries) {
      for (var v = 0; v < kObstacleVariants; v++) {
        for (final t in _times) {
          final c = paintObstacle(e.key, v, t);
          expect((c.width, c.height), (e.value.w, e.value.h),
              reason: '${e.key} v$v');
          final st = _stats(c);
          expect(st.opaque, greaterThan(e.value.w * e.value.h ~/ 8),
              reason: '${e.key} v$v');
          expect(st.bottom, greaterThanOrEqualTo(e.value.h - 2),
              reason: '${e.key} v$v');
        }
      }
    }
  });

  test('her engel türünün 3 çeşitlemesi birbirinden farklıdır', () {
    for (final kind in kObstacleKinds.keys) {
      final sigs = {
        for (var v = 0; v < kObstacleVariants; v++)
          _sig(paintObstacle(kind, v, _times[1])),
      };
      expect(sigs.length, kObstacleVariants, reason: kind);
    }
  });

  test('kış görünümü yaz görünümünden farklıdır', () {
    for (final kind in kObstacleKinds.keys) {
      for (var v = 0; v < kObstacleVariants; v++) {
        final summer = paintObstacle(kind, v, _times[1]);
        final winter = paintObstacle(kind, v, _times[3]);
        expect(_sig(summer) == _sig(winter), isFalse, reason: '$kind v$v');
      }
    }
    final hutSummer = paintBuilderHut(_times[1]);
    final hutWinter = paintBuilderHut(_times[3]);
    expect(_sig(hutSummer) == _sig(hutWinter), isFalse, reason: 'builderHut');
  });

  test('usta kulübesi 18×20 boyutunda, zemine oturur ve gece farklıdır', () {
    for (final t in _times) {
      final c = paintBuilderHut(t);
      expect((c.width, c.height), (18, 20));
      final st = _stats(c);
      expect(st.opaque, greaterThan(18 * 20 ~/ 4));
      expect(st.bottom, greaterThanOrEqualTo(18));
    }
    expect(
      _sig(paintBuilderHut(_times[2])) == _sig(paintBuilderHut(_times[4])),
      isFalse,
      reason: 'gece pencere ışığı',
    );
  });

  test('inşaat iskelesi tüm boyutlarda tam, <%45 opak ve 4 karede hareketli',
      () {
    for (final (w, h) in _scaffoldSizes) {
      final frameSigs = <String>{};
      for (var f = 0; f < 4; f++) {
        final c = paintScaffold(w, h, f);
        expect((c.width, c.height), (w, h), reason: '${w}x$h f$f');
        final st = _stats(c);
        final ratio = st.opaque / (w * h);
        expect(ratio, greaterThan(0.08), reason: '${w}x$h f$f');
        expect(ratio, lessThan(0.45), reason: '${w}x$h f$f ($ratio)');
        expect(st.bottom, greaterThanOrEqualTo(h - 2), reason: '${w}x$h f$f');
        frameSigs.add(_sig(c));
      }
      expect(frameSigs.length, 4, reason: '${w}x$h kareler farklı olmalı');
    }
  });

  test('toplama baloncukları 13×15, kaynaklar arası ve kareler arası farklı',
      () {
    for (var f = 0; f < 2; f++) {
      final resSigs = <String>{};
      for (final res in _bubbleResources) {
        final c = paintCollectBubble(res, f);
        expect((c.width, c.height), (13, 15), reason: '$res f$f');
        final st = _stats(c);
        expect(st.opaque, greaterThan(13 * 15 ~/ 3), reason: '$res f$f');
        expect(st.bottom, greaterThanOrEqualTo(13), reason: '$res f$f');
        resSigs.add(_sig(c));
      }
      expect(resSigs.length, _bubbleResources.length, reason: 'kaynaklar f$f');
    }
    for (final res in _bubbleResources) {
      expect(
        _sig(paintCollectBubble(res, 0)) == _sig(paintCollectBubble(res, 1)),
        isFalse,
        reason: '$res parlama karesi',
      );
    }
  });

  test('PREVIEW=1: engeller, iskele, baloncuklar ve usta kulübesi sayfası',
      () async {
    if (!previewEnabled) return;
    final rows = <List<PixelCanvas>>[];

    // Engeller: ilk 3 tür (3'er çeşitleme) × 5 zaman, sonra 2 tür × 5 zaman.
    final kinds = kObstacleKinds.keys.toList();
    for (final chunk in [kinds.take(3).toList(), kinds.skip(3).toList()]) {
      for (final t in _times) {
        rows.add([
          for (final k in chunk)
            for (var v = 0; v < kObstacleVariants; v++) paintObstacle(k, v, t),
        ]);
      }
    }

    // Usta kulübesi (5 zaman).
    rows.add([for (final t in _times) paintBuilderHut(t)]);

    // Toplama baloncukları (4 kaynak × 2 kare).
    rows.add([
      for (final res in _bubbleResources)
        for (var f = 0; f < 2; f++) paintCollectBubble(res, f),
    ]);

    // İnşaat iskeleleri (4 boyut × 4 kare).
    rows.add([
      for (var f = 0; f < 4; f++) paintScaffold(8, 10, f),
      for (var f = 0; f < 4; f++) paintScaffold(24, 12, f),
    ]);
    rows.add([for (var f = 0; f < 4; f++) paintScaffold(46, 42, f)]);
    rows.add([for (var f = 0; f < 4; f++) paintScaffold(60, 60, f)]);

    await writeSheet(
      '/private/tmp/claude-501/s/303793203869/scratchpad/preview/obstacles.png',
      rows,
      scale: 4,
    );
  });
}
