import 'package:flutter/foundation.dart';

/// Tek bir rehber sayfası (kısa metin ve isteğe bağlı maskot pozu).
@immutable
class GuidePage {
  const GuidePage(this.text, {this.point = false});

  /// Sayfada gösterilecek kısa Türkçe metin (≤ 2 kısa cümle).
  final String text;

  /// True ise konuşurken de maskot işaret pozu verir.
  final bool point;
}

/// Bir rehber tanımı (başlık ve 1–3 sayfa).
@immutable
class GuideSpec {
  const GuideSpec({
    required this.id,
    required this.title,
    required this.pages,
    this.isNotificationGuide = false,
  });

  final String id;
  final String title;
  final List<GuidePage> pages;

  /// True ise bildirim izni denetimi ve doğrudan "Bildirimleri aç" düğmesi
  /// devreye girer.
  final bool isNotificationGuide;
}

const List<GuidePage> _kGardenWelcomePages = [
  GuidePage(
    'Merhaba, ben Ari The Lawyer! Celse açıldı, bahçenize hoş geldiniz.',
  ),
  GuidePage(
    "Yeni ağaç, tarla ve süsler Pazar'dan alınır. "
    "Çantada Koy'a basıp yerini sen seç.",
    point: true,
  ),
  GuidePage(
    'Üstteki kalp bahçe seviyeni gösterir. '
    'Seviye atladıkça ödüller ve yeni yapılar açılır!',
    point: true,
  ),
];

const List<GuidePage> _kMarketPages = [
  GuidePage(
    'Tanık olarak söylüyorum, bu raflarda yok yok! '
    'Üstteki raflardan kategori seçip sırayı değiştirebilirsin.',
  ),
  GuidePage(
    'Bir eşyaya dokununca seviyelerini görüp ×5 gibi toplu alabilirsin. '
    "Aldıkların Çanta'da bekler.",
    point: true,
  ),
];

const List<GuidePage> _kUpgradePages = [
  GuidePage(
    'Karar verildi, inşaat başladı! '
    'Yükseltme biraz zaman alır; bitince sana haber veririm.',
  ),
  GuidePage(
    'Yükselttiğin eşya bahçenize daha çok aşk puanı katar.',
    point: true,
  ),
];

const List<GuidePage> _kFarmPlotPages = [
  GuidePage(
    'İlk ekim tutanağa geçsin! '
    'Bir ekin seç, tohum altınıyla hemen ekilsin.',
  ),
  GuidePage(
    'Ekini sularsan %25 daha hızlı olgunlaşır. '
    'Olgunlaşınca tarlaya dokunup hasat et!',
    point: true,
  ),
];

const List<GuidePage> _kBarnPages = [
  GuidePage(
    "Hasatların ikinizin ortak Ambar'ında toplanır. "
    'Üstteki çubuk doluluğu gösterir.',
  ),
  GuidePage(
    "Pazar'dan Ambar binası alıp yükseltirsen depo büyür. "
    'Fazla ürünleri buradan satıp altın kazanabilirsin.',
    point: true,
  ),
];

const List<GuidePage> _kOrdersPages = [
  GuidePage(
    'Dosyalar birikti! Ambardaki ürünlerle sipariş teslim et; '
    'altın ve seviye için aşk puanı kazan.',
  ),
  GuidePage(
    'Günlük çiftlik altın sınırı dolsa da aşk puanı hep gelir. '
    'Vazgeçtiğin siparişin yerine yenisi biraz bekleyip gelir.',
  ),
];

const List<GuidePage> _kWorkshopPages = [
  GuidePage(
    'Kayıtlara geçsin: bu yapı ambardaki malzemelerle ürün hazırlar. '
    'Aynı anda tek iş sıraya girer.',
  ),
  GuidePage(
    'Alet kulübesi ve yapı seviyesi arttıkça üretim hızlanır. '
    'Bitince dokunup topla!',
    point: true,
  ),
];

const List<GuidePage> _kAuraPages = [
  GuidePage(
    'Gördüğün daire bu süsün etki alanı. '
    'Çemberin içindeki tarlalar bonus kazanır!',
    point: true,
  ),
  GuidePage(
    'Kuyu ekinleri kendiliğinden sular. '
    'Korkuluk tüm ekinlerin, arı kutusu çiçekli ekinlerin verimini artırır.',
  ),
];

const List<GuidePage> _kLevelUpPages = [
  GuidePage(
    'Tebrikler, bahçe seviyen yükseldi! '
    'Yeni ekinlerin ve çiftlik yapılarının kilidi açıldı.',
  ),
  GuidePage(
    'Üstteki kalbe dokunup seviye ödül altınını almayı unutma!',
    point: true,
  ),
];

const List<GuidePage> _kNotificationsPages = [
  GuidePage(
    'Ekinin olgunlaşınca ya da inşaat bitince telefonuna haber veririm!',
  ),
  GuidePage(
    'Bildirimler şimdilik kapalı görünüyor. '
    "İstersen hemen aç ya da sonra Ayarlar'dan etkinleştir.",
    point: true,
  ),
];

/// Tüm rehberlerin listesi.
const List<GuideSpec> kAllGuides = [
  GuideSpec(id: 'lands', title: 'Doğuda yeni araziler', pages: [
    GuidePage(
        'Haritanın doğusunda altı satılık arazi var. Her birinin ayrı bir avantajı var!',
        point: true),
    GuidePage(
        'Tabelaya dokunup fiyatı ve avantajı gör. Uzak parsellere ulaşmak için önce bitişik araziyi alın.'),
  ]),
  GuideSpec(id: 'lands_bought', title: 'Bahçeniz büyüdü!', pages: [
    GuidePage(
        'Yeni arazi ikinizin de! Bir eşyaya basılı tutup buraya taşı ya da çantadan yenisini koy.',
        point: true),
    GuidePage(
        'Avantajı görmek için eşyaya dokun. Mesela Verimli Ova’da ekinler daha hızlı büyür.'),
  ]),
  GuideSpec(
    id: 'garden_welcome',
    title: 'Aşk Bahçesi',
    pages: _kGardenWelcomePages,
  ),
  GuideSpec(
    id: 'market',
    title: 'Pazar',
    pages: _kMarketPages,
  ),
  GuideSpec(
    id: 'upgrade',
    title: 'Yükseltme',
    pages: _kUpgradePages,
  ),
  GuideSpec(
    id: 'farm_plot',
    title: 'Tarla',
    pages: _kFarmPlotPages,
  ),
  GuideSpec(
    id: 'barn',
    title: 'Ambar',
    pages: _kBarnPages,
  ),
  GuideSpec(
    id: 'orders',
    title: 'Siparişler',
    pages: _kOrdersPages,
  ),
  GuideSpec(
    id: 'workshop',
    title: 'Üretim',
    pages: _kWorkshopPages,
  ),
  GuideSpec(
    id: 'aura',
    title: 'Etki Alanı',
    pages: _kAuraPages,
  ),
  GuideSpec(
    id: 'level_up',
    title: 'Seviye Atladın!',
    pages: _kLevelUpPages,
  ),
  GuideSpec(
    id: 'notifications',
    title: 'Bildirimler',
    pages: _kNotificationsPages,
    isNotificationGuide: true,
  ),
];

/// Kimliğe göre rehber arar; tanımsızsa `null`.
GuideSpec? guideById(String id) {
  for (final g in kAllGuides) {
    if (g.id == id) return g;
  }
  return null;
}
