import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life_art.dart';
import 'package:hukuk_reels/features/garden/garden_frame.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

import 'preview_sheet.dart';

const _day = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _spring = GardenTime(GardenSeason.spring, GardenPhase.dawn, false, .1);
const _autumn = GardenTime(GardenSeason.autumn, GardenPhase.dusk, false, .9);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);
const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);

const _t0 = 1797800000000;
const _hour = 3600 * 1000;

FarmMerchant _merchant(
        {int trip = 1,
        bool here = true,
        int at = _t0 - _hour,
        int? until,
        int sold = 0,
        int? needed}) =>
    FarmMerchant(
        trip: trip,
        here: here,
        at: at,
        until: until ?? at + 3 * _hour,
        offers: [
          for (final (i, g)
              in const ['butter', 'milk', 'egg', 'flour', 'apple'].indexed)
            MerchantOffer.fromJson({
              'idx': i,
              'good': g,
              'qty': 2,
              'price': 30,
              'deal': i == 3,
              'needed': i == needed,
              if (i < sold) 'by': 1,
            }),
        ]);

FarmState _farm([FarmMerchant? m]) => FarmState(loaded: true, merchant: m);

class _Sim {
  _Sim([GardenLayout? l]) : layout = l ?? GardenLayout(0);
  final sounds = <String>[];
  late final life = GardenFarmLife(Random(3), (n, _, __, ___) => sounds.add(n));
  GardenLayout layout;
  int now = _t0;

  void run(double secs, FarmState f, [void Function()? each]) {
    for (var t = 0.0; t < secs; t += .05) {
      now += 50;
      life.update(.05, layout, f, now);
      each?.call();
    }
  }

  String get state => life.debugMerchant.$1;
  FarmLifeHit? get tap => life.hit(life.stallSpot - const Offset(0, 10));
}

void main() {
  test('çizimler: boyut ve gece/kış ayrımı', () {
    List<int> px(PixelCanvas c) => [
          for (var y = 0; y < c.height; y++)
            for (var x = 0; x < c.width; x++) c.pixel(x, y).toARGB32()
        ];
    for (final paint in [
      (GardenTime t) => paintStallTop(0, t),
      paintCartSheet,
      paintStallBase
    ]) {
      expect(px(paint(_day)), isNot(px(paint(_winter))));
      expect(px(paint(_day)), isNot(px(paint(_night))));
    }
    expect(
        {
          for (var f = 0; f < kStallTopFrames; f++)
            px(paintStallTop(f, _day)).join()
        }.length,
        kStallTopFrames);
    for (final v in kVisitors) {
      expect(px(paintVisitorPortrait(v.id)),
          isNot(px(paintVisitorPortrait(kMerchantWho))));
    }
    expect(kVisitorById.containsKey(kMerchantWho), isFalse);
  });

  test('yokken hiçbir şey eklemez', () {
    final s = _Sim()..run(.2, _farm());
    expect(s.life.drawables(_day), isEmpty);
    expect(s.tap, isNull);
    s.run(.2, _farm(_merchant(here: false, at: _t0 + _hour)));
    expect(s.life.drawables(_day), isEmpty);
  });

  test('açılışta tezgâhı kuruludur, yürüyüş ve çan baştan oynamaz', () {
    final s = _Sim()..run(.2, _farm(_merchant()));
    expect(s.state, 'open');
    expect(s.sounds, isEmpty);
    expect(s.tap, isA<MerchantHit>());
  });

  test('gelir, kurar, süre bitince toplar ve gider; ışınlanmaz', () {
    final s = _Sim()..run(.1, _farm());
    final m = _merchant(at: s.now, until: s.now + 60000);
    final seen = <String>[];
    Offset? lastMan, lastCart;
    s.run(125, _farm(m), () {
      final (st, man, cart, _) = s.life.debugMerchant;
      if (seen.isEmpty || seen.last != st) seen.add(st);
      if (st == 'away') {
        lastMan = lastCart = null;
        return;
      }
      if (lastMan != null) {
        expect((man - lastMan!).distance, lessThan(3), reason: st);
        expect((cart - lastCart!).distance, lessThan(8), reason: st);
      }
      if (st == 'coming' || st == 'leaving') {
        expect((man - cart).distance, lessThan(27));
        expect(s.layout.inPond(man.dx, man.dy), isFalse);
      }
      lastMan = man;
      lastCart = cart;
    });
    expect(seen, ['coming', 'opening', 'open', 'closing', 'leaving', 'away']);
    expect(s.sounds.where((n) => n == 'merchant_bell').length, 1);
    expect(s.life.drawables(_day), isEmpty);
  });

  test('satışta sevinir; tabela işe yarayan ürünü gösterir', () {
    final s = _Sim()..run(.2, _farm(_merchant(needed: 2)));
    expect(s.life.debugMerchant.$4, 'egg');
    s.run(.2, _farm(_merchant()));
    expect(s.life.debugMerchant.$4, 'flour', reason: 'günün fırsatı');
    final before = s.life.drawables(_day).length;
    s.run(.1, _farm(_merchant(sold: 1)));
    // Sevinirken tabela iner, kalpler uçar.
    expect(s.life.debugMerchant.$4, isNull);
    expect(s.life.drawables(_day).length, before);
    s.run(3, _farm(_merchant(sold: 1)));
    expect(s.life.debugMerchant.$4, 'flour');
    s.run(3, _farm(_merchant(sold: 5)));
    expect(s.life.debugMerchant.$4, isNull, reason: 'hepsi satıldı');
    expect(s.tap, isA<MerchantHit>());
  });

  test('yeri: eşya, gölet, balon ve bekleyenlerle çakışmaz', () {
    for (final gifts in [0, 9, 30]) {
      final l = GardenLayout(gifts);
      final s = _Sim(l)..run(.1, _farm(_merchant()));
      final p = s.life.stallSpot;
      final box = Rect.fromLTRB(p.dx - 24, p.dy - 12, p.dx + 24, p.dy + 2);
      for (final it in l.items) {
        final r = l.itemWorldFootprint(it);
        expect(
            box.overlaps(Rect.fromLTWH(
                r.left + 0.0, r.top + 0.0, r.width + 0.0, r.height + 0.0)),
            isFalse,
            reason: it.uid);
      }
      expect(l.inPond(p.dx, p.dy), isFalse);
      expect((p - s.life.balloonSpot).distance, greaterThan(45));
      for (final v in s.life.visitorSpots) {
        expect(box.inflate(4).contains(v), isFalse);
      }
      expect((p - s.life.entry).distance, greaterThan(20));
    }
  });

  test('yerine yapı konunca tezgâh başka yere geçer', () {
    final s = _Sim()..run(.1, _farm(_merchant()));
    final p = s.life.stallSpot;
    s.layout = GardenLayout(0, moves: {
      'shop-9': GardenMove(
          'shop-9', p.dx.round(), (p.dy - s.layout.ground).round(), 1,
          kind: 'barn'),
    });
    s.run(.1, _farm(_merchant()));
    expect((s.life.stallSpot - p).distance, greaterThan(20));
    expect(s.state, 'open');
    expect(s.tap, isA<MerchantHit>());
  });

  group('önizleme', () {
    const dir = 'build/previews/ciftlik';
    test('tuccar', () async {
      PixelCanvas stall(GardenTime t, int f, int pose) {
        final c = PixelCanvas(kStallW, kStallH)
          ..blit(paintStallTop(f, t), 0, 0)
          ..blit(
              paintVisitor(kMerchantWho, pose, t),
              kStallAnchor.$1 - kVisitorAnchor.$1,
              kStallAnchor.$2 - kStallStand - kVisitorAnchor.$2)
          ..blit(paintStallBase(t), 0, 0);
        return c;
      }

      await writeSheet('$dir/tuccar.png', [
        [
          for (var f = 0; f < kVisitorFrames; f++)
            if (f < 9 || f > 11) paintVisitor(kMerchantWho, f, _day)
        ],
        [stall(_day, 0, 0), stall(_day, 1, 17), stall(_day, 2, 12)],
        [
          for (final t in [_spring, _autumn, _winter, _night]) stall(t, 0, 0)
        ],
        [paintCartSheet(_day)],
        [paintCartSheet(_winter), paintVisitorPortrait(kMerchantWho)],
      ]);
    });

    for (final (name, t) in const [
      ('yaz', _day),
      ('ilkbahar', _spring),
      ('sonbahar', _autumn),
      ('kis', _winter),
      ('gece', _night),
    ]) {
      testWidgets('sahne $name', (tester) async {
        await tester.runAsync(() async {
          final s = _Sim();
          final art = await GardenArt.load(s.layout, t);
          await s.life.load(t);
          Future<ui.Image> shot(Rect r, double k) async {
            final rec = ui.PictureRecorder();
            final c = Canvas(rec)
              ..scale(k)
              ..translate(-r.left, -r.top);
            c.drawImage(
                art.background, const Offset(-kFrameSide + .0, 0), Paint());
            final list = <(double, void Function(Canvas))>[
              for (final it in s.layout.items)
                if (art.lookSprite(it, 1) case final img?)
                  (
                    s.layout.ground + it.y + 0.0,
                    (c) =>
                        c.drawImage(img, s.layout.itemRect(it).topLeft, Paint())
                  ),
              ...s.life.drawables(t),
            ]..sort((a, b) => a.$1.compareTo(b.$1));
            for (final (_, draw) in list) {
              draw(c);
            }
            return rec
                .endRecording()
                .toImage((r.width * k).round(), (r.height * k).round());
          }

          Future<void> save(String file, List<ui.Image> shots) async {
            final rec = ui.PictureRecorder();
            final c = Canvas(rec);
            var x = 0.0;
            for (final i in shots) {
              c.drawImage(i, Offset(x, 0), Paint());
              x += i.width + 8;
            }
            final img =
                await rec.endRecording().toImage(x.round(), shots.first.height);
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$dir/$file.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(data!.buffer.asUint8List());
          }

          s.run(1, _farm(_merchant(needed: 0)));
          await Future<void>.delayed(const Duration(milliseconds: 50));
          s.run(1, _farm(_merchant(needed: 0)));
          final p = s.life.stallSpot;
          await save('tuccar_$name', [
            await shot(
                Rect.fromCenter(
                    center: p - const Offset(20, 20), width: 200, height: 150),
                5)
          ]);
          if (name == 'yaz') {
            final b = _Sim();
            s.life.dispose();
            await b.life.load(t);
            b.run(.1, _farm());
            final m = _merchant(at: b.now, until: b.now + 40000);
            final shots = <ui.Image>[];
            final want = ['coming', 'opening', 'closing', 'leaving'];
            var frames = 0, last = '';
            Future<ui.Image> near(_Sim s) {
              final q = s.life.debugMerchant.$3;
              final r = Rect.fromCenter(
                  center: q - const Offset(0, 14), width: 90, height: 90);
              final rec = ui.PictureRecorder();
              final c = Canvas(rec)
                ..scale(4)
                ..translate(-r.left, -r.top);
              c.drawImage(
                  art.background, const Offset(-kFrameSide + .0, 0), Paint());
              final l = s.life.drawables(t).toList()
                ..sort((a, b) => a.$1.compareTo(b.$1));
              for (final (_, d) in l) {
                d(c);
              }
              return rec.endRecording().toImage(360, 360);
            }

            for (var i = 0; i < 2000; i++) {
              b.run(.05, _farm(m));
              if (b.state != last) {
                last = b.state;
                frames = 0;
              }
              frames++;
              if (want.contains(last) &&
                  (last.endsWith('ing') && last.length == 7
                      ? frames == 14 || frames == 24
                      : frames == 40 || frames == 150)) {
                shots.add(await near(b));
              }
            }
            await save('tuccar_yolda', shots);
            b.life.dispose();
          } else {
            s.life.dispose();
          }
          art.dispose();
        });
      });
    }
  }, skip: previewEnabled ? false : 'PREVIEW=1 ile');
}
