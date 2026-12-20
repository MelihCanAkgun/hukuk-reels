import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_level_chip.dart';
import 'package:hukuk_reels/features/garden/garden_progress_api.dart';

Widget _wrap(Widget child) => MaterialApp(
    home: Scaffold(body: Align(alignment: Alignment.topLeft, child: child)));

void main() {
  testWidgets('chip shows level, bar and no dot without rewards',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(GardenLevelChip(
      progress: const GardenProgress(charm: 20, claimed: {2}),
      onTap: () => taps++,
    )));
    expect(find.text('2'), findsOneWidget);
    expect(find.byKey(const ValueKey('glevel-dot')), findsNothing);
    final bar = tester
        .widget<FractionallySizedBox>(find.byKey(const ValueKey('glevel-bar')));
    expect(bar.widthFactor, closeTo(0.5, 1e-9));
    // Küçük kalmalı.
    final size = tester.getSize(find.byType(GardenLevelChip));
    expect(size.height, lessThanOrEqualTo(28));
    expect(size.width, lessThanOrEqualTo(90));
    await tester.tap(find.byType(GardenLevelChip));
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
  });

  testWidgets('chip pulses when a reward is claimable', (tester) async {
    await tester.pumpWidget(_wrap(const GardenLevelChip(
        progress: GardenProgress(charm: 2187, claimed: {}))));
    expect(find.text('30'), findsOneWidget);
    expect(find.byKey(const ValueKey('glevel-dot')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });
}
