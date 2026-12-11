// Clash of Clans usulü eşya yükseltmeleri: bedel, süre, usta sayısı ve
// hızlandırma. Sunucudaki backend/src/wallet.js ile birebir aynı kurallar
// (backend/test/wallet.test.js eşitliği denetler).

/// Yükseltilebilen market türleri.
const Set<String> kUpgradableKinds = {
  'picketFence',
  'hedge',
  'lamp',
  'bench',
  'well',
  'fountain',
  'gazebo',
  'catHouse',
  'apiary',
  'birdhouse',
  'mailbox',
  'toolShed',
  'heartBench',
  'catTree',
};

const int kMaxItemLevel = 3;

/// Aynı anda en çok iki inşaat (ikinizin birer ustası).
const int kUpgradeBuilders = 2;

/// Çit ve çalı CoC duvarları gibi anında yükselir, usta gerektirmez.
const Set<String> kInstantUpgradeKinds = {'picketFence', 'hedge'};

const _min = 60000;

/// [toLevel] düzeyine yükseltme bedeli: 2. düzey alış fiyatı, 3. düzey iki
/// katı (en az 5 altın).
int upgradeCost(int price, int toLevel) {
  final c = (price * (toLevel == 2 ? 1 : 2)).round();
  return c < 5 ? 5 : c;
}

/// Yükseltme süresi: fiyatla büyür; 2. düzey 10 dk..6 sa, 3. düzey
/// 30 dk..12 sa. Çit ve çalıda sıfır.
Duration upgradeDuration(String kind, int price, int toLevel) {
  if (kInstantUpgradeKinds.contains(kind)) return Duration.zero;
  final minutes =
      toLevel == 2 ? price.clamp(10, 6 * 60) : (price * 2).clamp(30, 12 * 60);
  return Duration(milliseconds: minutes * _min);
}

/// Kalan süreyi hemen bitirme bedeli: her başlayan 6 dakika için 1 altın.
int rushCost(int leftMs) {
  final c = (leftMs / (6 * _min)).ceil();
  return c < 1 ? 1 : c;
}

/// Eşyaya harcanan toplam (alış + yükseltmeler); satışta yarısı geri döner.
int investedIn(int price, int level) {
  var t = price;
  for (var l = 2; l <= level; l++) {
    t += upgradeCost(price, l);
  }
  return t;
}

/// "5 sa 20 dk", "12 dk", "40 sn".
String formatUpgradeTime(Duration d) {
  if (d <= Duration.zero) return 'anında';
  final h = d.inHours, m = d.inMinutes % 60;
  if (h > 0) return m == 0 ? '$h sa' : '$h sa $m dk';
  if (d.inMinutes > 0) return '${d.inMinutes} dk';
  return '${d.inSeconds} sn';
}
