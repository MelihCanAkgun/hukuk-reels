import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_settings.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life_art.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_look_art_ranch.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

import 'preview_sheet.dart';

const _day = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);
const _spring = GardenTime(GardenSeason.spring, GardenPhase.dawn, false, .1);
const _autumn = GardenTime(GardenSeason.autumn, GardenPhase.dusk, false, .9);
const _winter = GardenTime(GardenSeason.winter, GardenPhase.day, false, .5);
const _night = GardenTime(GardenSeason.summer, GardenPhase.night, false, .5);

const _t0 = 1797800000000;
const _hour = 3600 * 1000;

GardenLayout _layout([Map<String, GardenMove> more = const {}]) =>
    GardenLayout(0, moves: {
      for (final (uid, kind, x, y) in const [
        ('shop-1', 'cowShed', 300, 300),
        ('shop-2', 'sheepPen', 232, 316),
      ])
        uid: GardenMove(uid, x, y, 1, kind: kind),
      ...more,
    });

FarmVisitor _visitor(int slot, String who,
        {int at = _t0 - _hour, int? until, String good = 'egg'}) =>
    FarmVisitor(
        slot: slot,
        who: who,
        good: good,
        qty: 3,
        gold: 12,
        charm: 1,
        at: at,
        until: until ?? at + kVisitorStayMs);

FarmBalloon _balloon(
        {int trip = 1, bool here = true, int filled = 0, int? at}) =>
    FarmBalloon(
        trip: trip,
        here: here,
        at: at ?? _t0 - _hour,
        until: _t0 + 10 * _hour,
        crates: [
          for (var i = 0; i < kBalloonCrates; i++)
            BalloonCrate(i, 'milk', 2, 10, 1, i < filled ? 1 : null),
        ]);

FarmState _farm(
        {List<FarmVisitor> visitors = const [],
        FarmBalloon? balloon,
        Map<String, FarmJob> jobs = const {},
        int served = 0}) =>
    FarmState(
        loaded: true,
        visitors: visitors,
        balloon: balloon,
        jobs: jobs,
        stats: {'visitor': served});

class _Sim {
  _Sim([GardenLayout? l]) : layout = l ?? _layout();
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

  /// Görünen ziyaretçi/balon/hayvan sayısı (çizim listesinden).
  int get count => life.drawables(_day).length;
}

/// [spot] ziyaretçinin gövdesi (ayaktan yukarı).
Offset _body(Offset spot) => spot - const Offset(0, 8);

bool _visitorAt(_Sim s, int slot) {
  final h = s.life.hit(_body(s.life.visitorSpots[slot]));
  return h is VisitorHit && h.slot == slot;
}

void main() {
  test('çizimler: boyut, dış hat payı ve karelerin ayrılığı', () {
    List<int> px(PixelCanvas c) => [
          for (var y = 0; y < c.height; y++)
            for (var x = 0; x < c.width; x++) c.pixel(x, y).toARGB32()
        ];
    final looks = <String>{}, faces = <String>{};
    for (final v in kVisitors) {
      for (final t in [_day, _winter, _night]) {
        final s = paintVisitorSheet(v.id, t);
        expect((s.width, s.height), (kVisitorW * kVisitorFrames, kVisitorH));
      }
      looks.add(px(paintVisitor(v.id, 0, _day)).join());
      faces.add(px(paintVisitorPortrait(v.id)).join());
      // Öne, arkaya, sağa ve sola duruş başka başka; ayak yere basar.
      final dirs = {
        for (final f in [0, 3, 6, 9]) px(paintVisitor(v.id, f, _day)).join()
      };
      expect(dirs.length, 4, reason: v.id);
      final c = paintVisitor(v.id, 0, _day);
      expect(
          [for (var x = 0; x < c.width; x++) c.pixel(x, kVisitorAnchor.$2).a]
              .any((a) => a > 0),
          isTrue);
      // Boy 16-23 piksel.
      final top = [for (var y = 0; y < c.height; y++) y].firstWhere((y) => [
            for (var x = 0; x < c.width; x++) x
          ].any((x) => c.pixel(x, y).a > 0));
      expect(kVisitorH - top, inInclusiveRange(16, 23), reason: v.id);
    }
    expect(looks.length, kVisitors.length);
    expect(faces.length, kVisitors.length);
    expect(
        px(paintCow(0, 0, _day)), isNot(px(paintCow(0, 0, _day, milk: true))));
    expect(px(paintSheep(0, 0, 0, _day)), isNot(px(paintSheep(0, 0, 2, _day))));
    expect(() => paintVisitor('bilinmeyen', 0, _day), returnsNormally);
  });

  testWidgets('portre bilinen ve bilinmeyen kimlikte çizilir', (tester) async {
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [
          visitorPortrait('hakim', size: 40),
          visitorPortrait('kim', size: 40),
        ])));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(RawImage).first), const Size(40, 40));
  });

  test('açılışta bekleyen ziyaretçi yerindedir, yeni gelen yürüyerek gelir',
      () {
    final s = _Sim();
    final waiting = _visitor(0, 'hakim');
    s.run(.1, _farm(visitors: [waiting]));
    expect(_visitorAt(s, 0), isTrue);
    expect(s.sounds, isEmpty);

    final fresh = _visitor(1, 'postaci', at: s.now + 500);
    final f = _farm(visitors: [waiting, fresh]);
    s.run(1, f);
    expect(_visitorAt(s, 1), isFalse, reason: 'daha yolda');
    s.run(40, f);
    expect(_visitorAt(s, 1), isTrue);
    expect(s.sounds, contains('door_bell'));
  });

  test('yürüyen yapıların ve göletin içinden geçmez, ışınlanmaz', () {
    // Meydana inen caddenin ortasına bir ambar konmuş.
    final s = _Sim(_layout({
      'shop-9': const GardenMove('shop-9', 232, 290, 1, kind: 'barn'),
    }));
    s.run(.1, _farm());
    final f = _farm(visitors: [_visitor(2, 'teyze', at: s.now)]);
    Offset? last;
    s.run(45, f, () {
      for (final (y, _) in s.life.drawables(_day)) {
        if (y > 1e5) continue;
      }
      final p = s.life.debugVisitor(2);
      if (p == null) return;
      if (last != null) expect((p - last!).distance, lessThan(3));
      last = p;
      expect(s.layout.inPond(p.dx, p.dy), isFalse);
      for (final it in s.layout.items) {
        final r = s.layout.itemWorldFootprint(it);
        final inside = p.dx > r.left &&
            p.dx < r.left + r.width &&
            p.dy > r.top &&
            p.dy < r.top + r.height;
        expect(inside, isFalse, reason: '${it.uid} $p');
      }
    });
    expect(_visitorAt(s, 2), isTrue);
  });

  test('uğurlanan sevinir, geri çevrilen omuz silker; ikisi de gider', () {
    final s = _Sim();
    final a = _visitor(0, 'asci'), b = _visitor(1, 'kaptan');
    s.run(.2, _farm(visitors: [a, b]));
    // 0 satıldı (sayaç arttı), yeni ziyaretçi yolda.
    final next = _visitor(0, 'cocuk', at: s.now + kVisitorNextMs);
    s.run(.2, _farm(visitors: [next, b], served: 1));
    expect(s.life.debugMood(0), 'cheer');
    expect(s.sounds, contains('gift_sparkle'));
    expect(_visitorAt(s, 0), isFalse, reason: 'gidene dokunulmaz');
    s.run(.2, _farm(visitors: [next], served: 1));
    expect(s.life.debugMood(1), 'shrug');
    s.run(45, _farm(visitors: [next], served: 1));
    expect(s.life.debugVisitor(0), isNull);
    expect(s.life.debugVisitor(1), isNull);
  });

  test('saat sıçrayınca herkes yerine oturur', () {
    final s = _Sim();
    s.run(.1, _farm());
    final f = _farm(
        visitors: [_visitor(0, 'ressam', at: s.now + 1000)],
        balloon: _balloon(at: s.now + 1000));
    s.run(2, f);
    expect(_visitorAt(s, 0), isFalse);
    s.now += _hour;
    s.run(.1, f);
    expect(_visitorAt(s, 0), isTrue);
    expect(
        s.life.hit(s.life.balloonSpot - const Offset(0, 6)), isA<BalloonHit>());
  });

  test('balon iner, durur, kalkar', () {
    final s = _Sim();
    s.run(.1, _farm(balloon: _balloon(here: false)));
    final basket = s.life.balloonSpot - const Offset(0, 6);
    expect(s.life.hit(basket), isNull);
    final f = _farm(balloon: _balloon(trip: 2, filled: 5));
    s.run(3, f);
    expect(s.life.hit(basket), isNull, reason: 'havada');
    s.run(6, f);
    expect(s.life.hit(basket), isA<BalloonHit>());
    s.run(1, _farm(balloon: _balloon(trip: 3, here: false)));
    expect(s.life.hit(basket), isNull);
    s.run(10, _farm(balloon: _balloon(trip: 3, here: false)));
    expect(s.count, 4, reason: 'yalnız 2 inek ve 2 koyun');
  });

  test('balon ve bekleme yerleri açıkta, birbirinden ayrık', () {
    for (final gifts in [0, 9, 30]) {
      final l = GardenLayout(gifts);
      final s = _Sim(l)..run(.1, _farm());
      final b = s.life.balloonSpot;
      final box = Rect.fromLTRB(b.dx - 26, b.dy - 12, b.dx + 26, b.dy + 3);
      for (final it in l.items) {
        final r = l.itemWorldFootprint(it);
        expect(
            box.overlaps(Rect.fromLTWH(
                r.left + 0.0, r.top + 0.0, r.width + 0.0, r.height + 0.0)),
            isFalse,
            reason: it.uid);
      }
      expect(l.inPond(b.dx, b.dy), isFalse);
      final spots = s.life.visitorSpots;
      expect(spots.length, 3);
      for (var i = 0; i < 3; i++) {
        expect(
            (spots[i] - spots[(i + 1) % 3]).distance, greaterThanOrEqualTo(20));
        expect((spots[i] - b).distance, greaterThan(40));
      }
    }
  });

  test('hayvanlar ağılda kalır; seviye 3+ üçüncü hayvan; dokununca kalp', () {
    final s = _Sim();
    var level = 1;
    s.life.levelOf = (_) => level;
    s.run(.1, _farm());
    expect(s.count, 4);
    level = 3;
    s.run(60, _farm(), () {
      for (final (uid, kind, p) in s.life.debugAnimals()) {
        final it = s.layout.itemByUid(uid)!;
        final foot = Offset(it.x + 0.0, s.layout.ground + it.y + 0.0);
        expect(penArea(kind, level).inflate(.1).contains(p - foot), isTrue,
            reason: '$kind ${p - foot}');
      }
    });
    expect(s.count, 6);
    final (uid, _, p) = s.life.debugAnimals().first;
    final h = s.life.hit(p - const Offset(0, 5));
    expect(h, isA<AnimalHit>());
    expect((h! as AnimalHit).uid, uid);
    expect(s.sounds, contains('heart_pop'));
    s.life.isLifted = (u) => u == uid;
    expect(s.life.drawables(_day).length, 3 + 1, reason: '3 koyun + kalpler');
    // Yapı kaldırılınca hayvanlar da gider.
    s.layout = GardenLayout(0);
    s.run(.1, _farm());
    expect(s.life.debugAnimals(), isEmpty);
  });

  test('araba gider, döner, 8 saniyede biter', () {
    final s = _Sim();
    s.run(.1, _farm());
    final base = s.count;
    s.life.sendCart(s.layout);
    s.run(.6, _farm());
    expect(s.count, base + 1);
    s.run(8, _farm());
    expect(s.life.cartRunning, isFalse);
  });

  test('yol bulma ve kare maliyeti makul', () {
    final s = _Sim();
    final f = _farm(visitors: [
      for (var i = 0; i < 3; i++) _visitor(i, kVisitors[i].id),
    ], balloon: _balloon());
    final w = Stopwatch()..start();
    s.run(50, f, () => s.life.drawables(_day).length);
    expect(w.elapsedMilliseconds, lessThan(1500), reason: '1000 kare');
  });

  group('önizleme', () {
    const dir = 'build/previews/ciftlik';
    test('sayfalar', () async {
      await writeSheet('$dir/ziyaretciler.png', [
        for (final v in kVisitors)
          [
            for (var f = 0; f < kVisitorFrames; f++)
              if (f < 9 || f > 11) paintVisitor(v.id, f, _day)
          ],
      ]);
      await writeSheet('$dir/ziyaretciler_zaman.png', [
        for (final t in [_winter, _autumn, _night])
          [
            for (final v in kVisitors) ...[
              paintVisitor(v.id, 0, t),
              paintVisitor(v.id, 7, t)
            ]
          ],
      ]);
      await writeSheet('$dir/ziyaretciler_yagmur.png', [
        for (final f in [0, 3, 7])
          [
            for (final v in kVisitors)
              () {
                final c = PixelCanvas(kUmbrellaW + 2, kUmbrellaH + 1);
                void umb() => c.blit(paintUmbrella(v.id, _autumn), 0, 0);
                if (f == 3) umb();
                c.blit(paintVisitor(v.id, f, _autumn), 1, 7);
                if (f != 3) umb();
                return c;
              }()
          ],
      ]);
      await writeSheet(
          '$dir/portreler.png',
          [
            [for (final v in kVisitors.take(4)) paintVisitorPortrait(v.id)],
            [for (final v in kVisitors.skip(4)) paintVisitorPortrait(v.id)],
          ],
          scale: 7,
          bg: const Color(0xFFFFF1D6));
      await writeSheet(
          '$dir/hayvanlar.png',
          [
            for (var c = 0; c < 3; c++)
              [
                for (var f = 0; f < kAnimalFrames; f++)
                  paintCow(f, c, _day, milk: c == 0),
              ],
            for (var c = 0; c < 3; c++)
              [
                for (var f = 0; f < kAnimalFrames; f++)
                  paintSheep(f, c, 2 - c, _day)
              ],
            [
              for (var w = 0; w < 3; w++) paintSheep(0, 0, w, _day),
              paintChurn(_day)
            ],
          ],
          scale: 6);
      await writeSheet('$dir/balon_kamyonet.png', [
        for (final t in [_day, _winter, _night])
          <PixelCanvas>[
            paintEnvelope(t),
            paintBasket(t),
            paintFlame(0),
            paintFlame(1),
            paintCrate(t),
            paintBag(t),
            paintLantern(t),
            paintBubble(),
            paintTinyHeart(),
            paintUmbrella('asci', t),
          ],
        [paintTruckSheet(true, _day)],
        [paintTruckSheet(false, _winter)],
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
          FarmJob job(String uid, String r, int left) => FarmJob(
              uid: uid,
              recipe: r,
              startedAt: _t0 - _hour,
              readyAt: _t0 + left,
              watered: false,
              yieldCount: 2);
          final jobs = {
            'shop-1': job('shop-1', 'milk', t.winter ? _hour : -1),
            'shop-2': job('shop-2', 'wool', -1),
          };
          s.life.levelOf = (_) => 3;
          final v = [
            _visitor(0, name == 'kis' ? 'teyze' : 'hakim', good: 'egg'),
            _visitor(1, name == 'yaz' ? 'asci' : 'ressam', good: 'bread'),
            _visitor(2, name == 'gece' ? 'kaptan' : 'cocuk', good: 'milk'),
          ];
          s.run(
              12, _farm(visitors: v, balloon: _balloon(filled: 4), jobs: jobs));
          s.life.sendCart(s.layout);
          s.run(1.2,
              _farm(visitors: v, balloon: _balloon(filled: 4), jobs: jobs));
          // Biri uğurlandı.
          final f = _farm(
              visitors: v.sublist(0, 2),
              served: 1,
              balloon: _balloon(filled: 5),
              jobs: jobs);
          s.run(.4, f);
          await Future<void>.delayed(const Duration(milliseconds: 50));
          Future<void> shot(String file, Rect r, double k) async {
            final rec = ui.PictureRecorder();
            final c = Canvas(rec)
              ..scale(k)
              ..translate(-r.left, -r.top);
            c.drawImage(art.background, Offset.zero, Paint());
            final list = <(double, void Function(Canvas))>[
              for (final it in s.layout.items)
                if (art.lookSprite(it, 1) case final img?)
                  (
                    s.layout.ground + it.y + 0.0,
                    (c) =>
                        c.drawImage(img, s.layout.itemRect(it).topLeft, Paint())
                  ),
              ...s.life.drawables(t),
            ];
            final sorted = list.indexed.toList()
              ..sort((a, b) {
                final d = a.$2.$1.compareTo(b.$2.$1);
                return d != 0 ? d : a.$1.compareTo(b.$1);
              });
            for (final (_, (_, draw)) in sorted) {
              draw(c);
            }
            s.life.paintSky(c, t);
            final img = await rec
                .endRecording()
                .toImage((r.width * k).round(), (r.height * k).round());
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$dir/$file.png')
              ..createSync(recursive: true)
              ..writeAsBytesSync(data!.buffer.asUint8List());
          }

          final g = s.layout.ground + 0.0;
          await shot(
              'canlilar_$name', Rect.fromLTWH(150, g + 170, 200, 270), 4);
          if (name == 'yaz') {
            await shot(
                'canlilar_ugurlama', Rect.fromLTWH(180, g + 185, 110, 80), 8);
            s.run(4, f);
            await shot(
                'canlilar_yolda', Rect.fromLTWH(160, g + 200, 150, 280), 4);
            s.run(3, _farm(visitors: v.sublist(0, 2), served: 1, jobs: jobs));
            await shot(
                'canlilar_kalkis', Rect.fromLTWH(160, g + 200, 200, 280), 4);
          }
          s.life.dispose();
          art.dispose();
        });
      });
    }
  }, skip: previewEnabled ? false : 'PREVIEW=1 ile');

  test('şemsiyeler bahçe ayarındaki havaya uyar', () {
    // Baloncuk yağmurda şemsiyenin üstüne çıkar.
    bool bubble(FarmWeather w) {
      final s = _Sim();
      s.run(
          6,
          FarmState(
              loaded: true,
              visitors: [_visitor(0, 'katip')],
              settings: FarmSettings(weather: w)));
      final at = s.life.visitorSpots[0];
      // Yalnız yükselen baloncuğun ulaştığı satır.
      return s.life.hit(Offset(at.dx, at.dy - 31 - kBubbleH + 1)) is VisitorHit;
    }

    expect(bubble(FarmWeather.wet), isTrue);
    expect(bubble(FarmWeather.clear), isFalse);
  });
}
