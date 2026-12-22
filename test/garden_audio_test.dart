import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/services/sfx_service.dart';
import 'package:hukuk_reels/features/garden/garden_audio.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

Int16List _pcm(File f) {
  final b = f.readAsBytesSync();
  expect(b.buffer.asByteData().getUint16(22, Endian.little), 1, reason: 'mono');
  return Int16List.sublistView(b, 44);
}

void main() {
  final dir = Directory('assets/sfx/garden');
  final files = {
    for (final f in dir.listSync().whereType<File>())
      if (f.path.endsWith('.wav'))
        f.uri.pathSegments.last.replaceAll('.wav', ''): f
  };

  test('dosyalar ile liste birebir', () {
    expect(GardenAudio.files.toSet(), files.keys.toSet());
    expect(GardenAudio.files.length, files.length);
    expect(GardenAudio.mix.keys, containsAll(GardenAudio.variants.keys));
    expect(GardenAudio.mix.keys, containsAll(GardenAudio.tuned));
  });

  test('koddaki her ses adının dosyası var', () {
    final call = RegExp(r"(?:_sfx|\bplay|\.garden)\(\s*'([a-z_0-9]+)'");
    for (final f in Directory('lib/features')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) =>
            f.path.endsWith('.dart') &&
            RegExp('/(garden|farm|shop)/').hasMatch(f.path))) {
      for (final m in call.allMatches(f.readAsStringSync())) {
        expect(GardenAudio.mix, contains(m[1]), reason: f.path);
      }
    }
    // Koşulla seçilenler (kesme aletleri) ve bağlanmayı bekleyenler.
    expect(
        GardenAudio.mix.keys,
        containsAll(const [
          ...['axe_hit', 'tree_fall', 'wood_drop', 'pick_hit', 'rock_break'],
          ...['pluck', 'feed_pour', 'eat_munch', 'ui_pop', 'ui_tick'],
          ...['craft_saw'],
        ]));
    for (final k in kGardenKinds.values) {
      expect(GardenAudio.mix, contains(k.sound), reason: k.sound);
    }
  });

  test('efektler: tepe -3 dBFS altında, DC yok, başı ve sonu sıfır', () {
    final top = 32768 * pow(10, -3 / 20);
    for (final e in files.entries) {
      final x = _pcm(e.value);
      expect(x.map((v) => v.abs()).reduce(max), lessThan(top), reason: e.key);
      expect((x.fold<int>(0, (a, v) => a + v) / x.length).abs(), lessThan(20),
          reason: '${e.key} DC');
      if (e.key.startsWith('amb_')) {
        // Döngü: son örnekten ilkine geçiş, komşu örnekler kadar küçük.
        var step = 0;
        for (var i = 1; i < x.length; i++) {
          step = max(step, (x[i] - x[i - 1]).abs());
        }
        expect((x.first - x.last).abs(), lessThanOrEqualTo(step),
            reason: e.key);
      } else {
        expect(x.first.abs(), lessThan(40), reason: '${e.key} başı');
        expect(x.last.abs(), lessThan(40), reason: '${e.key} sonu');
      }
    }
  });

  test('denge: arayüz en kısık, ödül dünyadan geride değil', () {
    final m = GardenAudio.mix;
    for (final ui in ['ui_tick', 'ui_pop', 'settings_tap', 'place_snap']) {
      expect(m[ui], lessThanOrEqualTo(.12));
    }
    expect(m['gift_sparkle'], greaterThan(m['tree_rustle']!));
    // Paket eskisinden (7.942.432 bayt) en çok %20 büyük olabilir.
    final total = files.values.fold<int>(0, (a, f) => a + f.lengthSync());
    expect(total, lessThan(7942432 * 1.2));
  });

  test('çeşitler: art arda aynı kayıt gelmez, hepsi duyulur', () {
    final v = GardenVoices(Random(1))
      ..variants = GardenAudio.variants
      ..tuned = GardenAudio.tuned;
    String? last;
    final seen = <String>{};
    for (var i = 0; i < 60; i++) {
      final s = v.next('fence_tap', i * 1000)!;
      expect(s.file, isNot(last));
      expect(files, contains(s.file));
      expect(s.rate, inInclusiveRange(.97, 1.03));
      seen.add(last = s.file);
    }
    expect(seen.length, GardenAudio.variants['fence_tap']);
    expect(v.next('heart_pop', 99000)!.rate, 1);
  });

  test('üst üste binenler kısılır, aynı anda aynı ad tek çalar', () {
    final v = GardenVoices(Random(1));
    final a = v.next('axe_hit', 0)!;
    expect(v.next('axe_hit', 20), isNull);
    final b = v.next('rock_break', 20)!, c = v.next('wood_drop', 40)!;
    expect(b.gain, lessThan(a.gain * .75));
    expect(c.gain, lessThan(b.gain));
    // En yüksek üç ses tam aynı anda tepe yapsa bile tavana yakın kalır.
    final loudest = GardenAudio.mix.values.reduce(max) * 1.4 * .9;
    expect(loudest * .66 * (a.gain + b.gain + c.gain), lessThan(1.05));
    expect(v.next('axe_hit', 5000)!.gain, greaterThan(.9));
  });

  group('menü açıkken dünya geriye çekilir', () {
    final time = GardenTime.at(DateTime(2026, 7, 10, 12));
    final layout = GardenLayout(0);
    late GardenAudio a;
    void run(double seconds, {bool active = true, bool leaving = false}) {
      for (var t = 0.0; t < seconds; t += .05) {
        a.update(.05, time, layout, active: active, leaving: leaving);
      }
    }

    Map<String, double> amb() =>
        {for (final n in GardenAudio.ambients) n: a.ambientLevel(n)};

    setUp(() {
      a = GardenAudio(Random(1))..view = const Rect.fromLTWH(0, 0, 200, 200);
      run(3);
    });

    test('ortam sürer, adımla aynı oranda kısılır, kapanınca tam döner', () {
      final open = amb(), step = a.effectGain('step_grass1');
      expect(open['amb_air'], greaterThan(0));
      expect(open['amb_birds'], greaterThan(0));

      run(2, active: false);
      final ratio = a.effectGain('step_grass1') / step;
      expect(ratio, closeTo(.7, .001));
      for (final e in open.entries) {
        expect(amb()[e.key], closeTo(e.value * ratio, .001), reason: e.key);
      }

      run(2);
      expect(a.effectGain('step_grass1'), closeTo(step, 1e-9));
      expect(amb(), open);
    });

    test('geçiş yumuşak: ortam hemen yola çıkar, adım sıçramaz', () {
      final air = a.ambientLevel('amb_air'), step = a.effectGain('step_grass1');
      a.update(.05, time, layout, active: false);
      expect(a.ambientLevel('amb_air'), closeTo(air * .7, 1e-9));
      expect(a.effectGain('step_grass1') / step, inExclusiveRange(.9, 1));
    });

    test('arayüz ve ödül kısılmaz, dünya sesleri kısılır', () {
      const front = [
        ...['ui_tick', 'ui_pop', 'settings_tap', 'place_snap'],
        ...['coins_pay', 'heart_pop', 'gift_sparkle', 'build_done'],
      ];
      const world = ['owl_hoot', 'hammer_tap', 'cow_moo', 'rain_patter'];
      final before = {
        for (final n in [...front, ...world]) n: a.effectGain(n)
      };
      run(2, active: false);
      for (final n in front) {
        expect(a.effectGain(n), before[n], reason: n);
      }
      for (final n in world) {
        expect(a.effectGain(n), closeTo(before[n]! * .7, 1e-9), reason: n);
      }
    });

    test('bahçeden çıkarken dünya tamamen susar', () {
      run(2, active: false, leaving: true);
      expect(amb().values, everyElement(0));
      expect(a.effectGain('step_grass1'), 0);
    });
  });
}
