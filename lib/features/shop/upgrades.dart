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
  'scarecrow',
  'fountain',
  'gazebo',
  'catHouse',
  'apiary',
  'birdhouse',
  'mailbox',
  'toolShed',
  'heartBench',
  'catTree',
  'swing',
  'hammock',
  'firePit',
  'stoneLantern',
  'birdBath',
  'cropPlot',
  'chickenCoop',
  'barn',
  'stoneOven',
  'cowShed',
  'sheepPen',
  'appleTree',
  'berryBush',
  'feedMill',
  'windmill',
  'dairy',
  'jamPot',
  'loom',
  'pastryTable',
};

const int kMaxItemLevel = 5;

/// Aynı anda en çok iki inşaat (ikinizin birer ustası).
const int kUpgradeBuilders = 2;

/// Çit ve çalı CoC duvarları gibi anında yükselir, usta gerektirmez.
const Set<String> kInstantUpgradeKinds = {'picketFence', 'hedge'};

const _min = 60000;

/// Seviyeye göre bedel çarpanı: 2. seviye alış fiyatı, 3. iki, 4. dört,
/// 5. yedi katı.
int _costMul(int toLevel) =>
    switch (toLevel) { <= 2 => 1, 3 => 2, 4 => 4, _ => 7 };

/// [toLevel] düzeyine yükseltme bedeli (en az 5 altın).
int upgradeCost(int price, int toLevel) {
  final c = price * _costMul(toLevel);
  return c < 5 ? 5 : c;
}

/// Yükseltme süresi: fiyatla büyür; 2. seviye 10 dk..6 sa, 3. seviye
/// 30 dk..12 sa, 4. seviye 1..18 sa, 5. seviye 2..24 sa. Çit ve çalıda sıfır.
Duration upgradeDuration(String kind, int price, int toLevel) {
  if (kInstantUpgradeKinds.contains(kind)) return Duration.zero;
  final minutes = switch (toLevel) {
    <= 2 => price.clamp(10, 6 * 60),
    3 => (price * 2).clamp(30, 12 * 60),
    4 => (price * 3).clamp(60, 18 * 60),
    _ => (price * 4).clamp(120, 24 * 60),
  };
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
