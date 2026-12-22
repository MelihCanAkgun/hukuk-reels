import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/shop/bag_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'preview_sheet.dart';

// Cüzdan bir kez yüklenir: çanta testi bu yüzden kendi dosyasında.
void main() {
  testWidgets('çanta: fidan, büyük ağaç ve marangoz yapısı ayrı görünür',
      (t) async {
    if (previewEnabled) await t.runAsync(_loadFonts);
    SharedPreferences.setMockInitialValues({
      'wallet_v1': '{"gold":10,"inventory":['
          '{"id":1,"kind":"oak","variant":0,"free":true,"sapling":true},'
          '{"id":2,"kind":"oak","variant":0,"free":true,"sapling":true},'
          '{"id":3,"kind":"oak","variant":0,"free":true},'
          '{"id":4,"kind":"swingBench","variant":0,"price":390}]}'
    });
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(RepaintBoundary(
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Builder(
                builder: (c) => Center(
                    child: TextButton(
                        onPressed: () => showBag(c, onPlace: (_) {}),
                        child: const Text('aç')))))));
    await t.tap(find.text('aç'));
    await t.pumpAndSettle();
    expect(find.text('Meşe fidanı'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    expect(find.text('Meşe'), findsOneWidget);
    expect(find.text('Çifte salıncak'), findsOneWidget);
    expect(t.takeException(), isNull);
    if (!previewEnabled) return;
    for (var i = 0; i < 8; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)));
      await t.pump();
    }
    final box = t.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first);
    await t.runAsync(() async {
      final img = await box.toImage(pixelRatio: 1.5);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/marangoz/canta.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}

Future<void> _loadFonts() async {
  Future<void> load(String family, File file) async => (FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(await file.readAsBytes()))))
      .load();
  await load('PixelifySans', File('assets/fonts/PixelifySans.ttf'));
  await load('Inter', File('assets/fonts/Inter.ttf'));
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++, dir = dir.parent) {
    final f = File('${dir.path}/cache/artifacts/material_fonts/'
        'MaterialIcons-Regular.otf');
    if (f.existsSync()) return load('MaterialIcons', f);
  }
}
