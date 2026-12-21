import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_lands.dart';
import 'package:hukuk_reels/features/guide/kind_info.dart';
import 'package:hukuk_reels/features/garden/garden_upgrade_preview.dart';
import 'package:hukuk_reels/features/garden/garden_upgrades_panel.dart';

import 'gold_finder.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('Yamaçtaki arı kutusunun rehberi ve önizlemesi bonusu içerir',
      (t) async {
    await t.pumpWidget(_host(const GardenUpgradePreview(
      name: 'Arı kutusu',
      kind: 'apiary',
      from: 1,
      perk: LandPerk.blossom,
    )));
    expect(find.text('Saatte altın 2,5 → 3,75', findRichText: true),
        findsOneWidget);
    expect(find.text('Depo 20 → 30', findRichText: true), findsOneWidget);
    final info = kindInfo('apiary', perk: LandPerk.blossom).pages.last.text;
    expect(info, contains('Saatte 2,5'));
    expect(info, contains('20 altın'));
  });

  testWidgets('Korkuluk menzil ve hasat artışını gösterir', (t) async {
    await t.pumpWidget(_host(const GardenUpgradePreview(
      name: 'Korkuluk',
      kind: 'scarecrow',
      from: 2,
    )));
    expect(
        find.text('Koruma alanı 56 → 72', findRichText: true), findsOneWidget);
    expect(find.text('Hasat +1 → +2', findRichText: true), findsOneWidget);
  });

  testWidgets('önizleme seviyeleri, artan özellikleri, süre ve bedeli gösterir',
      (tester) async {
    await tester.pumpWidget(_host(const GardenUpgradePreview(
      name: 'Arı kutusu',
      base: null,
      overlayNow: null,
      overlayNext: null,
      from: 1,
      to: 2,
      stats: [
        UpgradeStat('Saatte altın', '2', '3'),
        UpgradeStat('Depo', '24', '36'),
      ],
      cost: 90,
      duration: '1 sa 30 dk',
    )));
    expect(find.text('Seviye 1'), findsOneWidget);
    expect(find.text('Seviye 2'), findsOneWidget);
    expect(find.text('Arı kutusu'), findsOneWidget);
    expect(find.textContaining('Saatte altın', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('36', findRichText: true), findsOneWidget);
    expect(findGold('1 sa 30 dk · 90 altın'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('özelliği olmayan süs "Yeni görünüm" ve "Anında" yazar',
      (tester) async {
    await tester.pumpWidget(_host(const GardenUpgradePreview(
      name: 'Çit',
      base: null,
      overlayNow: null,
      overlayNext: null,
      from: 2,
      to: 3,
      stats: [],
      cost: 24,
      duration: '',
      count: 4,
    )));
    expect(find.text('Çit ×4'), findsOneWidget);
    expect(find.text('Yeni görünüm'), findsOneWidget);
    expect(findGold('Anında · Toplam 24 altın'), findsOneWidget);
  });

  testWidgets('panel süren inşaatları ve önerileri ayrı bölümlerde gösterir',
      (tester) async {
    await tester.pumpWidget(_host(GardenUpgradesPanel(
      items: const [
        UpgradeSuggestion(
            uid: 'a',
            label: 'Çardak',
            level: 1,
            cost: 500,
            duration: Duration(hours: 1),
            upgrading: true,
            left: Duration(minutes: 30)),
        UpgradeSuggestion(
            uid: 'b',
            label: 'Bank',
            level: 1,
            cost: 80,
            duration: Duration(minutes: 80)),
      ],
      gold: 1000,
      freeBuilders: 1,
      totalBuilders: 2,
      onPick: (_) {},
      onClose: () {},
    )));
    expect(find.text('Süren inşaatlar'), findsOneWidget);
    expect(find.text('Önerilen yükseltmeler'), findsOneWidget);
    final top = tester.getTopLeft(find.text('Süren inşaatlar')).dy;
    expect(tester.getTopLeft(find.text('Çardak')).dy, greaterThan(top));
    expect(tester.getTopLeft(find.text('Bank')).dy,
        greaterThan(tester.getTopLeft(find.text('Önerilen yükseltmeler')).dy));
  });

  testWidgets('Arı kovanı iki görünümü ve gerçek üretim artışlarını gösterir',
      (tester) async {
    await tester.pumpWidget(_host(const GardenUpgradePreview(
        name: 'Kovan', kind: 'apiary', from: 3, cost: 360, duration: '4 sa')));
    expect(find.text('Saatte altın 4 → 5', findRichText: true), findsOneWidget);
    expect(find.text('Depo 32 → 40', findRichText: true), findsOneWidget);
    expect(find.byType(UpgradePips), findsNWidgets(2));
    expect(find.byIcon(Icons.home_repair_service_rounded), findsNothing);
  });
  testWidgets('Son seviyede sonraki görünüm ve maliyet gizlenir',
      (tester) async {
    await tester
        .pumpWidget(_host(const GardenUpgradePreview(name: 'Bank', from: 5)));
    expect(find.text('En yüksek seviye'), findsOneWidget);
    expect(find.text('Seviye 6'), findsNothing);
    expect(find.textContaining('altın'), findsNothing);
  });
}
