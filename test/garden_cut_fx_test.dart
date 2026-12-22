import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_cut_fx.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';

import 'preview_sheet.dart';

const _summer = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);

Future<ui.Image> _sprite(String kind, GardenTime t) =>
    paintLook(kind, 0, 0, 1, t).toImage();

void _start(GardenCutFx fx, String uid, String kind, ui.Image img, double x,
    double y, GardenTime t,
    {void Function(int)? onHit, void Function()? onDone}) {
  final spec = kCutSpecs[kind]!;
  fx.start(uid, spec.tool, img,
      left: x - img.width ~/ 2,
      top: y - img.height,
      footX: x,
      footY: y,
      wood: spec.wood,
      time: t,
      onHit: onHit,
      onDone: onDone);
}

/// Piksel okuması ve atlas için gerçek olay döngüsüne süre tanır.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 40));

void _paintOnce(GardenCutFx fx) {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  for (final u in fx.uids) {
    fx.paint(c, u);
  }
  rec.endRecording().dispose();
}

void main() {
  for (final (kind, hits, lo, hi) in const [
    ('oak', 3, 1.8, 2.4),
    ('smallPine', 3, 1.8, 2.4),
    ('log', 2, .9, 1.6),
    ('bush', 2, .9, 1.6),
    ('rock', 2, .9, 1.6),
    ('weeds', 1, .4, .7),
  ]) {
    test('$kind: $hits vuruş, süresi yerinde, bir kez biter', () async {
      final fx = GardenCutFx(rng: Random(3));
      final img = await _sprite(kind, _summer);
      final got = <int>[];
      var done = 0;
      _start(fx, 'a', kind, img, 60, 80, _summer,
          onHit: got.add, onDone: () => done++);
      // Çağıran resmi hemen bırakabilir.
      img.dispose();
      expect(fx.active, isTrue);
      expect(fx.hides('a'), isTrue);
      expect(fx.hides('b'), isFalse);
      expect(fx.depthOf('a'), 80);
      await _settle();
      var t = 0.0;
      while (fx.active && t < 5) {
        fx.update(1 / 60);
        t += 1 / 60;
        _paintOnce(fx);
      }
      expect(got, [for (var i = 0; i < hits; i++) i]);
      expect(done, 1);
      expect(t, inInclusiveRange(lo, hi));
      expect(fx.hides('a'), isFalse);
      expect(fx.uids, isEmpty);
    });
  }

  test('hareket azaltılmışken tek toz, hemen biter', () async {
    final fx = GardenCutFx()..reduced = true;
    var hit = 0, done = 0;
    _start(fx, 'a', 'oak', await _sprite('oak', _summer), 60, 80, _summer,
        onHit: (_) => hit++, onDone: () => done++);
    for (var i = 0; i < 20; i++) {
      fx.update(1 / 60);
      _paintOnce(fx);
    }
    expect((hit, done, fx.active), (1, 1, false));
  });

  test('iptal edilince bitti denmez, eşya geri görünür', () async {
    final fx = GardenCutFx();
    final img = await _sprite('birch', _summer);
    var done = 0;
    _start(fx, 'a', 'birch', img, 60, 80, _summer, onDone: () => done++);
    fx.update(.6);
    fx.cancel('a');
    fx.cancel('yok');
    expect(fx.hides('a'), isFalse);
    fx.update(5);
    expect(done, 0);
    // Aynı eşya yeniden kesilebilir; vuruş içinden iptal de güvenli.
    _start(fx, 'a', 'birch', img, 60, 80, _summer,
        onHit: (_) => fx.cancel('a'), onDone: () => done++);
    fx.update(.3);
    expect((fx.active, done), (false, 0));
  });

  test('en çok sekiz: dokuzuncu en eskiyi tamamlar', () async {
    final fx = GardenCutFx();
    final img = await _sprite('stones', _summer);
    final done = <int>[];
    for (var i = 0; i < 9; i++) {
      _start(fx, '$i', 'stones', img, 20.0 * i, 80, _summer,
          onDone: () => done.add(i));
    }
    _start(fx, '8', 'stones', img, 0, 80, _summer);
    expect(done, [0]);
    expect(fx.uids, [for (var i = 1; i < 9; i++) '$i']);
    // Uzun bir takılma her şeyi tek seferde, eksiksiz bitirir.
    fx.update(10);
    expect(done.toSet(), {for (var i = 0; i < 9; i++) i});
    expect(fx.active, isFalse);
    fx.dispose();
  });

  test('önizleme', () async {
    const phase = GardenPhase.day;
    const scenes = {
      'mese_yaz': ('oak', _summer),
      'hus_sonbahar': (
        'birch',
        GardenTime(GardenSeason.autumn, phase, false, .5)
      ),
      'cam_kis': (
        'smallPine',
        GardenTime(GardenSeason.winter, phase, false, .5)
      ),
      'mese_kis_gece': (
        'oak',
        GardenTime(GardenSeason.winter, GardenPhase.night, false, .5)
      ),
      'kutuk': ('log', _summer),
      'cali': ('bush', GardenTime(GardenSeason.spring, phase, false, .5)),
      'kaya': ('rock', _summer),
      'mantar': (
        'mushrooms',
        GardenTime(GardenSeason.autumn, phase, false, .5)
      ),
    };
    const s = 4;
    for (final e in scenes.entries) {
      final (kind, t) = e.value;
      final fx = GardenCutFx(rng: Random(5));
      final img = await _sprite(kind, t);
      final tree = img.height > 26;
      final cw = tree ? 124 : 52, ch = tree ? 68 : 34, cols = tree ? 4 : 6;
      final at = switch (kind) {
        'oak' || 'birch' || 'smallPine' => const [
            .1, .22, .58, .95, 1.1, 1.25, 1.36, 1.44, 1.5, 1.62, 1.75, 2.1 //
          ],
        'mushrooms' => const [.05, .15, .22, .28, .36, .48],
        _ => const [.08, .2, .3, .5, .56, .62, .7, .8, .9, 1.0, 1.15, 1.28],
      };
      _start(fx, 'a', kind, img, 0, 0, t);
      await _settle();
      final rows = (at.length / cols).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..scale(s.toDouble());
      c.drawRect(
          ui.Rect.fromLTWH(0, 0, cw * cols * 1.0, ch * rows * 1.0),
          ui.Paint()
            ..color = t.shade(t.winter
                ? const ui.Color(0xFFDCE8F2)
                : const ui.Color(0xFF7FB069)));
      var now = 0.0;
      for (var i = 0; i < at.length; i++) {
        while (now < at[i]) {
          fx.update(1 / 120);
          now += 1 / 120;
        }
        c.save();
        c.translate(cw * (i % cols) + cw / 2, ch * (i ~/ cols) + ch - 12.0);
        fx.paint(c, 'a');
        c.restore();
      }
      final out =
          await rec.endRecording().toImage(cw * cols * s, ch * rows * s);
      final data = await out.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/kesme/${e.key}.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    }
  }, skip: !previewEnabled);
}
