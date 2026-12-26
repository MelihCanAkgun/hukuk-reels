import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_gifts.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';
import 'package:hukuk_reels/features/look2/look.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _day = GardenTime(GardenSeason.summer, GardenPhase.day, false, .5);

void main() {
  tearDown(() => newLook.value = false);

  test('Seçim yapılmadıysa yeni görünüm açılır, seçim cihazda kalır', () async {
    SharedPreferences.setMockInitialValues({});
    newLook.value = false;
    await loadLook();
    expect(newLook.value, isTrue);
    setLook(false);
    await pumpEventQueue();
    newLook.value = true;
    await loadLook();
    expect(newLook.value, isFalse);
    setLook(true);
    await pumpEventQueue();
    newLook.value = false;
    await loadLook();
    expect(newLook.value, isTrue);
  });

  test('İki görünümde eşyaların yeri ve kapladığı alan aynıdır', () {
    List<Object> plan() => [
          for (final i in GardenLayout(6).items)
            (i.uid, i.x, i.y, i.dir, i.footprint)
        ];
    newLook.value = false;
    final old = plan();
    newLook.value = true;
    expect(plan(), old);
  });

  test('Haritadaki her türün her yönü yeni görünümde de çizilir', () {
    newLook.value = true;
    for (final kind in kGardenKinds.keys) {
      for (var dir = 0; dir < 4; dir++) {
        final c = paintLook(kind, 0, dir, 1, _day);
        var full = false;
        for (var y = 0; y < c.height && !full; y++) {
          for (var x = 0; x < c.width && !full; x++) {
            full = c.pixel(x, y).a > 0;
          }
        }
        expect(full, isTrue, reason: '$kind yön $dir');
      }
    }
  });

  testWidgets('Görünüm değişince bahçe baştan kurulur', (t) async {
    newLook.value = true;
    await t.pumpWidget(const MaterialApp(home: GardenDoor()));
    final before = t.state(find.byType(GardenScreen));
    newLook.value = false;
    await t.pump();
    expect(t.state(find.byType(GardenScreen)), isNot(same(before)));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Bahçe iki görünümde de aynı yerden açılır', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    Future<double> openAt(bool fresh, List<GardenGift> gifts) async {
      newLook.value = fresh;
      await t.pumpWidget(MaterialApp(home: GardenScreen(gifts: gifts)));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)));
      await t.pump(const Duration(milliseconds: 100));
      final x = t
          .renderObject<RenderBox>(find.byKey(const ValueKey('garden-world')))
          .localToGlobal(Offset(GardenLayout(0).village.titleX + 31, 0))
          .dx;
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
      return x;
    }

    // Hediye yokken evin ortası ekranın ortasındadır.
    expect(await openAt(false, const []), closeTo(195, 6));
    expect(await openAt(true, const []), closeTo(195, 6));
    expect(await openAt(true, kGardenGifts), await openAt(false, kGardenGifts));
  });
}
