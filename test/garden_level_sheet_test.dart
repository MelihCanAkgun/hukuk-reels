import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_level_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('sheet lists claimed, claimable and locked levels; claim tap',
      (tester) async {
    // Yatay telefon.
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final claims = <int>[];
    var closed = 0;
    await tester.pumpWidget(_wrap(GardenLevelSheet(
      progress: const GardenProgress(charm: 35, claimed: {2}),
      onClaim: claims.add,
      onClose: () => closed++,
    )));
    expect(find.textContaining('Bahçe Seviyesi'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);
    expect(find.text('Sonraki seviyeye 23 aşk puanı'), findsOneWidget);
    expect(find.text('Eşya yerleştir'), findsOneWidget);
    expect(find.text('Yükselt'), findsOneWidget);
    expect(find.byKey(const ValueKey('glevel-done-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('glevel-locked-4')), findsOneWidget);
    expect(find.text('58 puan · +35'), findsOneWidget);
    expect(find.text('Al +30'), findsOneWidget);
    await tester.tap(find.text('Al +30'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(claims, [3]);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump(const Duration(milliseconds: 300));
    expect(closed, 1);
    final size = tester.getSize(find.byType(GardenLevelSheet).first);
    expect(tester.takeException(), isNull);
    expect(size.height, lessThanOrEqualTo(390));
  });

  testWidgets('claiming level shows spinner and disables buttons',
      (tester) async {
    final claims = <int>[];
    await tester.pumpWidget(_wrap(GardenLevelSheet(
      progress: const GardenProgress(charm: 100),
      onClaim: claims.add,
      onClose: () {},
      claimingLevel: 2,
    )));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Al +30'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(claims, isEmpty);
  });
}
