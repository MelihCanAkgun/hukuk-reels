#!/usr/bin/env python3
"""Aşk Bahçesi tüccar, pasta, mevsim ve arayüz sesleri.

merchant_bell  tezgâh açılınca iki vuruşluk pirinç el çanı
coins_pay      avuçtan tezgâha dökülen üç-dört altın
cake_ding      pasta tezgâhının fırın zili, ardından küçük parıltı
season_chime   mevsim değişince yukarı çıkan yumuşak rüzgâr çanı
place_snap     eşya mıknatısla hizalanınca çok kısa, hafif tahta tıkı
settings_tap   ayar düğmesinde yumuşak tık

Kullanım:
    python3 tools/garden_sfx_ui.py
"""

import math
import os
import random

import garden_sfx as gs

SR = gs.SR_ONE


def _buf(secs):
    return [0.0] * int(SR * secs)


def _ping(out, at, freq, amp, decay, partials, attack=0.002):
    """Sönümlü kısmi sesler: partials = [(oran, genlik, sönüm çarpanı)]."""
    i0 = int(at * SR)
    for ratio, a, d in partials:
        f = freq * ratio
        if f > SR * 0.45:
            continue
        w, tau = 2 * math.pi * f / SR, decay * d
        n = min(len(out) - i0, int(tau * 7 * SR))
        for i in range(n):
            t = i / SR
            out[i0 + i] += amp * a * min(1.0, t / attack) * math.exp(-t / tau) * math.sin(w * i)


def _noise(out, at, secs, amp, cutoff, rng, decay):
    i0, y = int(at * SR), 0.0
    k = 1 - math.exp(-2 * math.pi * cutoff / SR)
    for i in range(min(len(out) - i0, int(secs * SR))):
        y += k * (rng.uniform(-1, 1) - y)
        out[i0 + i] += amp * y * math.exp(-i / SR / decay)


_BELL = [(0.5, 0.25, 1.3), (1.0, 1.0, 1.0), (1.19, 0.35, 0.8), (1.5, 0.3, 0.7),
         (2.0, 0.45, 0.6), (2.74, 0.22, 0.4), (3.76, 0.1, 0.25)]
_COIN = [(1.0, 1.0, 1.0), (1.52, 0.6, 0.8), (2.31, 0.45, 0.6), (3.17, 0.2, 0.4)]
_SOFT = [(1.0, 1.0, 1.0), (2.0, 0.22, 0.6), (3.0, 0.08, 0.4)]


def make_merchant_bell():
    out = _buf(1.25)
    rng = random.Random(4101)
    for at, amp in ((0.0, 1.0), (0.17, 0.6), (0.36, 0.9)):
        _ping(out, at, 1046.5, amp, 0.2, _BELL)
        _noise(out, at, 0.012, amp * 0.25, 5000, rng, 0.004)
    return gs.finalize_oneshot(out, fade_in_ms=1.0, fade_out_ms=200.0)


def make_coins_pay():
    out = _buf(0.55)
    rng = random.Random(4102)
    for at, f, amp in ((0.0, 2350, 0.8), (0.07, 2790, 1.0), (0.13, 2510, 0.7), (0.215, 3130, 0.85)):
        _ping(out, at, f, amp, 0.05, _COIN, attack=0.001)
        _noise(out, at, 0.01, amp * 0.3, 6000, rng, 0.003)
    return gs.finalize_oneshot(out, fade_in_ms=1.0, fade_out_ms=120.0)


def make_cake_ding():
    out = _buf(1.1)
    _ping(out, 0.0, 1568.0, 1.0, 0.26, _SOFT)
    for i, f in enumerate((2093.0, 2637.0, 3136.0)):
        _ping(out, 0.14 + i * 0.075, f, 0.32, 0.12, _SOFT)
    return gs.finalize_oneshot(out, fade_in_ms=1.0, fade_out_ms=200.0)


def make_season_chime():
    out = _buf(2.0)
    for i, f in enumerate((587.33, 739.99, 880.0, 1174.66, 1479.98)):
        _ping(out, i * 0.14, f, 0.7 + 0.06 * i, 0.38, _SOFT, attack=0.006)
        _ping(out, i * 0.14 + 0.004, f * 1.004, 0.3, 0.34, _SOFT, attack=0.006)
    return gs.finalize_oneshot(out, fade_in_ms=4.0, fade_out_ms=500.0)


def make_place_snap():
    out = _buf(0.07)
    rng = random.Random(4105)
    _ping(out, 0.0, 720, 1.0, 0.011, [(1.0, 1.0, 1.0), (2.4, 0.3, 0.5)], attack=0.001)
    _noise(out, 0.0, 0.02, 0.4, 3200, rng, 0.004)
    return gs.finalize_oneshot(out, fade_in_ms=0.6, fade_out_ms=20.0)


def make_settings_tap():
    out = _buf(0.12)
    rng = random.Random(4106)
    _ping(out, 0.0, 520, 1.0, 0.016, _SOFT, attack=0.0015)
    _ping(out, 0.032, 780, 0.7, 0.018, _SOFT, attack=0.0015)
    _noise(out, 0.0, 0.01, 0.15, 2500, rng, 0.003)
    return gs.finalize_oneshot(out, fade_in_ms=1.0, fade_out_ms=30.0)


if __name__ == '__main__':
    for name, fn in (
            ('merchant_bell', make_merchant_bell),
            ('coins_pay', make_coins_pay),
            ('cake_ding', make_cake_ding),
            ('season_chime', make_season_chime),
            ('place_snap', make_place_snap),
            ('settings_tap', make_settings_tap)):
        path = os.path.join(gs.OUT_DIR, name + '.wav')
        gs.write_wav(path, fn(), SR)
        print(path)
