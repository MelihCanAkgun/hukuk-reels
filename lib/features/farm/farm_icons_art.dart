// Ürün ve çiftlik arayüz simgeleri (12×12).
// Saydam zemin, koyu 1px dış çizgi (0xFF2E2018), üstten-soldan ışık,
// 1px parlama ve 3-4 tonlu gölgeleme. Arayüz simgeleri her zaman tam renklidir.

import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import '../garden/garden_px.dart';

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
PixelCanvas paintGoodIcon(String good) => switch (good) {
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
      _ => _unknownCrate(),
    };

/// Arayüz simgeleri: 'barn' (ambar), 'orders' (sipariş panosu), 'water'
/// (sulama damlası), 'seed' (tohum kesesi), 'sickle' (orak/hasat),
/// 'clock' (saat), 'lock' (kilit), 'heart' (aşk puanı), 'coin' (altın).
PixelCanvas paintFarmUiIcon(String id) => switch (id) {
      'barn' => _barn(),
      'orders' => _orders(),
      'water' => _water(),
      'seed' => _seed(),
      'sickle' => _sickle(),
      'clock' => _clock(),
      'lock' => _lock(),
      'heart' => _heart(),
      'coin' => _coin(),
      _ => _unknownCrate(),
    };

// ============================================================================
// ÜRÜNLER (14 adet + bilinmeyen soru işaretli kasa)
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
// ARAYÜZ SİMGELERİ (9 adet)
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
