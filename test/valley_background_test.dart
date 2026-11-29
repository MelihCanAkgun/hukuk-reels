import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/surprise/valley_background.dart';

Future<void> _advance(WidgetTester tester, double seconds) async {
  final steps = (seconds * 10).round();
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('390x844 telefon boyutunda 3 sn hatasız oynar ve alanı doldurur',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ValleyBackground(),
    ));
    await _advance(tester, 3);

    expect(tester.getSize(find.byType(ValleyBackground)), const Size(390, 844));
    expect(tester.takeException(), isNull);
  });

  testWidgets('1280x800 masaüstü boyutunda 3 sn hatasız oynar', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ValleyBackground(),
    ));
    await _advance(tester, 3);

    expect(
      tester.getSize(find.byType(ValleyBackground)),
      const Size(1280, 800),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('animate: false iken ticker başlatmaz ve pumpAndSettle biter',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ValleyBackground(animate: false),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('hareket azaltma açıkken ticker başlatmaz ve pumpAndSettle biter',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MediaQuery(
      data: MediaQueryData(disableAnimations: true),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ValleyBackground(animate: true),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('boyut değişimi (390x844 -> 844x390) sonrası hata oluşmaz',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ValleyBackground(),
    ));
    await _advance(tester, 1);

    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    await _advance(tester, 1);

    expect(tester.getSize(find.byType(ValleyBackground)), const Size(844, 390));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ağaçtan kaldırılınca exception veya sızıntı uyarısı oluşmaz',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ValleyBackground(),
    ));
    await _advance(tester, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('uzun süreli oynatma (kayan yıldız) ve seed değişimi hatasızdır',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ValleyBackground(seed: 11),
    ));
    await _advance(tester, 15);

    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: ValleyBackground(seed: 42),
    ));
    await _advance(tester, 1);

    expect(tester.takeException(), isNull);
  });
}
