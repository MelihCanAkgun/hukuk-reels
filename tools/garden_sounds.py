#!/usr/bin/env python3
"""Aşk Bahçesi'nin bütün sesleri: fiziksel modelleme, kayıt yok.

Tahta, taş, metal ve toprak kip (mod) sentezi; yaprak, kar ve çimen taneli
gürültü; su Minnaert kabarcığı; hayvanlar gırtlak kaynağı + kayan formant;
ödül sesleri tek çalgı (ahşap gövdeli kalimba) ve tek dizi (sol pentatonik).

Kullanım (Xcode'un clang'ı gerekir, başka hiçbir şey):
    python3 tools/garden_sounds.py            # hepsi
    python3 tools/garden_sounds.py meow tree  # adı bununla başlayanlar

Aynı tohum aynı sesi verir. Çeşitler `ad.wav`, `ad_2.wav`, `ad_3.wav` olur.
"""

import array
import ctypes as C
import math
import os
import random
import subprocess
import sys
import tempfile
import wave
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get('GARDEN_SFX_OUT') or os.path.join(HERE, '..', 'assets', 'sfx', 'garden')
SR = 24000  # tekil efektler; ortam döngüleri 22050
D = C.c_double
P = C.POINTER(D)


def _lib():
    path = os.path.join(tempfile.gettempdir(), 'garden_dsp_%d.dylib' % os.getuid())
    src = os.path.join(HERE, 'garden_dsp.c')
    if not os.path.exists(path) or os.path.getmtime(path) < os.path.getmtime(src):
        subprocess.run(['clang', '-O2', '-shared', '-o', path + '.t', src], check=True)
        os.replace(path + '.t', path)
    lib = C.CDLL(path)
    i = C.c_int
    for name, args in {
        'noise': [P, i], 'pink': [P, i], 'filt': [P, i, P, D, i, D],
        'curve': [P, i, P, P, i, D], 'addto': [P, i, P, i, i, D], 'mul': [P, P, i],
        'strike': [P, i, i, D, D, D, D], 'modal': [P, P, i, P, P, P, i, D, D],
        'grains': [P, i, P, P, D, D, D, D, D, D, D],
        'bubble': [P, i, i, D, D, D, D],
        'voice': [P, i, P, P, P, P, P, P, i, D, D, D],
        'whistle': [P, i, P, P, D, D, D, D], 'stick': [P, i, P, P, D, D],
        'outdoor': [P, P, i, i, D, D, D], 'warm': [P, i, D],
    }.items():
        getattr(lib, name).argtypes = args
    for name, args in {'peak': [P, i], 'loud': [P, i, D]}.items():
        getattr(lib, name).argtypes = args
        getattr(lib, name).restype = D
    lib.seed.argtypes = [C.c_uint64]
    return lib


L = _lib()
R = random.Random(1)


# ───────────────────────────── Yapı taşları ─────────────────────────────

def buf(secs):
    return (D * max(1, int(SR * secs)))()


def arr(xs):
    return (D * len(xs))(*xs)


def cv(secs, *pts):
    """(sn, değer) noktalarından yumuşak eğri."""
    o = buf(secs)
    if len(pts) == 1:
        pts = (pts[0], (secs, pts[0][1]))
    L.curve(o, len(o), arr([p[0] for p in pts]), arr([p[1] for p in pts]), len(pts), SR)
    return o


def put(o, x, at=0.0, g=1.0):
    L.addto(o, len(o), x, len(x), int(at * SR), g)
    return o


def shape(x, *pts):
    L.mul(x, cv(len(x) / SR, *pts), len(x))
    return x


def flt(x, f, q=.71, mode='lp'):
    if not hasattr(f, '__len__'):
        f = cv(len(x) / SR, (0, f))
    L.filt(x, len(x), f, q, {'lp': 0, 'bp': 1, 'hp': 2}[mode], SR)
    return x


def pink(secs):
    o = buf(secs)
    L.pink(o, len(o))
    return o


def vary(k):
    return 1 + R.uniform(-k, k)


def modes(exc, freqs, amps, t60, split=0.0):
    o = buf(len(exc) / SR)
    L.modal(o, exc, len(o), arr(freqs), arr(amps), arr(t60), len(freqs), split, SR)
    return o


# Cisimler: (kip oranları, sönüm a, b) — t60 = 1 / (a + b·f)
WOOD = ([1, 1.58, 2.41, 2.93, 4.12, 5.37, 6.9, 8.8], 8, .012)
LOG = ([1, 1.41, 1.93, 2.72, 3.6, 4.9, 6.6, 9.1, 12.4], 9, .009)
STONE = ([1, 1.37, 1.86, 2.31, 2.98, 3.7, 4.9, 6.2], 26, .008)
IRON = ([1, 1.67, 2.42, 2.94, 4.13, 5.6, 7.4], 2.4, .0042)
BRASS = ([.5, 1, 1.19, 1.51, 2.0, 2.66, 3.4, 4.3], 1.5, .0021)
COIN = ([1, 1.71, 2.33, 2.9, 3.86], 9, .0042)
ICE = ([1, 1.52, 2.13, 2.71, 3.62, 4.85, 6.1], 7, .0035)


def hit(o, at, body, f0, g=1.0, contact=1.6, rough=.35, tilt=.85, damp=1.0, spread=.05,
        split=0.0, length=None):
    """Bir cisme vuruş: temas darbesi kipleri sürer, üstüne kısa temas pürüzü."""
    ratios, a, b = body
    fs = [f0 * r * vary(spread) for r in ratios]
    am = [vary(.35) / (r ** tilt) for r in ratios]
    t6 = [1 / ((a + b * f) * damp) for f in fs]
    n = min(length or max(t6) * 1.15 + .02, len(o) / SR - at)
    if n <= .004:
        return o
    x = buf(n)
    L.strike(x, len(x), 0, contact * .38, rough, 1.0, SR)
    y = modes(x, fs, am, t6, split)
    p = L.peak(y, len(y)) or 1
    put(o, y, at, g / p)
    # Temasın kendisi: çok kısa, koyu tıkırtı.
    c = buf(min(.018, n))
    L.noise(c, len(c))
    flt(c, min(5200, 900 + f0 * 4))
    shape(c, (0, 0), (.0012, 1), (.005, .25), (.018, 0))
    put(o, c, at, g * .22 * rough)
    return o


def thump(o, at, f=80, g=1.0, secs=.16, drop=.7):
    """Yumuşak yere değme: perdesi düşen, koyu vuruş + toprak pürüzü."""
    x = buf(.03)
    L.strike(x, len(x), 0, 9, .55, 1, SR)
    e = buf(secs)
    put(e, x)
    y = modes(e, [f, f * 1.62, f * 2.5, f * 3.9], [1, .5, .26, .13],
              [secs * .8, secs * .5, secs * .32, secs * .2])
    put(o, y, at, g / (L.peak(y, len(y)) or 1))
    return o


def grain(o, at, secs, dens, f, g=1.0, spread=.8, q=(.6, 1.8), ms=(.4, 2.5), power=2.4):
    """dens ve f: (sn, değer) nokta listesi."""
    x = buf(secs)
    dn = cv(secs, *dens)
    ff = cv(secs, *(f if isinstance(f, list) else [(0, f)]))
    L.grains(x, len(x), dn, ff, spread, q[0], q[1], ms[0], ms[1], power, SR)
    put(o, x, at, g)
    return o


def gusts(secs, peak, n):
    """Yaprak için: düzensiz birkaç kabarma, hiçbiri eşit değil."""
    pts, t = [(0, 0)], 0.0
    for i in range(n):
        w = secs / n * vary(.3)
        h = peak * (1 - .6 * i / n) * vary(.3)
        pts += [(t + w * .32, h), (t + w * .8, h * R.uniform(.12, .35))]
        t += w
    pts = [p for p in pts if p[0] < secs * .93]
    return pts + [(secs, 0)]


def leaves(o, at, secs, f, dens=900, n=3, g=1.0, bed=.3, ms=(.35, 2.2), power=2.2):
    env = gusts(secs, 1, n)
    grain(o, at, secs, [(t, v * dens) for t, v in env],
          [(0, f * .72), (secs * .4, f * .62), (secs, f * .46)], g, .75, (.9, 2.2), ms, power)
    # İnce yaprak yatağı: süzgeci rüzgârla birlikte gezer.
    b = pink(secs)
    flt(b, cv(secs, *[(t, f * (.45 + .75 * v)) for t, v in env]), .8, 'bp')
    shape(b, *[(t, v ** 1.3) for t, v in env])
    put(o, b, at, g * bed)
    return o


# Kalimba: başparmakla çalınan metal dil + ceviz kutu. Sol pentatonik.
SCALE = {'G3': 196.0, 'A3': 220.0, 'B3': 246.94, 'D4': 293.66, 'E4': 329.63, 'G4': 392.0,
         'A4': 440.0, 'B4': 493.88, 'D5': 587.33, 'E5': 659.26, 'G5': 783.99}


def tine(o, at, note, g=1.0, ring=1.0):
    f = SCALE[note] * vary(.0018)
    n = min(1.5 * ring, len(o) / SR - at)
    x = buf(n)
    L.strike(x, len(x), 0, 1.0, .12, 1, SR)
    d = .95 * ring * (392 / f) ** .45
    y = modes(x, [f, f * 2.002, f * 3.01, f * 5.42 * vary(.02), f * 9.1 * vary(.03)],
              [1, .11, .035, .16, .03], [d, d * .5, d * .3, .13, .05], .0016)
    p = L.peak(y, len(y)) or 1
    put(o, y, at, g / p)
    # Kutu ve parmak.
    k = buf(min(.12, n))
    L.strike(k, len(k), 0, 5, .5, 1, SR)
    b = modes(k, [172, 286, 455, 730], [1, .8, .45, .2], [.09, .07, .045, .03])
    put(o, b, at, .26 * g / (L.peak(b, len(b)) or 1))
    return o


def speak(secs, f0, F, env, breath=.15, press=.4, A=(1, .7, .4, .22), Q=(5, 8, 9, 9),
          jitter=.008, rough=0.0):
    """Hayvan sesi. F: her formant için nokta listesi."""
    n = int(SR * secs)
    ff = (D * (n * len(F)))()
    for k, pts in enumerate(F):
        c = cv(secs, *(pts if isinstance(pts, list) else [(0, pts)]))
        C.memmove(C.byref(ff, k * n * 8), c, min(n, len(c)) * 8)
    o = buf(secs)
    as_cv = lambda v: cv(secs, *(v if isinstance(v, list) else [(0, v)]))
    fc = f0 if hasattr(f0, '_length_') else as_cv(f0)
    L.voice(o, n, fc, as_cv(breath), as_cv(press), ff, arr(list(A)[:len(F)]),
            arr(list(Q)[:len(F)]), len(F), jitter, rough, SR)
    if hasattr(env, '_length_'):
        L.mul(o, env, n)
    else:
        shape(o, *env)
    return o


def chirp(o, at, secs, f, g=1.0, h2=.08, air=.05, env=None, jitter=.05):
    e = cv(secs, *(env or [(0, 0), (secs * .25, 1), (secs * .6, .7), (secs, 0)]))
    x = buf(secs)
    L.whistle(x, len(x), cv(secs, *f), e, h2, air, jitter, SR)
    put(o, x, at, g)
    return o


def creak(o, at, secs, rate, force, f0, g=1.0, irr=.35, body=WOOD, damp=1.5):
    """Tutup bırakan sürtünme: ip, menteşe, eğilen gövde."""
    x = buf(secs)
    L.stick(x, len(x), cv(secs, *rate), cv(secs, *force), irr, SR)
    ratios, a, b = body
    fs = [f0 * r * vary(.06) for r in ratios]
    y = modes(x, fs, [vary(.4) / r ** .45 for r in ratios],
              [1 / ((a + b * f) * damp) for f in fs])
    put(o, y, at, g / (L.peak(y, len(y)) or 1))
    return o


def bub(o, at, r, g=1.0, rise=.35):
    L.bubble(o, len(o), int(at * SR), r, rise, g, SR)


# ───────────────────────────── Efektler ─────────────────────────────
# Her tarif ham ses döndürür; son işlem ortaktır (finish).

SFX = {}


def sfx(name, n=1, wet=.30, size=1.0, tail=.16, top=9000, low=45):
    def deco(fn):
        SFX[name] = (fn, n, dict(wet=wet, size=size, tail=tail, top=top, low=low))
        return fn
    return deco


@sfx('fence_tap', 4)
def _(v):
    o = buf(.26)
    hit(o, .0, WOOD, [410, 445, 385, 470][v] * vary(.02), 1, 1.9, .4)
    hit(o, .002, WOOD, 210 * vary(.06), .5, 3, .3)
    if v % 2:
        hit(o, .055 + R.random() * .02, WOOD, 520 * vary(.05), .13, 1.4, .5)
    return o


@sfx('knock_house', 2, wet=.24)
def _(v):
    o = buf(.5)
    for i, at in enumerate((.0, .155 + .02 * v)):
        g = [1, .78][i] * vary(.06)
        hit(o, at, WOOD, 262 * vary(.02), g, 2.6, .35, damp=.7)
        hit(o, at + .001, WOOD, 640 * vary(.04), .35 * g, 1.6, .5)
    return o


@sfx('knock_door', 2, wet=.26)
def _(v):
    o = buf(.75)
    t = 0
    for i in range(3):
        g = [.85, 1, .8][i] * vary(.07)
        hit(o, t, WOOD, 128 * vary(.015), g, 4.5, .3, damp=.62, tilt=.7)
        hit(o, t + .001, WOOD, 410 * vary(.04), .6 * g, 2, .55)
        t += .175 * vary(.09)
    return o


@sfx('tree_rustle', 3, wet=.35, top=8000)
def _(v):
    o = buf(1.15)
    leaves(o, 0, 1.1, 2300 * vary(.08), 1100, 3 + v % 2, 1, .32)
    creak(o, .08, .5, [(0, 34), (.25, 52), (.5, 30)], [(0, 0), (.2, 1), (.5, 0)], 230,
          .10, .5, LOG)
    return o


@sfx('bush_rustle', 4, wet=.28, top=8000)
def _(v):
    o = buf(.56)
    leaves(o, 0, .5 + .03 * (v % 3), 2750 * vary(.1), 1300, 2, 1, .25, (.3, 1.8))
    for _ in range(2 + v % 2):  # ince dal çıtı
        hit(o, .05 + R.random() * .28, WOOD, 900 * vary(.3), .10 * vary(.5), 1, .7)
    return o


@sfx('pine_rustle', 2, wet=.35, top=8500)
def _(v):
    o = buf(1.2)
    leaves(o, 0, 1.1, 3500 * vary(.06), 1900, 3, .9, .5, (.25, 1.1), 1.8)
    leaves(o, .03, .8, 1500, 260, 2, .8, .2, (.6, 3), 2.2)
    for _ in range(2):  # kozalak
        hit(o, .25 + R.random() * .5, WOOD, 560 * vary(.2), .13, 1.6, .5)
    return o


def _crunch(o, at, secs, g, f=1500):
    grain(o, at, secs, [(0, 1500), (secs * .3, 6500), (secs, 0)],
          [(0, f * 1.3), (secs, f * .75)], g, .7, (.6, 1.7), (.25, 1.4), 3.2)
    x = pink(secs)
    flt(x, cv(secs, (0, 420), (secs, 240)))
    put(o, shape(x, (0, 0), (secs * .35, 1), (secs, 0)), at, g * .8)


@sfx('step_snow1', wet=.1, tail=.03)
def _(v): return _snow(1450, .085)


@sfx('step_snow2', wet=.1, tail=.03)
def _(v): return _snow(1300, .1)


@sfx('step_snow3', wet=.1, tail=.03)
def _(v): return _snow(1620, .075)


@sfx('step_snow4', wet=.1, tail=.03)
def _(v): return _snow(1380, .11)


def _snow(f, secs):
    o = buf(secs + .035)
    _crunch(o, 0, secs, 1, f)
    _crunch(o, secs * .45, secs * .7, .45, f * 1.2)
    return o


def _grass(f, secs):
    o = buf(secs + .02)
    grain(o, 0, secs, [(0, 500), (secs * .35, 2600), (secs, 0)], f, 1, .9, (.6, 1.4),
          (.3, 1.8), 2.2)
    thump(o, .008, 120, .16, .07)
    return o


@sfx('step_grass1', wet=.1, tail=.02)
def _(v): return _grass(1250, .07)


@sfx('step_grass2', wet=.1, tail=.02)
def _(v): return _grass(1450, .085)


@sfx('step_grass3', wet=.1, tail=.02)
def _(v): return _grass(1150, .075)


@sfx('step_grass4', wet=.1, tail=.02)
def _(v): return _grass(1350, .09)


@sfx('snow_poof', 2, wet=.18, tail=.08, top=7000)
def _(v):
    o = buf(.6)
    x = pink(.26)
    flt(x, cv(.26, (0, 500), (.2, 1300), (.26, 700)), .7, 'bp')
    put(o, shape(x, (0, 0), (.19, .5), (.26, 0)))
    thump(o, .2, 74, .9, .2)
    grain(o, .2, .3, [(0, 7000), (.05, 3500), (.3, 0)], [(0, 1100), (.3, 700)], 1, .8,
          ms=(.4, 2), power=2.6)
    return o


@sfx('soil_dig', 4, wet=.14, tail=.05, top=7500)
def _(v):
    o = buf(.5)
    for i, at in enumerate([.0, .17 + .02 * (v % 3)] + ([.31] if v % 2 else [])):
        g = [1, .75, .5][i]
        thump(o, at, 96 * vary(.12), .55 * g, .13)
        grain(o, at, .17, [(0, 1600), (.03, 4200), (.17, 0)], [(0, 1300), (.17, 620)], 1.5 * g,
              1.1, ms=(.4, 3.4), power=2.8)
    for _ in range(3):
        hit(o, .05 + R.random() * .3, STONE, 1500 * vary(.3), .12 * vary(.4), .8, .6)
    return o


@sfx('lamp_tink', 2, wet=.3)
def _(v):
    o = buf(.75)
    hit(o, 0, IRON, [430, 455][v], 1, 1.7, .25, tilt=1.05, damp=1.5, split=.003)
    hit(o, .001, IRON, 138, .5, 3, .3, damp=2)
    return o


@sfx('ice_tap', 3, wet=.4, size=1.3)
def _(v):
    o = buf(.7)
    hit(o, 0, ICE, [560, 610, 520][v], 1, 1.8, .4, tilt=1.0)
    hit(o, .001, ICE, 170 * vary(.05), .8, 3.4, .35, damp=1.3)
    grain(o, .05, .22, [(0, 0), (.02, 260), (.22, 0)], 2600, .8, .7, ms=(.2, .9), power=3)
    return o


@sfx('water_plop', 4, wet=.3, tail=.1)
def _(v):
    o = buf(.62)
    grain(o, 0, .05, [(0, 2500), (.05, 0)], 1900, .35, .8, ms=(.3, 1.5))
    r = [6.4, 7.4, 5.6, 6.9][v]
    bub(o, .012, r, 1, .55)
    bub(o, .05, r * .62, .4, .4)
    t = .13
    for _ in range(5 + v % 3):
        bub(o, t, R.uniform(1.9, 4.2), R.uniform(.05, .24), .25)
        t += R.uniform(.02, .085)
    return o


@sfx('fish_splash', 2, wet=.3)
def _(v):
    o = buf(.75)
    x = pink(.3)
    flt(x, cv(.3, (0, 900), (.05, 2600), (.3, 900)), .8, 'bp')
    put(o, shape(x, (0, 0), (.03, 1), (.12, .35), (.3, 0)), 0, 1.3)
    grain(o, 0, .42, [(0, 3000), (.08, 1600), (.42, 0)], [(0, 2600), (.42, 1700)], .8,
          ms=(.3, 1.6))
    for i in range(16):
        bub(o, .02 + R.random() ** 1.6 * .5, R.uniform(1.8, 5.5), R.uniform(.05, .32), .3)
    return o


@sfx('well_bucket', wet=.42, size=1.5, tail=.25)
def _(v):
    o = buf(1.5)
    creak(o, 0, .55, [(0, 22), (.3, 46), (.55, 30)], [(0, 0), (.15, .8), (.4, 1), (.55, 0)],
          330, .75, .3)
    hit(o, .6, WOOD, 235, .7, 3, .4)
    hit(o, .605, IRON, 700, .10, 1.5, .4, damp=3)
    bub(o, .68, 11, .5, .5)
    bub(o, .72, 7.5, .4, .4)
    for i in range(16):
        bub(o, .72 + R.random() * .6, R.uniform(2, 6), R.uniform(.05, .22), .3)
    return o


@sfx('rain_patter', 2, wet=.25)
def _(v):
    o = buf(1.2)
    dn = [(0, 0), (.25, 260), (.8, 220), (1.2, 0)]
    grain(o, 0, 1.2, dn, 1500, 1, 1.0, (.6, 1.8), (.6, 3.2), 2.8)
    for _ in range(9):
        bub(o, .1 + R.random() * .9, R.uniform(1.8, 3.4), R.uniform(.03, .13), .2)
    return o


@sfx('sign_creak', 3, wet=.3)
def _(v):
    o = buf(.95)
    f = [470, 520, 430][v]
    creak(o, 0, .36, [(0, 48), (.2, 105 + 9 * v), (.36, 70)],
          [(0, 0), (.1, .7), (.24, 1), (.36, 0)], f, 1, .16)
    creak(o, .46, .38, [(0, 88), (.18, 60), (.38, 38)],
          [(0, 0), (.12, .8), (.38, 0)], f * .94, .62, .2)
    return o


@sfx('string_pluck', 3, wet=.2)
def _(v):
    o = buf(.55)
    f = [147, 165, 139][v]
    x = buf(.5)
    L.strike(x, len(x), 0, .8, .4, 1, SR)
    ks = list(range(1, 13))
    y = modes(x, [f * k * math.sqrt(1 + .0009 * k * k) for k in ks],
              [abs(math.sin(k * math.pi * .23)) / k ** .9 for k in ks],
              [.34 / (1 + .32 * k) for k in ks], .002)
    put(o, y, 0, 1 / L.peak(y, len(y)))
    hit(o, .001, WOOD, 330, .3, 2.5, .5)
    return o


@sfx('hammer_tap', 3, wet=.25, tail=.08)
def _(v):
    o = buf(.24)
    hit(o, 0, WOOD, 300 * vary(.05), 1, 1.8, .4)
    hit(o, 0, IRON, 1250 * vary(.06), .2, 1.2, .3, damp=5)
    return o


@sfx('chimney_puff', 2, wet=.2, top=3500)
def _(v):
    o = buf(.7)
    for i, at in enumerate((0, .2, .37)):
        x = pink(.3)
        flt(x, cv(.3, (0, 260), (.06, 780 - 90 * i), (.3, 240)), .9)
        put(o, shape(x, (0, 0), (.035, 1), (.12, .4), (.3, 0)), at * vary(.05), [1, .7, .45][i])
    thump(o, .005, 92, .35, .14)
    return o


@sfx('bunny_hop', 2, wet=.14, tail=.05)
def _(v):
    o = buf(.3)
    for at, g in ((0, .8), (.105 + .015 * v, 1)):
        thump(o, at, 104 * vary(.08), g, .1)
        grain(o, at, .07, [(0, 2600), (.07, 0)], 1700, .5 * g, .9)
    return o


# ── Hayvanlar ──

def _meow(secs, f0, F1, F2, press, env, breath=.16):
    return speak(secs, f0, [F1, F2, [(0, 3300), (secs, 3000)], [(0, 4700)]], env,
                 breath, press, (1, .85, .55, .3), (3.6, 5, 6, 6), .012, .06)


@sfx('meow1', wet=.22)
def _(v):
    return _meow(.62, [(0, 430), (.1, 560), (.24, 690), (.42, 600), (.62, 400)],
                 [(0, 380), (.1, 600), (.28, 1180), (.46, 900), (.62, 520)],
                 [(0, 2300), (.12, 2250), (.3, 1750), (.62, 1050)],
                 [(0, .1), (.22, .55), (.4, .42), (.62, .05)],
                 [(0, 0), (.06, .3), (.2, 1), (.42, .72), (.62, 0)])


@sfx('meow2', wet=.22)
def _(v):  # "mrrp?" dil titretmeli, soran
    n = .44
    f = cv(n, (0, 380), (.2, 430), (.44, 760))
    o = _meow(n, f, [(0, 420), (.22, 620), (.44, 950)], [(0, 1700), (.44, 2150)],
              [(0, .15), (.3, .4), (.44, .2)],
              [(0, 0), (.05, .7), (.3, 1), (.39, .7), (.44, 0)])
    e = buf(n)
    for i in range(len(e)):
        t = i / SR
        d = max(0.0, 1 - t / .24)
        e[i] = 1 - .72 * d * (.5 + .5 * math.sin(2 * math.pi * 27 * t + 1.5 * math.sin(9 * t)))
    L.mul(o, e, len(e))
    return o


@sfx('meow3', wet=.22)
def _(v):
    return _meow(.8, [(0, 520), (.14, 640), (.3, 610), (.55, 520), (.8, 350)],
                 [(0, 360), (.2, 520), (.42, 1080), (.62, 820), (.8, 460)],
                 [(0, 2450), (.22, 2350), (.46, 1600), (.8, 950)],
                 [(0, .08), (.3, .4), (.55, .35), (.8, .02)],
                 [(0, 0), (.08, .45), (.36, 1), (.6, .6), (.8, 0)], .2)


@sfx('purr', wet=.06, tail=.04, top=3000, low=28)
def _(v):
    o = buf(1.9)
    x = buf(1.9)
    t = .02
    while t < 1.84:
        inn = t < .86
        ph = t / .86 if inn else (t - .94) / .9
        if .86 < t < .94:
            t = .94
            continue
        g = math.sin(math.pi * min(1, max(0, ph))) ** .6 * (.75 if inn else 1)
        L.strike(x, len(x), int(t * SR), R.uniform(1.6, 2.8), .8, g * vary(.25), SR)
        t += (1 / 23.5 if inn else 1 / 26.5) * vary(.05)
    y = modes(x, [58, 104, 176, 288, 470, 760], [.35, .6, 1, 1, .8, .5],
              [.05, .045, .04, .032, .025, .018])
    put(o, y, 0, 1 / L.peak(y, len(y)))
    b = pink(1.9)
    flt(b, 900, .8, 'bp')
    shape(b, (0, 0), (.4, .5), (.88, .08), (1.35, .7), (1.9, 0))
    put(o, b, 0, .16)
    return o


@sfx('cow_moo', 2, wet=.34, size=1.5, tail=.22, top=6000)
def _(v):
    n = 1.25
    p = [1, 1.08][v]
    return speak(n, [(0, 88 * p), (.2, 112 * p), (.65, 126 * p), (1.0, 118 * p), (n, 92 * p)],
                 [[(0, 240), (.25, 330), (.55, 520), (n, 340)],
                  [(0, 640), (.3, 780), (.6, 1080), (n, 760)], [(0, 2150)], [(0, 3000)]],
                 [(0, 0), (.12, .55), (.55, 1), (.95, .7), (n, 0)], .2,
                 [(0, .1), (.55, .55), (n, .08)], (1, .55, .2, .08), (4, 6, 8, 8), .014, .16)


@sfx('sheep_baa', 2, wet=.3, tail=.18, top=7000)
def _(v):
    n = .78
    p = [232, 262][v]
    f = buf(n)
    e = buf(n)
    base = cv(n, (0, 0), (.05, 1), (.4, .85), (n, 0))
    fb = cv(n, (0, p * .92), (.12, p * 1.05), (n, p * .84))
    ph = 0
    for i in range(len(f)):
        t = i / SR
        ph += 2 * math.pi * (7.6 + 1.6 * math.sin(4.1 * t)) / SR
        s = math.sin(ph)
        f[i] = fb[i] * (1 + .045 * s)
        e[i] = base[i] * (1 - .46 * (.5 - .5 * s))
    return speak(n, f, [[(0, 420), (.09, 760), (n, 690)], [(0, 1200), (.1, 1620), (n, 1500)],
                        [(0, 2550)], [(0, 3500)]], e, .3, .55, (1, .75, .4, .18),
                 (5, 7, 8, 8), .016, .22)


@sfx('duck_quack', 2, wet=.3)
def _(v):
    o = buf(.62)
    for i, at in enumerate((0, .22 + .03 * v)):
        n = .17
        p = 230 * vary(.05) * (1 - .07 * i)
        x = speak(n, [(0, p * .95), (.03, p * 1.12), (n, p * .72)],
                  [[(0, 620), (.05, 980), (n, 740)], [(0, 1500), (.05, 1850), (n, 1500)],
                   [(0, 2750)], [(0, 3900)]],
                  [(0, 0), (.018, 1), (.09, .7), (n, 0)], .35, .85, (1, .9, .5, .2),
                  (6, 7, 7, 6), .02, .45)
        put(o, x, at, [1, .72][i])
    return o


@sfx('duckling_peep', 2, wet=.3)
def _(v):
    o = buf(.36)
    for at, g in ((0, 1), (.15 + .02 * v, .75)):
        k = vary(.05)
        chirp(o, at, .1, [(0, 2350 * k), (.035, 3150 * k), (.1, 2500 * k)], g, .16, .14)
    return o


@sfx('frog_croak', 2, wet=.32)
def _(v):
    o = buf(.5)
    for i, (at, n) in enumerate(((0, .13), (.17, .24))):
        r = [54, 60][v]
        x = speak(n, [(0, r), (n, r * 1.28)],
                  [[(0, 480), (n, 640)], [(0, 1250), (n, 1500)], [(0, 2300)]],
                  [(0, 0), (.03, .8), (n * .7, 1), (n, 0)], .3, .95, (1, .6, .2), (9, 9, 7),
                  .03, .2)
        put(o, x, at, [.7, 1][i])
    return o


@sfx('owl_hoot', 2, wet=.6, size=1.7, tail=.4, top=3000)
def _(v):
    o = buf(1.6)
    p = [318, 292][v]
    for at, n, g in ((0, .34, .8), (.52, .16, .55), (.74, .58, 1)):
        x = speak(n, [(0, p * .93), (n * .3, p * 1.03), (n, p * .9)],
                  [[(0, p * 1.05)], [(0, 760)], [(0, 1500)]],
                  [(0, 0), (n * .28, 1), (n * .7, .75), (n, 0)], .55, .02, (1, .22, .08),
                  (2.2, 5, 5), .006)
        put(o, x, at, g)
    return o


@sfx('squirrel_chitter', 2, wet=.3)
def _(v):
    o = buf(.5)
    t = 0
    for i in range(6):
        n = .034
        k = vary(.08)
        x = speak(n, [(0, 1150 * k), (n, 620 * k)], [[(0, 2300 * k)], [(0, 3700)], [(0, 1200)]],
                  [(0, 0), (.006, 1), (n, 0)], .8, .7, (1, .5, .7), (4, 5, 4), .03, .4)
        put(o, x, t, vary(.2) * (1 - .07 * i))
        t += .055 * vary(.18) + .004 * i
    return o


@sfx('hedgehog_sniff', 2, wet=.14, top=6500)
def _(v):
    o = buf(.55)
    t = 0
    for i in range(5):
        n = .06 * vary(.15)
        x = pink(n)
        y = pink(n)
        c = 1150 if i % 2 else 1500
        flt(x, cv(n, (0, c * .8), (n, c * 1.25)), 2.2, 'bp')
        flt(y, cv(n, (0, 2600), (n, 3100)), 2.5, 'bp')
        put(x, y, 0, .5)
        put(o, shape(x, (0, 0), (n * .4, 1), (n, 0)), t, vary(.2) * (1 - .1 * i))
        t += .092 * vary(.12)
    return o


@sfx('bird_chirp', 4, wet=.45, tail=.22)
def _(v):
    o = buf(.62)
    k = vary(.04)
    if v == 0:  # serçe
        for at, g in ((0, .8), (.13, 1), (.3, .65)):
            chirp(o, at, .075, [(0, 3300 * k), (.02, 4500 * k), (.075, 2900 * k)], g, .1, .08)
    elif v == 1:  # baştankara, iki notalı
        for i, at in enumerate((0, .15, .3, .45)):
            f = (4300, 3350)[i % 2] * k
            chirp(o, at, .11, [(0, f * 1.05), (.03, f), (.11, f * .97)], 1 - .1 * i, .05, .05)
    elif v == 2:  # kısa tril
        for i in range(9):
            f = (3500 + 45 * i) * k
            chirp(o, i * .047, .036, [(0, f * 1.2), (.036, f * .86)],
                  .45 + .6 * math.sin(math.pi * (i + 1) / 10), .08, .05)
    else:  # ispinoz: inen, sonu kıvrık
        t = 0
        for i in range(5):
            f = (4600 - 420 * i) * k
            chirp(o, t, .062, [(0, f), (.03, f * 1.12), (.062, f * .8)], .7 + .07 * i, .09, .06)
            t += .078 * vary(.07)
        chirp(o, t, .14, [(0, 2500 * k), (.07, 3600 * k), (.14, 2700 * k)], 1, .1, .06)
    return o


def _bee(secs, f, g):
    e = [(0, 0), (secs * .45, 1), (secs, 0)]
    return speak(secs, f, [[(0, 420)], [(0, 1050)], [(0, 2300)]], e, .12, .5,
                 (1, .4, .13), (1.6, 2.5, 3), .02, .1)


@sfx('bee_buzz', 2, wet=.15, top=5000)
def _(v):
    n = 1.3
    p = [212, 236][v]
    pts, t = [], 0
    while t < n:
        s = -math.tanh((t - .6) * 5) * .055  # yanından geçiş
        pts.append((t, p * (1 + s + R.uniform(-.018, .018))))
        t += .07
    return _bee(n, pts, 1)


@sfx('hive_buzz', wet=.15, top=4000)
def _(v):
    n = 1.6
    o = buf(n)
    for i in range(9):
        p = R.uniform(165, 250)
        d = R.uniform(.7, 1.5)
        pts = [(t * .1, p * vary(.03)) for t in range(int(d * 10) + 1)]
        put(o, _bee(d, pts, 1), R.uniform(0, n - d), R.uniform(.35, 1))
    return shape(o, (0, 0), (.4, 1), (.9, .7), (n, 0))


# ── Ödül ve olay sesleri: hep aynı kalimba ──

@sfx('heart_pop', 3, wet=.2, tail=.12, top=7500)
def _(v):
    o = buf(.55)
    bub(o, 0, 6.2, .35, .5)
    tine(o, .012, ['D5', 'B4', 'E5'][v], 1, .42)
    return o


@sfx('gift_sparkle', 2, wet=.3, tail=.25, top=7500)
def _(v):
    o = buf(1.35)
    t = 0
    for i, n in enumerate([('G4', 'B4', 'D5', 'G5'), ('D4', 'A4', 'B4', 'E5')][v]):
        tine(o, t, n, [.8, .72, .85, 1][i] * vary(.06), .8)
        t += .092 * vary(.12) + .012 * i
    leaves(o, 0, .3, 2600, 500, 1, .10, .1)
    return o


@sfx('bulbs_twinkle', 3, wet=.3, tail=.22, top=7000)
def _(v):
    o = buf(1.1)
    t = 0
    for i, n in enumerate([('B4', 'E5', 'D5'), ('D5', 'A4', 'G5'), ('E5', 'B4', 'D5')][v]):
        tine(o, t, n, [1, .66, .8][i], .62)
        t += .16 * vary(.12)
    return o


@sfx('build_done', 2, wet=.25, tail=.2, top=7500)
def _(v):
    o = buf(1.15)
    hit(o, 0, WOOD, 330, .5, 1.8, .4)
    hit(o, .11, WOOD, 392, .6, 1.8, .4)
    for i, n in enumerate([('G3', 'D4', 'B4'), ('G3', 'E4', 'A4')][v]):
        tine(o, .215 + i * .026, n, [.8, .75, 1][i], .8)
    return o


@sfx('cake_ding', wet=.24, tail=.2, top=8000)
def _(v):
    o = buf(1.1)
    hit(o, 0, BRASS, 784, .5, 2.2, .1, tilt=1.4, damp=2.2, spread=.004, split=.002)
    tine(o, .0, 'G4', .7, .7)
    tine(o, .13, 'D5', .9, .8)
    return o


@sfx('season_chime', wet=.4, size=1.4, tail=.35, top=7000)
def _(v):
    o = buf(2.0)
    leaves(o, 0, 1.5, 1900, 420, 2, .22, .35)
    t = .12
    for i, n in enumerate(('G3', 'D4', 'A4', 'B4', 'E5')):
        tine(o, t, n, [.85, .8, .78, .9, .7][i], 1.15)
        t += .2 * vary(.08) + .015 * i
    return o


@sfx('door_bell', 2, wet=.3, tail=.2, top=7500)
def _(v):
    o = buf(1.1)
    for at, g in ((0, 1), (.13 + .02 * v, .55), (.3, .28)):
        hit(o, at, BRASS, 880 * vary(.002), g, 2.0, .15, tilt=1.25, damp=1.5, spread=.003,
            split=.0025)
    return o


@sfx('merchant_bell', wet=.32, tail=.22, top=7500)
def _(v):
    o = buf(1.25)
    for at, g in ((0, .8), (.15, .55), (.29, 1), (.47, .4)):
        hit(o, at, BRASS, 660 * vary(.002), g, 2.4, .18, tilt=1.2, damp=1.4, spread=.003,
            split=.003)
    hit(o, .0, WOOD, 300, .18, 3, .4)
    return o


@sfx('coins_pay', 3, wet=.16, tail=.08, top=8500)
def _(v):
    o = buf(.6)
    t = 0
    for i in range(4 + v % 2):
        f = R.uniform(1750, 2500)
        g = R.uniform(.55, 1) * (1 - .1 * i)
        hit(o, t, COIN, f, g, 1.3, .25, tilt=1.1, damp=1.2)
        hit(o, t + .001, WOOD, 380 * vary(.15), .35 * g, 2.2, .5)
        hit(o, t + R.uniform(.03, .05), COIN, f * 1.004, g * .22, 1.1, .3, tilt=1.1, damp=1.4)
        t += R.uniform(.055, .115)
    return o


# ── Arayüz: çok kısık, tahta ve dudak "pop"u ──

@sfx('place_snap', 3, wet=.08, tail=.03, top=6000)
def _(v):
    o = buf(.085)
    hit(o, 0, WOOD, [620, 680, 580][v], 1, 2.2, .3, damp=1.6)
    return o


@sfx('settings_tap', 2, wet=.08, tail=.03, top=5000)
def _(v):
    o = buf(.1)
    hit(o, 0, WOOD, [360, 390][v], 1, 3, .25, damp=1.4)
    return o


@sfx('ui_tick', 3, wet=.05, tail=.02, top=5500)
def _(v):
    o = buf(.06)
    hit(o, 0, WOOD, [760, 820, 710][v], 1, 2.6, .22, damp=2.2)
    return o


@sfx('ui_pop', 3, wet=.08, tail=.03, top=5000)
def _(v):
    o = buf(.12)
    bub(o, .002, [6.4, 5.7, 7.1][v], 1, .7)
    hit(o, 0, WOOD, 300, .2, 3.2, .4, damp=1.8)
    return o


# ── Kesme, kırma, sökme, yem, marangoz ──

@sfx('axe_hit', 3, wet=.38, size=1.3, tail=.18)
def _(v):
    o = buf(.36)
    f = [172, 188, 160][v]
    hit(o, 0, LOG, f, 1, 2.4, .5, tilt=.55)
    hit(o, .0005, LOG, f * 2.9, .5, 1.2, .7)
    hit(o, 0, IRON, 1900 * vary(.05), .07, .9, .3, damp=5)
    grain(o, .006, .14, [(0, 2400), (.03, 900), (.14, 0)], 2100, .55, .8, ms=(.3, 1.8))
    return o


@sfx('tree_fall', wet=.42, size=1.7, tail=.35)
def _(v):
    o = buf(1.75)
    creak(o, 0, .75, [(0, 13), (.35, 30), (.75, 95)], [(0, .3), (.4, .8), (.68, 1), (.75, 0)],
          205, .55, .4, LOG, 1.1)
    for at in (.05, .21, .4, .52, .6, .66):  # lif kopuşları
        hit(o, at, LOG, R.uniform(420, 900), R.uniform(.2, .5), .9, .8)
    x = pink(.75)
    flt(x, cv(.75, (0, 400), (.6, 1900), (.75, 900)), .7, 'bp')
    put(o, shape(x, (0, 0), (.62, 1), (.75, .2)), .1, .6)
    grain(o, .15, .8, [(0, 0), (.6, 1700), (.8, 600)], 2300, .7, .9)
    thump(o, .8, 52, 1.5, .4)
    hit(o, .8, LOG, 118, .8, 5, .5, damp=.9)
    leaves(o, .79, .85, 2200, 2600, 2, 1.0, .45)
    hit(o, .97, LOG, 260, .28, 2, .5)
    return o


@sfx('wood_drop', 3, wet=.28, tail=.12)
def _(v):
    o = buf(.72)
    t = 0
    for i in range(4 + v % 2):
        g = [1, .75, .85, .45, .28][i] * vary(.12)
        hit(o, t, LOG, R.uniform(270, 430), g, 2, .45, tilt=.65)
        if i < 2:
            thump(o, t, 95, .4 * g, .12)
        t += [.09, .13, .1, .08, .1][i] * vary(.2)
    return o


@sfx('pick_hit', 3, wet=.36, size=1.2, tail=.15)
def _(v):
    o = buf(.36)
    hit(o, 0, STONE, [760, 840, 690][v], 1, 1.1, .5, tilt=.6)
    hit(o, 0, IRON, [1320, 1420, 1240][v], .2, 1.1, .3, tilt=1.1, damp=2.6)
    hit(o, 0, STONE, 210, .7, 2.6, .4, damp=.7)
    grain(o, .01, .2, [(0, 1100), (.05, 420), (.2, 0)], 2300, .6, .7, ms=(.3, 1.6))
    return o


@sfx('rock_break', 2, wet=.38, size=1.4, tail=.2)
def _(v):
    o = buf(.95)
    thump(o, 0, 68, .8, .2)
    hit(o, 0, STONE, 330, 1, 1.6, .7, tilt=.45, damp=.7)
    grain(o, 0, .22, [(0, 5200), (.22, 0)], 1700, 1.0, 1.0, ms=(.4, 3))
    t = .06
    for i in range(13):  # yuvarlanan parçalar
        hit(o, t, STONE, R.uniform(520, 1700), .55 * (1 - i / 14) * vary(.4), 1.2, .55)
        t += R.uniform(.02, .075) * (1 + i * .06)
    return o


@sfx('pluck', 3, wet=.14, tail=.05, top=8000)
def _(v):
    o = buf(.36)
    grain(o, 0, .12, [(0, 300), (.09, 3200), (.12, 0)], [(0, 1500), (.12, 2700)], 1, .7,
          ms=(.3, 1.6))
    bub(o, .108, [8.5, 7.6, 9.2][v], .6, .6)
    thump(o, .108, 150, .4, .07)
    grain(o, .13, .18, [(0, 1600), (.18, 0)], 1000, .75, 1, ms=(.4, 3), power=2.8)
    return o


@sfx('feed_pour', 2, wet=.16, tail=.08, top=8000)
def _(v):
    o = buf(.95)
    dn = [(0, 0), (.12, 700), (.55, 850), (.95, 0)]
    grain(o, 0, .92, dn, [(0, 1700), (.92, 2300)], 1.2, .6, (.8, 2.5), (.3, 1.2), 1.4)
    x = buf(.92)
    grain(x, 0, .92, [(t, d * .35) for t, d in dn], 1200, 1, .8, ms=(.4, 1.2))
    y = modes(x, [260, 415, 640, 980, 1500], [1, .8, .6, .4, .25], [.06, .05, .04, .03, .02])
    put(o, y, 0, .22 / L.peak(y, len(y)))
    return o


@sfx('eat_munch', 3, wet=.1, tail=.04, top=6500)
def _(v):
    o = buf(.72)
    t = 0
    for i in range(3):
        k = vary(.12)
        x = buf(.13)
        grain(x, 0, .12, [(0, 900), (.03, 3600), (.12, 0)], 1500, 1, .9, ms=(.4, 2.2), power=2.6)
        flt(x, cv(.13, (0, 3300), (.05, 1500 * k), (.13, 700)), 1.3)
        put(o, x, t, [1, .85, .7][i])
        thump(o, t + .01, 170 * k, .15, .06)
        t += .225 * vary(.1)
    return o


@sfx('craft_saw', 2, wet=.16, tail=.08, top=7000)
def _(v):
    o = buf(1.12)
    t = 0
    for i in range(4):
        n = (.25, .2)[i % 2] * vary(.07)
        r = (215, 165)[i % 2]
        x = buf(n)
        L.stick(x, len(x), cv(n, (0, r * .5), (n * .5, r), (n, r * .55)),
                cv(n, (0, 0), (n * .3, 1), (n * .75, .8), (n, 0)), .45, SR)
        y = modes(x, [310, 540, 890, 1480, 2350, 3500], [.5, .7, 1, 1.3, 1.3, .9],
                  [.024, .022, .018, .014, .011, .008])
        put(o, y, t, (1, .7)[i % 2] / L.peak(y, len(y)))
        grain(o, t, n, [(0, 0), (n * .4, 2600), (n, 0)], 2300, 1.3, .6, ms=(.2, .8))
        t += n + .025
    return o


# ───────────────────────────── Ortam döngüleri ─────────────────────────────

AMB = {}


def amb(name, secs, loud=-20):
    def deco(fn):
        AMB[name] = (fn, secs, loud)
        return fn
    return deco


def drift(secs, lo, hi, step):
    """Gezinen değer: rüzgârın hiç düzenli olmayan kabarıp dinmesi."""
    pts, t = [], 0.0
    while t < secs + step:
        pts.append((t, lo + (hi - lo) * R.random() ** 1.3))
        t += step * R.uniform(.5, 1.5)
    return cv(secs, *pts)


def _wind(n, lo, hi, q, g, step):
    x = pink(n)
    flt(x, drift(n, lo, hi, step), q, 'bp')
    L.mul(x, drift(n, .25 * g, g, step * .8), len(x))
    return x


@amb('amb_air', 8)
def _(n):
    x = pink(n)
    flt(x, 420)
    flt(x, 420)
    return x


@amb('amb_wind', 12)
def _(n):
    o = buf(n)
    put(o, _wind(n, 180, 520, .8, 1, 1.6))
    put(o, _wind(n, 500, 1100, 1.6, .4, 1.1))
    leaves(o, 2, 5, 1800, 160, 3, .3, .3)
    leaves(o, 7, 4.5, 2000, 130, 2, .25, .3)
    return o


@amb('amb_storm_wind', 8)
def _(n):
    o = buf(n)
    put(o, _wind(n, 150, 520, .8, 1.2, .9))
    put(o, _wind(n, 420, 900, 3.2, .8, .8))
    put(o, _wind(n, 900, 1900, 1.2, .3, .5))
    return o


@amb('amb_snow', 8)
def _(n):  # karın boğduğu hava; arada daldan dökülen kar
    x = pink(n)
    flt(x, 260)
    o = put(buf(n), x)
    for at in (1.7, 5.6):
        grain(o, at, .5, [(0, 0), (.1, 700), (.5, 0)], 900, .12, .6, ms=(.5, 2))
    return o


def _far(o, wet, size=2.2):
    y = buf(len(o) / SR)
    L.outdoor(y, o, len(o), len(o), wet, size, SR)
    return y


@amb('amb_birds', 22, -13)
def _(n):
    o = buf(n)
    fn = SFX['bird_chirp'][0]
    # Beş ayrı kuş: her birinin kendi uzaklığı, ezgisi ve suskunluğu var.
    for g, sp, first, every in ((1, 1, .8, 6.5), (.5, 3, 2.6, 8), (.35, 0, 1.6, 4.2),
                                (.28, 2, 4.4, 7), (.18, 3, 6, 5.5)):
        t = first
        while t < n - .8:
            x = fn(sp)
            for r in range(1 + (R.random() < .4)):
                put(o, x, t + r * .75, g * vary(.2) / L.peak(x, len(x)))
            t += every * R.uniform(.6, 1.5)
    flt(o, 5200)
    o = _far(o, 1.1)
    x = pink(n)
    flt(x, 700)
    return put(o, x, 0, .10)


@amb('amb_crickets', 11, -15)
def _(n):
    o = buf(n)
    for g, f, per, k in ((1, 4150, .62, 3), (.55, 4480, .47, 3), (.4, 3900, .8, 4),
                         (.22, 4700, .36, 2)):
        t = R.random() * per
        while t < n - .2:
            if R.random() > .07:
                a = g * vary(.15)
                for i in range(k):
                    ff = f * vary(.004)
                    chirp(o, t + i * .021, .017, [(0, ff * 1.012), (.017, ff * .985)],
                          a * (.65 + .2 * i), .02, .2, jitter=.12)
            t += per * vary(.05)
    flt(o, 4600)
    o = _far(o, .9)
    x = pink(n)
    flt(x, 500)
    return put(o, x, 0, .16)


@amb('amb_water', 11, -18)
def _(n):
    o = buf(n)
    t = 0
    while t < n - .1:  # her boydan kabarcık, küme küme
        bub(o, t, 1.7 + 6.5 * R.random() ** 2.2, .5 * R.random() ** 2.4 + .015,
            R.uniform(.1, .4))
        t += R.expovariate(max(16, 40 + 20 * math.sin(t * 1.9) + 12 * math.sin(t * 4.3 + 1)))
    x = pink(n)
    flt(x, drift(n, 420, 900, .5), .8, 'bp')
    put(o, x, 0, .20)
    return o


@amb('amb_fire', 10, -17)
def _(n):
    x = pink(n)
    flt(x, drift(n, 150, 430, .14))
    L.mul(x, drift(n, .45, 1, .11), len(x))
    o = put(buf(n), x, 0, 1.3)
    grain(o, 0, n, [(0, 10), (n, 10)], 1500, .9, 1, (.8, 2.5), (.4, 2.4), 3.6)
    t = .6
    while t < n - .3:  # odunun çatlaması
        hit(o, t, WOOD, R.uniform(420, 1300), R.uniform(.08, .5) ** 1.5, 1, .8, damp=1.4)
        t += R.expovariate(1.5)
    return flt(o, 5000)


@amb('amb_bees', 10)
def _(n):
    o = buf(n)
    for i in range(16):
        d = R.uniform(2.6, 4.8)
        p = R.uniform(170, 245)
        pts = [(t * .16, p * vary(.035)) for t in range(int(d / .16) + 2)]
        put(o, _bee(d, pts, 1), (i + R.random()) / 16 * (n + 3) - 3, R.uniform(.3, .9) ** 1.3)
    x = pink(n)
    flt(x, 380)
    put(o, x, 0, .03)
    return flt(o, 2600)


@amb('amb_rain', 7)
def _(n):
    o = buf(n)
    c = lambda d: [(0, d), (n, d)]
    grain(o, 0, n, c(1500), 1700, .7, 1.1, (.6, 1.5), (.4, 2.4), 2.2)  # yaprakta
    grain(o, 0, n, c(60), 750, .8, .8, (.8, 2.2), (1.5, 6), 2.4)  # toprakta
    x = pink(n)
    flt(x, 1500, .6, 'bp')
    put(o, x, 0, .16)
    for _ in range(int(n * 6)):
        bub(o, R.random() * (n - .1), R.uniform(1.7, 3.6), R.uniform(.01, .07), .2)
    return flt(o, 6500)


# ───────────────────────────── Son işlem ─────────────────────────────

LOUD = 10 ** (-19 / 20)  # hepsi kulağa aynı yükseklikte; denge GardenAudio.mix'te
PEAK = 10 ** (-3.6 / 20)


def level(o, target):
    for _ in range(3):
        g = target / (L.loud(o, len(o), SR) or 1)
        for i in range(len(o)):
            o[i] *= g
        if L.peak(o, len(o)) > PEAK:
            L.warm(o, len(o), 1.0 / PEAK)
    p = L.peak(o, len(o))
    if p > PEAK:
        for i in range(len(o)):
            o[i] *= PEAK / p


def finish(x, wet, size, tail, top, low):
    n = len(x) / SR + tail
    x = put(buf(len(x) / SR + .0015), x, .0015)
    o = buf(n)
    L.outdoor(o, x, len(o), min(len(o), len(x)), wet, size, SR)
    flt(o, low, .71, 'hp')
    flt(o, top, .62)
    level(o, LOUD)
    # Sessiz kuyruğu kes, tıksız başlat ve bitir.
    end = len(o)
    while end > 200 and abs(o[end - 1]) < .0012:
        end -= 1
    end = min(len(o), end + int(.01 * SR))
    a, z = int(.003 * SR), min(int(.06 * SR), end // 4)
    r = [o[i] for i in range(end)]
    m = sum(r) / end
    r = [v - m for v in r]
    for i in range(a):
        r[i] *= .5 - .5 * math.cos(math.pi * i / a)
    for i in range(z):
        r[end - 1 - i] *= .5 - .5 * math.cos(math.pi * i / z)
    # Solmalardan sonra kalan DC'yi uçları sıfır bırakan bir eğriyle al.
    m = 2 * sum(r) / end
    return [v - m * (.5 - .5 * math.cos(2 * math.pi * i / end)) for i, v in enumerate(r)]


def loop(x, fade):
    n = len(x) - fade
    o = [x[i] for i in range(n)]
    for i in range(fade):
        k = i / fade * math.pi / 2
        o[i] = x[i] * math.sin(k) + x[n + i] * math.cos(k)
    m = sum(o) / n
    return [v - m for v in o]


def save(name, xs):
    d = array.array('h', [max(-32767, min(32767, round(v * 32767))) for v in xs])
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())


def start(name, v):
    s = zlib.crc32(('%s#%d' % (name, v)).encode())
    R.seed(s)
    L.seed(s)


def main():
    global SR
    want = sys.argv[1:]
    ok = lambda n: not want or any(n.startswith(w) for w in want)
    for name, (fn, n, post) in SFX.items():
        if ok(name):
            for v in range(n):
                start(name, v)
                save(name + ('_%d' % (v + 1) if v else ''), finish(fn(v), **post))
    SR = 22050
    for name, (fn, secs, loud) in AMB.items():
        if ok(name):
            start(name, 0)
            x = fn(secs + 1.0)
            flt(x, 35, .71, 'hp')
            level(x, 10 ** (loud / 20))
            save(name, loop(x, int(SR * 1.0)))


if __name__ == '__main__':
    main()
