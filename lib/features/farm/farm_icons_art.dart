// Ürün ve çiftlik arayüz simgeleri (12×12).
// Saydam zemin, koyu 1px dış çizgi (0xFF2E2018), üstten-soldan ışık,
// 1px parlama ve 3-4 tonlu gölgeleme. Arayüz simgeleri her zaman tam renklidir.

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import '../garden/garden_px.dart';
import '../look2/look.dart' show iconTone;

const int kGoodIconSize = 12;

// Ortak koyu dış hat (garden_decor_built.dart / garden_look_art_houses.dart).
const _k = Color(0xFF2E2018);

/// 12×12 ızgarayı [pal] sözlüğüyle [px]'e işler; nokta ('.') saydamdır.
void _grid(GPx px, List<String> rows, Map<String, Color> pal) {
  assert(rows.length == kGoodIconSize);
  for (var y = 0; y < kGoodIconSize; y++) {
    final row = rows[y];
    assert(row.length == kGoodIconSize);
    for (var x = 0; x < kGoodIconSize; x++) {
      final col = pal[row[x]];
      if (col != null) px.p(x, y, col);
    }
  }
}

/// Standart dış hatlı 12×12 simge üretir; [post] varsa dış hattan sonra
/// ince vurgular (ör. çorba buharı) eklenir.
PixelCanvas _icon(
  List<String> rows,
  Map<String, Color> pal, {
  Color outline = _k,
  void Function(GPx px)? post,
}) {
  final px = GPx.size(kGoodIconSize, kGoodIconSize);
  _grid(px, rows, pal);
  px.outline(outline);
  if (post != null) post(px);
  return px.c;
}

/// kFarmGoods'taki her ürünün simgesi (bilinmeyen kimlikte soru işaretli
/// kutu). Saydam zemin, koyu dış çizgi.
PixelCanvas paintGoodIcon(String good) => iconTone(_paintGood(good));

PixelCanvas _paintGood(String good) => switch (good) {
      'wheat' => _wheat(),
      'carrot' => _carrot(),
      'corn' => _corn(),
      'tomato' => _tomato(),
      'strawberry' => _strawberry(),
      'pumpkin' => _pumpkin(),
      'egg' => _egg(),
      'flour' => _flour(),
      'bread' => _bread(),
      'roastedCorn' => _roastedCorn(),
      'carrotCake' => _carrotCake(),
      'tomatoSoup' => _tomatoSoup(),
      'pumpkinPie' => _pumpkinPie(),
      'strawberryCake' => _strawberryCake(),
      'feed' => _feed(),
      'apple' => _apple(),
      'raspberry' => _raspberry(),
      'milk' => _milk(),
      'wool' => _wool(),
      'menemen' => _menemen(),
      'appleJam' => _appleJam(),
      'berryJam' => _berryJam(),
      'butter' => _butter(),
      'cheese' => _cheese(),
      'applePie' => _applePie(),
      'cheesePide' => _cheesePide(),
      'scarf' => _scarf(),
      'sweater' => _sweater(),
      'butterCookie' => _butterCookie(),
      'raspberryTart' => _raspberryTart(),
      'breakfastPlate' => _breakfastPlate(),
      'cheesecake' => _cheesecake(),
      'weddingCake' => _weddingCake(),
      'teddy' => _teddy(),
      'wood' => _wood(),
      _ => _unknownCrate(),
    };

/// Arayüz simgeleri: 'barn' (ambar), 'orders' (sipariş panosu), 'water'
/// (sulama damlası), 'seed' (tohum kesesi), 'sickle' (orak/hasat),
/// 'clock' (saat), 'lock' (kilit), 'heart' (aşk puanı), 'coin' (altın),
/// 'quests' (görev defteri), 'balloon' (sıcak hava balonu), 'wateringCan'
/// (sulama kabı), 'seedBag' (tohum torbası), 'chest' (sandık), 'badge1..3'
/// (bronz, gümüş, altın rozet), 'cart' (teslimat arabası), 'settings' (dişli),
/// 'merchant' (tüccar tezgâhı), 'guide' (el kitabı), 'carpenter' (testere),
/// 'axe' (balta), 'pickaxe' (kazma), 'clear' (temizlik süpürgesi). Bilinmeyen
/// kimlik soru işaretli kutudur.
PixelCanvas paintFarmUiIcon(String id) => iconTone(_paintUi(id));

PixelCanvas _paintUi(String id) => switch (id) {
      'barn' => _barn(),
      'orders' => _orders(),
      'water' => _water(),
      'seed' => _seed(),
      'sickle' => _sickle(),
      'clock' => _clock(),
      'lock' => _lock(),
      'heart' => _heart(),
      'coin' => _coin(),
      'quests' => _quests(),
      'balloon' => _balloon(),
      'wateringCan' => _wateringCan(),
      'seedBag' => _seedBag(),
      'chest' => _chest(),
      'badge1' => _badge(_bronze),
      'badge2' => _badge(_silver),
      'badge3' => _badge(_goldBadge),
      'cart' => _cart(),
      'hammer' => _hammer(),
      'bag' => _bag(),
      'settings' => _settings(),
      'merchant' => _merchant(),
      'guide' => _guide(),
      'carpenter' => _carpenter(),
      'axe' => _axe(),
      'pickaxe' => _pickaxe(),
      'clear' => _clear(),
      _ => _unknownCrate(),
    };

// ============================================================================
// ÜRÜNLER (35 adet + bilinmeyen soru işaretli kasa)
// ============================================================================

/// Buğday demeti: sağ-üste açılan üç altın başak, kırmızı kurdele bağı ve saplar.
PixelCanvas _wheat() => _icon(
      const [
        '............',
        '.....HH.....',
        '....HYY.HH..',
        '....YYDHYY..',
        '...HYYDYDY..',
        '....YDYD.HY.',
        '...rRYYDYYD.',
        '..YYrRYDDD..',
        '.HYY.rR.....',
        '.YDD........',
        '.DD.........',
        '............',
      ],
      const {
        'H': Color(0xFFFFF6BE),
        'Y': Color(0xFFF6C644),
        'D': Color(0xFFC4841A),
        'r': Color(0xFFFF7A86),
        'R': Color(0xFFD9364A),
      },
    );

/// Havuç: çapraz duran parlak turuncu kök, ince yatay çizgiler ve yeşil yaprak.
PixelCanvas _carrot() => _icon(
      const [
        '............',
        '........L.G.',
        '.......LLGg.',
        '......gLGg..',
        '.....HOO....',
        '....HOOOd...',
        '...HOdOOd...',
        '..HOOOdD....',
        '..HOdDD.....',
        '.HOODD......',
        '.OD.........',
        '............',
      ],
      const {
        'L': Color(0xFF8BE064),
        'G': Color(0xFF4CA844),
        'g': Color(0xFF2B6E2A),
        'H': Color(0xFFFFBE64),
        'O': Color(0xFFF27822),
        'd': Color(0xFFD05212),
        'D': Color(0xFFA4380C),
      },
    );

/// Mısır: altın taneli koçan ve yanlara kıvrılan taze yeşil kabuk yaprakları.
PixelCanvas _corn() => _icon(
      const [
        '............',
        '....HYY.....',
        '...HYYYD....',
        '...YHYDY....',
        '..L.HYYD.G..',
        '.LL.YHYD.Gg.',
        '.LG.HYDD.Gg.',
        '..LGGYYgg...',
        '...LGGGGg...',
        '....LGGg....',
        '.....Gg.....',
        '............',
      ],
      const {
        'H': Color(0xFFFFF6B8),
        'Y': Color(0xFFFFCC36),
        'D': Color(0xFFD68E1C),
        'L': Color(0xFF8EE066),
        'G': Color(0xFF4CA442),
        'g': Color(0xFF2C6E2A),
      },
    );

/// Domates: dolgun parlak kırmızı domates, üst-sol ışık parlaması ve yeşil taç.
PixelCanvas _tomato() => _icon(
      const [
        '............',
        '.....g......',
        '...LLGGgG...',
        '..HHRgGRRR..',
        '.HWHRRRRRRD.',
        '.HHRRRRRRRD.',
        '.RRRRRRRRRD.',
        '.RRRRRRRRDD.',
        '.RRRRRRRRDD.',
        '..RRRRRRDD..',
        '...DDDDDD...',
        '............',
      ],
      const {
        'L': Color(0xFF84D65C),
        'G': Color(0xFF43983A),
        'g': Color(0xFF286624),
        'W': Color(0xFFFFEEF0),
        'H': Color(0xFFFF727E),
        'R': Color(0xFFE0303E),
        'D': Color(0xFFA01C2A),
      },
    );

/// Çilek: kalp biçimli kırmızı çilek, minik altın çekirdekler ve yeşil yaprak.
PixelCanvas _strawberry() => _icon(
      const [
        '............',
        '.....G......',
        '...LLGGgG...',
        '..HLLGGgRR..',
        '.HWRRSRRRRD.',
        '.HRRRRRSRRD.',
        '.RRSRRRRRDD.',
        '..RRRRSRDD..',
        '..RRSRRRDD..',
        '...RRRRDD...',
        '....RRDD....',
        '............',
      ],
      const {
        'L': Color(0xFF8CE062),
        'G': Color(0xFF469E3E),
        'g': Color(0xFF2A6C26),
        'W': Color(0xFFFFE6EE),
        'H': Color(0xFFFF6888),
        'R': Color(0xFFE62E52),
        'D': Color(0xFFA61A38),
        'S': Color(0xFFFFE884),
      },
    );

/// Balkabağı: dilimli turuncu kabak, derin yivler ve kıvrık yeşil sap.
PixelCanvas _pumpkin() => _icon(
      const [
        '............',
        '.....Gg.....',
        '....LGg.....',
        '..HO.gg.OO..',
        '.HOOdHOdOOD.',
        '.HOOdHOdOOD.',
        '.OOOdOOdOOD.',
        '.OOOdOOdOOD.',
        '.OOOdOOdODD.',
        '..OOdOOdDD..',
        '...DDDDDD...',
        '............',
      ],
      const {
        'L': Color(0xFF8ED65E),
        'G': Color(0xFF4E9438),
        'g': Color(0xFF2D5C22),
        'H': Color(0xFFFFCA68),
        'O': Color(0xFFEC7620),
        'd': Color(0xFFBA4E12),
        'D': Color(0xFF8C360C),
      },
    );

/// Yumurta: simetrik krem/beyaz oval yumurta, üst-sol parlama ve sıcak gölge.
PixelCanvas _egg() => _icon(
      const [
        '............',
        '.....WC.....',
        '....WWCC....',
        '...WWCCCC...',
        '...WWCCCt...',
        '..WWCCCCCt..',
        '..WCCCCCCt..',
        '..CCCCCCCt..',
        '..CCCCCCtT..',
        '...CCCCtT...',
        '....ttTT....',
        '............',
      ],
      const {
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFF7EEDB),
        't': Color(0xFFDDCBB0),
        'T': Color(0xFFB8A286),
      },
    );

/// Un çuvalı: iple büzülmüş bez çuval ve ağızdan taşan beyaz un tozu (yazısız).
PixelCanvas _flour() => _icon(
      const [
        '............',
        '...LL..LL...',
        '...CWWWWC...',
        '....rRRr....',
        '...LWWWWd...',
        '..LLWWCCCd..',
        '..LCCWCCCD..',
        '..LCCCCCDD..',
        '..LCCCCCDD..',
        '..CCWCCDDD..',
        '...DDDDDD...',
        '............',
      ],
      const {
        'W': Color(0xFFFFFFFF),
        'L': Color(0xFFE8CA9E),
        'C': Color(0xFFCDA87A),
        'd': Color(0xFFA68054),
        'D': Color(0xFF7D5D3A),
        'r': Color(0xFF9C6234),
        'R': Color(0xFF663B1C),
      },
    );

/// Ekmek: çıtır altın-kahve kabuklu, iki çapraz bıçak çizikli köy ekmeği.
PixelCanvas _bread() => _icon(
      const [
        '............',
        '............',
        '....HHHH....',
        '..HHsdHsdB..',
        '.HBsdBsdBBd.',
        '.HsdBsdBBdd.',
        '.BBBBBBBBdd.',
        '.dBBBBBBBDD.',
        '.ddBBBBDDDD.',
        '..ddddDDDD..',
        '............',
        '............',
      ],
      const {
        's': Color(0xFFFFF4C4),
        'H': Color(0xFFFFDA74),
        'B': Color(0xFFE09838),
        'd': Color(0xFFB06620),
        'D': Color(0xFF7E4214),
      },
    );

/// Közde mısır: ahşap şiş üzerinde köz izli, tereyağlı karamelize mısır.
PixelCanvas _roastedCorn() => _icon(
      const [
        '............',
        '........HY..',
        '.......HYYc.',
        '......HYcYYD',
        '.....HYcYYcD',
        '....HYYcYYD.',
        '...HYYcYYD..',
        '...YYcYYD...',
        '...WYYDD....',
        '..WW........',
        '.wd.........',
        '............',
      ],
      const {
        'H': Color(0xFFFFEC90),
        'Y': Color(0xFFF2AA28),
        'D': Color(0xFFC47018),
        'c': Color(0xFF5A2A10),
        'W': Color(0xFFE0AB74),
        'w': Color(0xFFC48A56),
        'd': Color(0xFF8A5430),
      },
    );

/// Havuçlu kek: baharatlı kek dilimi, beyaz krema ve üstte turuncu süs noktaları.
PixelCanvas _carrotCake() => _icon(
      const [
        '............',
        '.......HO...',
        '....HOWOOg..',
        '..WWWWWWWWC.',
        '.WWWWWWWWCC.',
        '.BBOBBBOBbd.',
        '.BBBBBBBBbd.',
        '.CCCCCCCCcc.',
        '.BBOBBBBBbd.',
        '.BBBBBBBBdd.',
        '..bbbbdddd..',
        '............',
      ],
      const {
        'H': Color(0xFFFFBC5A),
        'O': Color(0xFFF07420),
        'g': Color(0xFF4CA442),
        'W': Color(0xFFFFFDF6),
        'C': Color(0xFFEAE0CC),
        'c': Color(0xFFC8BCA6),
        'B': Color(0xFFC97836),
        'b': Color(0xFFA05620),
        'd': Color(0xFF763A14),
      },
    );

/// Domates çorbası: mavi şeritli krem kasede kırmızı çorba, fesleğen ve buhar.
PixelCanvas _tomatoSoup() => _icon(
      const [
        '............',
        '............',
        '............',
        '............',
        '...HRRRRR...',
        '.CWRRWRGRRC.',
        '.CCRRRRRRCC.',
        '.CWWWWWWWWc.',
        '..CBBBBBBc..',
        '..CCCCCCcc..',
        '....cccc....',
        '............',
      ],
      const {
        'H': Color(0xFFFF8676),
        'R': Color(0xFFE2342C),
        'G': Color(0xFF52B444),
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFF3EBDC),
        'c': Color(0xFFB8A994),
        'B': Color(0xFF5A98C8),
      },
      post: (px) {
        // Nazikçe kıvrılan iki buhar şeridi (açık ve koyu zeminde seçilir).
        const steamHi = Color(0xFFFFFFFF);
        const steamMid = Color(0xFFB4C2D0);
        const steamSoft = Color(0xFF8E9EB0);
        px.p(4, 2, steamHi);
        px.p(3, 1, steamMid);
        px.p(4, 0, steamSoft);
        px.p(8, 2, steamHi);
        px.p(7, 1, steamMid);
        px.p(8, 0, steamSoft);
      },
    );

/// Balkabağı turtası: dilimli altın hamur kabuk, turuncu iç harç ve krem şanti.
PixelCanvas _pumpkinPie() => _icon(
      const [
        '............',
        '............',
        '.....W......',
        '....WWC.....',
        '...WWCWW.HK.',
        '..OOOOOOOKK.',
        '.HOOOOOOOKd.',
        '.OOOOOOODKd.',
        '.OODDDDDDKd.',
        '..KKKKKKddd.',
        '....KKKKd...',
        '............',
      ],
      const {
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFDFE6F0),
        'H': Color(0xFFFFE08A),
        'K': Color(0xFFE4AA54),
        'd': Color(0xFFA66B28),
        'O': Color(0xFFE87222),
        'D': Color(0xFFB84C12),
      },
    );

/// Çilekli pasta: en gösterişli katlı pasta, krema akıntıları ve tepede çilek.
PixelCanvas _strawberryCake() => _icon(
      const [
        '............',
        '.....GL.....',
        '....HRR.....',
        '...WRRDW....',
        '..WWWWWWWW..',
        '.WPPWWPPWCC.',
        '.YYYYYYYYdd.',
        '.PPPPPPPPpp.',
        '.YYYYYYYYdd.',
        '.WWPWWPWWCC.',
        '..CCCCCCCC..',
        '............',
      ],
      const {
        'G': Color(0xFF3E9438),
        'L': Color(0xFF7FD65C),
        'H': Color(0xFFFF92A4),
        'R': Color(0xFFE82648),
        'D': Color(0xFFA41832),
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFE8DCE6),
        'P': Color(0xFFFF7AA8),
        'p': Color(0xFFD64478),
        'Y': Color(0xFFFFDC88),
        'd': Color(0xFFD6A24A),
      },
    );

/// Yem: teneke kovada tepeleme sarı tane.
PixelCanvas _feed() => _icon(
      const [
        '............',
        '.....HY.....',
        '...HYYHYD...',
        '..HYDYYDYD..',
        '.TTTTTTTTTT.',
        '.WTTTTTTTtt.',
        '..WTTTTTtt..',
        '..gGGGGGGg..',
        '..WTTTTTtt..',
        '...WTTTtt...',
        '...tttttt...',
        '............',
      ],
      const {
        'H': Color(0xFFFFF2A0),
        'Y': Color(0xFFF0BE3C),
        'D': Color(0xFFB97F1E),
        'W': Color(0xFFE6F0F8),
        'T': Color(0xFFA9B8C8),
        't': Color(0xFF6F8094),
        'G': Color(0xFF6FB85C),
        'g': Color(0xFF438A3C),
      },
    );

/// Elma: çukur tepeli kırmızı elma, kahverengi sap ve tek iri yaprak.
PixelCanvas _apple() => _icon(
      const [
        '............',
        '......s.LL..',
        '.....s.LGg..',
        '..HHR.sRRR..',
        '.HWHRRRRRRD.',
        '.HWRRRRRRRD.',
        '.YRRRRRRRRD.',
        '.YYRRRRRRDD.',
        '..YYRRRRDD..',
        '..YYRRRRDD..',
        '...DD..DD...',
        '............',
      ],
      const {
        's': Color(0xFF6B4226),
        'L': Color(0xFF9CE66E),
        'G': Color(0xFF58B14C),
        'g': Color(0xFF2F7A34),
        'H': Color(0xFFFF8A80),
        'W': Color(0xFFFFF0EC),
        'R': Color(0xFFE23A30),
        'Y': Color(0xFFF6A23C),
        'D': Color(0xFFA01E22),
      },
    );

/// Ahududu: iri taneli pembe-mor meyve, yeşil taç.
PixelCanvas _raspberry() => _icon(
      const [
        '............',
        '.....g......',
        '...LGGGGg...',
        '..HPGPHPGp..',
        '.HPDHPDHPDp.',
        '.PDHPDHPDPp.',
        '..HPDHPDHp..',
        '..PDHPDPDp..',
        '...HPDHPp...',
        '...PDPDpp...',
        '....Dppp....',
        '............',
      ],
      const {
        'L': Color(0xFF9CE66E),
        'G': Color(0xFF4CA844),
        'g': Color(0xFF2B6E2A),
        'H': Color(0xFFFFA8D4),
        'P': Color(0xFFE0409A),
        'D': Color(0xFFA81E72),
        'p': Color(0xFF7C1258),
      },
    );

/// Süt: mavi kapaklı cam şişe.
PixelCanvas _milk() => _icon(
      const [
        '............',
        '....bBBd....',
        '....bBBd....',
        '....GWWg....',
        '...GWWWWg...',
        '...GWWWWg...',
        '...BBBBBd...',
        '...BWWWBd...',
        '...GWWWWg...',
        '...GWWWWg...',
        '...ggggGg...',
        '............',
      ],
      const {
        'b': Color(0xFFA6DCFF),
        'B': Color(0xFF4A98DC),
        'd': Color(0xFF2A62A4),
        'G': Color(0xFFDCEEFA),
        'W': Color(0xFFFFFFFF),
        'g': Color(0xFFA4BCD2),
      },
    );

/// Yün: kabarık beyaz post, kıvırcık tutamlı.
PixelCanvas _wool() => _icon(
      const [
        '............',
        '....WWW.....',
        '..WWWWWWWW..',
        '.WWCCWWWCWW.',
        '.WCWWCWCWWc.',
        '.WWWWCWCWCc.',
        '..WCCWWWCc..',
        '.WWWWWCCWWc.',
        '.WCWWCWWCWc.',
        '.WWCCWWWCCc.',
        '..cccWcccc..',
        '............',
      ],
      const {
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFE6E0EC),
        'c': Color(0xFFAFA6C0),
      },
    );

/// Menemen: sapı sağ üstte kara tava, domates ve yumurta.
PixelCanvas _menemen() => _icon(
      const [
        '............',
        '.........KK.',
        '........KkK.',
        '..SSSSSSKk..',
        '.SRRWWRRGS..',
        'SRRWYYWRRRS.',
        'SRGWYYWRRRS.',
        'SRRRWWRRGRS.',
        '.KRRRGRRRK..',
        '.kKKKKKKKk..',
        '...kkkkk....',
        '............',
      ],
      const {
        'S': Color(0xFF8A8698),
        'K': Color(0xFF5C586A),
        'k': Color(0xFF3E3A4A),
        'R': Color(0xFFE2442C),
        'W': Color(0xFFFFF6E4),
        'Y': Color(0xFFFFC533),
        'G': Color(0xFF5CB84A),
      },
    );

/// Elma reçeli: yeşil bez kapaklı, kehribar rengi kavanoz.
PixelCanvas _appleJam() => _icon(
      const [
        '............',
        '...GgGgGg...',
        '..gGgGgGgG..',
        '...tTTTTt...',
        '..WAAAAAAd..',
        '..WAEEEEAd..',
        '..WAERREAd..',
        '..WAERREAd..',
        '..WAEEEEAd..',
        '..AAAAAAdd..',
        '...dddddd...',
        '............',
      ],
      const {
        'G': Color(0xFF9CE07A),
        'g': Color(0xFF4E9E46),
        't': Color(0xFFA98350),
        'T': Color(0xFFF0D9A8),
        'W': Color(0xFFFFF0B8),
        'A': Color(0xFFF2A02C),
        'd': Color(0xFFB4641A),
        'E': Color(0xFFFFF6E2),
        'R': Color(0xFFE23A30),
      },
    );

/// Ahududu reçeli: beyaz-pembe bez kapaklı, koyu pembe kavanoz.
PixelCanvas _berryJam() => _icon(
      const [
        '............',
        '...PWPWPW...',
        '..WPWPWPWP..',
        '...tTTTTt...',
        '..HBBBBBBd..',
        '..HBEEEEBd..',
        '..HBERPEBd..',
        '..HBEPREBd..',
        '..HBEEEEBd..',
        '..BBBBBBdd..',
        '...dddddd...',
        '............',
      ],
      const {
        'P': Color(0xFFFF7EB4),
        'W': Color(0xFFFFFFFF),
        't': Color(0xFFA98350),
        'T': Color(0xFFF0D9A8),
        'H': Color(0xFFFFB4DC),
        'B': Color(0xFFC42A78),
        'd': Color(0xFF7C1250),
        'E': Color(0xFFFFF6E2),
        'R': Color(0xFF8E1A62),
      },
    );

/// Tereyağı: mavi tabakta kesilmiş sarı kalıp.
PixelCanvas _butter() => _icon(
      const [
        '............',
        '............',
        '...HHHHHH...',
        '..HHHHHHYy..',
        '.HHHHHHYyy..',
        '.YYYYYYyyy..',
        '.YYYYYYyyHH.',
        '.YYYYYYyHYy.',
        'WWWWWWWWWWWW',
        '.BWBBWBBWBb.',
        '...bbbbbb...',
        '............',
      ],
      const {
        'H': Color(0xFFFFF8C0),
        'Y': Color(0xFFFFDC5A),
        'y': Color(0xFFD9A42C),
        'W': Color(0xFFFFFFFF),
        'B': Color(0xFF8CC4EC),
        'b': Color(0xFF4A86BC),
      },
    );

/// Peynir: iri delikli üçgen dilim.
PixelCanvas _cheese() => _icon(
      const [
        '............',
        '............',
        '.......HHH..',
        '.....HHHHHH.',
        '...HHHHHHHh.',
        '.HHHHHHHHHh.',
        '.YYYYYYYYYd.',
        '.YoOYYYYoYd.',
        '.YOOYYoYYYd.',
        '.YYYYYYYOOd.',
        '.dddddddddd.',
        '............',
      ],
      const {
        'H': Color(0xFFFFEE9A),
        'h': Color(0xFFE8B83C),
        'Y': Color(0xFFFFC83A),
        'o': Color(0xFFA86A14),
        'O': Color(0xFFCE8E22),
        'd': Color(0xFFB4781A),
      },
    );

/// Elmalı turta: hasır kabuklu bütün turta, üstünde elma dilimi yaprağı.
PixelCanvas _applePie() => _icon(
      const [
        '............',
        '............',
        '....HHHH....',
        '..HHRKKRHH..',
        '.HRKKRRKKRK.',
        '.KKRRKKRRKK.',
        '.KRKKRRKKRd.',
        '.HKHKHKHKHd.',
        '..TTTTTTTt..',
        '..tTtTtTtt..',
        '...tttttt...',
        '............',
      ],
      const {
        'H': Color(0xFFFFE6A0),
        'K': Color(0xFFE8AC4E),
        'd': Color(0xFFA66B28),
        'R': Color(0xFFC8501E),
        'T': Color(0xFFD8E2EC),
        't': Color(0xFF8A9AAE),
      },
    );

/// Peynirli pide: uçları sivri kayık, erimiş peynir ve domates.
PixelCanvas _cheesePide() => _icon(
      const [
        '............',
        '.........BB.',
        '.......BBYB.',
        '.....BBYYBd.',
        '....BYYRYBd.',
        '...BYRYYBd..',
        '..BYYYRBd...',
        '.BYRYYBd....',
        '.BYYBBd.....',
        '.BBBdd......',
        '..dd........',
        '............',
      ],
      const {
        'B': Color(0xFFE8A04A),
        'd': Color(0xFFA05E22),
        'Y': Color(0xFFFFF2B4),
        'R': Color(0xFFE23A30),
      },
    );

/// Atkı: boyun halkası ve sarkan ucu, kırmızı-krem çizgili, saçaklı.
PixelCanvas _scarf() => _icon(
      const [
        '............',
        '...rrrrrr...',
        '..RR....Rr..',
        '.RW......Wr.',
        '.RRW....WRr.',
        '..RRWWRRRr..',
        '...RRWWRr...',
        '....RRRr....',
        '....WWWw....',
        '....RRRr....',
        '....WWWw....',
        '....R.R.....',
      ],
      const {
        'R': Color(0xFFE8505E),
        'r': Color(0xFFA82A3E),
        'W': Color(0xFFFFF6E4),
        'w': Color(0xFFD0BEA8),
      },
    );

/// Kazak: mavi örgü, iki kollu, göğsünde kalp.
PixelCanvas _sweater() => _icon(
      const [
        '............',
        '...LLddBB...',
        '..LBBddBBB..',
        '.LBBBBBBBBD.',
        '.LBBPBPBBBD.',
        '.LBPPPPPBBD.',
        '.LBBPPPBBBD.',
        '.LDBBPBBDBD.',
        '.WDBBBBBDWW.',
        '...BBBBBD...',
        '...WWWWWw...',
        '............',
      ],
      const {
        'L': Color(0xFFA6DCFF),
        'B': Color(0xFF4A98DC),
        'D': Color(0xFF2A62A4),
        'd': Color(0xFF1E4878),
        'P': Color(0xFFFF9CC0),
        'W': Color(0xFFFFF6E4),
        'w': Color(0xFFC8B8A0),
      },
    );

/// Tereyağlı kurabiye: üst üste iki yuvarlak kurabiye, üstte kalp baskısı.
PixelCanvas _butterCookie() => _icon(
      const [
        '............',
        '......HHYY..',
        '.....HYYYYd.',
        '..HHHHYYYYd.',
        '.HYYYYHYYYd.',
        '.HrYrYYdYYd.',
        'HYrrrYYYddd.',
        'HYYrYYYYd...',
        '.YYYYYYdd...',
        '.dYYYYYd....',
        '..ddddd.....',
        '............',
      ],
      const {
        'H': Color(0xFFFFF0B4),
        'Y': Color(0xFFF4C468),
        'd': Color(0xFFB87A30),
        'r': Color(0xFFD2553A),
      },
    );

/// Ahududulu tart: tırtıklı hamur çanak, tepeleme pembe meyve, pudra şekeri.
PixelCanvas _raspberryTart() => _icon(
      const [
        '............',
        '............',
        '....HPHP....',
        '..HPPDPPHP..',
        '.HPDHPPDPPD.',
        '.PPHPDHPPHD.',
        'KDPPPDPPDPDK',
        'KHKHKHKHKHKd',
        '.KdKdKdKdKd.',
        '..KdKdKdKd..',
        '...dddddd...',
        '............',
      ],
      const {
        'H': Color(0xFFFFB6DC),
        'P': Color(0xFFE63C94),
        'D': Color(0xFF9A1864),
        'K': Color(0xFFF0B858),
        'd': Color(0xFFA8682A),
      },
    );

/// Köy kahvaltısı: beyaz tabakta sahanda yumurta, domates, zeytin, peynir.
PixelCanvas _breakfastPlate() => _icon(
      const [
        '............',
        '...WWWWWW...',
        '..WCCCCCCW..',
        '.WCeeeCRRCW.',
        '.WeeYYeRrCW.',
        '.WeYYYeCCCW.',
        '.WCeeeCQQqW.',
        '.WGCCOCQQqs.',
        '.WGGCCOCCCs.',
        '..WCCCCCCs..',
        '...ssssss...',
        '............',
      ],
      const {
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFBFD8EC),
        's': Color(0xFF8AA4C0),
        'e': Color(0xFFFFFDF4),
        'Y': Color(0xFFFFB41E),
        'R': Color(0xFFE8402E),
        'r': Color(0xFFA82420),
        'Q': Color(0xFFFFE27A),
        'q': Color(0xFFD8A030),
        'G': Color(0xFF4CA844),
        'O': Color(0xFF4A3A54),
      },
    );

/// Çilekli cheesecake: üçgen dilim, bisküvi taban, pembe sos ve çilek.
PixelCanvas _cheesecake() => _icon(
      const [
        '............',
        '........GL..',
        '.......HRR..',
        '......PRRDP.',
        '....PPPRDPp.',
        '..PPPPPPPPp.',
        '.PWpWWpWWpC.',
        '.WWWWWWWWWC.',
        '.WWWWWWWWWC.',
        '.BbBBbBBbBd.',
        '.dddddddddd.',
        '............',
      ],
      const {
        'G': Color(0xFF3E9438),
        'L': Color(0xFF8CE062),
        'H': Color(0xFFFF9AAA),
        'R': Color(0xFFE82648),
        'D': Color(0xFFA41832),
        'P': Color(0xFFFF7A9C),
        'p': Color(0xFFD23C68),
        'W': Color(0xFFFFF6D8),
        'C': Color(0xFFDEC898),
        'B': Color(0xFFC98A4A),
        'b': Color(0xFF9A5E2C),
        'd': Color(0xFF6E3E1A),
      },
    );

/// Kat kat aşk pastası: üç katlı beyaz-pembe pasta, tepesinde iri kalp.
PixelCanvas _weddingCake() => _icon(
      const [
        '....RR.RR...',
        '....hRRRr...',
        '.....RRr....',
        '....WWrWC...',
        '....PPPPp...',
        '...WWWWWWC..',
        '...PYPPYPp..',
        '..WWWWWWWWC.',
        '..PPYPPYPPp.',
        '..WWWWWWWCC.',
        '.gYYYYYYYYg.',
        '............',
      ],
      const {
        'R': Color(0xFFF0305C),
        'h': Color(0xFFFFC0D0),
        'r': Color(0xFFA41840),
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFDCCCE0),
        'P': Color(0xFFFFB4D2),
        'p': Color(0xFFDE6E9E),
        'Y': Color(0xFFFFCE4A),
        'g': Color(0xFFC08020),
      },
    );

/// Örgü ayıcık: yuvarlak kulaklı bal rengi ayıcık, kırmızı atkılı.
PixelCanvas _teddy() => _icon(
      const [
        '............',
        '..HB....Bd..',
        '..BpBBBBpd..',
        '..HBBBBBBd..',
        '..BKBBBKBd..',
        '..BBWkWBBd..',
        '...BWWWBd...',
        '..RRRRRRRr..',
        '.HBBBBRrBBd.',
        '.BdBWWRrdBd.',
        '..BBWWBBBd..',
        '..BBd.dBBd..',
      ],
      const {
        'H': Color(0xFFF6CE96),
        'B': Color(0xFFD39A5C),
        'd': Color(0xFF945E30),
        'p': Color(0xFFFFB0B4),
        'K': Color(0xFF2E2018),
        'k': Color(0xFF5A3420),
        'W': Color(0xFFFFEBCB),
        'R': Color(0xFFE8505E),
        'r': Color(0xFFA82A3E),
      },
    );

/// Bilinmeyen ürün kimliği: üzerinde piksel soru işareti olan ahşap kasa.
PixelCanvas _unknownCrate() => _icon(
      const [
        '............',
        '.LLLLLLLLLL.',
        '.LddddddddD.',
        '.LdbbYYbbdD.',
        '.LdbYbbYbdD.',
        '.LdbbbbYbdD.',
        '.LdbbbYbbdD.',
        '.LdbbbbbbdD.',
        '.LdbbbYbbdD.',
        '.LddddddddD.',
        '.DDDDDDDDDD.',
        '............',
      ],
      const {
        'L': Color(0xFFD8A46E),
        'd': Color(0xFF94603A),
        'b': Color(0xFF6B3F22),
        'D': Color(0xFF56301A),
        'Y': Color(0xFFFFEC94),
      },
    );

// ============================================================================
// ARAYÜZ SİMGELERİ (23 adet)
// ============================================================================

/// Ambar: beyaz şeritli iki eğimli kırmızı çatı, çatı penceresi ve X kapı.
PixelCanvas _barn() => _icon(
      const [
        '............',
        '....WWWW....',
        '..WWrrrrWW..',
        '.WWrrrrrrWW.',
        '.WRRRkkRRRW.',
        '..RRRRRRRD..',
        '..RCWWWWCD..',
        '..RCWrrWCD..',
        '..RCrWWrCD..',
        '..RCWrrWCD..',
        '..RCRRRRCD..',
        '............',
      ],
      const {
        'W': Color(0xFFFFFFFF),
        'C': Color(0xFFE8DCC8),
        'R': Color(0xFFD83838),
        'D': Color(0xFF9C2024),
        'r': Color(0xFF8C2428),
        'k': Color(0xFF2E1E16),
      },
    );

/// Sipariş panosu: iki ayaklı ahşap pano, kırmızı raptiyeli kâğıt not.
PixelCanvas _orders() => _icon(
      const [
        '............',
        '.LLLLLLLLLL.',
        '.LbbWRrWbbD.',
        '.LbWWWWWWbD.',
        '.LbWlllWWbD.',
        '.LbWWWWWWbD.',
        '.LbWllllWbD.',
        '.LbCCCCCCbD.',
        '.DDDDDDDDDD.',
        '...LL..DD...',
        '...LL..DD...',
        '............',
      ],
      const {
        'L': Color(0xFFD8A46E),
        'b': Color(0xFF9A663C),
        'D': Color(0xFF6B3F22),
        'R': Color(0xFFFF5A68),
        'r': Color(0xFFD2283A),
        'W': Color(0xFFFFF8E8),
        'C': Color(0xFFD8C6A6),
        'l': Color(0xFF8A7258),
      },
    );

/// Su damlası: üst-sol parlamalı, üç tonlu parlak mavi damla.
PixelCanvas _water() => _icon(
      const [
        '............',
        '.....L......',
        '....LLB.....',
        '....LBB.....',
        '...LLBBB....',
        '..LWWBBBB...',
        '.LLWBBBBBD..',
        '.LLBBBBBDD..',
        '.LBBBBBBDD..',
        '..BBBBBDD...',
        '...DDDDD....',
        '............',
      ],
      const {
        'W': Color(0xFFFFFFFF),
        'L': Color(0xFF9CE0FF),
        'B': Color(0xFF42A6EC),
        'D': Color(0xFF226CB2),
      },
    );

/// Tohum kesesi: kraft tohum paketi ve ortasında taze yeşil filiz arması.
PixelCanvas _seed() => _icon(
      const [
        '............',
        '..HHHHHHHH..',
        '..dddddddd..',
        '..PPPPPPPD..',
        '..PWWWWWPD..',
        '..PWLWWGPD..',
        '..PWGLGGPD..',
        '..PWWggWPD..',
        '..PWWBBWPD..',
        '..PPPPPPDD..',
        '..DDDDDDDD..',
        '............',
      ],
      const {
        'H': Color(0xFFF0CB92),
        'P': Color(0xFFD6A462),
        'd': Color(0xFF9E6E3A),
        'D': Color(0xFF7A4E24),
        'B': Color(0xFF8C5A34),
        'W': Color(0xFFFFF6E2),
        'L': Color(0xFF8BE064),
        'G': Color(0xFF4CA844),
        'g': Color(0xFF2E742B),
      },
    );

/// Orak: parlak hilal çelik bıçak, pirinç bilezik ve sıcak ahşap sap.
PixelCanvas _sickle() => _icon(
      const [
        '............',
        '...WWWSS....',
        '..WSSSSD....',
        '.WSS...SD...',
        '.WS.....SD..',
        '.W......SD..',
        '.......GSD..',
        '.......Lwb..',
        '........Lwb.',
        '........Lwb.',
        '.........bb.',
        '............',
      ],
      const {
        'W': Color(0xFFF4FAFF),
        'S': Color(0xFFB8C6D8),
        'D': Color(0xFF6B788C),
        'G': Color(0xFFFFC93C),
        'L': Color(0xFFE0A86E),
        'w': Color(0xFFB57842),
        'b': Color(0xFF7A4A24),
      },
    );

/// Saat: pirinç çerçeveli yuvarlak saat kadranı, akrep ve yelkovan.
PixelCanvas _clock() => _icon(
      const [
        '............',
        '....HHGG....',
        '..HHCCCCGG..',
        '..HCWWKWWG..',
        '.HHCWWKWWGG.',
        '.HCTWWKKKWG.',
        '.GCWWWWWWWG.',
        '.dCWWWWWWGd.',
        '..dGWWTWGd..',
        '..ddGGGGdd..',
        '....dddd....',
        '............',
      ],
      const {
        'H': Color(0xFFFFEC94),
        'G': Color(0xFFE6AD36),
        'd': Color(0xFFA66E1A),
        'W': Color(0xFFFFFBF0),
        'C': Color(0xFFE6DCC4),
        'T': Color(0xFFC4B49A),
        'K': Color(0xFF3A2618),
      },
    );

/// Asma kilit: çelik kavisli kulp, parlak altın gövde ve anahtar deliği.
PixelCanvas _lock() => _icon(
      const [
        '............',
        '....WSSS....',
        '...WS..SD...',
        '...WS..SD...',
        '...WS..SD...',
        '..HHHHHHHH..',
        '..HGGGGGGD..',
        '..HGGKKGGD..',
        '..HGGKdGGD..',
        '..GGGGGGDD..',
        '..DDDDDDDD..',
        '............',
      ],
      const {
        'W': Color(0xFFEEF5FC),
        'S': Color(0xFFB2C0D2),
        'H': Color(0xFFFFEE9C),
        'G': Color(0xFFF5B832),
        'd': Color(0xFF704818),
        'D': Color(0xFFB67618),
        'K': Color(0xFF2E2018),
      },
    );

/// Pembe kalp: uygulamanın aşk puanı rozetiyle (garden_level_chip.dart) uyumlu.
PixelCanvas _heart() => _icon(
      const [
        '............',
        '............',
        '..LLL..PPP..',
        '.LWWLPPPPPP.',
        '.LWPPPPPPPD.',
        '.LPPPPPPPPD.',
        '.PPPPPPPPDD.',
        '..PPPPPPDD..',
        '...PPPPDD...',
        '....PPDD....',
        '.....DD.....',
        '............',
      ],
      const {
        'W': Color(0xFFFFDCE8),
        'L': Color(0xFFFF9BBD),
        'P': Color(0xFFE0457B),
        'D': Color(0xFF9C224E),
      },
    );

/// Altın sikke: gold_coin.dart ile uyumlu altın paleti ve iç kabartma.
PixelCanvas _coin() => _icon(
      const [
        '............',
        '....WYYY....',
        '..WWYYYYDD..',
        '..WYWYYYDD..',
        '.YWYWWDOYDD.',
        '.YWWYYDYODD.',
        '.YWWYYDYODD.',
        '.YYYYYDOYDD.',
        '..YYYYYDDD..',
        '..YDDDDDDD..',
        '....DDDD....',
        '............',
      ],
      const {
        'W': Color(0xFFFFF4C2),
        'Y': Color(0xFFFFC93C),
        'D': Color(0xFFE08A1E),
        'O': Color(0xFF9C5A12),
      },
    );

/// Görev defteri: kırmızı kapaklı, onay işaretli sayfa ve ayraç.
PixelCanvas _quests() => _icon(
      const [
        '............',
        '.RRRRRRRRR..',
        '.RWWWWWWWCr.',
        '.RWlllllWCr.',
        '.RWWWWWWGCr.',
        '.RWllWWGGCr.',
        '.RWWGWGGWCr.',
        '.RWWGGGWWCr.',
        '.RWWWGWWWCr.',
        '.RRRRRRRRRr.',
        '..rrrrYYrr..',
        '......Y.....',
      ],
      const {
        'R': Color(0xFFD9505C),
        'r': Color(0xFF9C2A3C),
        'W': Color(0xFFFFFBEE),
        'C': Color(0xFFDCCBA8),
        'l': Color(0xFFA89478),
        'G': Color(0xFF3FA648),
        'Y': Color(0xFFFFC533),
      },
    );

/// Sıcak hava balonu: dilimli pembe-krem küre ve hasır sepet.
PixelCanvas _balloon() => _icon(
      const [
        '....RWWR....',
        '..RRWWWRRr..',
        '.HRRWWWRRrr.',
        '.HRRWWWRRrr.',
        '.RRRWWWRRrr.',
        '..RRWWWRRr..',
        '...RRWWRr...',
        '....s..s....',
        '....s..s....',
        '....BbBb....',
        '....bBbd....',
        '............',
      ],
      const {
        'R': Color(0xFFFF7EA8),
        'H': Color(0xFFFFCCE0),
        'r': Color(0xFFC83C70),
        'W': Color(0xFFFFF6E4),
        's': Color(0xFF7A4A2E),
        'B': Color(0xFFE2B07E),
        'b': Color(0xFFB07A4C),
        'd': Color(0xFF7A4A2E),
      },
    );

/// Sulama kabı: yeşil gövde, süzgeçli uzun ağız, kulp ve damla.
PixelCanvas _wateringCan() => _icon(
      const [
        '............',
        '....GGGG....',
        'WW.G....G...',
        '.WW......G..',
        '..LG.GGGGG..',
        '...LGLGGGGg.',
        'B...LLGGGGg.',
        '.B...LGGGGg.',
        'B....LGGGGg.',
        '.....LGGGGg.',
        '.....gggggg.',
        '............',
      ],
      const {
        'G': Color(0xFF5CB08A),
        'L': Color(0xFFA6E6C4),
        'g': Color(0xFF2F7458),
        'W': Color(0xFFE6F0F8),
        'B': Color(0xFF58B4F0),
      },
    );

/// Tohum torbası: ağzı büzgülü bez torba, filiz ve dökülen tohumlar.
PixelCanvas _seedBag() => _icon(
      const [
        '............',
        '...L....G...',
        '...GL..Gg...',
        '....GGgg....',
        '..tTTTTTTt..',
        '...rrrrrr...',
        '..TTTTTTTt..',
        '.TTTggTTTTt.',
        '.TTgLLgTTTt.',
        '.TTTggTTTtt.',
        '..tttttttt..',
        '............',
      ],
      const {
        'L': Color(0xFF9CE66E),
        'G': Color(0xFF58B14C),
        'g': Color(0xFF2F7A34),
        'T': Color(0xFFF0D9A8),
        't': Color(0xFFB08A56),
        'r': Color(0xFFC83C4C),
      },
    );

/// Sandık: demir kuşaklı tahta sandık, altın kilit.
PixelCanvas _chest() => _icon(
      const [
        '............',
        '............',
        '..HHHHHHHH..',
        '.HWgWWWWgWd.',
        '.WWgWWWWgWd.',
        '.kkkkYYkkkk.',
        '.HWgWYyWgWd.',
        '.WWgWyyWgWd.',
        '.WWgWWWWgWd.',
        '.ddgddddgdd.',
        '............',
        '............',
      ],
      const {
        'H': Color(0xFFF0BC84),
        'W': Color(0xFFBC7C48),
        'd': Color(0xFF7A4A2E),
        'g': Color(0xFF8E9AAC),
        'k': Color(0xFF4D2D19),
        'Y': Color(0xFFFFE26E),
        'y': Color(0xFFC8881E),
      },
    );

/// Teslimat arabası: kırmızı kasa, dolu yük, iki tekerlek.
PixelCanvas _cart() => _icon(
      const [
        '............',
        '...OO.GG....',
        '..OOOGGGYY..',
        '..OOoGGgYy..',
        'HHRRRRRRRRR.',
        '..RrRrRrRrd.',
        '..RrRrRrRrd.',
        '..dddddddd..',
        '...KKd.KKd..',
        '..KwKd.KwKd.',
        '...KK...KK..',
        '............',
      ],
      const {
        'O': Color(0xFFF68A32),
        'o': Color(0xFFB8560E),
        'G': Color(0xFF6FC45C),
        'g': Color(0xFF3A8A3C),
        'Y': Color(0xFFFFD85A),
        'y': Color(0xFFC8881E),
        'H': Color(0xFFB07A4C),
        'R': Color(0xFFD9505C),
        'r': Color(0xFFA83444),
        'd': Color(0xFF6E2030),
        'K': Color(0xFF7A4A2E),
        'w': Color(0xFFF0D9A8),
      },
    );

/// Ustalar: çelik başlı, ahşap saplı çekiç.
PixelCanvas _hammer() => _icon(
      const [
        '............',
        '....WSSS....',
        '...WSSSSs...',
        '..WSSSSSSs..',
        '..SSSsHHss..',
        '...ss.HNs...',
        '.....HNn....',
        '....HNn.....',
        '...HNn......',
        '..HNn.......',
        '..Nn........',
        '............',
      ],
      const {
        'W': Color(0xFFF4F8FF),
        'S': Color(0xFFA9B7CB),
        's': Color(0xFF66758E),
        'H': Color(0xFFE0A868),
        'N': Color(0xFFB9783E),
        'n': Color(0xFF7C4A24),
      },
    );

/// Çanta: kapaklı, tokalı sırt çantası.

PixelCanvas _bag() => _icon(
      const [
        '............',
        '....dddd....',
        '...d....d...',
        '..HLLLLLLl..',
        '..HLLLLLLl..',
        '..LLLLLLLl..',
        '..ddlYYldd..',
        '..LLlYyllL..',
        '..LHHHHHlL..',
        '..LHLLLLlL..',
        '..dLlllldd..',
        '............',
      ],
      const {
        'H': Color(0xFF9FD9C0),
        'L': Color(0xFF5BB08E),
        'l': Color(0xFF3B8468),
        'd': Color(0xFF275C48),
        'Y': Color(0xFFFFD85A),
        'y': Color(0xFFC8881E),
      },
    );

/// Ayarlar: sekiz dişli, ortası delik çelik çark.
PixelCanvas _settings() => _icon(
      const [
        '............',
        '.....HS.....',
        '..HS.HS.SS..',
        '..HSHSSSSd..',
        '...HSSSSS...',
        '.HHSS..SSSS.',
        '.SSSS..SSdd.',
        '...SSSSSd...',
        '..SSSSSdSd..',
        '..Sd.Sd.dd..',
        '.....Sd.....',
        '............',
      ],
      const {
        'H': Color(0xFFF2F8FF),
        'S': Color(0xFFA9B9CE),
        'd': Color(0xFF66788F),
      },
    );

/// Tüccar tezgâhı: turuncu-krem tenteli, tekerlekli küçük tezgâh.
PixelCanvas _merchant() => _icon(
      const [
        '............',
        '..OOWWOOWW..',
        '.OOWWOOWWOO.',
        '.oowwoowwoo.',
        '..B......b..',
        '..B.GrRY.b..',
        '..BGGRRYYb..',
        '.TTTTTTTTTT.',
        '.TtTTtTTtTt.',
        '..tKKttKKt..',
        '...KK..KK...',
        '............',
      ],
      const {
        'O': Color(0xFFF58A34),
        'o': Color(0xFFC05E18),
        'W': Color(0xFFFFF8E8),
        'w': Color(0xFFDCC8A6),
        'B': Color(0xFFD8A46E),
        'b': Color(0xFF8C5B38),
        'G': Color(0xFF6FC45C),
        'R': Color(0xFFE8404E),
        'r': Color(0xFFFF9AA0),
        'Y': Color(0xFFFFD85A),
        'T': Color(0xFF58B0A4),
        't': Color(0xFF2F7A72),
        'K': Color(0xFF7A4A2E),
      },
    );

/// El kitabı: mavi kapaklı kitap, altın soru işareti.
PixelCanvas _guide() => _icon(
      const [
        '............',
        '..LBBBBBBB..',
        '.LBBYYYYBBb.',
        '.LBYYBBYYBb.',
        '.LBBBBBYYBb.',
        '.LBBBBYYBBb.',
        '.LBBBBYBBBb.',
        '.LBBBBBBBBb.',
        '.LBBBBYBBBb.',
        '.LWWWWWWWWb.',
        '..bbbbbbbb..',
        '............',
      ],
      const {
        'L': Color(0xFFA6CCFF),
        'B': Color(0xFF4A78C8),
        'b': Color(0xFF284A8C),
        'Y': Color(0xFFFFE06A),
        'W': Color(0xFFFFF8E8),
      },
    );

/// Rozet metalleri: parlak, ana, koyu.
const _bronze = (Color(0xFFFFC698), Color(0xFFCE7E48), Color(0xFF8A4A24));
const _silver = (Color(0xFFE8F0FA), Color(0xFF9AAAC0), Color(0xFF62728A));
const _goldBadge = (Color(0xFFFFF4B0), Color(0xFFFFC533), Color(0xFFC07A16));

/// Kurdeleli yuvarlak rozet, ortasında yıldız; seviyeyi metali anlatır.
PixelCanvas _badge((Color, Color, Color) metal) => _icon(
      const [
        '............',
        '....HHMM....',
        '..HHMMMMDD..',
        '..HMMWWMMD..',
        '.HMWWWWWWMD.',
        '.HMMWWWWMMD.',
        '.MMMWWWWMMD.',
        '..MMWMMWMD..',
        '..RDMMMDDR..',
        '..RRRDDrRr..',
        '..RR....rr..',
        '............',
      ],
      {
        'H': metal.$1,
        'M': metal.$2,
        'D': metal.$3,
        'W': const Color(0xFFFFFBEE),
        'R': const Color(0xFFE8505E),
        'r': const Color(0xFFA82A3E),
      },
    );

/// Odun: önden görünen üç kütük; açık kesitte yıl halkası, çevresi kabuk.
PixelCanvas _wood() => _icon(
      const [
        '............',
        '....lbb.....',
        '...lHHCb....',
        '...bHcCd....',
        '...bCCCd....',
        '..lbdddbb...',
        '.lHHCdlHHCb.',
        '.bHcCdbHcCd.',
        '.bCCCdbCCCd.',
        '..ddd..ddd..',
        '............',
        '............',
      ],
      const {
        'H': Color(0xFFFBE2B0),
        'C': Color(0xFFE6B878),
        'c': Color(0xFFA8683A),
        'l': Color(0xFFA06A40),
        'b': Color(0xFF7E4C2C),
        'd': Color(0xFF5A3420),
      },
    );

/// Marangoz: testere, ağzı altta dişli; ucunda kıvrık sap.
PixelCanvas _carpenter() => _icon(
      const [
        '............',
        '.......bbb..',
        '......bBBbb.',
        '....WWbB.Bb.',
        '..WWSSbB.Bb.',
        '.WSSSSbBBbd.',
        '.SSSSSSbbd..',
        '.S.S.S.S....',
        '............',
        '.HHHHHHHHH..',
        '.CcCCCcCCC..',
        '............',
      ],
      const {
        'W': Color(0xFFF4FAFF),
        'S': Color(0xFFB4C2D2),
        'b': Color(0xFFC4703A),
        'B': Color(0xFFE8A468),
        'd': Color(0xFF8A4A26),
        'H': Color(0xFFF2D09A),
        'C': Color(0xFFDDA868),
        'c': Color(0xFFB47A42),
      },
    );

const _toolPal = {
  'W': Color(0xFFF4FAFF),
  'S': Color(0xFFC2CEDC),
  's': Color(0xFF8A9AAE),
  'R': Color(0xFFD9484A),
  'L': Color(0xFFE8B070),
  'w': Color(0xFFC4824A),
  'b': Color(0xFF8E5830),
};

/// Balta: sola bakan geniş ağız, kırmızı kuşaklı sap.
PixelCanvas _axe() => _icon(const [
      '............',
      '...WS.......',
      '..WSSs.Lw...',
      '.WSSSSsww...',
      '.WSSSSRRb...',
      '.WSSssLw....',
      '..WS..Lw....',
      '.....Lwb....',
      '.....Lw.....',
      '....Lwb.....',
      '....wb......',
      '............',
    ], _toolPal);

/// Kazma: iki ucu sivri kavisli demir, çapraz sap.
PixelCanvas _pickaxe() => _icon(const [
      '............',
      '...WWWSS....',
      '..WS..SSSs..',
      '........RSs.',
      '.......LwRS.',
      '......Lwb.S.',
      '.....Lwb..S.',
      '....Lwb...s.',
      '...Lwb......',
      '..Lwb.......',
      '..wb........',
      '............',
    ], _toolPal);

/// Temizlik: çalı süpürgesi ve havalanan üç yaprak kırıntısı.
PixelCanvas _clear() => _icon(
      const [
        '............',
        '.........Lw.',
        '........Lw..',
        '.g.....Lw...',
        '......Lw....',
        '....RRw..g..',
        '...YRRR.....',
        '..YyYyR.....',
        '.YyYyYy...g.',
        '.yYyYyd.....',
        '..dydd......',
        '............',
      ],
      const {
        'L': Color(0xFFE8B070),
        'w': Color(0xFFC4824A),
        'R': Color(0xFFD9484A),
        'Y': Color(0xFFF8D878),
        'y': Color(0xFFDCA644),
        'd': Color(0xFFA87428),
        'g': Color(0xFF6CC544),
      },
    );
