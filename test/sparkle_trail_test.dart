import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/surprise/sparkle_trail.dart';

void main() {
  test('follow ilk çağrıda 1 parıltı doğurur, aynı anda tekrar doğurmaz', () {
    final trail = SparkleTrail(random: math.Random(1));

    trail.follow(const Offset(100, 120), 0.0);
    expect(trail.sparkles, hasLength(1));

    final first = trail.sparkles.first;
    expect(first.born, 0.0);
    expect((first.position.dx - 100).abs(), lessThanOrEqualTo(6.0));
    expect((first.position.dy - 120).abs(), lessThanOrEqualTo(6.0));
    expect(first.life, inInclusiveRange(0.7, 1.3));
    expect(first.shape, inInclusiveRange(0, 2));
    expect(first.twinklePhase, inInclusiveRange(0.0, 1.0));

    // Aynı anda tekrar çağrılınca (konum değişse bile) yeni parıltı doğmaz.
    trail.follow(const Offset(100, 120), 0.0);
    trail.follow(const Offset(200, 220), 0.0);
    expect(trail.sparkles, hasLength(1));
  });

  test('hareket eden kaynakla 1 sn 60 fps follow+update makul iz oluşturur',
      () {
    final trail = SparkleTrail(random: math.Random(1));
    const dt = 1.0 / 60.0;

    for (var frame = 0; frame <= 60; frame++) {
      final now = frame * dt;
      final source = Offset(50.0 + now * 220.0, 200.0 + math.sin(now * 6) * 30);
      trail.follow(source, now);
      trail.update(now, dt);
    }

    expect(trail.sparkles.length, greaterThan(15));
    expect(trail.sparkles.length, lessThanOrEqualTo(trail.maxSparkles));
  });

  test('hareketsiz kaynakla 1 saniyede en az 7 parıltı doğar (0.12 sn kuralı)',
      () {
    final trail = SparkleTrail(random: math.Random(1));
    const dt = 1.0 / 60.0;

    for (var frame = 0; frame <= 60; frame++) {
      trail.follow(const Offset(160, 240), frame * dt);
    }

    expect(trail.sparkles.length, greaterThanOrEqualTo(7));
  });

  test('maxSparkles aşılınca en eskiler silinir, en yeniler kalır', () {
    final trail = SparkleTrail(random: math.Random(1), maxSparkles: 10);

    for (var i = 0; i < 25; i++) {
      final now = i * 0.05;
      trail.follow(Offset(i * 10.0, 100), now);
    }

    expect(trail.sparkles.length, lessThanOrEqualTo(10));
    expect(trail.sparkles, hasLength(10));
    // En eski 15 parıltı (0.00..0.70 sn) silinmiş, son 10 (0.75..1.20 sn) kalmış.
    expect(trail.sparkles.first.born, closeTo(15 * 0.05, 1e-9));
    expect(trail.sparkles.last.born, closeTo(24 * 0.05, 1e-9));
    for (var i = 1; i < trail.sparkles.length; i++) {
      expect(
        trail.sparkles[i].born,
        greaterThanOrEqualTo(trail.sparkles[i - 1].born),
      );
    }
  });

  test('burst(count: 14) 14 parıltı ekler ve hızlar 60-140 px/sn aralığındadır',
      () {
    final trail = SparkleTrail(random: math.Random(1));
    const center = Offset(180, 320);

    trail.burst(center, 1.5, count: 14);

    expect(trail.sparkles, hasLength(14));
    for (final s in trail.sparkles) {
      expect(s.position, center);
      expect(s.born, 1.5);
      expect(s.velocity.distance, inInclusiveRange(60.0, 140.0));
      expect(s.life, inInclusiveRange(0.5, 0.9));
      expect(s.shape, inInclusiveRange(0, 2));
    }
  });

  test('2 saniye update sonrası tüm parıltılar ömrünü doldurup silinir', () {
    final trail = SparkleTrail(random: math.Random(1));
    trail.follow(const Offset(100, 100), 0.0);
    trail.burst(const Offset(120, 140), 0.0, count: 14);
    expect(trail.sparkles, hasLength(15));

    const dt = 1.0 / 60.0;
    for (var frame = 1; frame <= 120; frame++) {
      trail.update(frame * dt, dt);
    }

    expect(trail.sparkles, isEmpty);
  });

  test('update sonrası yerçekimi etkisiyle hızsız parıltının y değeri artar',
      () {
    final trail = SparkleTrail(random: math.Random(1));
    trail.follow(const Offset(100, 100), 0.0);

    final sparkle = trail.sparkles.single;
    sparkle.velocity = Offset.zero;
    final initialY = sparkle.position.dy;

    trail.update(0.1, 0.1);

    expect(sparkle.position.dy, greaterThan(initialY));
    expect(sparkle.velocity.dy, greaterThan(0));
  });

  test('update sürtünmesi yatay hızı azaltır', () {
    final trail = SparkleTrail(random: math.Random(1));
    trail.follow(const Offset(100, 100), 0.0);

    final sparkle = trail.sparkles.single;
    sparkle.velocity = const Offset(100, 0);

    trail.update(0.5, 0.5);

    expect(sparkle.velocity.dx, closeTo(100 * math.pow(0.65, 0.5), 1e-6));
    expect(sparkle.position.dx, greaterThan(100 - 6));
  });

  test('clear parıltıları temizler ve sparkles görünümü değiştirilemezdir', () {
    final trail = SparkleTrail(random: math.Random(1));
    trail.follow(const Offset(50, 50), 1.0);
    expect(trail.sparkles, hasLength(1));

    expect(() => trail.sparkles.clear(), throwsUnsupportedError);

    trail.clear();
    expect(trail.sparkles, isEmpty);

    // Temizlendikten sonra ilk follow çağrısı hemen parıltı doğurur.
    trail.follow(const Offset(50, 50), 1.0);
    expect(trail.sparkles, hasLength(1));
  });

  test(
      'painter PictureRecorder canvas üzerine yüzlerce parıltıyı hatasız çizer',
      () {
    final trail = SparkleTrail(random: math.Random(1), maxSparkles: 350);

    // Farklı yaşlarda (taze, orta, son %40 küçülen ve sönmüş) 300+ parıltı üret.
    for (var i = 0; i < 20; i++) {
      trail.burst(
        Offset(40.0 + (i % 5) * 80.0, 60.0 + (i ~/ 5) * 160.0),
        i * 0.08,
        count: 16,
      );
    }
    expect(trail.sparkles.length, greaterThanOrEqualTo(300));

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final painter = SparkleTrailPainter(
      trail: trail,
      now: 1.8,
      pixelSize: 3.0,
    );

    expect(() => painter.paint(canvas, const Size(400, 800)), returnsNormally);
    expect(painter.shouldRepaint(painter), isTrue);

    final picture = recorder.endRecording();
    picture.dispose();
  });
}
