// ORTAK SÖZLEŞME: altın (ortak kumbara), market, çanta.
// Bu dosyayı yalnız orkestra şefi değiştirir; ajanlar okur ve kullanır.

import 'package:flutter/foundation.dart';

import '../garden/garden_wood.dart' show kWoodWorth, woodBuild;
import 'upgrades.dart';

/// Altın kaynağı: oyunlar ve günlük hediye.
enum EarnSource {
  // Her oyunda koşu/oyun içinde toplanan altınlar 1:1 (Subway'de zaten var;
  // ötekilere oyun içi altın eklenir). Sınav/soru bankası altın VERMEZ.
  subway,
  flappy,
  tower,
  yumak,
  block,
  battle, // 1v1: oyun içi altınlar + galibiyet 30 / mağlubiyet 8
  daily, // Günlük bahçe hediyesi: 15
}

/// Kaynak başına tek seferde verilebilecek en çok altın (sunucu da denetler).
const Map<EarnSource, int> kEarnMaxPerEvent = {
  EarnSource.subway: 400,
  EarnSource.flappy: 200,
  EarnSource.tower: 150,
  EarnSource.yumak: 100,
  EarnSource.block: 150,
  EarnSource.battle: 30,
  EarnSource.daily: 15,
};

/// Oyuncu başına günlük üst sınır (Türkiye saatiyle gün; günlük hediye hariç).
const int kEarnDailyCap = 2000;

/// Geri satış oranı.
const double kSellBack = .5;

/// Market rafındaki bir ürün: bir bahçe türü (garden_items.dart kGardenKinds
/// ya da kShopOnlyKinds anahtarı) ve fiyatı.
@immutable
class ShopItem {
  const ShopItem(this.kind, this.price, this.category,
      {this.variant, this.seasons, this.isNew = false});

  final String kind;

  /// null: alıcı varyantı seçer (ya da sırayla verilir).
  final int? variant;
  final int price;
  final ShopCategory category;

  /// null: her mevsim satılır. Aksi hâlde yalnız bu mevsimlerde (0 ilkbahar,
  /// 1 yaz, 2 sonbahar, 3 kış).
  final Set<int>? seasons;
  final bool isNew;

  String get id => variant == null ? kind : '$kind#$variant';
}

enum ShopCategory {
  fences('Çitler'),
  plants('Bitkiler'),
  trees('Ağaçlar'),
  furniture('Bahçe eşyası'),
  lights('Işıklar'),
  buildings('Yapılar'),
  farm('Çiftlik'),
  cat('Kedi köşesi'),
  seasonal('Mevsimlik');

  const ShopCategory(this.label);
  final String label;
}

/// Çantadaki (ya da bahçeye yerleştirilmiş) satın alınmış eşya.
@immutable
class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.kind,
    required this.variant,
    required this.price,
    required this.boughtBy,
    required this.at,
    this.placedUid,
    this.stashDir = 0,
    this.level = 1,
    this.upgradeUntil,
    this.upgradeBy,
    this.collectedAt,
    this.free = false,
    this.sapling = false,
  });

  /// Sunucudaki satır kimliği.
  final int id;
  final String kind;
  final int variant;

  /// Ödenen fiyat (geri satış bunun yarısı).
  final int price;

  /// Alan oyuncu (1 ya da 2).
  final int boughtBy;
  final int at;

  /// Bahçedeyse eşyanın uid'si (`shop-ID`), çantadaysa null.
  final String? placedUid;
  final int stashDir;

  bool get placed => placedUid != null;

  /// Sunucudaki düzey (yükseltme sürüyorsa hedef düzey).
  final int level;

  /// Süren yükseltmenin bitiş anı (ms); null ise inşaat yok.
  final int? upgradeUntil;

  /// Yükseltmeyi başlatan oyuncu (1 ya da 2): o oyuncunun ustası çalışır.
  final int? upgradeBy;

  /// Üreticide birikimin sayıldığı an (ms); bahçeye konunca başlar.
  final int? collectedAt;

  /// Köyden sahiplenildi (bedava): satışta alış fiyatı geri dönmez, ağaçsa
  /// zaten büyümüştür.
  final bool free;

  /// Kesilen ağacın yerine gelen fidan ([free] de doğrudur): dikilince
  /// sulanıp büyür.
  final bool sapling;

  /// Satınca geri dönen altın (sunucudaki refundOf ile aynı).
  int get sellBack => ((investedIn(price, level) -
              (free ? price : (woodBuild(kind)?.wood ?? 0) * kWoodWorth)) *
          kSellBack)
      .round();

  bool upgrading(int nowMs) => upgradeUntil != null && upgradeUntil! > nowMs;

  /// Bahçede görünen düzey: inşaat bitene kadar eski düzey.
  int shownLevel(int nowMs) => upgrading(nowMs) ? level - 1 : level;

  InventoryItem copyWith({
    Object? placedUid = _keep,
    int? stashDir,
    int? level,
    Object? upgradeUntil = _keep,
    Object? upgradeBy = _keep,
    Object? collectedAt = _keep,
  }) =>
      InventoryItem(
        id: id,
        kind: kind,
        variant: variant,
        price: price,
        boughtBy: boughtBy,
        at: at,
        stashDir: stashDir ?? this.stashDir,
        placedUid:
            identical(placedUid, _keep) ? this.placedUid : placedUid as String?,
        level: level ?? this.level,
        upgradeUntil: identical(upgradeUntil, _keep)
            ? this.upgradeUntil
            : upgradeUntil as int?,
        upgradeBy:
            identical(upgradeBy, _keep) ? this.upgradeBy : upgradeBy as int?,
        collectedAt: identical(collectedAt, _keep)
            ? this.collectedAt
            : collectedAt as int?,
        free: free,
        sapling: sapling,
      );
}

const _keep = Object();

/// Kumbara hareketi (geçmiş listesi için).
@immutable
class WalletEntry {
  const WalletEntry(this.delta, this.reason, this.player, this.at);
  final int delta;

  /// 'earn:subway', 'buy:fountain', 'sell:bench'...
  final String reason;
  final int player;
  final int at;
}

/// İki oyuncunun ORTAK kumbarası, market ve çanta. Uygulaması:
/// lib/features/shop/wallet_store.dart ([WalletStore.instance]).
/// Tek alışta en çok adet (sunucudaki MAX_BUY_COUNT ile aynı).
const int kMaxBuyCount = 50;

abstract class WalletApi {
  /// Kumbaradaki altın (ağ beklemeden son bilinen).
  ValueListenable<int> get gold;

  /// Bugün bu oyuncunun kazandığı (günlük sınır göstergesi için).
  ValueListenable<int> get earnedToday;

  /// Çanta + bahçedeki satın alınmışlar.
  ValueListenable<List<InventoryItem>> get inventory;

  /// Son hareketler (en yeni önce).
  ValueListenable<List<WalletEntry>> get history;

  /// Oyun sonunda çağrılır. Verilen altını döndürür (sınırlardan sonra; 0
  /// olabilir). Çevrimdışıysa sıraya alır, iyimser olarak gösterir. Hata
  /// fırlatmaz.
  Future<int> earn(EarnSource source, int amount);

  /// [count] adet (en çok [kMaxBuyCount]) satın alır (hepsi ya da hiçbiri): yeterli altın yoksa ya
  /// da ağ yoksa false.
  Future<bool> buy(ShopItem item, {int variant = 0, int count = 1});

  /// Çantadaki eşyayı satar (yerleştirilmişse önce çantaya alınmalı).
  Future<bool> sell(int inventoryId);

  /// Çantadaki eşyayı bahçeye koyar (köy koordinatı, ayak noktası).
  /// Bahçe tarafında `shop-ID` uid'li yeni bir eşya olur.
  Future<bool> place(int inventoryId, int x, int y);

  /// Bahçedeki satın alınmış eşyayı çantaya geri alır.
  Future<bool> stash(String uid);

  /// Eşyayı bir üst düzeye yükseltmeye başlar. Başarıda null, değilse
  /// kullanıcıya gösterilecek neden (altın yok, iki usta da meşgul...).
  Future<String?> upgrade(int inventoryId);

  /// Üreticinin (arı kovanı, meyve ağacı) biriktirdiğini kumbaraya alır.
  /// Başarıda (alınan altın, null), değilse (0, neden).
  Future<(int, String?)> collect(int inventoryId);

  /// Süren yükseltmeyi altınla hemen bitirir (başarıda null).
  Future<String?> rush(int inventoryId);

  Future<void> refresh();
}
