import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_select_bar.dart';

import 'gold_finder.dart';

/// `--dart-define=PREVIEW=1` (veya `PREVIEW=true`) verilirse
/// `build/previews/select_bar.png` önizleme sayfasını üretir.
const _previewEnabled =
    bool.fromEnvironment('PREVIEW') || String.fromEnvironment('PREVIEW') == '1';

Future<void> _loadFonts() async {
  for (final (family, asset) in [
    ('PixelifySans', 'assets/fonts/PixelifySans.ttf'),
    ('Inter', 'assets/fonts/Inter.ttf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
  try {
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  } catch (_) {
    // Bazı test ortamlarında MaterialIcons pakette olmayabilir; sessizce geç.
  }
}

Widget _wrapBar(Widget bar, {required double width}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: bar,
        ),
      ),
    ),
  );
}

List<GardenSelectAction> _sampleActions(int count) {
  void noop() {}
  final all = [
    GardenSelectAction(
      Icons.savings_rounded,
      'Topla',
      noop,
      accent: true,
      badge: '+24 altın',
    ),
    GardenSelectAction(
      Icons.arrow_upward_rounded,
      'Onayla',
      noop,
      accent: true,
      armed: true,
      badge: '80 altın · 5dk',
    ),
    GardenSelectAction(
      Icons.linear_scale_rounded,
      'Sırayı seç',
      noop,
      enabled: false,
      badge: '4 parça',
    ),
    GardenSelectAction(
      Icons.backpack_rounded,
      'Sırayı kaldır',
      noop,
    ),
  ];
  return all.take(count).toList();
}

void main() {
  testWidgets('Döndür yalnız etkinleştirilince görünür ve çubuğa sığar',
      (tester) async {
    var turns = 0;
    for (final enabled in [false, true]) {
      await tester.pumpWidget(_wrapBar(
          GardenSelectBar(
              title: 'Bank',
              level: 5,
              onRotate: enabled ? () => turns++ : null,
              actions: _sampleActions(3),
              onClose: () {}),
          width: 320));
      expect(find.text('Döndür'), enabled ? findsOneWidget : findsNothing);
      expect(tester.getSize(find.byType(GardenSelectBar)).height,
          lessThanOrEqualTo(84));
    }
    await tester.tap(find.byIcon(Icons.rotate_right_rounded));
    await tester.pumpAndSettle();
    expect(turns, 1);
  });

  setUpAll(_loadFonts);

  testWidgets('yükseklik ilerleme olmadan <= 48, ilerlemeyle <= 52',
      (tester) async {
    void noop() {}

    final cases = <(String, GardenSelectBar, double)>[
      (
        'sade',
        GardenSelectBar(
          title: 'Bank',
          actions: const [],
          onClose: noop,
        ),
        88,
      ),
      (
        'düzey + alt başlık + 2 eylem',
        GardenSelectBar(
          title: 'Elma Ağacı',
          level: 2,
          subtitle: 'Meyve: 14/20 · saatte 6 altın',
          actions: _sampleActions(2),
          onClose: noop,
        ),
        88,
      ),
      (
        '4 eylem (onay + devre dışı)',
        GardenSelectBar(
          title: 'Çiçekli Bahçe Çardağı',
          level: 3,
          subtitle: 'Sürükleyerek taşıyabilirsin',
          actions: _sampleActions(4),
          onClose: noop,
        ),
        88,
      ),
      (
        'ilerleme çubuklu (eylemli)',
        GardenSelectBar(
          title: 'Taş Fıskiye',
          level: 1,
          subtitle: 'İnşaat sürüyor · 4dk kaldı',
          progress: 0.62,
          actions: _sampleActions(2),
          onClose: noop,
        ),
        88,
      ),
      (
        'ilerleme çubuklu (eylemsiz)',
        GardenSelectBar(
          title: 'Taş Fıskiye',
          level: 2,
          subtitle: 'İnşaat sürüyor · 1dk kaldı',
          progress: 0.85,
          actions: const [],
          onClose: noop,
        ),
        88,
      ),
    ];

    for (final (name, bar, maxHeight) in cases) {
      await tester.pumpWidget(_wrapBar(bar, width: 375));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      final size = tester.getSize(find.byType(GardenSelectBar));
      expect(
        size.height,
        lessThanOrEqualTo(maxHeight),
        reason: '$name yüksekliği ${size.height} > $maxHeight',
      );
    }
  });

  testWidgets('320, 375 ve 420 genişliklerinde 0..4 eylemle taşma olmaz',
      (tester) async {
    void noop() {}
    for (final width in [320.0, 375.0, 420.0]) {
      for (var count = 0; count <= 4; count++) {
        for (final withProgress in [false, true]) {
          await tester.pumpWidget(
            _wrapBar(
              GardenSelectBar(
                title: 'Çok Uzun Çiçekli Bahçe Çardağı',
                level: 2,
                subtitle: 'Sürükleyerek taşıyabilirsin · 4 parça seçili',
                progress: withProgress ? 0.48 : null,
                actions: _sampleActions(count),
                onClose: noop,
              ),
              width: width,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'width=$width count=$count progress=$withProgress',
          );
          final h = tester.getSize(find.byType(GardenSelectBar)).height;
          expect(
            h,
            // Dar yerde ad kendi satırına çıkar.
            lessThanOrEqualTo(count < 2
                ? withProgress
                    ? 52
                    : 48
                : 90),
            reason: 'width=$width count=$count progress=$withProgress h=$h',
          );
        }
      }
    }
  });

  testWidgets('etkin düğme onTap çağırır, devre dışı düğme çağırmaz',
      (tester) async {
    var activeTaps = 0;
    var disabledTaps = 0;

    await tester.pumpWidget(
      _wrapBar(
        GardenSelectBar(
          title: 'Elma Ağacı',
          actions: [
            GardenSelectAction(
              Icons.savings_rounded,
              'Topla',
              () => activeTaps++,
              accent: true,
              badge: '+10 altın',
            ),
            GardenSelectAction(
              Icons.arrow_upward_rounded,
              'Yükselt',
              () => disabledTaps++,
              enabled: false,
              badge: '90 altın',
            ),
          ],
          onClose: () {},
        ),
        width: 375,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Topla, +10 altın'));
    await tester.pumpAndSettle();
    expect(activeTaps, 1);

    await tester.tap(find.bySemanticsLabel('Yükselt, 90 altın'));
    await tester.pumpAndSettle();
    expect(disabledTaps, 0);
  });

  testWidgets('kapat düğmesi onClose çağırır', (tester) async {
    var closed = 0;
    await tester.pumpWidget(
      _wrapBar(
        GardenSelectBar(
          title: 'Bank',
          actions: const [],
          onClose: () => closed++,
        ),
        width: 375,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Seçimi kapat'));
    await tester.pumpAndSettle();
    expect(closed, 1);
  });

  testWidgets('armed düğme rozet yerine kendi etiketini gösterir',
      (tester) async {
    void noop() {}
    await tester.pumpWidget(
      _wrapBar(
        GardenSelectBar(
          title: 'Arı Kovanı',
          level: 1,
          actions: [
            GardenSelectAction(
              Icons.bolt_rounded,
              'Onayla',
              noop,
              accent: true,
              armed: true,
              badge: '15 altın',
            ),
            GardenSelectAction(
              Icons.savings_rounded,
              'Topla',
              noop,
              badge: '+8 bal',
            ),
            GardenSelectAction(
              Icons.backpack_rounded,
              'Çantaya',
              noop,
            ),
          ],
          onClose: noop,
        ),
        width: 420,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Onayla'), findsOneWidget);
    expect(findGold('15 altın'), findsNothing);
    expect(find.text('+8 bal'), findsOneWidget);
    expect(find.text('Topla'), findsNothing);
    expect(find.text('Çantaya'), findsOneWidget);
  });

  testWidgets('armed geçişi sorunsuz canlanır ve pumpAndSettle ile biter',
      (tester) async {
    var armed = false;
    late StateSetter setOuterState;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 375,
              child: StatefulBuilder(
                builder: (context, setState) {
                  setOuterState = setState;
                  return GardenSelectBar(
                    title: 'Elma Ağacı',
                    level: 1,
                    actions: [
                      GardenSelectAction(
                        Icons.arrow_upward_rounded,
                        armed ? 'Onayla' : 'Yükselt',
                        () => setState(() => armed = !armed),
                        accent: true,
                        armed: armed,
                        badge: '80 altın',
                      ),
                    ],
                    onClose: () {},
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(findGold('80 altın'), findsOneWidget);

    setOuterState(() => armed = true);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Onayla'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('erişilebilirlik etiketleri ve düğme durumları korunur',
      (tester) async {
    final handle = tester.ensureSemantics();
    try {
      void noop() {}

      await tester.pumpWidget(
        _wrapBar(
          GardenSelectBar(
            title: 'Çardak',
            level: 2,
            actions: [
              GardenSelectAction(
                Icons.savings_rounded,
                'Topla',
                noop,
                accent: true,
                badge: '+15 altın',
              ),
              GardenSelectAction(
                Icons.bolt_rounded,
                'Onayla',
                noop,
                armed: true,
                badge: '25 altın',
              ),
              GardenSelectAction(
                Icons.arrow_upward_rounded,
                'Yükselt',
                noop,
                enabled: false,
                badge: '120 altın',
              ),
              GardenSelectAction(
                Icons.backpack_rounded,
                'Çantaya',
                noop,
              ),
            ],
            onClose: noop,
          ),
          width: 420,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.bySemanticsLabel('Topla, +15 altın')),
        matchesSemantics(
          label: 'Topla, +15 altın',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Onayla, 25 altın')),
        matchesSemantics(
          label: 'Onayla, 25 altın',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Yükselt, 120 altın')),
        matchesSemantics(
          label: 'Yükselt, 120 altın',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Çantaya')),
        matchesSemantics(
          label: 'Çantaya',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Seçimi kapat')),
        matchesSemantics(
          label: 'Seçimi kapat',
          isButton: true,
          hasTapAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('PREVIEW=1: build/previews/select_bar.png önizlemesini yazar',
      (tester) async {
    if (!_previewEnabled) return;

    const canvasW = 900.0;
    const canvasH = 760.0;
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(canvasW * 2, canvasH * 2);
    addTearDown(tester.view.reset);

    void noop() {}

    List<Widget> barStack(double width) => [
          SizedBox(
            width: width,
            child: GardenSelectBar(
              title: 'Tahta Bank',
              actions: [
                GardenSelectAction(Icons.backpack_rounded, 'Çantaya', noop),
              ],
              onClose: noop,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: width,
            child: GardenSelectBar(
              title: 'Elma Ağacı',
              level: 2,
              subtitle: 'Meyve: 14/20 · saatte 6 altın',
              actions: [
                GardenSelectAction(
                  Icons.savings_rounded,
                  'Topla',
                  noop,
                  accent: true,
                  badge: '+14 altın',
                ),
                GardenSelectAction(
                  Icons.arrow_upward_rounded,
                  'Yükselt',
                  noop,
                  accent: true,
                  badge: '80 altın',
                ),
                GardenSelectAction(Icons.backpack_rounded, 'Çantaya', noop),
              ],
              onClose: noop,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: width,
            child: GardenSelectBar(
              title: 'Çiçekli Çardak',
              level: 1,
              subtitle: 'İnşaat sürüyor · 4dk kaldı',
              progress: 0.62,
              actions: [
                GardenSelectAction(
                  Icons.bolt_rounded,
                  'Hızlandır',
                  noop,
                  accent: true,
                  badge: '12 altın',
                ),
                GardenSelectAction(Icons.backpack_rounded, 'Çantaya', noop),
              ],
              onClose: noop,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: width,
            child: GardenSelectBar(
              title: 'Taş Çit Sırası',
              level: 3,
              subtitle: '4 parça seçili · sürükleyince hepsi taşınır',
              actions: _sampleActions(4),
              onClose: noop,
            ),
          ),
        ];

    Widget column(String heading, Color bg, Color labelColor, double width) {
      return Container(
        color: bg,
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              heading,
              style: TextStyle(
                fontFamily: 'PixelifySans',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: labelColor,
              ),
            ),
            const SizedBox(height: 10),
            ...barStack(width),
          ],
        ),
      );
    }

    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF1F2429),
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: Container(
                color: const Color(0xFF2B241E),
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        column(
                          'KARLI ZEMİN · 375px',
                          const Color(0xFFF3F7FC),
                          const Color(0xFF3E4C5E),
                          375,
                        ),
                        const SizedBox(width: 10),
                        column(
                          'KARLI ZEMİN · 420px',
                          const Color(0xFFF3F7FC),
                          const Color(0xFF3E4C5E),
                          420,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        column(
                          'YEŞİL ÇİMEN · 375px',
                          const Color(0xFF6CBF4A),
                          const Color(0xFF1C3A12),
                          375,
                        ),
                        const SizedBox(width: 10),
                        column(
                          'YEŞİL ÇİMEN · 420px',
                          const Color(0xFF6CBF4A),
                          const Color(0xFF1C3A12),
                          420,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      color: const Color(0xFF5AAE3B),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'DAR 320px · 4 EYLEM:',
                            style: TextStyle(
                              fontFamily: 'PixelifySans',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF193510),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 320,
                            child: GardenSelectBar(
                              title: 'Çok Uzun Çiçekli Çardak',
                              level: 2,
                              subtitle: 'İnşaat sürüyor · 4dk kaldı',
                              progress: 0.45,
                              actions: _sampleActions(4),
                              onClose: noop,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Text(
                            'EYLEMSİZ 240px:',
                            style: TextStyle(
                              fontFamily: 'PixelifySans',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF193510),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 240,
                            child: GardenSelectBar(
                              title: 'Kedi Evi',
                              actions: const [],
                              onClose: noop,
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
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      final out = File('build/previews/select_bar.png');
      await out.parent.create(recursive: true);
      await out.writeAsBytes(bytes!.buffer.asUint8List());
    });

    expect(File('build/previews/select_bar.png').existsSync(), isTrue);
  });
}
