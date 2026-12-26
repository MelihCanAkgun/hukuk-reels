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

const List<GuidePage> _kNewLookPages = [
  GuidePage(
    "Yeni delil var: Hukuk Reels'e yeni görünüm geldi! "
    'Bahçeniz baştan sona yeniden çizildi.',
  ),
  GuidePage(
    'Yapılarınız, seviyeleri ve altınlarınız aynen duruyor. '
    'Yalnız çizimler değişti.',
  ),
  GuidePage(
    "Eskisini özlersen sol üstteki çarka dokun, Görünüm'den Klasik'i seç. "
    'Seçimin yalnız bu cihazda geçerli.',
    point: true,
  ),
];

const List<GuidePage> _kMarketPages = [
  GuidePage(
    'Tanık olarak söylüyorum, bu raflarda yok yok! '
    'Raflardan kategori seçip sırayı değiştirebilirsin.',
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
    'Atölyeler hızlanır ve sıraya daha çok iş alır. '
    'Tarla, hayvan ve meyveler daha çok ürün verir.',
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
    'Kayıtlara geçsin: bu atölye ambardaki malzemelerle çalışır. '
    'Biri pişerken yenilerini sıraya koyabilirsin.',
  ),
  GuidePage(
    'Yükselttikçe hem hızlanır hem sırası uzar. '
    'Bitenlere dokunup topla!',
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
    'Kuyunun yanına ekilen tohum sulanmış başlar. '
    'Korkuluk tüm ekinlerin, arı kutusu çiçekli ekinlerin verimini artırır.',
  ),
];

const List<GuidePage> _kLevelUpPages = [
  GuidePage(
    'Tebrikler, bahçe seviyen yükseldi! '
    'Her seviye yeni bir şey açar ve üretimi biraz hızlandırır.',
  ),
  GuidePage(
    'Almadığın seviye ödülü kaybolmaz, üstteki kalpte seni bekler.',
    point: true,
  ),
];

const List<GuidePage> _kNotificationsPages = [
  GuidePage(
    'Ekin olgunlaşınca, inşaat bitince ya da tüccar gelince '
    'telefonuna haber veririm!',
  ),
  GuidePage(
    'Bildirimin kapalıysa tebligat ulaşmaz! '
    "Şimdi ya da sonra uygulamanın Ayarlar'ından açabilirsin.",
    point: true,
  ),
];

const List<GuidePage> _kSwipePages = [
  GuidePage(
    'Tek tek uğraşma! Tohumu seç, parmağını kaldırmadan '
    'boş tarlaların üstünden geçir.',
    point: true,
  ),
  GuidePage('Hasat ve sulama da öyle: kaydır, hepsi bir çırpıda bitsin.'),
];

const List<GuidePage> _kQueuePages = [
  GuidePage(
    'Celseler sırayla! Bir iş pişerken yenilerini ekle, '
    'biri bitince öteki kendiliğinden başlar.',
  ),
  GuidePage('Atölyeyi yükselttikçe sıraya bir iş daha sığar.', point: true),
];

const List<GuidePage> _kAnimalsPages = [
  GuidePage(
    'Hayvanlar yem ister. Yem değirmeni buğday ve mısırdan yem yapar.',
    point: true,
  ),
  GuidePage(
    'Karınları doyunca yumurta, süt ve yün hazırlarlar. '
    'Hazır olunca dokunup topla!',
  ),
];

const List<GuidePage> _kVisitorsPages = [
  GuidePage(
    'Kapıda biri var! Ziyaretçiler ambarınızdan tek bir ürün ister, '
    'satıştan iyi öder.',
  ),
  GuidePage(
    'İstediği yoksa acele yok, birkaç saat bekler. '
    'Geri çevirirsen yerine başkası gelir.',
    point: true,
  ),
];

const List<GuidePage> _kBalloonPages = [
  GuidePage(
    'Yukarı bak, balon indi! Sandıkları ambarınızdaki ürünlerle '
    'ikiniz birlikte doldurun.',
    point: true,
  ),
  GuidePage(
    'Her sandık altın ve aşk puanı verir. '
    'Balon kalkmadan hepsi dolarsa ikramiye de var!',
  ),
];

const List<GuidePage> _kQuestsPages = [
  GuidePage(
    'Bu defter benden! Dosyaları sırayla kapatın, '
    'her birinde altın var.',
  ),
  GuidePage(
    'Her gün üç yeni görev gelir, üçünü de bitirince sandık açılır. '
    'Rozetler ise uzun yolun ödülü.',
    point: true,
  ),
];

const List<GuidePage> _kSettingsPages = [
  GuidePage(
    'Mevsimi, havayı ve sipariş zorluğunu buradan seçersin. '
    'Karar ortaktır, ikinizin bahçesi birlikte değişir.',
  ),
  GuidePage(
    'Yağış yalnız manzaradır, ekini yine sen sularsın. '
    'Meyveleri mevsimine bağlarsan ağaçlar bazen dinlenir.',
    point: true,
  ),
];

const List<GuidePage> _kMerchantPages = [
  GuidePage(
    'Tüccar tezgâhını açtı! '
    'Çoğunlukla siparişlerinizde eksik kalan malzemeleri getirir.',
    point: true,
  ),
  GuidePage(
    'Her göz bir kez satılır, biri de günün fırsatıdır. '
    'Birkaç saat sonra gider, delil bırakmaz!',
  ),
];

const List<GuidePage> _kSpecialOrdersPages = [
  GuidePage(
    'Kurdeleli sipariş özel bir sofra içindir ve daha çok öder. '
    'Panoda aynı anda yalnız bir tane olur.',
    point: true,
  ),
  GuidePage('Süresi yok, zamanaşımına uğramaz. Hazır olunca teslim et!'),
];

const List<GuidePage> _kChainsPages = [
  GuidePage(
    'Bu dosya çok aşamalı! Bazı ürünler başka ürünlerden yapılır: '
    'süt mandırada peynir, peynir fırında pide olur.',
  ),
  GuidePage(
    'Siparişteki ürüne dokun, '
    'eksik adımları sırayla göstereyim.',
    point: true,
  ),
];

const List<GuidePage> _kPastryPages = [
  GuidePage(
    'Pasta tezgâhı öteki atölyelerin ürünlerini birleştirir. '
    'Önce un, tereyağı ve reçel gibi malzemeleri hazırla.',
  ),
  GuidePage(
    'Emek ister ama karşılığını verir. '
    'Kat kat aşk pastası benim en sevdiğim delil!',
    point: true,
  ),
];

const List<GuidePage> _kPlacementPages = [
  GuidePage(
    'Eşya artık elinde! Üstünden tutup sürükle ya da gitmesini istediğin '
    'yere bir kez dokun. Boş yerden sürüklersen harita kayar.',
    point: true,
  ),
  GuidePage(
    'Komşularının hizasına kendiliğinden yapışır, yer doluysa en yakın '
    'boş yere oturur. Oklarla ince ayar yap, "Yerleştir" deyince karar kesinleşir!',
  ),
];

const List<GuidePage> _kClearPages = [
  GuidePage(
    'Taş, mantar, ot… Fazlalık mı? Dokun, Temizle deyip tahliye et! '
    'Biraz altın gider, karşılığında aşk puanı gelir.',
    point: true,
  ),
  GuidePage('Kaldırdığın geri gelmez. Ama arada bir yenisi bitiverir!'),
];

const List<GuidePage> _kWoodPages = [
  GuidePage(
    'Çam, huş ve meşe kesilince odun olur. '
    'Odun ambarda yer kaplamaz.',
  ),
  GuidePage(
    'Kesilen ağacın fidanı çantana gelir. Dikip sularsan yeniden büyür, '
    'orman davayı kaybetmez!',
    point: true,
  ),
];

const List<GuidePage> _kCarpenterPages = [
  GuidePage(
    "Marangoz, Pazar'da bulamayacağın yapılar yapar. "
    'Biraz odun, biraz altın yeter.',
    point: true,
  ),
  GuidePage(
    'Yaptığını hemen bahçeye koyabilirsin. '
    'Bahçe seviyen arttıkça yeni yapılar açılır.',
  ),
];

const List<GuidePage> _kQuickbarPages = [
  GuidePage(
    'Yapıya dokun, işi yanında açılan kutucuklardan gör! '
    'Hayvana tek dokunuşla yem ver, atölyede tek dokunuşla üret.',
    point: true,
  ),
  GuidePage('Dosyanın tamamı için alttaki "Ayrıntı"ya bas.'),
];

/// Tüm rehberlerin listesi.
const List<GuideSpec> kAllGuides = [
  GuideSpec(id: 'clear', title: 'Temizlik', pages: _kClearPages),
  GuideSpec(id: 'wood', title: 'Ağaç ve odun', pages: _kWoodPages),
  GuideSpec(id: 'carpenter', title: 'Marangoz', pages: _kCarpenterPages),
  GuideSpec(id: 'quickbar', title: 'Hızlı işler', pages: _kQuickbarPages),
  GuideSpec(
      id: 'new_look', title: 'Yeni görünüm geldi!', pages: _kNewLookPages),
  GuideSpec(id: 'settings', title: 'Bahçe ayarları', pages: _kSettingsPages),
  GuideSpec(id: 'merchant', title: 'Tüccar', pages: _kMerchantPages),
  GuideSpec(
      id: 'special_orders',
      title: 'Özel siparişler',
      pages: _kSpecialOrdersPages),
  GuideSpec(id: 'chains', title: 'Çok aşamalı ürünler', pages: _kChainsPages),
  GuideSpec(id: 'pastry', title: 'Pasta tezgâhı', pages: _kPastryPages),
  GuideSpec(id: 'placement', title: 'Yerleştirme', pages: _kPlacementPages),
  GuideSpec(id: 'swipe', title: 'Kaydırarak çalış', pages: _kSwipePages),
  GuideSpec(id: 'queue', title: 'İş sırası', pages: _kQueuePages),
  GuideSpec(id: 'animals', title: 'Yem ve hayvanlar', pages: _kAnimalsPages),
  GuideSpec(id: 'visitors', title: 'Ziyaretçiler', pages: _kVisitorsPages),
  GuideSpec(id: 'balloon', title: 'Balon', pages: _kBalloonPages),
  GuideSpec(id: 'quests', title: 'Görev defteri', pages: _kQuestsPages),
  GuideSpec(id: 'lands', title: 'Doğuda yeni araziler', pages: [
    GuidePage(
        'Haritanın doğusunda altı satılık arazi var. Her birinin ayrı bir avantajı var!',
        point: true),
    GuidePage(
        'Tabelaya dokunup fiyatı ve avantajı gör. Uzak parsellere ulaşmak için önce bitişik araziyi alın.'),
  ]),
  GuideSpec(id: 'lands_bought', title: 'Bahçeniz büyüdü!', pages: [
    GuidePage(
        'Yeni arazi ikinizin de! Bir eşyayı seçip buraya taşı ya da çantadan yenisini koy.',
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
