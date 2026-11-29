import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/surprise/butterfly_poem.dart';
import 'package:hukuk_reels/features/surprise/poem_letter.dart';

void main() {
  test('şiir metni kullanıcının yazdığıyla birebir aynı', () {
    expect(kButterflyPoem.title, 'BİR VEDA BİN ÖMÜR');
    expect(kButterflyPoem.date, '30.10.2026');
    expect(kButterflyPoem.stanzas.length, 4);
    for (final s in kButterflyPoem.stanzas) {
      expect(s.length, 4);
    }
    expect(kButterflyPoem.lines, const [
      'Vedalar çok zor oluyor,',
      'Tüm veda saydıklarım seninle olanlar.',
      'Elin elimden çekilince bir mevsim kuruyor,',
      'Ardından sararıp dökülüyor bütün zamanlar.',
      'Sen gidince sesin perdelerde uyuyor,',
      'Geride bir ben kalıyorum, bir de gemisiz limanlar.',
      'Kokun yastığımda hâlâ seni soruyor,',
      'Sensiz, kalabalığında bile ıssız bütün meydanlar.',
      'Bir bakışınla içimde kurumuş bir nehir doluyor,',
      'Senden önce bilmezdim, bir kalbe sığarmış tufanlar.',
      'Adın dilimde bir dua gibi büyüyor,',
      'Dokunuşun yıllardır aradığım dermanlar.',
      'Her vedayı tespih tanesi gibi kalbim tutuyor,',
      'Çekip duruyorum, bitmiyor sensiz geçen anlar.',
      'Çünkü her gidişinde bir yanım da yola koyuluyor,',
      'Sen gidince benden de gidiyor, beni ben yapanlar.',
    ]);
  });

  group('PaperMesh', () {
    const size = Size(360, 700);

    test('açıkken köşeler düz ızgaraya (±2 px) oturur', () {
      final mesh = PaperMesh();
      final pos = mesh.positions(size, 1);
      for (var j = 0; j <= mesh.rows; j++) {
        for (var i = 0; i <= mesh.cols; i++) {
          final p = pos[j * (mesh.cols + 1) + i];
          final flat =
              Offset(size.width * i / mesh.cols, size.height * j / mesh.rows);
          expect((p - flat).distance, lessThan(2.6));
        }
      }
    });

    test('top hâlinde tüm köşeler merkeze yakın küçük bir alanda', () {
      final mesh = PaperMesh();
      final pos = mesh.positions(size, 0);
      final center = Offset(size.width / 2, size.height / 2);
      for (final p in pos) {
        expect((p - center).distance, lessThan(size.shortestSide * 0.17 * 1.5));
      }
    });

    test('aynı tohum aynı deseni üretir', () {
      expect(PaperMesh(seed: 9).positions(size, 0.4),
          PaperMesh(seed: 9).positions(size, 0.4));
    });

    test('çizici her aşamada hatasız çizer', () {
      final mesh = PaperMesh();
      for (final u in [0.0, 0.3, 0.7, 1.0]) {
        final recorder = ui.PictureRecorder();
        CrumpledPaperPainter(mesh: mesh, unfold: u)
            .paint(Canvas(recorder), size);
        recorder.endRecording().dispose();
      }
    });
  });

  testWidgets('animasyon sırası: açılma ve açıldı bildirimleri birer kez',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var unfold = 0, opened = 0;
    await tester.pumpWidget(MaterialApp(
      home: SingleChildScrollView(
        child: PoemLetter(
          poem: kButterflyPoem,
          onUnfoldStart: () => unfold++,
          onOpened: () => opened++,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    expect(unfold, 0);
    expect(opened, 0);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(unfold, 1);
    expect(opened, 1);
    expect(find.text('Sen gidince benden de gidiyor, beni ben yapanlar.'),
        findsOneWidget);
    // Tarih şiirin altında, sağa yaslı.
    final date = find.text('30.10.2026');
    expect(date, findsOneWidget);
    expect(tester.widget<Text>(date).textAlign, TextAlign.right);
    final last = find.text('Sen gidince benden de gidiyor, beni ben yapanlar.');
    expect(tester.getTopLeft(date).dy, greaterThan(tester.getTopLeft(last).dy));
    expect(tester.takeException(), isNull);
  });
}
