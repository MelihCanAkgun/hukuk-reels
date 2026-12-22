import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_cat_art.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_wood.dart';
import 'package:hukuk_reels/features/garden/garden_props.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';

import 'preview_sheet.dart';

const _times = [
  GardenTime(GardenSeason.spring, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.summer, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5),
  GardenTime(GardenSeason.winter, GardenPhase.day, true, .5),
  GardenTime(GardenSeason.summer, GardenPhase.night, false, .5),
];

String _sig(PixelCanvas c) => [
      for (var y = 0; y < c.height; y++)
        for (var x = 0; x < c.width; x++) c.pixel(x, y).toARGB32()
    ].join(',');

void main() {
  test('sekiz yapı sözleşme boyunda, yere basar, mevsim ve gece değişir', () {
    for (final e in kWoodKinds.entries) {
      final seen = <String>{};
      for (final t in _times) {
        final c = paintWoodBase(e.key, t);
        expect((c.width, c.height), (e.value.w, e.value.h), reason: e.key);
        expect(_sig(paintLook(e.key, 0, 0, 1, t)), _sig(c), reason: e.key);
        var ground = 0;
        for (var x = 0; x < c.width; x++) {
          if (c.pixel(x, c.height - 1).a > 0) ground++;
        }
        expect(ground, greaterThan(1), reason: '${e.key} havada');
        // Köşeler boş: resim kutuya taşıp kesilmemiş.
        expect(c.pixel(0, 0).a, 0, reason: e.key);
        expect(c.pixel(c.width - 1, 0).a, 0, reason: e.key);
        seen.add(_sig(c));
      }
      expect(seen, hasLength(_times.length), reason: e.key);
    }
  });

  test('canlandırma kareleri birbirinden farklı, sıra sınırlar içinde', () {
    for (final e in kWoodFrames.entries) {
      final frames = {
        for (var f = 0; f < e.value; f++)
          _sig(paintWoodFrame(e.key, f, _times[1]))
      };
      expect(frames, hasLength(e.value), reason: e.key);
      final used = <int>{};
      for (var i = 0; i < 2000; i++) {
        for (final busy in const [false, true]) {
          final f = woodFrameAt(e.key, i * .05, seed: i % 7, busy: busy);
          expect(f, inInclusiveRange(0, e.value - 1));
          used.add(f);
        }
      }
      expect(used, hasLength(e.value), reason: e.key);
    }
    expect(woodFrameAt('pergola', 3), 0);
  });

  test('önizleme', () async {
    const dir = 'build/previews/marangoz';
    for (final (i, name) in const [
      (0, 'ilkbahar'), (1, 'yaz'), (2, 'sonbahar'), (3, 'kis'), (4, 'gece') //
    ]) {
      final t = _times[i];
      await writeSheet(
          '$dir/$name.png',
          [
            [
              for (final k in const ['logBench', 'campTable', 'flowerCart'])
                paintWoodBase(k, t),
              paintCat(CatPose.sit, t.soft),
              paintWoodBase('squirrelHouse', t),
              paintWoodBase('swingBench', t),
            ],
            [
              paintWoodBase('dovecote', t),
              paintWoodBase('pergola', t),
              paintWoodBase('treeHouse', t),
              paintCottage(t).c,
            ],
          ],
          scale: 7,
          bg: t.shade(t.winter
              ? const ui.Color(0xFFD5E2EE)
              : const ui.Color(0xFF7FB069)));
    }
    await writeSheet(
        '$dir/canlandirma.png',
        [
          for (final e in kWoodFrames.entries)
            [
              for (var f = 0; f < e.value; f++)
                paintWoodFrame(e.key, f, _times[1])
            ]
        ],
        scale: 5);
  }, skip: !previewEnabled);
}
