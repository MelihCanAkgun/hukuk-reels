// Aşk Bahçesi temizlenebilir engelleri, inşaat iskelesi, toplama baloncukları
// ve minik usta kulübesi piksel çizimleri.
//
// Herkese açık API: [kObstacleKinds], [kObstacleVariants], [paintObstacle],
// [paintScaffold], [paintCollectBubble], [paintBuilderHut].

import 'dart:math';
import 'dart:ui';

import '../../core/utils/pixel_canvas.dart';
import 'garden_px.dart';
import 'garden_time.dart';

/// Temizlenebilir bahçe engelleri (w, h = sprite; fw, fh = zemin ayak izi;
/// ayak noktası alt ortada).
const Map<String, ({int w, int h, int fw, int fh})> kObstacleKinds = {
  'weeds': (w: 14, h: 10, fw: 12, fh: 5),
  'stones': (w: 14, h: 9, fw: 12, fh: 5),
  'branch': (w: 20, h: 8, fw: 16, fh: 4),
  'molehill': (w: 12, h: 8, fw: 10, fh: 4),
  'mushroomRing': (w: 16, h: 8, fw: 14, fh: 5),
};

/// Her engel türünün farklı çeşitleme sayısı.
const int kObstacleVariants = 3;

// ── Ortak palet (garden_decor_shop.dart ile uyumlu) ──

const _k = Color(0xFF2E2018);

const _woodDp = Color(0xFF4A2E1A);
const _woodDk = Color(0xFF6B4226);
const _wood = Color(0xFF946238);
const _woodLt = Color(0xFFC08A56);
const _woodHi = Color(0xFFE0B07C);

const _barkDp = Color(0xFF422515);
const _barkDk = Color(0xFF5D3720);
const _bark = Color(0xFF7D4E30);
const _barkLt = Color(0xFFA36D46);
const _cutLt = Color(0xFFE2BE86);

const _soilDp = Color(0xFF3A2114);
const _soilDk = Color(0xFF54321E);
const _soil = Color(0xFF73482C);
const _soilLt = Color(0xFF94603D);
const _soilHi = Color(0xFFB27B52);

const _stoneDp = Color(0xFF52565E);
const _stoneDk = Color(0xFF6E737C);
const _stone = Color(0xFF989EA6);
const _stoneLt = Color(0xFFC2C8D0);
const _stoneHi = Color(0xFFE2E6EC);

const _white = Color(0xFFFFFFFF);
const _snow = Color(0xFFF2F7FD);
const _snowSh = Color(0xFFC3D3EA);
const _cream = Color(0xFFF4E8CC);
const _creamDk = Color(0xFFD4C29E);
const _bubSh = Color(0xFFDCE2EC);

const _greenDp = Color(0xFF225220);
const _greenDk = Color(0xFF2F6E2A);
const _green = Color(0xFF4FA040);
const _greenLt = Color(0xFF7EC85A);
const _greenHi = Color(0xFFA6E076);

const _dryDk = Color(0xFF5A4C24);
const _dry = Color(0xFF887236);
const _dryLt = Color(0xFFB4984C);

const _leafO = Color(0xFFD9822B);
const _leafR = Color(0xFFB8432A);
const _leafY = Color(0xFFE8B83A);

const _dandY = Color(0xFFF6CA2A);
const _dandHi = Color(0xFFFFF08A);

const _red = Color(0xFFD9364A);
const _redDk = Color(0xFF9E1F2E);
const _redLt = Color(0xFFFF7A88);
const _pink = Color(0xFFF28AB0);

const _hatY = Color(0xFFF6C628);
const _hatHi = Color(0xFFFFE878);
const _hatDk = Color(0xFFCC9216);
const _hatDp = Color(0xFF9A680E);

const _ironDk = Color(0xFF3E424C);
const _iron = Color(0xFF646A76);
const _ironLt = Color(0xFF9EA6B4);

const _glow = Color(0xFFFFD86A);
const _glowHot = Color(0xFFFFF2B0);

const _honeyHi = Color(0xFFFFE878);
const _honey = Color(0xFFF2B22C);
const _honeyDk = Color(0xFFC47816);
const _honeyDp = Color(0xFF8A4C0C);

const _goldHi = Color(0xFFFFF6B0);
const _gold = Color(0xFFFFD238);
const _goldDk = Color(0xFFD4921A);
const _goldDp = Color(0xFF9A620C);

const _heartHi = Color(0xFFFFC0D8);
const _heart = Color(0xFFF26498);
const _heartDk = Color(0xFFC43A6C);

bool _is(GardenTime t, GardenSeason s) => t.season == s;

int _mod(int n, int m) => ((n % m) + m) % m;

/// [kind] engelinin [variant] çeşitlemesi; tam w×h, ayak alt ortada.
PixelCanvas paintObstacle(String kind, int variant, GardenTime t) {
  final spec = kObstacleKinds[kind]!;
  final v = _mod(variant, kObstacleVariants);
  final px = GPx.size(spec.w, spec.h, t.soft);
  switch (kind) {
    case 'weeds':
      _weeds(px, v, t);
    case 'stones':
      _stones(px, v, t);
    case 'branch':
      _branch(px, v, t);
    case 'molehill':
      _molehill(px, v, t);
    case 'mushroomRing':
      _mushroomRing(px, v, t);
    default:
      throw ArgumentError.value(kind, 'kind', 'Bilinmeyen engel türü');
  }
  px.outline(_k);
  return px.c;
}

/// Yükseltilen bir yapının önüne çizilen ahşap inşaat iskelesi; tam [w]×[h].
/// Arka plandaki yapı görünür kalsın diye büyük ölçüde saydamdır.
/// [frame] 0..3 çekiç ve toz bulutu animasyonu verir.
PixelCanvas paintScaffold(int w, int h, int frame) {
  final px = GPx.size(w, h);
  final f = _mod(frame, 4);

  final narrow = w < 14;
  final wide = w >= 28;
  final tall = h >= 28;
  final poleW = narrow ? 1 : (w >= 34 && h >= 18 ? 3 : 2);
  final plankH = (w < 12 || h < 12) ? 1 : (h >= 28 ? 3 : 2);

  // Dikey direk konumları (2 ya da 3 direk).
  final padX = narrow ? 1 : (w >= 36 ? 3 : 2);
  final leftX = padX;
  final rightX = w - padX - poleW;
  final poles = wide ? [leftX, (w - poleW) ~/ 2, rightX] : [leftX, rightX];

  // Yatay kalas konumları.
  final List<int> planks = tall
      ? [(h * 0.34).round(), (h * 0.66).round()]
      : [(h * 0.42).round().clamp(2, h - 4).toInt()];

  // 1) Çapraz destekler (en arkada, kontrastlı ahşap kirişler).
  void brace(int x0, int y0, int x1, int y1) {
    if (w >= 32 && h >= 24) {
      px.line(x0, y0, x1, y1, _woodDp);
      px.line(x0, max(1, y0 - 1), x1, max(1, y1 - 1), _woodLt);
    } else {
      px.line(x0, y0, x1, y1, _woodDp);
    }
  }

  for (var i = 0; i < poles.length - 1; i++) {
    final ax = poles[i] + poleW;
    final bx = poles[i + 1] - 1;
    if (bx - ax < 2) continue;
    final lowTop = planks.last + plankH;
    final lowBot = h - 2;
    if (lowBot - lowTop >= 2) {
      if (i.isEven) {
        brace(ax, lowBot, bx, lowTop);
      } else {
        brace(ax, lowTop, bx, lowBot);
      }
    }
    if (planks.length > 1) {
      final upTop = planks.first + plankH;
      final upBot = planks.last - 1;
      if (upBot - upTop >= 3) {
        if (i.isEven) {
          brace(ax, upTop, bx, upBot);
        } else {
          brace(ax, upBot, bx, upTop);
        }
      }
    }
  }

  // 2) Dikey direkler.
  for (final x in poles) {
    final topY = narrow ? 1 : 2;
    final botY = h - 1;
    final len = botY - topY + 1;
    if (poleW == 1) {
      px.r(x, topY, 1, len, _woodDk);
      for (var y = topY; y < botY; y += 2) {
        px.p(x, y, _woodLt);
      }
      px.p(x, botY, _k);
    } else if (poleW == 2) {
      px.r(x, topY, 1, len, _woodLt);
      px.r(x + 1, topY, 1, len, _k);
      for (var y = topY + 2; y < botY; y += 3) {
        px.p(x, y, _wood);
      }
      px.r(x, topY - 1, 2, 1, _k);
      px.r(x, botY, 2, 1, _k);
    } else {
      px.r(x, topY, 1, len, _woodLt);
      px.r(x + 1, topY, 1, len, _wood);
      px.r(x + 2, topY, 1, len, _k);
      for (var y = topY + 3; y < botY; y += 4) {
        px.p(x + 1, y, _woodDk);
      }
      px.r(x, topY - 1, 3, 1, _k);
      px.r(x, botY, 3, 1, _k);
    }
  }

  // 3) Yatay kalaslar ve halat düğümleri.
  final plankX0 = max(0, leftX - 1);
  final plankX1 = min(w - 1, rightX + poleW);
  final plankW = plankX1 - plankX0 + 1;
  for (final py in planks) {
    if (plankH == 1) {
      px.r(plankX0, py, plankW, 1, _woodHi);
      px.p(plankX0, py, _k);
      px.p(plankX1, py, _k);
    } else if (plankH == 2) {
      px.r(plankX0, py, plankW, 1, _woodLt);
      px.r(plankX0, py + 1, plankW, 1, _k);
      for (var x = plankX0 + 3; x < plankX1; x += 5) {
        px.p(x, py, _wood);
      }
      px.p(plankX0, py, _k);
      px.p(plankX1, py, _k);
    } else {
      px.r(plankX0, py, plankW, 1, _woodHi);
      px.r(plankX0, py + 1, plankW, 1, _wood);
      px.r(plankX0, py + 2, plankW, 1, _k);
      for (var x = plankX0 + 4; x < plankX1 - 1; x += 6) {
        px.p(x, py + 1, _woodDk);
      }
      px.r(plankX0, py, 1, 3, _k);
      px.r(plankX1, py, 1, 3, _k);
    }
    // Halat bağları.
    for (final x in poles) {
      if (poleW == 1) {
        px.p(x, py, _k);
      } else {
        px.p(x, py, _cream);
        px.p(x + 1, py, _k);
      }
    }
  }

  // 4) Zemin gereçleri ve animasyonlu detay (frame 0..3).
  if (narrow) {
    // Küçük iskele: alt şerit ikaz + kalas üstünde animasyonlu çekiç/toz.
    final sx = leftX + 1;
    final sw = max(2, rightX - sx);
    for (var i = 0; i < sw; i++) {
      px.p(sx + i, h - 2, i.isEven ? _hatY : _k);
    }
    final hx = w ~/ 2;
    final hy = planks.first - 1;
    if (hy >= 1) {
      switch (f) {
        case 0:
          px.p(hx, hy, _woodDk);
          px.r(hx - 1, hy - 1, 2, 1, _ironLt);
        case 1:
          px.p(hx, hy, _woodDk);
          px.p(hx + 1, hy - 1, _ironLt);
          px.p(hx + 1, hy, _k);
        case 2:
          px.p(hx, hy, _woodDk);
          px.p(hx + 1, hy, _ironLt);
          px.p(hx - 1, hy, _white);
        default:
          px.p(hx, hy, _woodDk);
          px.p(hx, hy - 1, _ironLt);
          px.p(hx - 1, hy - 1, _white);
      }
    }
  } else if (!wide) {
    // Orta iskele (ör. 24×12): solda sarı-siyah şeritli tabela, sağda kova +
    // animasyonlu çekiç ve toz bulutu.
    _paintHazardSign(px, leftX + poleW + 1, h - 4, compact: true);
    _paintBucketAndHammer(px, rightX - 8, h - 1, f, compact: true);
    // Üst kalasta ufak toz kıvılcımı.
    if (f == 2) {
      px.p(w ~/ 2, planks.first - 1, _white);
    } else if (f == 3) {
      px.p(w ~/ 2 + 1, max(0, planks.first - 2), _snow);
    }
  } else {
    // Büyük iskele (ör. 46×42, 60×60): sol bölmede sarı-siyah ikaz tabelası,
    // sağ bölmede kova + salınan çekiç + toz bulutu, üst kalasta yedek tahta
    // ve süzülen toz.
    final signX =
        leftX + poleW + max<int>(1, (poles[1] - (leftX + poleW) - 8) ~/ 2);
    _paintHazardSign(px, signX, h - 7, compact: false);

    final toolX =
        poles[1] + poleW + max<int>(1, (rightX - (poles[1] + poleW) - 10) ~/ 2);
    _paintBucketAndHammer(px, toolX, h - 1, f, compact: false);

    // Üst kalasta küçük tahta destesi ve animasyonlu toz bulutu.
    final topPlank = planks.first;
    if (topPlank >= 4) {
      final stackX = leftX + poleW + 2;
      px.r(stackX, topPlank - 2, 5, 1, _woodHi);
      px.r(stackX, topPlank - 1, 6, 1, _woodDk);
      px.p(stackX - 1, topPlank - 1, _k);
      px.p(stackX + 6, topPlank - 1, _k);

      final puffX = poles[1] + poleW + 3;
      switch (f) {
        case 0:
          px.r(puffX, topPlank - 1, 2, 1, _cream);
        case 1:
          px.r(puffX, topPlank - 2, 2, 1, _white);
          px.p(puffX + 1, topPlank - 1, _cream);
        case 2:
          px.r(puffX + 1, topPlank - 3, 2, 2, _white);
          px.p(puffX, topPlank - 2, _snowSh);
        default:
          px.p(puffX + 2, max(0, topPlank - 4), _white);
          px.p(puffX + 1, topPlank - 3, _snowSh);
      }
    }
  }

  return px.c;
}

void _paintHazardSign(GPx px, int x, int y, {required bool compact}) {
  if (compact) {
    // 6×4 kompakt sarı-siyah çapraz şeritli bariyer tabelası (y..y+3).
    for (var dy = 0; dy < 2; dy++) {
      for (var dx = 0; dx < 6; dx++) {
        final yellow = ((dx + dy) ~/ 2).isEven;
        px.p(x + dx, y + dy, yellow ? _hatY : _k);
      }
    }
    px.r(x, y + 2, 6, 1, _k);
    px.p(x + 1, y + 3, _woodDk);
    px.p(x + 4, y + 3, _woodDk);
    return;
  }
  // 8×7 tam sarı-siyah çapraz şeritli ikaz tabelası (y..y+6).
  px.r(x, y, 8, 5, _k);
  for (var dy = 0; dy < 3; dy++) {
    for (var dx = 0; dx < 6; dx++) {
      final stripe = ((dx + dy) ~/ 2).isEven;
      px.p(x + 1 + dx, y + 1 + dy, stripe ? _hatY : _k);
    }
  }
  px.p(x + 1, y + 1, _hatHi);
  // Ahşap ayaklar.
  px.r(x + 1, y + 5, 1, 2, _woodDk);
  px.r(x + 6, y + 5, 1, 2, _woodDk);
  px.p(x + 2, y + 6, _k);
  px.p(x + 5, y + 6, _k);
}

void _paintBucketAndHammer(
  GPx px,
  int x,
  int groundY,
  int f, {
  required bool compact,
}) {
  if (compact) {
    // Kompakt metal kova (x..x+3, groundY-2..groundY) + salınan çekiç.
    px.r(x, groundY - 2, 4, 1, _ironLt);
    px.p(x + 3, groundY - 2, _k);
    px.r(x, groundY - 1, 3, 2, _iron);
    px.p(x, groundY - 1, _ironLt);
    px.r(x + 3, groundY - 1, 1, 2, _k);
    px.r(x, groundY, 4, 1, _k);

    final hx = x + 5;
    switch (f) {
      case 0:
        px.r(hx, groundY - 2, 1, 3, _woodLt);
        px.r(hx - 1, groundY - 3, 3, 1, _ironLt);
        px.p(hx + 1, groundY - 3, _k);
      case 1:
        px.p(hx, groundY, _k);
        px.p(hx, groundY - 1, _woodLt);
        px.p(hx + 1, groundY - 2, _woodLt);
        px.r(hx + 1, groundY - 3, 2, 1, _ironLt);
      case 2:
        px.r(hx, groundY - 1, 2, 1, _woodLt);
        px.r(hx + 2, groundY - 1, 1, 2, _ironLt);
        px.p(hx + 2, groundY - 2, _glow);
      default:
        px.r(hx, groundY - 2, 1, 2, _woodLt);
        px.r(hx, groundY - 3, 2, 1, _ironLt);
        px.p(hx + 2, groundY - 2, _white);
    }
    return;
  }

  // Metal kova (x..x+4, groundY-4..groundY).
  px.r(x, groundY - 4, 5, 5, _k);
  px.r(x + 1, groundY - 3, 3, 3, _iron);
  px.r(x + 1, groundY - 3, 1, 3, _ironLt);
  px.p(x + 3, groundY - 1, _ironDk);
  px.r(x + 1, groundY - 4, 3, 1, _ironLt);
  // Kova kulpu.
  px.p(x + 1, groundY - 5, _k);
  px.p(x + 2, groundY - 5, _ironLt);
  px.p(x + 3, groundY - 5, _k);

  // Salınan çekiç + toz bulutu (x+6..x+10).
  final hx = x + 6;
  switch (f) {
    case 0:
      // Çekiç yukarıda.
      px.r(hx, groundY - 4, 1, 5, _woodLt);
      px.r(hx + 1, groundY - 4, 1, 5, _k);
      px.r(hx - 1, groundY - 6, 4, 2, _k);
      px.r(hx - 1, groundY - 5, 3, 1, _ironLt);
    case 1:
      // İnişte (sürekli sap + baş).
      px.p(hx, groundY, _k);
      px.p(hx, groundY - 1, _woodLt);
      px.p(hx + 1, groundY - 1, _k);
      px.p(hx + 1, groundY - 2, _woodLt);
      px.p(hx + 2, groundY - 2, _k);
      px.p(hx + 2, groundY - 3, _woodLt);
      px.r(hx + 1, groundY - 5, 3, 2, _k);
      px.r(hx + 2, groundY - 4, 2, 1, _ironLt);
    case 2:
      // Vuruş anı + kıvılcım ve toz.
      px.r(hx, groundY - 1, 3, 1, _woodLt);
      px.r(hx, groundY, 3, 1, _k);
      px.r(hx + 3, groundY - 2, 2, 3, _k);
      px.r(hx + 3, groundY - 1, 1, 2, _ironLt);
      px.p(hx + 4, groundY - 3, _glow);
      px.p(hx + 2, groundY - 3, _cream);
      px.p(hx + 5, groundY - 2, _white);
    default:
      // Geri sekiş + yükselen toz bulutu.
      px.r(hx, groundY - 3, 1, 4, _woodLt);
      px.r(hx + 1, groundY - 3, 1, 4, _k);
      px.r(hx, groundY - 5, 3, 2, _k);
      px.r(hx, groundY - 4, 2, 1, _ironLt);
      px.r(hx + 3, groundY - 4, 2, 2, _white);
      px.p(hx + 4, groundY - 3, _snowSh);
      px.p(hx + 2, groundY - 5, _cream);
  }
}

/// 13×15 toplama baloncuğu: beyaz yuvarlak konuşma balonu + alt ortada kuyruk
/// + [res] ('honey', 'fruit', 'gold', 'heart') simgesi. [frame] 0..1 parlama.
PixelCanvas paintCollectBubble(String res, int frame) {
  final px = GPx.size(13, 15);
  final f = _mod(frame, 2);

  // Beyaz yuvarlak baloncuk (dış hat x=0..12, y=0..14 olacak).
  px.r(3, 1, 7, 1, _white);
  px.r(2, 2, 9, 1, _white);
  px.r(1, 3, 11, 7, _white);
  px.r(2, 10, 9, 1, _white);
  px.r(3, 11, 7, 1, _bubSh);
  // Alt iç gölge.
  px.p(2, 10, _bubSh);
  px.p(10, 10, _bubSh);
  px.r(11, 7, 1, 3, _bubSh);
  // Alt ortada kuyruk.
  px.r(5, 12, 3, 1, _white);
  px.p(7, 12, _bubSh);
  px.p(6, 13, _bubSh);

  switch (res) {
    case 'honey':
      _iconHoney(px, f);
    case 'fruit':
      _iconFruit(px, f);
    case 'gold':
      _iconGold(px, f);
    case 'heart':
      _iconHeart(px, f);
    default:
      px.r(5, 5, 3, 3, _gold);
  }

  px.outline(_k);
  return px.c;
}

void _iconHoney(GPx px, int f) {
  // Ahşap kapak ve kavanoz boynu.
  px.r(5, 2, 3, 1, _woodLt);
  px.p(7, 2, _wood);
  px.r(4, 3, 5, 1, _woodDk);
  px.r(5, 3, 2, 1, _woodLt);
  px.r(5, 4, 3, 1, _honeyDp);
  px.p(6, 4, _honey);
  px.p(7, 4, _honeyHi);
  // Dolgun bal kavanozu gövdesi.
  px.r(4, 5, 5, 1, _honey);
  px.p(4, 5, _honeyDk);
  px.p(8, 5, _honeyDk);
  px.r(3, 6, 7, 2, _honey);
  px.r(3, 6, 1, 2, _honeyDk);
  px.r(8, 6, 1, 2, _honeyDk);
  px.r(9, 6, 1, 2, _honeyDp);
  px.r(4, 8, 5, 1, _honeyDk);
  px.r(5, 9, 3, 1, _honeyDp);
  // Parlaklık (frame 0..1 kayar).
  if (f == 0) {
    px.p(5, 5, _honeyHi);
    px.p(4, 6, _white);
    px.p(4, 7, _honeyHi);
  } else {
    px.p(5, 5, _white);
    px.p(5, 6, _honeyHi);
    px.p(4, 7, _white);
    px.p(7, 6, _honeyHi);
  }
}

void _iconFruit(GPx px, int f) {
  // Sap ve yeşil yaprak.
  px.p(6, 2, _woodDk);
  px.p(6, 3, _wood);
  px.p(7, 2, _greenLt);
  px.p(8, 2, _green);
  px.p(7, 3, _greenDk);
  // Kırmızı elma.
  px.r(4, 4, 2, 1, _red);
  px.r(7, 4, 2, 1, _red);
  px.p(6, 4, _redDk);
  px.r(3, 5, 7, 3, _red);
  px.r(9, 5, 1, 3, _redDk);
  px.p(8, 7, _redDk);
  px.r(4, 8, 5, 1, _red);
  px.r(7, 8, 2, 1, _redDk);
  px.r(5, 9, 3, 1, _redDk);
  // Parlama (frame 0..1).
  if (f == 0) {
    px.p(4, 5, _white);
    px.p(4, 6, _redLt);
  } else {
    px.p(4, 5, _redLt);
    px.p(5, 5, _white);
    px.p(4, 6, _white);
  }
}

void _iconGold(GPx px, int f) {
  // Yuvarlak altın sikke.
  px.r(5, 3, 3, 1, _goldDk);
  px.r(4, 4, 5, 1, _gold);
  px.p(4, 4, _goldDk);
  px.p(8, 4, _goldDk);
  px.r(3, 5, 7, 3, _gold);
  px.r(3, 5, 1, 3, _goldDk);
  px.r(9, 5, 1, 3, _goldDp);
  px.r(4, 8, 5, 1, _goldDk);
  px.p(8, 8, _goldDp);
  px.r(5, 9, 3, 1, _goldDp);
  // Ortadaki kabartma çizgi.
  px.r(6, 5, 1, 3, _goldDk);
  // Kayan parlama (frame 0..1).
  if (f == 0) {
    px.p(5, 4, _white);
    px.p(4, 5, _white);
    px.p(5, 5, _goldHi);
    px.p(5, 6, _goldHi);
  } else {
    px.p(7, 4, _white);
    px.p(6, 5, _white);
    px.p(5, 6, _goldHi);
    px.p(7, 6, _goldHi);
    px.p(7, 7, _white);
  }
}

void _iconHeart(GPx px, int f) {
  // Dolgun pembe kalp (y=4..9 — balon içinde optik olarak ortalı).
  px.r(4, 4, 2, 1, _heart);
  px.r(7, 4, 2, 1, _heart);
  px.r(3, 5, 7, 2, _heart);
  px.p(6, 5, _heartDk);
  px.r(9, 5, 1, 2, _heartDk);
  px.r(4, 7, 5, 1, _heart);
  px.p(8, 7, _heartDk);
  px.r(5, 8, 3, 1, _heart);
  px.p(7, 8, _heartDk);
  px.p(6, 9, _heartDk);
  // Parlama (frame 0..1).
  if (f == 0) {
    px.p(4, 5, _white);
    px.p(5, 5, _heartHi);
    px.p(4, 6, _heartHi);
  } else {
    px.p(4, 5, _heartHi);
    px.p(4, 6, _white);
    px.p(8, 5, _white);
    px.p(5, 5, _heartHi);
  }
}

/// 18×20 minik ahşap usta kulübesi / alet tezgahı; tepesinde sarı baret
/// (mevsime duyarlı, akşam/gece penceresi yanar).
PixelCanvas paintBuilderHut(GardenTime t) {
  final px = GPx.size(18, 20, t.soft);

  // Zemin tabanı.
  px.r(2, 18, 14, 1, _stoneDk);
  px.r(3, 18, 12, 1, _woodDp);

  // Ahşap kulübe gövdesi (x=3..14, y=10..17).
  px.r(3, 10, 12, 8, _wood);
  px.r(3, 10, 1, 8, _woodLt);
  px.r(14, 10, 1, 8, _woodDk);
  for (final y in [11, 14, 16]) {
    px.r(4, y, 10, 1, _woodLt);
  }
  for (final y in [12, 15, 17]) {
    px.r(4, y, 10, 1, _woodDk);
  }

  // Küçük ahşap kapı (sol: x=4..7, y=12..17).
  px.r(4, 12, 4, 6, _bark);
  px.r(4, 12, 1, 6, _barkLt);
  px.r(7, 12, 1, 6, _barkDp);
  px.r(4, 11, 4, 1, _woodDp);
  px.p(6, 15, _hatY);

  // Pencere (sağ: x=10..12, y=11..13) — karanlıkta yanar.
  px.r(9, 14, 5, 1, _woodDp);
  if (t.dark) {
    px.lit(10, 11, 3, 3, _glow);
    px.lit(10, 11, 2, 2, _glowHot);
  } else {
    px.r(10, 11, 3, 3, const Color(0xFF4B84B8));
    px.p(10, 11, const Color(0xFFA2D8F6));
    px.r(10, 13, 3, 1, const Color(0xFF356290));
  }

  // Ön sağda kırmızı alet kutusu + solda dayalı çekiç.
  px.r(10, 16, 5, 3, _red);
  px.r(10, 16, 5, 1, _redLt);
  px.r(10, 18, 5, 1, _redDk);
  px.p(12, 17, _hatY);
  px.p(11, 15, _ironDk);
  px.p(12, 15, _ironLt);
  px.p(13, 15, _ironDk);

  px.r(2, 16, 1, 3, _woodLt);
  px.p(1, 15, _ironLt);
  px.p(2, 15, _iron);

  // Sedir kiremit çatı (y=6..9) + baret altı gölge ayırıcı.
  const roof = Color(0xFF9C5E3A);
  const roofLt = Color(0xFFC28254);
  const roofDk = Color(0xFF6E3C22);
  px.r(4, 6, 10, 1, _k);
  px.r(3, 7, 12, 1, roof);
  px.r(3, 7, 4, 1, roofLt);
  px.r(2, 8, 14, 1, roof);
  px.r(12, 8, 4, 1, roofDk);
  px.r(1, 9, 16, 1, roofDk);

  // Tepede sarı inşaat bareti (y=1..5).
  px.r(7, 1, 4, 1, _hatHi);
  px.p(10, 1, _hatY);
  px.r(6, 2, 6, 1, _hatY);
  px.r(6, 2, 2, 1, _hatHi);
  px.p(11, 2, _hatDk);
  px.r(5, 3, 8, 2, _hatY);
  px.r(5, 3, 2, 1, _hatHi);
  px.p(8, 3, _hatHi);
  px.p(9, 3, _hatDk);
  px.r(11, 3, 2, 2, _hatDk);
  px.p(12, 4, _hatDp);
  // Geniş baret siperliği (y=5, solda belirgin vizör).
  px.r(2, 5, 13, 1, _hatY);
  px.r(2, 5, 4, 1, _hatHi);
  px.r(12, 5, 2, 1, _hatDk);
  px.p(14, 5, _hatDp);

  // Mevsim dokunuşları.
  if (t.winter) {
    // Barette ve çatı saçaklarında kar örtüsü (sarı baret açıkça seçilir).
    px.r(7, 1, 4, 1, _snow);
    px.p(8, 1, _white);
    px.p(6, 2, _snow);
    px.r(2, 8, 4, 1, _snow);
    px.r(12, 8, 4, 1, _snow);
    px.r(3, 7, 3, 1, _white);
    px.r(12, 7, 3, 1, _snowSh);
    px.r(1, 18, 3, 1, _snow);
    px.r(15, 18, 2, 1, _snow);
    px.p(11, 16, _snow);
    if (t.christmas) {
      // Kapı üstünde yılbaşı çelengi.
      px.r(5, 10, 3, 1, _greenDk);
      px.p(6, 10, _red);
      px.p(6, 11, _green);
    }
  } else if (_is(t, GardenSeason.autumn)) {
    px.p(2, 8, _leafO);
    px.p(14, 7, _leafR);
    px.p(15, 8, _leafY);
    px.p(1, 18, _leafO);
    px.p(9, 18, _leafR);
    px.p(15, 18, _leafY);
  } else if (_is(t, GardenSeason.spring)) {
    px.p(1, 18, _green);
    px.p(1, 17, _pink);
    px.p(15, 18, _greenLt);
    px.p(16, 17, _dandY);
    px.p(16, 18, _green);
  } else {
    px.p(1, 18, _greenDk);
    px.p(15, 18, _green);
    px.p(16, 18, _greenLt);
  }

  px.outline(_k);
  return px.c;
}

// ── Engel çizimleri ──

void _weeds(GPx px, int v, GardenTime t) {
  final (dk, md, lt) = switch (t.season) {
    GardenSeason.spring => (_greenDk, _green, _greenHi),
    GardenSeason.summer => (_greenDp, const Color(0xFF3E8C34), _greenLt),
    GardenSeason.autumn => (_dryDk, _dry, _dryLt),
    GardenSeason.winter => (
        const Color(0xFF4A402A),
        const Color(0xFF6C5F42),
        const Color(0xFF8C7E5E),
      ),
  };

  void dandelion(int cx, int cy, {bool puff = false}) {
    if (t.winter) {
      px.p(cx, cy, _white);
      px.p(cx - 1, cy + 1, _snowSh);
      px.p(cx, cy + 1, _dry);
      return;
    }
    if (_is(t, GardenSeason.autumn)) {
      px.p(cx, cy, _dryLt);
      px.p(cx - 1, cy + 1, _leafY);
      px.p(cx, cy + 1, _dry);
      px.p(cx + 1, cy + 1, _leafO);
      return;
    }
    if (puff) {
      px.p(cx, cy, _white);
      px.p(cx - 1, cy + 1, _snow);
      px.p(cx, cy + 1, _white);
      px.p(cx + 1, cy + 1, _snowSh);
      return;
    }
    px.p(cx, cy, _dandHi);
    px.p(cx - 1, cy + 1, _dandY);
    px.p(cx, cy + 1, _leafO);
    px.p(cx + 1, cy + 1, _dandY);
    px.p(cx - 1, cy, _dandY);
  }

  if (v == 0) {
    // Dağınık geniş öbek + sağ-ortada karahindiba.
    px.r(3, 8, 8, 1, dk);
    px.p(5, 8, _soilDk);
    px.p(9, 8, _soilDk);
    px.r(2, 7, 10, 1, md);
    // Sola ve yukarı dağılan otlar.
    for (final (x, y, c) in [
      (1, 5, lt),
      (2, 6, md),
      (3, 4, lt),
      (3, 5, md),
      (3, 6, dk),
      (4, 3, lt),
      (4, 5, md),
      (5, 4, lt),
      (5, 6, dk),
      (6, 4, md),
      (6, 5, lt),
      (6, 6, md),
      (7, 5, dk),
      (7, 6, md),
      (10, 6, md),
      (11, 5, lt),
      (11, 6, dk),
      (12, 6, lt),
    ]) {
      px.p(x, y, c);
    }
    // Karahindiba sapı ve çiçeği.
    px.p(8, 6, dk);
    px.p(8, 5, md);
    px.p(9, 4, lt);
    dandelion(9, 2);
    if (t.winter) {
      px.r(2, 7, 4, 1, _snow);
      px.r(7, 7, 4, 1, _snow);
      px.p(4, 6, _white);
      px.r(3, 8, 3, 1, _snowSh);
      px.r(8, 8, 3, 1, _snowSh);
      px.p(4, 3, _snow);
      px.p(11, 5, _white);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(3, 7, _leafO);
      px.p(6, 7, _leafR);
      px.p(7, 8, _leafO);
      px.p(11, 7, _leafY);
    }
  } else if (v == 1) {
    // Sol üstte yüksek karahindiba + sağda küçük tohum başı.
    px.r(2, 8, 9, 1, dk);
    px.p(4, 8, _soilDk);
    px.r(1, 7, 11, 1, md);
    for (final (x, y, c) in [
      (1, 6, lt),
      (2, 5, md),
      (5, 5, lt),
      (5, 6, dk),
      (6, 4, md),
      (6, 6, md),
      (7, 3, lt),
      (7, 4, md),
      (7, 5, dk),
      (8, 5, lt),
      (8, 6, md),
      (9, 4, lt),
      (9, 6, dk),
      (11, 6, md),
      (12, 5, lt),
    ]) {
      px.p(x, y, c);
    }
    // Sol uzun sap.
    px.p(4, 6, dk);
    px.p(4, 5, md);
    px.p(3, 4, md);
    px.p(3, 3, lt);
    dandelion(3, 1);
    // Sağda ikinci küçük baş (yazın beyaz üfürük).
    px.p(10, 6, dk);
    px.p(10, 5, lt);
    dandelion(10, 3, puff: _is(t, GardenSeason.summer));
    if (t.winter) {
      px.r(1, 7, 5, 1, _snow);
      px.r(7, 7, 4, 1, _snow);
      px.p(6, 6, _white);
      px.r(2, 8, 3, 1, _snowSh);
      px.r(8, 8, 3, 1, _snowSh);
      px.p(7, 3, _white);
      px.p(12, 5, _snow);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(2, 7, _leafR);
      px.p(6, 7, _leafY);
      px.p(8, 7, _leafO);
      px.p(11, 7, _leafR);
    }
  } else {
    // Alçak yayvan ayrık otu + ortada karahindiba + solda tomurcuk.
    px.r(1, 8, 11, 1, dk);
    px.p(6, 8, _soilDk);
    px.r(2, 7, 10, 1, md);
    px.p(12, 8, dk);
    for (final (x, y, c) in [
      (1, 7, lt),
      (2, 6, md),
      (3, 6, dk),
      (4, 5, lt),
      (4, 6, md),
      (5, 6, dk),
      (8, 5, lt),
      (8, 6, md),
      (9, 6, dk),
      (10, 4, lt),
      (10, 5, md),
      (11, 6, lt),
      (12, 7, md),
    ]) {
      px.p(x, y, c);
    }
    // Orta karahindiba.
    px.p(6, 6, dk);
    px.p(6, 5, md);
    px.p(6, 4, lt);
    px.p(7, 3, lt);
    dandelion(7, 1, puff: _is(t, GardenSeason.summer));
    // Solda ufak tomurcuk.
    px.p(3, 5, md);
    px.p(2, 4,
        t.winter ? _snow : (_is(t, GardenSeason.autumn) ? _leafO : _dandY));
    if (t.winter) {
      px.r(2, 7, 4, 1, _snow);
      px.r(8, 7, 4, 1, _snow);
      px.p(9, 6, _white);
      px.r(2, 8, 4, 1, _snowSh);
      px.r(8, 8, 3, 1, _snowSh);
      px.p(4, 5, _snow);
      px.p(10, 4, _white);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(4, 7, _leafY);
      px.p(6, 7, _leafO);
      px.p(9, 7, _leafR);
      px.p(11, 7, _leafO);
    }
  }
}

void _stones(GPx px, int v, GardenTime t) {
  if (v == 0) {
    // Sol-orta büyük kaya + sağ taş + ön sol çakıl.
    px.r(4, 2, 3, 1, _stoneLt);
    px.p(4, 2, _stoneHi);
    px.r(3, 3, 5, 1, _stone);
    px.r(3, 3, 2, 1, _stoneLt);
    px.p(7, 3, _stoneDk);
    px.r(2, 4, 7, 3, _stone);
    px.r(2, 4, 2, 2, _stoneLt);
    px.r(7, 4, 2, 3, _stoneDk);
    px.r(2, 7, 6, 1, _stoneDp);
    // Koyu yarık + sağdaki orta kaya.
    px.r(8, 4, 1, 3, _stoneDp);
    px.r(9, 4, 3, 1, _stoneLt);
    px.r(8, 5, 5, 2, _stone);
    px.r(11, 5, 2, 2, _stoneDk);
    px.r(8, 7, 4, 1, _stoneDp);
    // Ön sol çakıl.
    px.r(1, 6, 2, 1, _stoneLt);
    px.r(1, 7, 3, 1, _stoneDk);

    if (t.winter) {
      px.r(4, 2, 3, 1, _snow);
      px.p(4, 2, _white);
      px.r(3, 3, 4, 1, _snow);
      px.p(6, 3, _snowSh);
      px.r(9, 4, 3, 1, _snow);
      px.p(11, 4, _snowSh);
      px.p(1, 6, _snow);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(5, 2, _leafO);
      px.p(8, 5, _leafR);
      px.p(10, 4, _leafY);
      px.p(3, 7, _leafO);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(8, 6, _green);
      px.p(8, 5, _greenLt);
      px.p(2, 6, _green);
      px.p(3, 6, _pink);
    } else {
      px.p(8, 6, _greenDk);
      px.p(8, 5, _green);
      px.p(2, 7, _greenDk);
      px.p(12, 7, _green);
    }
  } else if (v == 1) {
    // Sağ-ortada sivri yüksek kaya + solda alçak kaya + önde çakıl.
    px.r(8, 1, 2, 1, _stoneLt);
    px.p(8, 1, _stoneHi);
    px.r(7, 2, 4, 1, _stone);
    px.r(7, 2, 2, 1, _stoneLt);
    px.r(6, 3, 6, 4, _stone);
    px.r(6, 3, 2, 2, _stoneLt);
    px.r(10, 3, 2, 4, _stoneDk);
    px.r(11, 5, 2, 2, _stoneDk);
    px.r(6, 7, 6, 1, _stoneDp);
    // Sol yassı kaya.
    px.r(2, 4, 4, 1, _stoneLt);
    px.p(2, 4, _stoneHi);
    px.r(1, 5, 5, 2, _stone);
    px.r(5, 5, 1, 2, _stoneDp);
    px.r(1, 7, 5, 1, _stoneDp);
    // Ön orta taş.
    px.r(5, 6, 2, 1, _stoneLt);
    px.r(5, 7, 3, 1, _stoneDk);

    if (t.winter) {
      px.r(8, 1, 2, 1, _white);
      px.r(7, 2, 4, 1, _snow);
      px.p(10, 2, _snowSh);
      px.r(2, 4, 4, 1, _snow);
      px.p(5, 4, _snowSh);
      px.p(5, 6, _white);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(3, 4, _leafY);
      px.p(6, 5, _leafO);
      px.p(11, 4, _leafR);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(5, 5, _greenLt);
      px.p(6, 5, _green);
      px.p(11, 7, _green);
      px.p(11, 6, _dandY);
    } else {
      px.p(5, 5, _green);
      px.p(6, 5, _greenDk);
      px.p(1, 7, _greenDk);
    }
  } else {
    // Dağınık 3'lü taş öbeği: ortada yüksek kaya, solda küçük taş, sağda çakıl.
    // Orta büyük kaya.
    px.r(5, 2, 3, 1, _stoneLt);
    px.p(5, 2, _stoneHi);
    px.r(4, 3, 5, 4, _stone);
    px.r(4, 3, 2, 2, _stoneLt);
    px.r(8, 3, 1, 4, _stoneDk);
    px.r(4, 7, 5, 1, _stoneDp);
    // Sol alçak taş (belirgin yarıkla ayrılır).
    px.r(1, 4, 3, 1, _stoneLt);
    px.p(1, 4, _stoneHi);
    px.r(1, 5, 3, 2, _stone);
    px.r(3, 5, 1, 2, _stoneDp);
    px.r(1, 7, 2, 1, _stoneDp);
    // Sağ sivri taş + ayrı küçük çakıl.
    px.r(9, 4, 3, 1, _stoneLt);
    px.r(9, 5, 4, 2, _stone);
    px.p(9, 5, _stoneDp);
    px.r(11, 5, 2, 2, _stoneDk);
    px.r(10, 7, 2, 1, _stoneDp);
    // Ön parlak küçük çakıl.
    px.r(6, 6, 2, 1, _stoneLt);

    if (t.winter) {
      px.r(5, 2, 3, 1, _white);
      px.r(4, 3, 4, 1, _snow);
      px.p(7, 3, _snowSh);
      px.r(1, 4, 3, 1, _snow);
      px.r(9, 4, 3, 1, _snow);
      px.p(11, 4, _snowSh);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(4, 4, _leafR);
      px.p(8, 5, _leafO);
      px.p(10, 4, _leafY);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(3, 6, _greenLt);
      px.p(9, 6, _green);
      px.p(4, 6, _pink);
    } else {
      px.p(3, 6, _greenDk);
      px.p(9, 6, _green);
      px.p(12, 7, _greenDk);
    }
  }
}

void _branch(GPx px, int v, GardenTime t) {
  if (v == 0) {
    // Solda kalın kırık uç, sağa doğru incelen kuru dal + yüksek çatal.
    px.r(2, 4, 7, 1, _barkLt);
    px.r(2, 5, 14, 1, _bark);
    px.r(2, 6, 7, 1, _barkDp);
    px.p(1, 4, _bark);
    px.p(2, 5, _cutLt);
    px.r(9, 4, 6, 1, _barkLt);
    px.r(9, 5, 7, 1, _barkDk);
    px.p(16, 5, _bark);
    px.p(17, 5, _barkDk);
    px.p(18, 4, _barkLt);
    // Kabuk dokusu.
    px.p(5, 5, _barkDk);
    px.p(8, 4, _barkDk);
    px.p(12, 5, _barkDp);
    // Sağ yukarı çatal ve sol kısa budak.
    px.p(11, 3, _bark);
    px.p(12, 3, _barkLt);
    px.p(13, 2, _bark);
    px.p(14, 2, _barkLt);
    px.p(15, 1, _barkLt);
    px.p(16, 2, _bark);
    px.p(6, 3, _bark);
    px.p(5, 2, _barkLt);
    px.p(4, 2, _bark);

    if (t.winter) {
      px.r(3, 4, 5, 1, _snow);
      px.r(10, 4, 4, 1, _snow);
      px.p(4, 4, _white);
      px.p(13, 2, _snow);
      px.p(15, 1, _white);
      px.p(5, 2, _snowSh);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(15, 1, _leafO);
      px.p(16, 2, _leafR);
      px.p(4, 2, _leafY);
      px.p(10, 6, _leafO);
      px.p(13, 6, _leafR);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(15, 1, _greenLt);
      px.p(16, 2, _green);
      px.p(4, 2, _greenLt);
      px.p(6, 4, _green);
    } else {
      px.p(4, 6, _greenDk);
      px.p(11, 6, _green);
      px.p(15, 1, _green);
    }
  } else if (v == 1) {
    // Sağda kalın kırık uç, ortada hafif kavisli, solda çatallı ince dallar.
    px.r(12, 4, 6, 1, _barkLt);
    px.r(12, 5, 6, 1, _bark);
    px.r(13, 6, 4, 1, _barkDp);
    px.p(17, 5, _cutLt);
    px.p(18, 4, _bark);
    // Kavisli orta gövde.
    px.r(6, 3, 6, 1, _barkLt);
    px.r(5, 4, 7, 1, _bark);
    px.r(5, 5, 7, 1, _barkDk);
    px.r(4, 5, 3, 2, _barkDp);
    px.p(9, 4, _barkDk);
    // Sol ince çatallar + orta budak.
    px.p(4, 4, _bark);
    px.p(3, 3, _barkLt);
    px.p(2, 2, _barkLt);
    px.p(1, 2, _bark);
    px.p(3, 5, _bark);
    px.p(2, 5, _barkDk);
    px.p(1, 6, _bark);
    px.p(10, 2, _bark);
    px.p(11, 1, _barkLt);

    if (t.winter) {
      px.r(7, 3, 5, 1, _snow);
      px.p(8, 3, _white);
      px.r(13, 4, 4, 1, _snow);
      px.p(16, 4, _snowSh);
      px.p(2, 2, _white);
      px.p(11, 1, _snow);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(1, 2, _leafR);
      px.p(11, 1, _leafY);
      px.p(8, 6, _leafO);
      px.p(12, 6, _leafR);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(1, 2, _greenLt);
      px.p(11, 1, _greenHi);
      px.p(8, 3, _green);
      px.p(10, 6, _greenLt);
    } else {
      px.p(8, 6, _greenDk);
      px.p(11, 6, _green);
      px.p(1, 2, _green);
    }
  } else {
    // Y çatallı alçak dal + açık siluetli ince üst dallar.
    px.r(2, 5, 12, 1, _bark);
    px.r(3, 6, 10, 1, _barkDp);
    px.r(2, 4, 5, 1, _barkLt);
    px.p(1, 5, _cutLt);
    px.p(2, 5, _cream);
    // Sağ üst ve alt Y çatalları (arada belirgin boşluk).
    px.p(12, 4, _barkLt);
    px.p(13, 3, _bark);
    px.p(14, 2, _barkLt);
    px.p(15, 2, _bark);
    px.p(16, 1, _barkLt);
    px.r(14, 5, 3, 1, _barkDk);
    px.r(15, 6, 3, 1, _barkDp);
    px.p(18, 5, _bark);
    // Solda yukarı uzanan kırık dal (gövdeden temiz ayrılır).
    px.p(5, 3, _bark);
    px.p(6, 2, _barkLt);
    px.p(7, 1, _barkLt);
    px.p(8, 1, _bark);

    if (t.winter) {
      px.r(2, 4, 5, 1, _snow);
      px.p(3, 4, _white);
      px.r(8, 5, 4, 1, _snow);
      px.p(13, 3, _snow);
      px.p(15, 2, _white);
      px.p(6, 2, _snow);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(8, 1, _leafY);
      px.p(16, 1, _leafO);
      px.p(11, 4, _leafR);
      px.p(14, 6, _leafY);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(8, 1, _greenLt);
      px.p(16, 1, _greenHi);
      px.p(10, 5, _green);
    } else {
      px.p(6, 6, _greenDk);
      px.p(13, 6, _green);
      px.p(16, 1, _green);
    }
  }
}

void _molehill(GPx px, int v, GardenTime t) {
  final hi = _is(t, GardenSeason.summer) ? _soilHi : _soilLt;
  if (v == 0) {
    // Klasik dik taze toprak tümseği + sağda taş.
    px.r(5, 1, 2, 1, hi);
    px.r(4, 2, 4, 1, _soil);
    px.p(4, 2, hi);
    px.p(7, 2, _soilDk);
    px.r(3, 3, 6, 1, _soil);
    px.r(3, 3, 2, 1, hi);
    px.p(8, 3, _soilDk);
    px.r(2, 4, 8, 1, _soil);
    px.p(3, 4, _soilDk);
    px.p(6, 4, hi);
    px.r(8, 4, 2, 1, _soilDk);
    px.r(1, 5, 10, 2, _soilDk);
    px.r(2, 5, 5, 1, _soil);
    px.p(4, 6, _soil);
    px.p(9, 6, _soilDp);
    px.p(2, 6, _soilDp);
    // Dışarı itilmiş ufak taş.
    px.p(8, 5, _stoneLt);

    if (t.winter) {
      px.r(5, 1, 2, 1, _white);
      px.r(4, 2, 4, 1, _snow);
      px.r(3, 3, 5, 1, _snow);
      px.p(7, 3, _snowSh);
      px.p(2, 4, _snowSh);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(4, 3, _leafO);
      px.p(9, 5, _leafR);
      px.p(2, 6, _leafY);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(1, 6, _green);
      px.p(10, 6, _greenLt);
      px.p(10, 5, _pink);
    } else {
      px.p(1, 6, _greenDk);
      px.p(10, 6, _green);
    }
  } else if (v == 1) {
    // Çift tepeli asimetrik tümsek + tepede koyu oyuk.
    px.r(4, 1, 2, 1, hi);
    px.r(3, 2, 4, 1, _soil);
    px.p(4, 2, _soilDp);
    px.p(3, 2, hi);
    px.r(2, 3, 6, 1, _soil);
    px.p(2, 3, hi);
    px.p(7, 3, _soilDk);
    px.p(9, 3, _soil);
    px.r(2, 4, 8, 1, _soil);
    px.p(5, 4, _soilDk);
    px.r(8, 4, 2, 1, hi);
    px.r(1, 5, 10, 2, _soilDk);
    px.r(2, 5, 4, 1, _soil);
    px.r(7, 5, 3, 1, _soil);
    px.p(1, 6, _soilDp);
    px.p(6, 6, _soilDp);
    px.p(10, 6, _soilDp);

    if (t.winter) {
      px.r(4, 1, 2, 1, _white);
      px.r(3, 2, 3, 1, _snow);
      px.p(4, 2, _soilDp);
      px.r(2, 3, 4, 1, _snowSh);
      px.r(8, 4, 2, 1, _snow);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(6, 3, _leafY);
      px.p(9, 4, _leafO);
      px.p(2, 6, _leafR);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(1, 5, _greenLt);
      px.p(10, 6, _green);
      px.p(6, 6, _greenLt);
    } else {
      px.p(1, 6, _green);
      px.p(10, 6, _greenDk);
    }
  } else {
    // Yayvan düzensiz taze köstebek yuvası + topak kesekler + dışarı çıkmış kök.
    px.r(5, 1, 3, 1, hi);
    px.p(6, 1, _soil);
    px.r(4, 2, 5, 1, _soil);
    px.p(4, 2, hi);
    px.p(6, 2, _soilDp);
    px.r(2, 3, 7, 1, _soil);
    px.r(2, 3, 2, 1, hi);
    px.p(8, 3, _soilDk);
    px.r(1, 4, 9, 3, _soilDk);
    px.r(2, 4, 6, 1, _soil);
    px.p(4, 4, hi);
    px.r(3, 5, 5, 1, _soil);
    px.p(1, 6, _soilDp);
    px.p(6, 6, _soilDp);
    px.p(9, 6, _soilDp);
    // Dökülmüş sağ kesek ve küçük kök.
    px.p(10, 6, _soilDk);
    px.p(9, 3, _barkLt);
    px.p(10, 2, _bark);

    if (t.winter) {
      px.r(5, 1, 3, 1, _white);
      px.r(4, 2, 5, 1, _snow);
      px.p(6, 2, _soilDp);
      px.r(2, 3, 4, 1, _snowSh);
      px.p(8, 3, _snow);
    } else if (_is(t, GardenSeason.autumn)) {
      px.p(3, 4, _leafR);
      px.p(8, 5, _leafO);
      px.p(5, 6, _leafY);
    } else if (_is(t, GardenSeason.spring)) {
      px.p(1, 6, _greenLt);
      px.p(10, 5, _green);
      px.p(2, 5, _dandY);
    } else {
      px.p(1, 6, _greenDk);
      px.p(10, 6, _green);
    }
  }
}

void _mushroomRing(GPx px, int v, GardenTime t) {
  // Temiz ve okunaklı minik mantar çizicileri (ortada açık çimen halkası).
  void mush3(int cx, int topY, Color cap, Color hi, Color dk, {Color? spot}) {
    px.p(cx, topY, t.winter ? _white : hi);
    px.p(cx - 1, topY + 1, cap);
    px.p(cx, topY + 1, spot ?? cap);
    px.p(cx + 1, topY + 1, dk);
    px.p(cx, topY + 2, _cream);
  }

  void mush4(
    int cx,
    int topY,
    Color cap,
    Color hi,
    Color dk,
    Color spot, {
    int stemH = 1,
  }) {
    px.p(cx, topY, t.winter ? _white : hi);
    px.p(cx + 1, topY, t.winter ? _snow : cap);
    px.p(cx - 1, topY + 1, cap);
    px.p(cx, topY + 1, spot);
    px.p(cx + 1, topY + 1, cap);
    px.p(cx + 2, topY + 1, dk);
    for (var s = 0; s < stemH; s++) {
      px.p(cx, topY + 2 + s, _cream);
      px.p(cx + 1, topY + 2 + s, _creamDk);
    }
  }

  // Yalnız sap diplerine değen mevsimlik çim / yaprak / kar tutamları.
  final baseCol = switch (t.season) {
    GardenSeason.spring => _greenLt,
    GardenSeason.summer => _green,
    GardenSeason.autumn => _leafO,
    GardenSeason.winter => _snow,
  };
  final baseCol2 = switch (t.season) {
    GardenSeason.spring => _green,
    GardenSeason.summer => _greenDk,
    GardenSeason.autumn => _leafY,
    GardenSeason.winter => _snowSh,
  };

  if (v == 0) {
    // Klasik kırmızı benekli 5 mantarlı açık peri halkası.
    final cap = _is(t, GardenSeason.autumn) ? const Color(0xFFC83238) : _red;
    mush3(5, 1, cap, _redLt, _redDk);
    mush3(10, 1, cap, _redLt, _redDk);
    mush3(2, 3, cap, _redLt, _redDk, spot: _white);
    mush3(13, 3, cap, _redLt, _redDk, spot: _white);
    mush4(7, 4, cap, _redLt, _redDk, _white);
    // Sap dipleri mevsimlik vurgu.
    px.p(3, 5, baseCol);
    px.p(12, 5, baseCol2);
    px.p(6, 6, baseCol2);
    px.p(9, 6, baseCol);
  } else if (v == 1) {
    // Orman bal-kahve mantar halkası (solda iri mantar, asimetrik halka).
    const cap = Color(0xFFD08A3C);
    const hi = Color(0xFFF2BE72);
    const dk = Color(0xFF94561E);
    mush4(4, 1, cap, hi, dk, _cream, stemH: 2);
    mush3(11, 1, cap, hi, dk);
    mush3(13, 3, cap, hi, dk);
    mush3(2, 4, cap, hi, dk, spot: _cream);
    mush3(9, 4, cap, hi, dk, spot: _cream);
    px.p(3, 6, baseCol);
    px.p(8, 6, baseCol2);
    px.p(12, 5, baseCol);
  } else {
    // Altın sarısı ve kiremit rengi yaban mantarları (geniş halka).
    const capA = Color(0xFFE8A632);
    const hiA = Color(0xFFFFD86E);
    const dkA = Color(0xFFB47218);
    const capB = Color(0xFFD25644);
    const hiB = Color(0xFFF08674);
    const dkB = Color(0xFF963426);
    mush4(7, 1, capA, hiA, dkA, _cream);
    mush3(2, 3, capB, hiB, dkB);
    mush3(13, 3, capB, hiB, dkB);
    mush3(5, 4, capA, hiA, dkA, spot: _cream);
    mush3(10, 4, capB, hiB, dkB, spot: _cream);
    px.p(3, 5, baseCol);
    px.p(6, 6, baseCol2);
    px.p(9, 6, baseCol);
    px.p(12, 5, baseCol2);
  }
}
