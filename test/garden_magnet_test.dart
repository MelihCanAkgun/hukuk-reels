import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_edit.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_village.dart';

void main() {
  final v = buildVillage(beds: 3);
  GardenItem at(String uid, String kind, int x, int y, [int dir = 0]) =>
      GardenItem(uid, kind, x, y, dir: dir);

  /// [kind] için boş bir yer (testin çapası köy düzenine bağlı kalmasın).
  (int, int) freeSpot(String kind, List<GardenItem> items, {int margin = 40}) {
    for (var y = 60; y < v.h - 40; y += 4) {
      for (var x = 60; x < v.w - 60; x += 4) {
        var ok = true;
        for (final dx in [-margin, 0, margin]) {
          for (final dy in [-16, 0, 16]) {
            ok = ok &&
                canPlaceGardenItem(
                    at('probe', kind, x, y), x + dx, y + dy, v, items);
          }
        }
        if (ok) return (x, y);
      }
    }
    fail('boş yer yok');
  }

  GardenEditController drag(GardenItem it, List<GardenItem> items) =>
      GardenEditController()
        ..startDrag(it, Offset(it.x + 0.0, it.y + 0.0), v, items);

  test('uzaktan bakarken çekim güçlü, yakındayken ince', () {
    final far = GardenMagnet.forZoom(1.2), near = GardenMagnet.forZoom(6);
    expect(far.pull, greaterThan(near.pull));
    expect(far.reach, greaterThan(near.reach));
    expect(far.grid, 4);
    expect(near.grid, 2);
  });

  test('komşusunun sırasına yaklaşan eşya tam hizaya oturur, çizgi çıkar', () {
    final (x, y) = freeSpot('bench', const []);
    final a = at('a', 'bench', x, y), b = at('b', 'bench', x + 34, y + 9);
    final edit = drag(b, [a, b]);
    edit.updateDrag(Offset(x + 33, y + 3), v, [a, b],
        magnet: GardenMagnet.forZoom(1.5));
    expect(edit.ghostY, y);
    expect(edit.ghostValid, isTrue);
    expect(edit.guides.where((g) => !g.vertical), hasLength(1));
  });

  test('çitin yanına kabaca dokununca ucuna, aynı sıraya eklenir', () {
    final (x, y) = freeSpot('picketFence', const []);
    final a = at('a', 'picketFence', x, y);
    final b = at('b', 'picketFence', x, y + 40);
    final f = a.footprint;
    final edit = drag(b, [a, b]);
    edit.jumpTo(Offset(f.left - f.width / 2 + 5, f.top + f.height / 2 + 8), v,
        [a, b], GardenMagnet.forZoom(2));
    expect(edit.ghostY, y);
    expect(b.moved(edit.ghostX, edit.ghostY).footprint.right, f.left);
    expect(edit.ghostValid, isTrue);
  });

  test('dolu yere bırakılan eşya en yakın boş yere oturur', () {
    final (x, y) = freeSpot('bench', const []);
    final a = at('a', 'bench', x, y), b = at('b', 'bench', x + 38, y);
    final edit = drag(b, [a, b]);
    edit.updateDrag(Offset(x + 4, y + 0.0), v, [a, b],
        magnet: GardenMagnet.forZoom(1.5));
    expect(edit.ghostValid, isTrue);
    expect((edit.ghostX - x).abs() + (edit.ghostY - y).abs(), lessThan(40));
    // Mıknatıssız eski davranış geçersiz kalır.
    edit.updateDrag(Offset(x + 4, y + 0.0), v, [a, b]);
    expect(edit.ghostValid, isFalse);
  });

  test('çitler boşluksuz uç uca eklenir', () {
    final (x, y) = freeSpot('picketFence', const []);
    final a = at('a', 'picketFence', x, y);
    final b = at('b', 'picketFence', x + 30, y + 10);
    final edit = drag(b, [a, b]);
    edit.updateDrag(Offset(x + a.spec.fw + 3, y - 2), v, [a, b],
        magnet: GardenMagnet.forZoom(1.5));
    expect((edit.ghostX, edit.ghostY), (x + a.spec.fw, y));
  });

  test('ok düğmesi bir adım kaydırır, engelin ardına atlar', () {
    final (x, y) = freeSpot('bench', const []);
    final w = at('a', 'bench', x, y).spec.fw;
    final a = at('a', 'bench', x + w, y), b = at('b', 'bench', x, y);
    final edit = drag(b, [a, b]);
    expect(edit.nudge(0, 1, v, [a, b]), isTrue);
    expect((edit.ghostX, edit.ghostY), (x, y + 2));
    expect(edit.nudge(0, -1, v, [a, b]), isTrue);
    expect(edit.nudge(1, 0, v, [a, b]), isTrue);
    expect(edit.ghostX, greaterThanOrEqualTo(x + 2 * w));
    expect(edit.ghostValid, isTrue);
  });

  test('dokunulan noktaya gider, yeniden tutunca sıçramaz', () {
    final (x, y) = freeSpot('bench', const []);
    final b = at('b', 'bench', x, y);
    final edit = drag(b, [b]);
    edit.jumpTo(Offset(x + 40.0, y + 8.0), v, [b], GardenMagnet.forZoom(1.5));
    expect(edit.ghostX, closeTo(x + 40, 9));
    final gx = edit.ghostX, gy = edit.ghostY;
    edit.regrab(const Offset(300, 200));
    edit.updateDrag(const Offset(300, 200), v, [b],
        magnet: GardenMagnet.forZoom(1.5));
    expect((edit.ghostX, edit.ghostY), (gx, gy));
  });
}
