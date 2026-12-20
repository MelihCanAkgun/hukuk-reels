import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_seats.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';

import 'preview_sheet.dart';

const _kinds = [
  'bench',
  'heartBench',
  'swing',
  'hammock',
  'picketFence',
  'hedge',
];

const _springDay = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumnNight =
    GardenTime(GardenSeason.autumn, GardenPhase.night, false, .5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);

const _times = [
  _springDay,
  _summerDay,
  _autumnNight,
  _winterDay,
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

PixelCanvas _tileH(PixelCanvas a, PixelCanvas b) {
  final out = PixelCanvas(a.width + b.width, a.height);
  out.blit(a, 0, 0);
  out.blit(b, a.width, 0);
  return out;
}

PixelCanvas _tileV(PixelCanvas topSeg, PixelCanvas botSeg, int stride) {
  final out = PixelCanvas(topSeg.width, topSeg.height + stride);
  out.blit(topSeg, 0, 0);
  out.blit(botSeg, 0, stride);
  return out;
}

void main() {
  test('paintSeatsLook returns null for non-seats kinds', () {
    for (final other in const ['lamp', 'catHouse', 'well', 'fountain']) {
      expect(paintSeatsLook(other, 0, 0, 1, _summerDay), isNull, reason: other);
    }
  });

  test('all seats kinds, dirs, levels, variants and times meet contract', () {
    for (final kind in _kinds) {
      final spec = gardenKind(kind);
      expect(spec, isNotNull, reason: kind);
      final dirs = kFacingSides.containsKey(kind) ? const [0, 1, 2] : const [0];

      for (var v = 0; v < spec!.variants; v++) {
        for (final dir in dirs) {
          final box = lookBox(kind, dir);
          for (final t in _times) {
            final canvases = <PixelCanvas>[];
            final sigs = <String>{};

            for (var lv = 1; lv <= kLookMaxLevel; lv++) {
              final c = paintSeatsLook(kind, v, dir, lv, t);
              expect(c, isNotNull, reason: '$kind v$v d$dir lv$lv');
              expect((c!.width, c.height), (box.w, box.h),
                  reason: '$kind v$v d$dir lv$lv size mismatch');
              final op = _opaqueCount(c);
              expect(op, greaterThan(20),
                  reason: '$kind v$v d$dir lv$lv should not be empty');
              canvases.add(c);
              sigs.add(_sig(c));
            }

            // All 5 levels must be visually distinct.
            expect(sigs.length, kLookMaxLevel,
                reason: '$kind v$v d$dir $t: all 5 levels must differ');

            // Level 5 must have clearly more opaque pixels than Level 1.
            final op1 = _opaqueCount(canvases.first);
            final op5 = _opaqueCount(canvases.last);
            expect(op5, greaterThan((op1 * 1.15).round()),
                reason:
                    '$kind v$v d$dir $t: L5 ($op5) should have clearly more opaque pixels than L1 ($op1)');
          }

          // Deterministic check.
          final a = paintSeatsLook(kind, v, dir, 5, _summerDay)!;
          final b = paintSeatsLook(kind, v, dir, 5, _summerDay)!;
          expect(_sig(a), _sig(b), reason: '$kind v$v d$dir determinism');
        }

        // Front and back views must differ at every level.
        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          final front = paintSeatsLook(kind, v, 0, lv, _summerDay)!;
          final back = paintSeatsLook(kind, v, 2, lv, _summerDay)!;
          expect(_sig(front), isNot(_sig(back)),
              reason: '$kind v$v lv$lv front and back should differ');
        }
      }

      // Multi-variant kinds must have visibly different variants at every level.
      if (spec.variants > 1) {
        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          final v0 = paintSeatsLook(kind, 0, 0, lv, _summerDay)!;
          final v1 = paintSeatsLook(kind, 1, 0, lv, _summerDay)!;
          expect(_sig(v0), isNot(_sig(v1)),
              reason: '$kind lv$lv variants should differ');
        }
      }
    }
  });

  test('PREVIEW=1: write seats look preview sheets', () async {
    if (!previewEnabled) return;
    for (final kind in _kinds) {
      final spec = gardenKind(kind)!;
      final rows = <List<PixelCanvas>>[];
      for (var v = 0; v < spec.variants; v++) {
        // Rows: dir 0 (front), dir 1 (right side), dir 2 (back) in summer day
        for (final dir in const [0, 1, 2]) {
          rows.add([
            for (var lv = 1; lv <= kLookMaxLevel; lv++)
              paintSeatsLook(kind, v, dir, lv, _summerDay)!,
          ]);
        }
        // Winter day (front)
        rows.add([
          for (var lv = 1; lv <= kLookMaxLevel; lv++)
            paintSeatsLook(kind, v, 0, lv, _winterDay)!,
        ]);
        // Autumn night (front + side)
        rows.add([
          for (var lv = 1; lv <= kLookMaxLevel; lv++)
            paintSeatsLook(kind, v, 0, lv, _autumnNight)!,
        ]);
        if (kind == 'picketFence' || kind == 'hedge') {
          // Horizontal tiling check (2 front segments side by side)
          rows.add([
            for (var lv = 1; lv <= kLookMaxLevel; lv++)
              _tileH(
                paintSeatsLook(kind, v, 0, lv, _summerDay)!,
                paintSeatsLook(kind, v, 0, lv, _summerDay)!,
              ),
          ]);
          // Vertical tiling check (2 side segments stacked at stride fh=24)
          rows.add([
            for (var lv = 1; lv <= kLookMaxLevel; lv++)
              _tileV(
                paintSeatsLook(kind, v, 1, lv, _summerDay)!,
                paintSeatsLook(kind, v, 1, lv, _summerDay)!,
                24,
              ),
          ]);
        }
      }
      await writeSheet(
        'build/previews/look/seats_$kind.png',
        rows,
        scale: 5,
      );
    }
  });
}
