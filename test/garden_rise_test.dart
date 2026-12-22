import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_rise.dart';

const _bar = Row(mainAxisSize: MainAxisSize.min, children: [
  GardenRiseItem(child: SizedBox.square(key: Key('sol'), dimension: 40)),
  GardenRiseItem(
      index: 5, child: SizedBox.square(key: Key('sag'), dimension: 40)),
]);

Widget _host(Object? id, Widget? child, {bool still = false}) => MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
            alignment: Alignment.topLeft,
            child: GardenRise(id: id, child: child)),
      ),
    );

double _y(WidgetTester t, String key) => t.getTopLeft(find.byKey(Key(key))).dy;

void main() {
  testWidgets('Aşağıdan gelir, soldaki kutucuk önden gider', (t) async {
    await t.pumpWidget(_host('a', _bar));
    expect(_y(t, 'sol'), greaterThan(150));
    await t.pump(const Duration(milliseconds: 80));
    expect(_y(t, 'sol'), lessThan(_y(t, 'sag')));
    await t.pump(const Duration(milliseconds: 170));
    expect((_y(t, 'sol'), _y(t, 'sag')), (0, 0));
  });

  testWidgets('Kapanınca aşağı kayıp ağaçtan çıkar', (t) async {
    await t.pumpWidget(_host('a', _bar));
    await t.pumpAndSettle();
    await t.pumpWidget(_host(null, null));
    await t.pump(const Duration(milliseconds: 70));
    expect(_y(t, 'sol'), greaterThan(20));
    await t.pump(const Duration(milliseconds: 80));
    await t.pump();
    expect(find.byKey(const Key('sol')), findsNothing);
  });

  testWidgets('Kapanırken yeniden seçilirse baştan açılır', (t) async {
    await t.pumpWidget(_host('a', _bar));
    await t.pumpAndSettle();
    await t.pumpWidget(_host(null, null));
    await t.pump(const Duration(milliseconds: 60));
    await t.pumpWidget(_host('b', _bar));
    await t.pumpAndSettle();
    expect(_y(t, 'sol'), 0);
  });

  testWidgets('Hareketi azalt açıkken anında açılır ve kapanır', (t) async {
    await t.pumpWidget(_host('a', _bar, still: true));
    expect(_y(t, 'sag'), 0);
    await t.pumpWidget(_host(null, null, still: true));
    expect(find.byKey(const Key('sol')), findsNothing);
  });
}
