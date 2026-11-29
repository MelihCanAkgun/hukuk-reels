import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/surprise/butterfly_flight.dart';

void main() {
  const phoneArea = Size(390, 844);
  const smallArea = Size(320, 568);
  const desktopArea = Size(1280, 800);
  const areas = <String, Size>{
    'telefon': phoneArea,
    'küçük': smallArea,
    'masaüstü': desktopArea,
  };

  test('deterministiktir ve farklı seed farklı konum üretir', () {
    final a = ButterflyFlight(area: phoneArea, seed: 7);
    final b = ButterflyFlight(area: phoneArea, seed: 7);
    final c = ButterflyFlight(area: phoneArea, seed: 42);

    for (final t in const [0.0, 0.5, 1.4, 5.0, 17.25, 60.0]) {
      expect(a.poseAt(t), equals(b.poseAt(t)));
    }

    expect(a.poseAt(5.0).position, isNot(equals(c.poseAt(5.0).position)));
    // t < 0, t = 0 gibi davranır.
    expect(a.poseAt(-2.5), equals(a.poseAt(0.0)));
    expect(a.poseAt(-0.001), equals(a.poseAt(0.0)));
  });

  for (final entry in areas.entries) {
    final label = entry.key;
    final area = entry.value;

    group('$label alanı ($area)', () {
      test('t = 0 anında ekran sol kenarının dışından girer', () {
        final flight = ButterflyFlight(area: area);
        expect(flight.area, equals(area));
        expect(flight.poseAt(0).position.dx, lessThan(flight.bounds.left));
      });

      test('t ∈ [1.6, 120] boyunca bounds.inflate(8) içinde kalır', () {
        final flight = ButterflyFlight(area: area);
        final allowed = flight.bounds.inflate(8);
        const step = 1.0 / 30.0;
        const startFrame = 48; // 1.6 sn
        const endFrame = 120 * 30;

        for (var i = startFrame; i <= endFrame; i++) {
          final t = i * step;
          final pos = flight.poseAt(t).position;
          expect(
            allowed.contains(pos),
            isTrue,
            reason: 't=$t konum=$pos izinli=$allowed',
          );
        }
      });

      test('t ∈ [0, 60] süreklidir (ardışık 1/60 sn adımlar < 8 px)', () {
        final flight = ButterflyFlight(area: area);
        const step = 1.0 / 60.0;
        var prev = flight.poseAt(0).position;

        for (var i = 1; i <= 60 * 60; i++) {
          final t = i * step;
          final curr = flight.poseAt(t).position;
          final dist = (curr - prev).distance;
          expect(
            dist,
            lessThan(8.0),
            reason: 't=$t adım mesafesi=$dist px',
          );
          prev = curr;
        }
      });

      test('angle [-π, π] ve flapSpeed [0.75, 1.6] sınırlarında kalır', () {
        final flight = ButterflyFlight(area: area);
        const step = 1.0 / 30.0;

        for (var i = 0; i <= 120 * 30; i++) {
          final pose = flight.poseAt(i * step);
          expect(pose.angle, inInclusiveRange(-math.pi, math.pi));
          expect(pose.flapSpeed, inInclusiveRange(0.75, 1.6));
        }
      });
    });
  }

  test('telefon alanında hız sınırlarını (bob dahil) sağlar', () {
    final flight = ButterflyFlight(area: phoneArea);
    const step = 1.0 / 60.0;
    const startFrame = 96; // 1.6 sn
    const endFrame = 120 * 60;

    final speeds = <double>[];
    var prev = flight.poseAt(startFrame * step).position;
    var sum = 0.0;

    for (var i = startFrame + 1; i <= endFrame; i++) {
      final curr = flight.poseAt(i * step).position;
      final speed = (curr - prev).distance / step;
      speeds.add(speed);
      sum += speed;
      prev = curr;
    }

    speeds.sort();
    final avg = sum / speeds.length;
    final p95 = speeds[(speeds.length * 0.95).floor()];
    final maxSpeed = speeds.last;

    expect(avg, inInclusiveRange(40.0, 170.0), reason: 'ortalama=$avg');
    expect(p95, lessThan(260.0), reason: '%95=$p95');
    expect(maxSpeed, lessThan(420.0), reason: 'max=$maxSpeed');
  });

  test('resize sonrası pozisyonlar yeni bounds (+8) içinde kalır', () {
    final flight = ButterflyFlight(area: phoneArea, seed: 11);

    for (final nextArea in const [desktopArea, smallArea, phoneArea]) {
      flight.resize(nextArea);
      expect(flight.area, equals(nextArea));

      final allowed = flight.bounds.inflate(8);
      for (var i = 48; i <= 60 * 30; i++) {
        final pos = flight.poseAt(i / 30.0).position;
        expect(
          allowed.contains(pos),
          isTrue,
          reason: 'area=$nextArea t=${i / 30.0} pos=$pos bounds=$allowed',
        );
      }
    }
  });

  test('çok küçük alan (60x60) hata vermez ve pozitif bounds üretir', () {
    const tiny = Size(60, 60);
    final flight = ButterflyFlight(area: tiny);

    expect(flight.bounds.width, greaterThanOrEqualTo(40.0));
    expect(flight.bounds.height, greaterThanOrEqualTo(40.0));
    expect(flight.poseAt(0).position.dx, lessThan(flight.bounds.left));

    final allowed = flight.bounds.inflate(8);
    for (var i = 48; i <= 30 * 30; i++) {
      final pose = flight.poseAt(i / 30.0);
      expect(allowed.contains(pose.position), isTrue);
      expect(pose.angle, inInclusiveRange(-math.pi, math.pi));
      expect(pose.flapSpeed, inInclusiveRange(0.75, 1.6));
    }

    // Varsayılan padding sabiti beklenen değerdedir.
    expect(
      kButterflyFlightPadding,
      equals(const EdgeInsets.fromLTRB(36, 120, 36, 150)),
    );
  });

  test('cruiseSpeed hız ölçeği rotayı hızlandırır/yavaşlatır', () {
    final normal = ButterflyFlight(area: phoneArea, seed: 7, cruiseSpeed: 1.0);
    final fast = ButterflyFlight(area: phoneArea, seed: 7, cruiseSpeed: 1.5);
    final slow = ButterflyFlight(area: phoneArea, seed: 7, cruiseSpeed: 0.5);

    double avgSpeed(ButterflyFlight f) {
      const step = 1.0 / 60.0;
      var prev = f.poseAt(2.0).position;
      var total = 0.0;
      const count = 20 * 60;
      for (var i = 1; i <= count; i++) {
        final curr = f.poseAt(2.0 + i * step).position;
        total += (curr - prev).distance / step;
        prev = curr;
      }
      return total / count;
    }

    expect(avgSpeed(slow), lessThan(avgSpeed(normal)));
    expect(avgSpeed(normal), lessThan(avgSpeed(fast)));
  });

  test('kelebek uçtuğu yöne döner ve yönü sık sık değişir', () {
    final flight = ButterflyFlight(area: phoneArea);

    // Girişte soldan sağa uçar: başı sağa (≈ π/2) bakar.
    expect(flight.poseAt(0.3).angle, closeTo(math.pi / 2, 0.8));

    // 30 sn boyunca yön en az 6 farklı 45°'lik dilime düşer ve
    // yön değişimleri (1 sn'de > 30°) sık yaşanır.
    final sectors = <int>{};
    var turns = 0;
    var prev = flight.poseAt(2.0).angle;
    for (var i = 1; i <= 28; i++) {
      final a = flight.poseAt(2.0 + i).angle;
      sectors.add(((a + math.pi) / (math.pi / 4)).floor() % 8);
      var d = (a - prev).abs();
      if (d > math.pi) d = 2 * math.pi - d;
      if (d > math.pi / 6) turns++;
      prev = a;
    }
    expect(sectors.length, greaterThanOrEqualTo(6));
    expect(turns, greaterThanOrEqualTo(8));
  });
}
