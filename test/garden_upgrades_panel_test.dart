import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_decor.dart';
import 'package:hukuk_reels/features/garden/garden_decor_badges.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_upgrades_panel.dart';

import 'preview_sheet.dart';

File? _findMaterialIconsFont() {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final cand = File(
      '${dir.path}/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (cand.existsSync()) return cand;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return null;
}

const _summerDay = GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
const _winterDay = GardenTime(GardenSeason.winter, GardenPhase.day, true, 0.5);

String _pixelSig(PixelCanvas c) {
  final b = StringBuffer();
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      b.write(c.pixel(x, y).toARGB32().toRadixString(16));
      b.write(',');
    }
  }
  return b.toString();
}

bool _hasColor(PixelCanvas c, Color target) {
  final want = target.toARGB32();
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).toARGB32() == want) return true;
    }
  }
  return false;
}

void _blitScaled(PixelCanvas dst, PixelCanvas src, int dx, int dy, int scale) {
  for (var sy = 0; sy < src.height; sy++) {
    for (var sx = 0; sx < src.width; sx++) {
      final col = src.pixel(sx, sy);
      if (col.a == 0) continue;
      dst.fillRect(
        Rect.fromLTWH(
          (dx + sx * scale).toDouble(),
          (dy + sy * scale).toDouble(),
          scale.toDouble(),
          scale.toDouble(),
        ),
        col,
      );
    }
  }
}

List<UpgradeSuggestion> _sampleItems({Map<String, ui.Image>? thumbs}) {
  return [
    UpgradeSuggestion(
      uid: 'gazebo-1',
      label: 'Çardak',
      level: 1,
      cost: 600,
      duration: const Duration(hours: 2),
      thumb: thumbs?['gazebo'],
      upgrading: true,
      left: const Duration(hours: 1, minutes: 18),
    ),
    UpgradeSuggestion(
      uid: 'fence-1',
      label: 'Çit',
      level: 1,
      cost: 50,
      duration: Duration.zero,
      thumb: thumbs?['picketFence'],
    ),
    UpgradeSuggestion(
      uid: 'lamp-1',
      label: 'Sokak lambası',
      level: 1,
      cost: 120,
      duration: const Duration(minutes: 45),
      thumb: thumbs?['lamp'],
    ),
    UpgradeSuggestion(
      uid: 'well-1',
      label: 'Kuyu',
      level: 2,
      cost: 350,
      duration: const Duration(hours: 1, minutes: 30),
      thumb: thumbs?['well'],
    ),
    UpgradeSuggestion(
      uid: 'bench-1',
      label: 'Bank',
      level: 1,
      cost: 200,
      duration: const Duration(minutes: 15),
      thumb: thumbs?['bench'],
    ),
    UpgradeSuggestion(
      uid: 'fountain-1',
      label: 'Çeşme',
      level: 2,
      cost: 850,
      duration: const Duration(hours: 4),
      thumb: thumbs?['fountain'],
    ),
    UpgradeSuggestion(
      uid: 'catHouse-1',
      label: 'Kedi kulübesi',
      level: 2,
      cost: 1200,
      duration: const Duration(hours: 26),
      thumb: thumbs?['catHouse'],
    ),
  ];
}

void main() {
  setUpAll(() async {
    for (final (family, asset) in const [
      ('PixelifySans', 'assets/fonts/PixelifySans.ttf'),
      ('Inter', 'assets/fonts/Inter.ttf'),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    }
    // Önizlemede Material ikonları kutu yerine gerçek simge olarak çizilsin.
    final materialFont = _findMaterialIconsFont();
    if (materialFont != null) {
      final bytes = await materialFont.readAsBytes();
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  group('formatShortDuration', () {
    test('Türkçe kısa süre biçimleri doğru döner', () {
      expect(GardenUpgradesPanel.formatShortDuration(Duration.zero), 'anında');
      expect(
        GardenUpgradesPanel.formatShortDuration(const Duration(seconds: -10)),
        'anında',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(const Duration(seconds: 35)),
        '35 sn',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(
          const Duration(milliseconds: 250),
        ),
        '1 sn',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(const Duration(minutes: 5)),
        '5 dk',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(const Duration(minutes: 45)),
        '45 dk',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(const Duration(hours: 2)),
        '2 sa',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(
          const Duration(hours: 1, minutes: 30),
        ),
        '1 sa 30 dk',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(const Duration(hours: 24)),
        '1 gün',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(const Duration(hours: 26)),
        '1 gün 2 sa',
      );
      expect(
        GardenUpgradesPanel.formatShortDuration(
          const Duration(days: 2, hours: 5, minutes: 20),
        ),
        '2 gün 5 sa',
      );
    });
  });

  group('GardenUpgradesPanel widget testleri', () {
    testWidgets('240 ve 300 genişliklerde taşma olmadan çizilir',
        (tester) async {
      final items = _sampleItems();
      for (final width in [240.0, 300.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: SizedBox(
                  width: width,
                  height: 400,
                  child: GardenUpgradesPanel(
                    items: items,
                    gold: 480,
                    freeBuilders: 1,
                    totalBuilders: 2,
                    onPick: (_) {},
                    onClose: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'width=$width');
        expect(find.text('Yükseltmeler'), findsOneWidget);
        expect(find.text('Usta 1/2'), findsOneWidget);
        expect(find.text('anında'), findsOneWidget);
        expect(find.text('1 sa 18 dk kaldı'), findsOneWidget);
      }
    });

    testWidgets('200 px yükseklikte 12 eşya ile taşmadan kaydırılır',
        (tester) async {
      final items = [
        for (var i = 0; i < 12; i++)
          UpgradeSuggestion(
            uid: 'item-$i',
            label: 'Eşya $i',
            level: (i % 2) + 1,
            cost: 100 + i * 50,
            duration: Duration(minutes: 15 * (i + 1)),
          ),
      ];
      String? picked;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 200,
                child: GardenUpgradesPanel(
                  items: items,
                  gold: 500,
                  freeBuilders: 2,
                  totalBuilders: 2,
                  onPick: (uid) => picked = uid,
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Panel yüksekliği 200'ün %70'ini (140 px) aşmamalı.
      final panelBox = tester.getSize(
        find.descendant(
          of: find.byType(GardenUpgradesPanel),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(panelBox.height, lessThanOrEqualTo(140.0));

      // Kaydırarak son eşyaya ulaşıp dokunulabilmeli.
      final scrollFinder = find.byType(SingleChildScrollView);
      expect(scrollFinder, findsOneWidget);
      await tester.drag(scrollFinder, const Offset(0, -450));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Eşya 11'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(picked, 'item-11');
    });

    testWidgets('onPick, onClose, kırmızı fiyat, anında, soluklaştırma ve sıra',
        (tester) async {
      final picked = <String>[];
      var closed = 0;
      final items = _sampleItems();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: GardenUpgradesPanel(
                items: items,
                gold: 480,
                freeBuilders: 0,
                totalBuilders: 2,
                onPick: picked.add,
                onClose: () => closed++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sıra korunur (yeniden sıralanmaz).
      final yGazebo = tester.getTopLeft(find.text('Çardak')).dy;
      final yFence = tester.getTopLeft(find.text('Çit')).dy;
      final yFountain = tester.getTopLeft(find.text('Çeşme')).dy;
      expect(yGazebo, lessThan(yFence));
      expect(yFence, lessThan(yFountain));

      // Anında metni görünür.
      expect(find.text('anında'), findsOneWidget);

      // Pahalı eşyanın fiyatı kırmızı (0xFFC0392B), ucuzun fiyatı mürekkep.
      final expensiveCost = tester.widget<Text>(find.text('850'));
      expect(expensiveCost.style?.color, const Color(0xFFC0392B));
      final cheapCost = tester.widget<Text>(find.text('50'));
      expect(cheapCost.style?.color, const Color(0xFF2E2018));

      // Opaklık kuralları (freeBuilders=0, gold=480):
      // - Çardak (upgrading): soluk değil (1.0)
      // - Çit (duration=0, cost=50<=480): soluk değil (1.0)
      // - Sokak lambası (duration>0, freeBuilders=0): soluk (0.55)
      // - Çeşme (cost=850>480): soluk (0.55)
      double rowOpacity(String label) {
        final opacities = tester.widgetList<Opacity>(
          find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
        );
        // Satırın kendi Opacity'si (Pressable'ın 1.0 opaklığından içeride).
        return opacities.first.opacity;
      }

      expect(rowOpacity('Çardak'), 1.0);
      expect(rowOpacity('Çit'), 1.0);
      expect(rowOpacity('Sokak lambası'), closeTo(0.55, 0.01));
      expect(rowOpacity('Çeşme'), closeTo(0.55, 0.01));

      // Hem normal hem soluk satıra dokunulunca onPick tetiklenir.
      await tester.tap(find.text('Çit'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Çeşme'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(picked, ['fence-1', 'fountain-1']);

      // Kapat düğmesi (Semantics 'Kapat') onClose tetikler.
      await tester.tap(find.bySemanticsLabel('Kapat'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(closed, 1);
    });

    testWidgets('boş liste tek satır durum metnini gösterir', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GardenUpgradesPanel(
              items: const [],
              gold: 1000,
              freeBuilders: 2,
              totalBuilders: 2,
              onPick: (_) {},
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Yükseltilecek eşya yok — hepsi en yüksek düzeyde!'),
        findsOneWidget,
      );
    });
  });

  group('garden_decor_badges sprite testleri', () {
    test('paintUpArrow boyutları, kare farkı, dış hat ve saydam köşeler', () {
      expect(kUpArrowW, 7);
      expect(kUpArrowH, 8);
      expect(kUpArrowFrames, 2);

      final f0 = paintUpArrow(0);
      final f1 = paintUpArrow(1);

      expect((f0.width, f0.height), (kUpArrowW, kUpArrowH));
      expect((f1.width, f1.height), (kUpArrowW, kUpArrowH));
      expect(_pixelSig(f0), isNot(_pixelSig(f1)));
      // Döngüsel kare sarmalama çalışmalı.
      expect(_pixelSig(paintUpArrow(2)), _pixelSig(f0));
      expect(_pixelSig(paintUpArrow(-1)), _pixelSig(f1));

      for (final (idx, c) in [(0, f0), (1, f1)]) {
        expect(
          _hasColor(c, const Color(0xFF1F3A14)),
          isTrue,
          reason: 'kare $idx koyu dış hat içermeli',
        );
        // Dört köşe saydam olmalı.
        for (final (x, y) in const [
          (0, 0),
          (6, 0),
          (0, 7),
          (6, 7),
        ]) {
          expect(
            c.pixel(x, y).a,
            0,
            reason: 'kare $idx köşe ($x,$y) saydam olmalı',
          );
        }
      }
    });

    test('paintMaxStar boyutu, dış hattı ve saydam köşeleri', () {
      expect(kMaxStarW, 7);
      expect(kMaxStarH, 7);

      final star = paintMaxStar();
      expect((star.width, star.height), (kMaxStarW, kMaxStarH));
      expect(_hasColor(star, const Color(0xFF3B2416)), isTrue);
      expect(_hasColor(star, const Color(0xFFFFD238)), isTrue);

      for (final (x, y) in const [
        (0, 0),
        (6, 0),
        (0, 6),
        (6, 6),
      ]) {
        expect(
          star.pixel(x, y).a,
          0,
          reason: 'yıldız köşesi ($x,$y) saydam olmalı',
        );
      }
    });
  });

  group('PREVIEW=1 önizleme PNG üreticileri', () {
    test('up_arrow.png: kar ve çim üstünde 8x kareler + 4x lamba ölçeği',
        () async {
      if (!previewEnabled) return;

      final f0 = paintUpArrow(0);
      final f1 = paintUpArrow(1);
      final star = paintMaxStar();
      final lampWinter = paintGardenKind('lamp', 0, _winterDay);
      final lampSummer = paintGardenKind('lamp', 0, _summerDay);

      // Sol yarı kar (kış), sağ yarı çim (yaz).
      const halfW = 240;
      const totalW = halfW * 2;
      const totalH = 276;
      final out = PixelCanvas(totalW, totalH);

      // Kar zemini + ince doku.
      out.fillRect(
        const Rect.fromLTWH(0, 0, halfW + 0.0, totalH + 0.0),
        const Color(0xFFF2F7FD),
      );
      for (var y = 12; y < totalH; y += 28) {
        for (var x = 14 + (y % 16); x < halfW - 10; x += 36) {
          out.fillRect(
            Rect.fromLTWH(x.toDouble(), y.toDouble(), 8, 4),
            const Color(0xFFDCE7F5),
          );
        }
      }

      // Çim zemini + ince doku.
      out.fillRect(
        const Rect.fromLTWH(halfW + 0.0, 0, halfW + 0.0, totalH + 0.0),
        const Color(0xFF72A858),
      );
      for (var y = 10; y < totalH; y += 26) {
        for (var x = halfW + 12 + (y % 14); x < totalW - 10; x += 34) {
          out.fillRect(
            Rect.fromLTWH(x.toDouble(), y.toDouble(), 6, 4),
            const Color(0xFF63964B),
          );
        }
      }
      // Orta ayırıcı çizgi.
      out.fillRect(
        const Rect.fromLTWH(halfW - 1.0, 0, 2, totalH + 0.0),
        const Color(0xFF2E2018),
      );

      void drawSide(int ox, PixelCanvas lamp) {
        // Üst şerit: 8x ölçekte f0, f1 ve maxStar.
        _blitScaled(out, f0, ox + 20, 18, 8);
        _blitScaled(out, f1, ox + 92, 18, 8);
        _blitScaled(out, star, ox + 164, 22, 8);

        // Alt şerit: 4x ölçekte lamba + üstünde f0, f1 ve maxStar (ölçek için).
        const lampY = 144;
        const lampW = 9 * 4;
        final arrowOffX = (lampW - kUpArrowW * 4) ~/ 2;
        final starOffX = (lampW - kMaxStarW * 4) ~/ 2;

        // 1. lamba + kare 0 ok
        _blitScaled(out, lamp, ox + 28, lampY, 4);
        _blitScaled(out, f0, ox + 28 + arrowOffX, lampY - kUpArrowH * 4 - 8, 4);

        // 2. lamba + kare 1 ok
        _blitScaled(out, lamp, ox + 102, lampY, 4);
        _blitScaled(
          out,
          f1,
          ox + 102 + arrowOffX,
          lampY - kUpArrowH * 4 - 8,
          4,
        );

        // 3. lamba + altın yıldız
        _blitScaled(out, lamp, ox + 176, lampY, 4);
        _blitScaled(
          out,
          star,
          ox + 176 + starOffX,
          lampY - kMaxStarH * 4 - 8,
          4,
        );
      }

      drawSide(0, lampWinter);
      drawSide(halfW, lampSummer);

      final img = await out.toImage();
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      File('build/previews/up_arrow.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });

    testWidgets(
      'upgrades_panel.png: 2x DPR kar ve çim zeminde karışık satırlı panel',
      (tester) async {
        if (!previewEnabled) return;

        final kinds = [
          'gazebo',
          'picketFence',
          'lamp',
          'well',
          'bench',
          'fountain',
          'catHouse',
        ];
        final winterThumbs = <String, ui.Image>{};
        final summerThumbs = <String, ui.Image>{};
        for (final k in kinds) {
          winterThumbs[k] = paintGardenKind(k, 0, _winterDay).toImageSync();
          summerThumbs[k] = paintGardenKind(k, 0, _summerDay).toImageSync();
        }
        addTearDown(() {
          for (final img in [...winterThumbs.values, ...summerThumbs.values]) {
            img.dispose();
          }
        });

        final winterItems = _sampleItems(thumbs: winterThumbs);
        final summerItems = _sampleItems(thumbs: summerThumbs);

        tester.view.physicalSize = const Size(1400, 1440);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: RepaintBoundary(
              key: boundaryKey,
              child: Scaffold(
                backgroundColor: const Color(0xFF2E2018),
                body: Column(
                  children: [
                    // Üst bölüm: 7 karışık satırın tamamı sığsın (480px × 0.7 = 336px)
                    SizedBox(
                      height: 480,
                      child: Row(
                        children: [
                          // Sol: kar zemini, 300px tam panel (1/2 usta)
                          Expanded(
                            child: Container(
                              color: const Color(0xFFF2F7FD),
                              padding: const EdgeInsets.all(16),
                              alignment: Alignment.topRight,
                              child: GardenUpgradesPanel(
                                items: winterItems,
                                gold: 480,
                                freeBuilders: 1,
                                totalBuilders: 2,
                                onPick: (_) {},
                                onClose: () {},
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          // Sağ: çim zemini, 300px tam panel (0/2 usta — anında & inşaat parlak, diğerleri soluk)
                          Expanded(
                            child: Container(
                              color: const Color(0xFF72A858),
                              padding: const EdgeInsets.all(16),
                              alignment: Alignment.topRight,
                              child: GardenUpgradesPanel(
                                items: summerItems,
                                gold: 480,
                                freeBuilders: 0,
                                totalBuilders: 2,
                                onPick: (_) {},
                                onClose: () {},
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    // Alt şerit: dar 240px kaydırmalı panel + boş durum paneli
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              color: const Color(0xFFE7F0FA),
                              padding: const EdgeInsets.all(14),
                              alignment: Alignment.topCenter,
                              child: SizedBox(
                                width: 240,
                                height: 210,
                                child: GardenUpgradesPanel(
                                  items: winterItems,
                                  gold: 480,
                                  freeBuilders: 1,
                                  totalBuilders: 2,
                                  onPick: (_) {},
                                  onClose: () {},
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Container(
                              color: const Color(0xFF63964B),
                              padding: const EdgeInsets.all(14),
                              alignment: Alignment.topCenter,
                              child: GardenUpgradesPanel(
                                items: const [],
                                gold: 950,
                                freeBuilders: 2,
                                totalBuilders: 2,
                                onPick: (_) {},
                                onClose: () {},
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.runAsync(() async {
          final boundary = boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final img = await boundary.toImage(pixelRatio: 2.0);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          File('build/previews/upgrades_panel.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      },
    );
  });
}
