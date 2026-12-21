#!/usr/bin/env python3
"""Aşk Bahçesi çiftlik hayvanı sesleri: cow_moo.wav ve sheep_baa.wav.

Kaynak-filtre sesi garden_sfx.py'den gelir (kedi miyavıyla aynı yöntem).

Kullanım:
    python3 tools/garden_sfx_farm.py
"""

import os
import random

import garden_sfx as gs


def make_cow_moo():
    """Kısa, yumuşak 'mmuuu': kapalı dudaktan açılan pes ünlü."""
    f0 = [(0.0, 118), (0.18, 138), (0.45, 168), (0.75, 158), (1.0, 122)]
    f1 = [(0.0, 270), (0.22, 330), (0.5, 520), (0.8, 440), (1.0, 300)]
    f2 = [(0.0, 760), (0.25, 820), (0.5, 1040), (0.8, 900), (1.0, 760)]
    f3 = [(0.0, 2100), (0.5, 2350), (1.0, 2150)]
    env = [(0.0, 0.0), (0.10, 0.45), (0.30, 0.85), (0.55, 1.0), (0.82, 0.6), (1.0, 0.0)]
    raw = gs._synth_meow(1.05, f0, (f1, f2, f3), env, random.Random(3101),
                         vibrato_hz=4.6, vibrato_depth=0.012, breath_level=0.05, nasal_end=0.26)
    return gs.finalize_oneshot(raw, fade_in_ms=18.0, fade_out_ms=110.0)


def make_sheep_baa():
    """Titrek 'be-e-eh'."""
    f0 = [(0.0, 300), (0.12, 345), (0.5, 335), (0.85, 300), (1.0, 270)]
    f1 = [(0.0, 420), (0.12, 720), (0.5, 780), (1.0, 640)]
    f2 = [(0.0, 1300), (0.15, 1800), (0.6, 1720), (1.0, 1560)]
    f3 = [(0.0, 2500), (0.5, 2750), (1.0, 2600)]
    env = [(0.0, 0.0), (0.07, 0.7), (0.2, 1.0), (0.6, 0.8), (0.88, 0.35), (1.0, 0.0)]
    raw = gs._synth_meow(0.72, f0, (f1, f2, f3), env, random.Random(3102),
                         vibrato_hz=6.0, vibrato_depth=0.006,
                         trill_hz=11.5, trill_end=1.0, trill_amp_depth=0.55, trill_f_depth=0.035,
                         breath_level=0.07, nasal_end=0.08)
    return gs.finalize_oneshot(raw, fade_in_ms=6.0, fade_out_ms=60.0)


if __name__ == '__main__':
    for name, fn in (('cow_moo', make_cow_moo), ('sheep_baa', make_sheep_baa)):
        path = os.path.join(gs.OUT_DIR, name + '.wav')
        gs.write_wav(path, fn(), gs.SR_ONE)
        print(path)
