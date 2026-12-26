import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_anim_art.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_works.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_work_anim.dart';

import 'preview_sheet.dart';

const _kinds = [
  'feedMill',
  'dairy',
  'jamPot',
  'loom',
  'pastryTable',
  'windmill',
];
const _animKinds = [..._kinds, 'stoneOven'];

const _spring = GardenTime(GardenSeason.spring, GardenPhase.day, false, .5);
const _summer = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _autumn = GardenTime(GardenSeason.autumn, GardenPhase.day, false, .5);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, true, .5);
const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);
const _times = [_spring, _summer, _autumn, _winter, _night];

String _sig(PixelCanvas c) => [
      for (var y = 0; y < c.height; y++)
        for (var x = 0; x < c.width; x++) c.pixel(x, y).toARGB32()
    ].join(',');

int _opaque(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > .99) n++;
    }
  }
  return n;
}

/// Hücreleri (görünüş + canlandırma) [scale] kat büyütüp tek resme dizer.
Future<ui.Image> _scene(
    List<List<(String kind, int lv, GardenTime t, bool work, double time)>>
        rows,
    {int scale = 1,
    int dir = 0,
    bool anim = true}) async {
  const pad = 10.0;
  var w = 0.0, h = pad;
  final hs = <double>[];
  for (final r in rows) {
    var rw = pad, rh = 0.0;
    for (final (k, _, _, _, _) in r) {
      final b = lookBox(k, dir);
      rw += b.w + pad;
      if (b.h > rh) rh = b.h.toDouble();
    }
    if (rw > w) w = rw;
    hs.add(rh);
    h += rh + pad;
  }
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)..scale(scale.toDouble());
  c.drawRect(ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF6B9E5A));
  var y = pad;
  for (var i = 0; i < rows.length; i++) {
    var x = pad;
    for (final (k, lv, t, work, time) in rows[i]) {
      final b = lookBox(k, dir);
      if (t.night) {
        c.drawRect(ui.Rect.fromLTWH(x - 5, y - 5, b.w + 10, hs[i] + 10),
            ui.Paint()..color = const ui.Color(0xFF39534F));
      }
      final top = y + hs[i] - b.h;
      c.drawImage(await paintLook(k, 0, dir, lv, t).toImage(),
          ui.Offset(x, top), ui.Paint()..filterQuality = ui.FilterQuality.none);
      if (anim) {
        paintWorkAnim(c, k,
            x: x + b.ax,
            y: top + b.ay,
            level: lv,
            dir: dir,
            working: work,
            t: t,
            time: time);
      }
      x += b.w + pad;
    }
    y += hs[i] + pad;
  }
  return rec.endRecording().toImage((w * scale).ceil(), (h * scale).ceil());
}

Future<List<int>> _bytes(ui.Image i) async =>
    (await i.toByteData())!.buffer.asUint8List();

void main() {
  test('atölye olmayan tür null döner', () {
    for (final k in const ['bench', 'stoneOven', 'barn', 'yok']) {
      expect(paintWorksLook(k, 0, 0, 1, _summer), isNull);
    }
  });

  test('boyut, seviye, mevsim ve gece farkları', () {
    for (final kind in _kinds) {
      final box = lookBox(kind, 0);
      for (final t in _times) {
        final sigs = <String>{};
        for (var lv = 1; lv <= kLookMaxLevel; lv++) {
          final c = paintWorksLook(kind, 0, 0, lv, t)!;
          expect((c.width, c.height), (box.w, box.h));
          sigs.add(_sig(c));
        }
        expect(sigs, hasLength(kLookMaxLevel), reason: '$kind $t');
      }
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final day = _sig(paintWorksLook(kind, 0, 0, lv, _summer)!);
        for (final t in const [_winter, _night]) {
          expect(_sig(paintWorksLook(kind, 0, 0, lv, t)!), isNot(day),
              reason: '$kind L$lv $t');
        }
      }
      expect(_opaque(paintWorksLook(kind, 0, 0, 5, _summer)!),
          greaterThan(_opaque(paintWorksLook(kind, 0, 0, 1, _summer)!) * 1.25),
          reason: '$kind 5. seviye belirgin büyük olmalı');
    }
  });

  test('1. seviye temel kutuya sığar, ayak yere basar', () {
    for (final kind in _kinds) {
      final k = kShopOnlyKinds[kind]!;
      final (top, side) = kTierHeadroom[kind]!;
      for (final t in _times) {
        final c = paintWorksLook(kind, 0, 0, 1, t)!;
        for (var y = 0; y < c.height; y++) {
          for (var x = 0; x < c.width; x++) {
            if (x >= side && x < side + k.w && y >= top) continue;
            expect(c.pixel(x, y).a, 0, reason: '$kind ($x,$y)');
          }
        }
        if (kWorksKinds.contains(kind)) {
          final b = paintWorksBase(kind, t);
          expect((b.width, b.height), (k.w, k.h));
          expect(_opaque(b), _opaque(c));
        }
      }
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        final c = paintWorksLook(kind, 0, 0, lv, _summer)!;
        expect(
            [for (var x = 0; x < c.width; x++) c.pixel(x, c.height - 1).a]
                .any((a) => a > 0),
            isTrue,
            reason: '$kind L$lv havada durmamalı');
      }
    }
  });

  test('ateş çukuru garden_anim_art.dart katmanında kalır', () {
    expect(hasKindAnim('firePit'), isTrue);
    expect(hasWorkAnim('firePit'), isFalse);
    expect(hasWorkAnim('yok'), isFalse);
    for (final k in _animKinds) {
      expect(hasWorkAnim(k), isTrue, reason: k);
      expect(hasKindAnim(k), isFalse, reason: '$k iki kez canlanmasın');
    }
  });

  test('çalışırken hareket eder, boşta yalnız değirmen çizer', () async {
    for (final kind in _animKinds) {
      for (var lv = 1; lv <= kLookMaxLevel; lv++) {
        Future<List<int>> at(bool work, double time,
                {bool anim = true}) async =>
            _bytes(await _scene([
              [(kind, lv, _summer, work, time)]
            ], anim: anim));
        final still = await at(false, 0, anim: false);
        expect(await at(false, 0),
            kind == 'windmill' ? isNot(still) : equals(still),
            reason: '$kind L$lv boşta');
        final frames = {
          for (final time in const [0.0, .3, .62, 1.1])
            (await at(true, time)).join(',')
        };
        expect(frames.length, greaterThan(1), reason: '$kind L$lv çalışırken');
      }
    }
  });

  test('yön 3 tam yatay aynadır', () async {
    for (final kind in _animKinds) {
      final cell = [
        [(kind, 3, _summer, true, .4)]
      ];
      final a = await _scene(cell, dir: 1), b = await _scene(cell, dir: 3);
      final pa = await _bytes(a), pb = await _bytes(b);
      for (var y = 0; y < a.height; y++) {
        for (var x = 0; x < a.width; x++) {
          final i = (y * a.width + x) * 4;
          final j = (y * a.width + a.width - 1 - x) * 4;
          if (pa[i] != pb[j] || pa[i + 1] != pb[j + 1]) {
            fail('$kind ($x,$y) ayna değil');
          }
        }
      }
    }
  });

  test('kanatlı durağan değirmen kutuya sığar', () {
    final box = lookBox('windmill', 0);
    for (var lv = 1; lv <= kLookMaxLevel; lv++) {
      final c = paintWindmillPortrait(lv, _summer);
      expect((c.width, c.height), (box.w, box.h));
      expect(_opaque(c),
          greaterThan(_opaque(paintWorksLook('windmill', 0, 0, lv, _summer)!)));
      final h = kWindmillHubs[lv - 1];
      for (final v in [h.x - h.r, h.y - h.r]) {
        expect(v, greaterThanOrEqualTo(1), reason: 'L$lv kanat taşmamalı');
      }
    }
  });

  test('PREVIEW=1: önizleme sayfaları', () async {
    if (!previewEnabled) return;
    Future<void> save(String name, ui.Image img) async {
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/ciftlik/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(d!.buffer.asUint8List());
    }

    await save(
        'atolye_seviyeler',
        await _scene([
          for (final k in _kinds)
            [for (var lv = 1; lv <= 5; lv++) (k, lv, _summer, false, .0)]
        ], scale: 4));
    for (final (name, t) in const [
      ('ilkbahar', _spring),
      ('sonbahar', _autumn),
      ('kis', _winter),
      ('gece', _night)
    ]) {
      await save(
          'atolye_$name',
          await _scene([
            for (final k in _kinds)
              [for (var lv = 1; lv <= 5; lv++) (k, lv, t, t.night, .3)]
          ], scale: 4));
    }
    await save(
        'pasta_tezgahi',
        await _scene([
          for (final t in _times)
            [for (var lv = 1; lv <= 5; lv++) ('pastryTable', lv, t, false, .0)],
          for (final k in const [1.4, 3.6, 7.3])
            [
              for (var lv = 1; lv <= 5; lv++)
                ('pastryTable', lv, _summer, true, k)
            ]
        ], scale: 5));
    await save(
        'atolye_calisirken',
        await _scene([
          for (final k in _animKinds)
            [for (var lv = 1; lv <= 5; lv++) (k, lv, _summer, true, lv * .43)]
        ], scale: 4));
    await writeSheet('build/previews/ciftlik/atolye_market.png', [
      [for (final k in kWorksKinds) paintWorksBase(k, _summer)],
      [for (var lv = 1; lv <= 5; lv++) paintWindmillPortrait(lv, _summer)],
    ]);
  });
}
