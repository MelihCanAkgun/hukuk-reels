#!/usr/bin/env python3
"""Silly Yumak piksel-art üreticisi.

Pembe yumağa sarılmış tekir kedi (heliks kule düşüş oyunu). Her şey gerçek
düşük çözünürlüklü piksel-art: 1 sprite pikseli = 1 dünya pikseli.

Üretilen dosya: `lib/features/game/arcade/yumak_sprites.dart`

* Top (17x17): daire maskesi + 1 px `k` kontur. İplik çizgileri küre
  üzerindeki büyük dairelerden (halkalar) türetilir; küre dikey eksende
  döndürülünce çizgiler kayar (4 kare, 60 derecelik periyot -> kusursuz
  döngü). Yüz elle yerleştirilir ve ipliğin üstüne biner; top siluetinin
  dışına HİÇBİR piksel taşmaz (kulaklar dahil, hepsi daire içinde).
* Üç top paleti (normal / ısınmış / ateş topu) AYNI anahtarları taşır;
  oyun `SpriteBank.instance.of(rows, palette: ...)` ile değiştirir.
* Alev (17x26, 4 kare): topun ÜSTÜNE çizilir (top aşağı düşer, alev yukarı
  uzanır). Topun sol-üst köşesi alev sprite'ında (0, 17) konumundadır;
  yani top alevin alt 9 satırını örter (alev satır 17..25).
* Kıvılcım (3x3, 2 kare) ve iplik tüyü (5x5, 2 kare) küçük parçacıklardır.

    python3 tools/yumak_sprites.py
    python3 tools/yumak_sprites.py --preview /tmp/yumak_preview.png
"""
import argparse
import math
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DART = os.path.join(ROOT, 'lib', 'features', 'game', 'arcade', 'yumak_sprites.dart')

# ───────────────────────── Paletler ─────────────────────────
# Anahtarlar: k kontur | Q q p P h iplik (koyu gölge, çizgi, ana, açık, parıltı)
# f F s g tekir (tüy, açık tüy, çizgi, gölge) | e göz | w göz parıltısı
# n burun | b yanak allığı | m ağız içi
PALETTE = {
    'k': 0x2B1220, 'd': 0x4E4262,
    'Q': 0xC23A74, 'q': 0xDF5A8E, 'p': 0xFF86B0, 'P': 0xFFB5CF, 'h': 0xFFE8F0,
    'f': 0xB9B4C6, 'F': 0xE6E2EE, 's': 0x6F6A84, 'g': 0x9A95AD,
    'e': 0x1E0F1A, 'w': 0xFFFFFF, 'n': 0xF0708F, 'b': 0xF7A3BC, 'm': 0x8E2350,
}
HOT = {
    'k': 0x4A140A, 'd': 0x7A2A12,
    'Q': 0xC0381A, 'q': 0xE4561E, 'p': 0xFF8E2C, 'P': 0xFFBC4A, 'h': 0xFFF2B0,
    'f': 0xFFC95E, 'F': 0xFFE8A8, 's': 0xB5501C, 'g': 0xE29A38,
    'e': 0x3A0E08, 'w': 0xFFFFFF, 'n': 0xFF4A2A, 'b': 0xFF7A3A, 'm': 0x7A1E10,
}


def lerp_col(a, b, t):
    out = 0
    for sh in (16, 8, 0):
        ca, cb = (a >> sh) & 255, (b >> sh) & 255
        out |= int(round(ca + (cb - ca) * t)) << sh
    return out


WARM = {k: lerp_col(PALETTE[k], HOT[k], 0.5) for k in PALETTE}
# Tüy gri ile amber arasında çamurlaşmasın: şeftali tonu
WARM.update({'f': 0xDDAA90, 'F': 0xF7DEC6, 's': 0x985A4E, 'g': 0xBD8C7A, 'n': 0xF8605A})

FLAME_PALETTE = {
    'r': 0xB3261E,  # derin kırmızı dış kenar
    'o': 0xF2631E,  # turuncu
    'a': 0xFFA726,  # amber
    'y': 0xFFD84A,  # sarı çekirdek
    'w': 0xFFF6C8,  # en sıcak çekirdek
}

# ───────────────────────── Top ─────────────────────────
N = 17
C = 8.0
R = 8.5


def disc_mask():
    m = [[False] * N for _ in range(N)]
    for y in range(N):
        for x in range(N):
            if (x - C) ** 2 + (y - C) ** 2 <= 72.25 - 0.01:
                m[y][x] = True
    return m


MASK = disc_mask()


def edge_mask():
    e = [[False] * N for _ in range(N)]
    for y in range(N):
        for x in range(N):
            if not MASK[y][x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < N and 0 <= ny < N) or not MASK[ny][nx]:
                    e[y][x] = True
    return e


EDGE = edge_mask()

# İplik sarımı: eğik bir eksen etrafındaki paralel bantlar (enlem şeritleri).
# Top bu eksen etrafında döndüğünde bantlar yüzeyde kayar; 4 karede bir bant
# aralığı kayar -> kusursuz döngü, kare başına küçük kayma.
# (eksen eğimi derece, eksenin kameraya bakan bileşeni, bant aralığı derece,
#  çizgi yarı kalınlığı piksel, faz, kayma yönü)
FAMILIES = [
    (-35, 0.40, 34, 0.62, 0.0, 1),
]


def _phase_at(x, y, fam, frame):
    ang, zc, period, _hw, phase, sgn = fam
    a = math.radians(ang)
    q = math.sqrt(1 - zc ** 2)
    ax = (math.sin(a) * q, -math.cos(a) * q, zc)
    nx = (x - C) / R
    ny = (y - C) / R
    nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
    s_ = nx * ax[0] + ny * ax[1] + nz * ax[2]
    phi = math.degrees(math.asin(max(-1.0, min(1.0, s_))))
    return phi / period + sgn * frame / 4 + phase


def band_hit(x, y, fam, frame):
    """Piksel başına sabit kalınlıkta (temiz, 1 px) çizgi: faz gradyanıyla
    normalleştirilmiş uzaklık < yarı kalınlık."""
    f0 = _phase_at(x, y, fam, frame)
    gx = (_phase_at(x + 0.5, y, fam, frame) - _phase_at(x - 0.5, y, fam, frame))
    gy = (_phase_at(x, y + 0.5, fam, frame) - _phase_at(x, y - 0.5, fam, frame))
    grad = math.hypot(gx, gy) or 1e-6
    d = abs(f0 - round(f0))
    return d / grad < fam[3]


def yarn_base(frame):
    """Dönen iplik küresi: karakter matrisi."""
    g = [['.'] * N for _ in range(N)]
    for y in range(N):
        for x in range(N):
            if not MASK[y][x]:
                continue
            if EDGE[y][x]:
                g[y][x] = 'k'
                continue
            nx = (x - C) / R
            ny = (y - C) / R
            nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
            lit = (-nx * 0.55 - ny * 0.65 + nz * 0.52)  # ışık: sol-üst
            ch = 'p'
            if lit < -0.30:
                ch = 'q'
            if lit > 0.78:
                ch = 'P'
            if any(band_hit(x, y, f, frame) for f in FAMILIES):
                ch = 'Q' if lit < 0.62 else 'q'
            g[y][x] = ch
    return g


def put_highlight(g):
    for (x, y, c) in ((4, 2, 'h'), (5, 2, 'h'), (3, 3, 'h'), (3, 4, 'h'), (6, 2, 'P'), (2, 5, 'P')):
        if g[y][x] not in ('k', '.'):
            g[y][x] = c


# Yüz şablonu: yuvarlak, geniş (13 px) tombul kafa; kulaklar satır 3-5.
# '.' = iplik kalır. Baş x=2..14, satır 5..12 (8 satır): yanaklar satır 7-10'da
# en geniş, çene yuvarlak. Gözler/ağız ayrı yerleştirilir.
HEAD = [
    '.....d.....d.....',
    '....dbd...dbd....',
    '...dfbfdddfbfd...',
    '...dfffsfsfffd...',
    '...dffffsffffd...',
    '..dfffffffffffd..',
    '..dfffffffffffd..',
    '...dfbfFnFfbfd...',
    '....dfffffffd....',
    '.....ddddddd.....',
]
HEAD_Y0 = 3

EYES = {
    'open': {
        (5, 8): 'w', (6, 8): 'e', (5, 9): 'e', (6, 9): 'e',
        (10, 8): 'w', (11, 8): 'e', (10, 9): 'e', (11, 9): 'e',
    },
    'closed': {
        (4, 8): 'e', (5, 9): 'e', (6, 9): 'e', (7, 8): 'e',
        (9, 8): 'e', (10, 9): 'e', (11, 9): 'e', (12, 8): 'e',
    },
    'dizzy': {
        (4, 7): 'e', (6, 7): 'e', (5, 8): 'e', (4, 9): 'e', (6, 9): 'e',
        (10, 7): 'e', (12, 7): 'e', (11, 8): 'e', (10, 9): 'e', (12, 9): 'e',
    },
    'happy': {
        (4, 9): 'e', (5, 8): 'e', (6, 8): 'e', (7, 9): 'e',
        (9, 9): 'e', (10, 8): 'e', (11, 8): 'e', (12, 9): 'e',
    },
}
NOSE = {}
MOUTH = {
    'normal': {(7, 11): 's', (9, 11): 's'},
    'happy': {(7, 11): 's', (8, 11): 'm', (9, 11): 's'},
}
# Yüzün üstüne binen iplik teli (kedi yumağa sarılmış görünsün)
STRAND = {
    (3, 10): 'P', (4, 10): 'p',
    (4, 11): 'p', (5, 11): 'q',
    (5, 12): 'q', (6, 12): 'Q',
}


def face_overlay(g, eyes, mouth):
    for dy, row in enumerate(HEAD):
        y = HEAD_Y0 + dy
        for x, ch in enumerate(row):
            if ch != '.':
                g[y][x] = ch
    for (x, y), c in EYES[eyes].items():
        g[y][x] = c
    for (x, y), c in NOSE.items():
        g[y][x] = c
    for (x, y), c in MOUTH[mouth].items():
        g[y][x] = c
    for (x, y), c in STRAND.items():
        g[y][x] = c


def ball_frame(frame, eyes='open', mouth='normal'):
    g = yarn_base(frame)
    put_highlight(g)
    face_overlay(g, eyes, mouth)
    return [''.join(r) for r in g]


def silhouette_ok(rows):
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if (ch != '.') != MASK[y][x]:
                return False
    return True


BALL = [ball_frame(i) for i in range(4)]
BALL_BLINK = [ball_frame(i, 'closed') for i in range(4)]
BALL_DIZZY = [ball_frame(0, 'dizzy')]
BALL_HAPPY = [ball_frame(0, 'happy', 'happy')]

# ───────────────────────── Alev ─────────────────────────
FW, FH = 17, 26
BALL_Y = 17  # topun alev sprite'ındaki üst satırı


def flame_frame(t):
    ph = 2 * math.pi * t / 4
    # (merkez x, uç satırı, taban yarı genişliği, sallanma, faz)
    tongues = [
        (8.0, 1.5, 4.6, 1.3, 0.0),
        (4.2, 6.5, 3.0, 1.6, 1.7),
        (11.8, 5.0, 3.1, 1.6, 3.6),
        (1.6, 12.5, 2.2, 1.0, 5.1),
        (14.4, 11.5, 2.3, 1.0, 2.6),
    ]
    base_y = 22.0
    sil = [[False] * FW for _ in range(FH)]
    for y in range(FH):
        for x in range(FW):
            dy = 25 - y
            if (x - 8) ** 2 + dy ** 2 <= 10.4 ** 2 and y >= 14:
                sil[y][x] = True
    for (cx, tip, w, sway, p0) in tongues:
        tip_t = tip + 1.3 * math.sin(ph + p0 + 1.0)
        for y in range(FH):
            if y < tip_t:
                continue
            f = min(1.0, (y - tip_t) / (base_y - tip_t))
            hw = w * (f ** 0.78)
            c = cx + sway * math.sin(ph + p0) * (1 - f) ** 1.4
            for x in range(FW):
                if abs(x - c) <= hw:
                    sil[y][x] = True
    # tek piksellik kıymıkları temizle
    for _ in range(2):
        nsil = [r[:] for r in sil]
        for y in range(FH):
            for x in range(FW):
                if not sil[y][x]:
                    continue
                n = 0
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < FW and 0 <= ny < FH and sil[ny][nx]:
                        n += 1
                if n <= 1 and y < 22:
                    nsil[y][x] = False
        sil = nsil
    pts_out = [(x, y) for y in range(-1, FH + 1) for x in range(-1, FW + 1)
               if not (0 <= x < FW and 0 <= y < FH and sil[y][x]) and y < 22]
    g = [['.'] * FW for _ in range(FH)]
    for y in range(FH):
        for x in range(FW):
            if not sil[y][x]:
                continue
            d = min(math.hypot(x - ox, y - oy) for ox, oy in pts_out) if y < 24 else 9
            heat = d + max(0, y - 6) * 0.10
            if d < 1.01:
                ch = 'r'
            elif heat < 2.2:
                ch = 'o'
            elif heat < 3.6:
                ch = 'a'
            elif heat < 6.0:
                ch = 'y'
            else:
                ch = 'w'
            g[y][x] = ch
    return [''.join(r) for r in g]


FLAME = [flame_frame(i) for i in range(4)]

EMBER = [
    ['.a.', 'aya', '.a.'],
    ['o..', '.ya', '.a.'],
]

FLUFF = [
    ['.pPp.', 'pPPPp', 'PPPpp', '.pppq', '..q..'],
    ['..P..', '.pPPp', 'pPPpp', 'ppppq', '.qq..'],
]

# ───────────────────────── Çıktı ─────────────────────────


def validate():
    for name, fr, w, h, pals in (
        ('ball', BALL + BALL_BLINK + BALL_DIZZY + BALL_HAPPY, N, N, (PALETTE, WARM, HOT)),
        ('flame', FLAME, FW, FH, (FLAME_PALETTE,)),
        ('ember', EMBER, 3, 3, (FLAME_PALETTE,)),
        ('fluff', FLUFF, 5, 5, (PALETTE, WARM, HOT)),
    ):
        for f in fr:
            assert len(f) == h, (name, len(f))
            for r in f:
                assert len(r) == w, (name, r)
                for ch in r:
                    if ch == '.':
                        continue
                    for p in pals:
                        assert ch in p, (name, ch)
    for f in BALL + BALL_BLINK + BALL_DIZZY + BALL_HAPPY:
        assert silhouette_ok(f), 'siluet daire dışına taşıyor'


def dart_color(v):
    return 'Color(0xFF%06X)' % v


def dart_pal(name, pal, doc):
    out = [doc, 'const Map<String, Color> %s = {' % name]
    for k in sorted(pal):
        out.append("  '%s': %s," % (k, dart_color(pal[k])))
    out.append('};\n')
    return '\n'.join(out)


def dart_frame(name, f, doc):
    out = [doc, 'const List<String> %s = [' % name]
    out += ["  '%s'," % r for r in f]
    out.append('];\n')
    return '\n'.join(out)


def dart_frames(name, fr, doc):
    out = [doc, 'const List<List<String>> %s = [' % name]
    for f in fr:
        out.append('  [')
        out += ["    '%s'," % r for r in f]
        out.append('  ],')
    out.append('];\n')
    return '\n'.join(out)


def write_dart():
    s = ('// GENERATED by tools/yumak_sprites.py — elle düzenleme; scripti çalıştır.\n'
         '// Silly Yumak: pembe yumağa sarılı tekir kedi. Top 17x17, alev 17x26.\n'
         "// Topun sol-üst köşesi alev sprite'ında (0, 17) konumundadır.\n"
         "import 'dart:ui';\n\n")
    s += dart_pal('kYumakPalette', PALETTE, '/// Normal top paleti.') + '\n'
    s += dart_pal('kYumakWarmPalette', WARM, '/// Isınmış top (kombo 2): normal ile ateş arası.') + '\n'
    s += dart_pal('kYumakHotPalette', HOT, '/// Ateş topu paleti (aynı anahtarlar).') + '\n'
    s += dart_pal('kYumakFlamePalette', FLAME_PALETTE, '/// Alev / kıvılcım paleti.') + '\n'
    s += dart_frames('kYumakBall', BALL,
                     '/// Yuvarlanma: 4 kare (17x17), iplik çizgileri döner, yüz sabit.') + '\n'
    s += dart_frames('kYumakBallBlink', BALL_BLINK,
                     '/// Göz kırpma: kYumakBall ile aynı, gözler kapalı.') + '\n'
    s += dart_frame('kYumakBallDizzy', BALL_DIZZY[0],
                    '/// Salatalıkta ölüm: gözler x.') + '\n'
    s += dart_frame('kYumakBallHappy', BALL_HAPPY[0],
                    '/// Rekor kutlaması: mutlu gözler + açık ağız.') + '\n'
    s += dart_frames('kYumakFlame', FLAME,
                     '/// Ateş izi: 4 kare (17x26); top (0, 17) konumunda üstüne biner.') + '\n'
    s += dart_frames('kYumakEmber', EMBER, '/// Kıvılcım: 2 kare (3x3).') + '\n'
    s += dart_frames('kYumakFluff', FLUFF,
                     '/// İplik tüyü (iniş tozu): 2 kare (5x5).')
    with open(DART, 'w') as fh:
        fh.write(s.rstrip('\n') + '\n')
    print('→', os.path.relpath(DART, ROOT))


# ───────────────────────── Önizleme ─────────────────────────


def hexrgb(v):
    return ((v >> 16) & 255, (v >> 8) & 255, v & 255)


def draw(img, rows, pal, ox, oy):
    """1x tuvale doğrudan piksel basar (alev+top bindirmesi gerçek)."""
    px = img.load()
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch == '.':
                continue
            if 0 <= ox + x < img.width and 0 <= oy + y < img.height:
                px[ox + x, oy + y] = hexrgb(pal[ch])


def sheet(path, s=12):
    from PIL import Image
    bgs = [(0x29, 0x15, 0x21), (0xF4, 0xE3, 0xC1)]
    pal_list = [PALETTE, WARM, HOT]
    W, H = 19 * 8 + 4, 3 * 19 + 2 + 36 + 30
    panels = []
    for bg in bgs:
        img = Image.new('RGB', (W, H), bg)
        y = 2
        for pal in pal_list:
            x = 2
            for f in BALL:
                draw(img, f, pal, x, y)
                x += 19
            for f in BALL_BLINK[:1] + BALL_DIZZY + BALL_HAPPY:
                draw(img, f, pal, x, y)
                x += 19
            y += 19
        y += 2
        x = 2
        for pal in (HOT, WARM):
            for i in range(4):
                draw(img, FLAME[i], FLAME_PALETTE, x, y)
                draw(img, BALL[i], pal, x, y + BALL_Y)
                x += 19
        y += 36
        x = 2
        for i in range(2):
            draw(img, EMBER[i], FLAME_PALETTE, x, y)
            x += 5
        for i in range(2):
            draw(img, FLUFF[i], PALETTE, x, y)
            x += 7
        for i in range(4):
            draw(img, FLAME[i], FLAME_PALETTE, x, y)
            x += 19
        panels.append(img)
    out = Image.new('RGB', (W * s, H * s * 2))
    for i, p in enumerate(panels):
        out.paste(p.resize((W * s, H * s), Image.NEAREST), (0, i * H * s))
    out.save(path)
    print('→', path)
    base = path.rsplit('.', 1)[0]
    panels[0].resize((W * 3, H * 3), Image.NEAREST).save(base + '_3x.png')
    panels[1].resize((W * 3, H * 3), Image.NEAREST).save(base + '_3x_light.png')
    panels[0].save(base + '_1x.png')


def gifs(folder):
    from PIL import Image
    s = 12
    bg = (0x29, 0x15, 0x21)
    fr1 = []
    for i in range(4):
        img = Image.new('RGB', (59, 19), bg)
        for j, pal in enumerate((PALETTE, WARM, HOT)):
            draw(img, BALL[i], pal, 1 + j * 19, 1)
        fr1.append(img.resize((59 * s, 19 * s), Image.NEAREST))
    fr1[0].save(os.path.join(folder, 'yumak_anim.gif'), save_all=True,
                append_images=fr1[1:], duration=140, loop=0)
    fr2 = []
    for i in range(8):
        img = Image.new('RGB', (40, 30), bg)
        draw(img, FLAME[i % 4], FLAME_PALETTE, 2, 1)
        draw(img, BALL[i % 4], HOT, 2, 1 + BALL_Y)
        draw(img, FLAME[i % 4], FLAME_PALETTE, 21, 1)
        draw(img, BALL[i % 4], WARM, 21, 1 + BALL_Y)
        fr2.append(img.resize((40 * s, 30 * s), Image.NEAREST))
    fr2[0].save(os.path.join(folder, 'yumak_flame_anim.gif'), save_all=True,
                append_images=fr2[1:], duration=100, loop=0)
    print('→', folder, 'yumak_anim.gif, yumak_flame_anim.gif')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--preview')
    a = ap.parse_args()
    validate()
    write_dart()
    if a.preview:
        sheet(a.preview)
        gifs(os.path.dirname(os.path.abspath(a.preview)))


if __name__ == '__main__':
    main()
