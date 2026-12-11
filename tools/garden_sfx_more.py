#!/usr/bin/env python3
"""Aşk Bahçesi (Cozy Garden) ek ses efektleri ve yağmur ortam döngüsü üreticisi.

Yalnız Python standart kütüphanesiyle çalışır ve DSP/WAV yardımcılarını
`tools/garden_sfx.py` dosyasından içe aktarır (`garden_sfx.py` değiştirilmez).

Üretilen dosyalar (16-bit mono PCM WAV):
  - assets/sfx/garden/hammer_tap.wav      (44100 Hz, ~0.15 sn, yumuşak sıcak ahşap çekiç 'tok'u)
  - assets/sfx/garden/build_done.wav      (44100 Hz, ~0.70 sn, neşeli 3 notalı marimba/kalimba arpeji)
  - assets/sfx/garden/duckling_peep.wav   (44100 Hz, ~0.30 sn, iki minik tatlı ördek yavrusu 'piep piep'i)
  - assets/sfx/garden/hedgehog_sniff.wav  (44100 Hz, ~0.35 sn, 4 hızlı yumuşak kirpi koklaması)
  - assets/sfx/garden/rain_patter.wav     (44100 Hz, ~1.20 sn, yağmur başlangıcı için yumuşak sağanak esintisi)
  - assets/sfx/garden/amb_rain.wav        (22050 Hz,  6.00 sn, kesintisiz yumuşak bahçe yağmuru döngüsü)

Kullanım:
    python3 tools/garden_sfx_more.py
"""

import array
import math
import os
import random
import sys
import wave

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

import garden_sfx as gs  # noqa: E402

SR_ONE = gs.SR_ONE      # 44100 Hz (tüm tekil efektlerle birebir aynı)
SR_AMB = gs.SR_AMB      # 22050 Hz (mevcut tüm amb_*.wav dosyalarıyla birebir aynı)
RAIN_DUR = 6.0
RAIN_FRAMES = int(RAIN_DUR * SR_AMB)  # 132300 örnek (tam 6.000 sn)
TWO_PI = gs.TWO_PI
OUT_DIR = gs.OUT_DIR


# ═══════════════════════════════════════════════════════════════════════════════
# 1) hammer_tap.wav — Küçük ahşap çekiç vuruşu (~0.15 sn, sıcak, yormayan 'tok')
# ═══════════════════════════════════════════════════════════════════════════════


def make_hammer_tap():
    """~0.15 sn: Küçük çekicin tahtaya yumuşak, sıcak ahşap 'tok' vuruşu (tekrarda yormaz)."""
    rng = random.Random(4001)
    dur = 0.15
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Sıcak ahşap tahta gövde modları (metalik değil, hafif yuvarlak ahşap 'tok')
    modes = [
        (348.0, 1.00, 0.022, 0.0),
        (578.0, 0.58, 0.016, 0.45),
        (925.0, 0.30, 0.011, 1.15),
        (1410.0, 0.11, 0.006, 2.05),
    ]
    body = gs.modal_hit(
        0.13, SR_ONE, modes,
        pitch_drop=0.15, drop_tau=0.007, attack_ms=2.6,
    )
    gs.add_into(out, body, int(0.004 * SR_ONE), gain=0.95)

    # 2) Hafif sıcak alt-tahta dolgunluğu (boğuklaşmadan doğal tahta sıcaklığı)
    warmth = gs.modal_hit(
        0.085, SR_ONE, [(212.0, 0.36, 0.016, 0.2)],
        pitch_drop=0.20, drop_tau=0.008, attack_ms=3.0,
    )
    gs.add_into(out, warmth, int(0.004 * SR_ONE), gain=0.42)

    # 3) Yumuşak çekiç başı temas dokusu (sert klik olmadan sıcak ahşap teması)
    tn = int(0.020 * SR_ONE)
    raw_tap = gs.pink_noise(tn, rng)
    for i in range(tn):
        t = i / SR_ONE
        raw_tap[i] *= min(1.0, t / 0.0018) * math.exp(-t / 0.0036)
    tap = gs.svf_filter(gs.onepole_lp(raw_tap, SR_ONE, 2500.0), SR_ONE, 'band', 1120.0, q=1.35)
    gs.add_into(out, tap, int(0.003 * SR_ONE), gain=0.62)

    out = gs.hpf_dc(out, SR_ONE, fc=110.0)
    out = gs.onepole_lp(out, SR_ONE, 2500.0)
    out = gs.soft_reverb(out, SR_ONE, mix_wet=0.08, decay=0.18, damp_fc=1800.0)
    out = gs.apply_oneshot_envelope(out, SR_ONE, fade_in_ms=3.0, fade_out_ms=28.0)
    # Tekrarlı çaldığı için yormayacak yumuşak seviye (-20.8 dBFS aktif RMS)
    return gs.normalize_loudness(out, SR_ONE, target_rms_db=-20.8, max_peak_db=-5.5, gated=True)


# ═══════════════════════════════════════════════════════════════════════════════
# 2) build_done.wav — 3 notalı neşeli marimba/kalimba 'ta-da!' (~0.70 sn)
# ═══════════════════════════════════════════════════════════════════════════════


def _marimba_kalimba_note(dur, sr, freq, rng, amp=1.0, sustain=1.0):
    """Sıcak ahşap marimba + hafif kalimba tınısı (celesta kadar camımsı değil, organik)."""
    n = int(dur * sr)
    out = [0.0] * n
    sin = math.sin
    exp = math.exp

    # Marimba temel + sıcak kalimba 2. harmonik + karakteristik 4x tahta bar modu
    partials = [
        (1.000, 1.00, 0.165 * sustain, 0.0),
        (2.000, 0.28, 0.082 * sustain, 0.35),
        (3.990, 0.26, 0.032 * sustain, 1.05),
        (6.220, 0.055, 0.016 * sustain, 1.85),
    ]
    atk = max(1, int(0.0025 * sr))
    for ratio, p_amp, tau, phi0 in partials:
        f_base = freq * ratio
        if f_base >= 0.46 * sr:
            continue
        inv_tau = 1.0 / max(0.006, tau)
        phase = phi0
        drop = 0.014 if ratio == 1.0 else 0.0
        for i in range(n):
            t = i / sr
            f_now = f_base * (1.0 + drop * exp(-t / 0.008)) if drop else f_base
            phase += TWO_PI * f_now / sr
            env = exp(-t * inv_tau)
            if i < atk:
                env *= 0.5 - 0.5 * math.cos(math.pi * i / atk)
            out[i] += p_amp * sin(phase) * env

    # Yumuşak yün tokmak / kalimba parmak başlangıcı dokunuşu
    mn = min(n, int(0.016 * sr))
    m_raw = gs.pink_noise(mn, rng)
    for i in range(mn):
        t = i / sr
        m_raw[i] *= min(1.0, t / 0.0014) * exp(-t / 0.0032)
    mallet = gs.svf_filter(m_raw, sr, 'band', gs.clamp(freq * 2.0, 650.0, 2800.0), q=1.5)
    gs.add_into(out, mallet, 0, gain=0.16)

    return [v * amp for v in out]


def make_build_done():
    """~0.70 sn: Yükseltme tamamlandı — neşeli 3 notalı majör marimba/kalimba arpeji (C5-E5-G5)."""
    rng = random.Random(4002)
    dur = 0.70
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # Neşeli, kıvrak majör arpej: C5 -> E5 -> G5 (son nota hafifçe açılıp tatlıca süzülür)
    notes = [
        (0.006, 72, 0.24, 0.78, 0.80),   # C5 (523.3 Hz)
        (0.106, 76, 0.26, 0.88, 0.88),   # E5 (659.3 Hz)
        (0.214, 79, 0.47, 1.00, 1.45),   # G5 (784.0 Hz)
    ]
    for t0, midi_n, ndur, amp, sus in notes:
        note = _marimba_kalimba_note(ndur, SR_ONE, gs.midi_hz(midi_n), rng, amp=amp, sustain=sus)
        gs.add_into(out, note, int(t0 * SR_ONE))

    # Son notaya sıcak kalimba üst oktav ışıltısı (C6 dokunuşu)
    shimmer = _marimba_kalimba_note(0.34, SR_ONE, gs.midi_hz(84), rng, amp=0.22, sustain=1.05)
    gs.add_into(out, shimmer, int(0.220 * SR_ONE))

    out = gs.hpf_dc(out, SR_ONE, fc=95.0)
    out = gs.onepole_lp(out, SR_ONE, 5200.0)
    out = gs.soft_clip_buf(out, drive=1.06)
    out = gs.soft_reverb(out, SR_ONE, mix_wet=0.19, decay=0.31, damp_fc=3400.0)
    return gs.finalize_oneshot(out, fade_in_ms=3.5, fade_out_ms=65.0)


# ═══════════════════════════════════════════════════════════════════════════════
# 3) duckling_peep.wav — İki minik yüksek 'piep piep' (~0.30 sn, tatlı)
# ═══════════════════════════════════════════════════════════════════════════════


def _duckling_syllable(dur, sr, rng, f_pts, amp=1.0):
    """Tek bir tatlı, yumuşak ördek yavrusu 'piep' hecesi."""
    n = int(dur * sr)
    out = [0.0] * n
    sin = math.sin
    interp = gs.interp_curve
    smoothstep = gs.smoothstep

    phase = 0.0
    vib_phi = rng.uniform(0.0, TWO_PI)
    for i in range(n):
        t = i / sr
        u = i / n
        f = interp(f_pts, u)
        # Canlı ama zarif küçük sirinks titreşimi
        f *= 1.0 + 0.0085 * sin(TWO_PI * 44.0 * t + vib_phi)
        phase += TWO_PI * f / sr

        # Tatlı yükselen-süzülen zarf (sert saldırısız, tüylü)
        env = smoothstep(u / 0.16) * ((1.0 - smoothstep((u - 0.50) / 0.50)) ** 1.05)
        tone = sin(phase) + 0.16 * sin(2.0 * phase + 0.25) + 0.025 * sin(3.0 * phase + 0.6)
        out[i] = tone * env * amp

    # Gaga açılışında minik yumuşak 'p' hava dokunuşu (sentetik bip hissini kırar)
    pn = min(n, int(0.010 * sr))
    puff = gs.svf_filter(gs.pink_noise(pn, rng), sr, 'band', 2350.0, q=1.8)
    for i in range(pn):
        t = i / sr
        puff[i] *= min(1.0, t / 0.0018) * math.exp(-t / 0.0024)
    gs.add_into(out, puff, 0, gain=0.08 * amp)

    return out


def make_duckling_peep():
    """~0.30 sn: İki minik, yüksek ve tatlı ördek yavrusu 'piep piep'i."""
    rng = random.Random(4003)
    dur = 0.30
    n = int(dur * SR_ONE)
    out = [0.0] * n

    p1 = _duckling_syllable(
        0.088, SR_ONE, rng,
        f_pts=[(0.0, 2320.0), (0.24, 2940.0), (0.48, 3160.0), (0.78, 2840.0), (1.0, 2540.0)],
        amp=0.92,
    )
    p2 = _duckling_syllable(
        0.098, SR_ONE, rng,
        f_pts=[(0.0, 2480.0), (0.25, 3120.0), (0.50, 3360.0), (0.78, 3000.0), (1.0, 2680.0)],
        amp=1.00,
    )
    gs.add_into(out, p1, int(0.012 * SR_ONE))
    gs.add_into(out, p2, int(0.148 * SR_ONE))

    out = gs.hpf_dc(out, SR_ONE, fc=300.0)
    out = gs.onepole_lp(out, SR_ONE, 5400.0)
    out = gs.soft_reverb(out, SR_ONE, mix_wet=0.14, decay=0.24, damp_fc=3500.0)
    out = gs.apply_oneshot_envelope(out, SR_ONE, fade_in_ms=4.0, fade_out_ms=30.0)
    # Yüksek frekanslı tatlı sesin kulak tırmalamaması için -20.5 dBFS aktif RMS (squirrel_chitter ile uyumlu)
    return gs.normalize_loudness(out, SR_ONE, target_rms_db=-20.5, max_peak_db=-6.0, gated=True)


# ═══════════════════════════════════════════════════════════════════════════════
# 4) hedgehog_sniff.wav — 4 hızlı yumuşak kirpi koklaması (~0.35 sn, narin)
# ═══════════════════════════════════════════════════════════════════════════════


def _hedgehog_single_sniff(dur, sr, rng, nasal_fc, amp=1.0):
    """Tek bir yumuşak, meraklı küçük memeli burun çekme / koklama nefesi."""
    n = int(dur * sr)
    raw_p = gs.pink_noise(n, rng)
    raw_w = gs.onepole_lp([rng.uniform(-1.0, 1.0) for _ in range(n)], sr, 3000.0)
    src = [0.76 * raw_p[i] + 0.24 * raw_w[i] for i in range(n)]

    # Burun deliğinden içeri çekilen hava: yükselen sonra yumuşayan nazal bant
    nasal = gs.svf_mod_filter(
        src, sr, 'band',
        fc_fn=lambda t: nasal_fc * (0.86 + 0.26 * math.sin(math.pi * gs.clamp(t / dur, 0.0, 1.0))),
        q_fn=lambda t: 2.0,
        norm_bp=True,
        ctrl_step=16,
    )
    snout = gs.svf_filter(raw_p, sr, 'band', nasal_fc * 0.42, q=1.30, norm_bp=True)
    airy = gs.svf_filter(raw_w, sr, 'band', gs.clamp(nasal_fc * 1.65, 2000.0, 2900.0), q=1.25, norm_bp=True)

    fl_hz = rng.uniform(34.0, 44.0)
    fl_phi = rng.uniform(0.0, TWO_PI)
    sin = math.sin
    out = [0.0] * n
    for i in range(n):
        t = i / sr
        u = i / n
        # Asimetrik içe çekiş zarfı (hızlı yumuşak giriş, nazik sönüş)
        env = math.sin(math.pi * (u ** 0.70)) ** 1.40
        # Minik nemli burun titreşimi
        flutter = 0.82 + 0.18 * sin(TWO_PI * fl_hz * t + fl_phi)
        out[i] = (nasal[i] * 0.90 + snout[i] * 0.56 + airy[i] * 0.16) * env * flutter * amp

    # 3 minik yumuşak burun içi taneciği (snuffle dokusu, yumuşatılmış)
    for _ in range(3):
        pos = int(rng.uniform(0.16, 0.66) * max(1, n - 140))
        gl = rng.randint(60, 120)
        g_amp = rng.uniform(0.10, 0.18) * amp
        last = 0.0
        for j in range(gl):
            if pos + j < n:
                last += (rng.uniform(-1.0, 1.0) - last) * 0.22
                out[pos + j] += last * g_amp * sin(math.pi * j / gl)

    return out


def make_hedgehog_sniff():
    """~0.35 sn: 4 hızlı, yumuşak ve sevimli kirpi koklaması ('snf-snf-snf-snff')."""
    rng = random.Random(4004)
    dur = 0.35
    n = int(dur * SR_ONE)
    out = [0.0] * n

    sniffs = [
        (0.010, 0.052, 1380.0, 0.74),
        (0.084, 0.050, 1540.0, 0.94),
        (0.158, 0.054, 1460.0, 1.00),
        (0.236, 0.076, 1260.0, 0.80),
    ]
    for t0, sdur, fc, amp in sniffs:
        sn = _hedgehog_single_sniff(sdur, SR_ONE, rng, fc, amp=amp)
        gs.add_into(out, sn, int(t0 * SR_ONE))

    out = gs.hpf_dc(out, SR_ONE, fc=170.0)
    out = gs.onepole_lp(out, SR_ONE, 2900.0)
    out = gs.soft_clip_buf(out, drive=1.18)
    out = gs.soft_reverb(out, SR_ONE, mix_wet=0.08, decay=0.16, damp_fc=2200.0)
    out = gs.apply_oneshot_envelope(out, SR_ONE, fade_in_ms=4.5, fade_out_ms=34.0)
    return gs.normalize_loudness(out, SR_ONE, target_rms_db=-20.8, max_peak_db=-6.5, gated=True)


# ═══════════════════════════════════════════════════════════════════════════════
# 5) rain_patter.wav — Yağmur başlangıcı yumuşak sağanak esintisi (~1.20 sn)
# ═══════════════════════════════════════════════════════════════════════════════


def _soft_rain_droplet(sr, rng, fc, decay_s, amp, q=2.2):
    """Tek bir yumuşak yağmur damlası pıtırtısı (yaprak/toprak teması)."""
    dur = max(0.010, decay_s * 5.2)
    n = int(dur * sr)
    atk = max(1, int(0.0012 * sr))
    raw = [0.0] * n
    exp = math.exp
    uni = rng.uniform
    for i in range(n):
        t = i / sr
        env = exp(-t / decay_s)
        if i < atk:
            env *= 0.5 - 0.5 * math.cos(math.pi * i / atk)
        raw[i] = uni(-1.0, 1.0) * env
    ev = gs.svf_filter(raw, sr, 'band', fc, q=q, norm_bp=True)
    return [v * amp for v in ev]


def make_rain_patter():
    """~1.20 sn: Yağmurun başlarken bahçeden geçen tek yumuşak sağanak pıtırtısı."""
    rng = random.Random(4005)
    dur = 1.20
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Bahçe yapraklarına yaklaşan yumuşak yağmur perdesi (pembe + hafif kahverengi yatak)
    p1 = gs.onepole_lp(gs.pink_noise(n, rng), SR_ONE, 4800.0)
    p2 = gs.onepole_lp(gs.pink_noise(n, rng), SR_ONE, 5400.0)
    b1 = gs.brown_noise(n, rng, leak=0.986)

    body = gs.svf_mod_filter(
        [0.78 * p1[i] + 0.22 * b1[i] for i in range(n)],
        SR_ONE, 'band',
        fc_fn=lambda t: 620.0 + 520.0 * math.sin(math.pi * (gs.clamp(t / dur, 0.0, 1.0) ** 0.72)),
        q_fn=lambda t: 0.85,
        norm_bp=True,
        ctrl_step=16,
    )
    mist = gs.svf_mod_filter(
        p2, SR_ONE, 'band',
        fc_fn=lambda t: 1750.0 + 1350.0 * math.sin(math.pi * (gs.clamp(t / dur, 0.0, 1.0) ** 0.72)),
        q_fn=lambda t: 0.78,
        norm_bp=True,
        ctrl_step=16,
    )
    for i in range(n):
        u = i / n
        gust = math.sin(math.pi * (u ** 0.70)) ** 1.38
        out[i] = (body[i] * 0.76 + mist[i] * 0.56) * gust

    # 2) Yaprak ve toprağa düşen 46 yumuşak yağmur damlası pıtırtısı
    for _ in range(46):
        t_pos = rng.uniform(0.05, 1.04)
        u = t_pos / dur
        g_w = math.sin(math.pi * (u ** 0.72)) ** 1.15
        if rng.random() < 0.65:
            fc = rng.uniform(1650.0, 3650.0)
            dec = rng.uniform(0.0020, 0.0046)
            amp = rng.uniform(0.20, 0.48) * (0.35 + 0.65 * g_w)
            q = rng.uniform(1.8, 2.8)
        else:
            fc = rng.uniform(820.0, 1580.0)
            dec = rng.uniform(0.0038, 0.0075)
            amp = rng.uniform(0.18, 0.40) * (0.35 + 0.65 * g_w)
            q = rng.uniform(1.6, 2.4)
        drop = _soft_rain_droplet(SR_ONE, rng, fc, dec, amp, q=q)
        gs.add_into(out, drop, int(t_pos * SR_ONE))

    # 3) 4 minik sıvı yaprak damlası (yağmurun ıslak bahçe kimliği)
    for t_d, f0, ratio, bd, amp in (
        (0.28, 1080.0, 1.38, 0.028, 0.065),
        (0.49, 860.0, 1.44, 0.034, 0.080),
        (0.68, 1340.0, 1.34, 0.025, 0.060),
        (0.87, 940.0, 1.40, 0.030, 0.052),
    ):
        drip = gs.bubble_blip(bd, SR_ONE, f0, f0 * ratio, amp=amp, harm2=0.04)
        gs.add_into(out, drip, int(t_d * SR_ONE))

    out = gs.hpf_dc(out, SR_ONE, fc=115.0)
    out = gs.onepole_lp(out, SR_ONE, 5000.0)
    out = gs.soft_reverb(out, SR_ONE, mix_wet=0.16, decay=0.28, damp_fc=3200.0)
    return gs.finalize_oneshot(out, fade_in_ms=12.0, fade_out_ms=95.0)


# ═══════════════════════════════════════════════════════════════════════════════
# 6) amb_rain.wav — Kesintisiz yumuşak bahçe yağmuru döngüsü (6.00 sn, 22050 Hz)
# ═══════════════════════════════════════════════════════════════════════════════


def _rotate_to_clean_seam(loop):
    """Periyodik döngüyü en sakin sıfır geçişine döndürür (döngü sesini bozmadan dikiş Δ'sını sıfırlar)."""
    n = len(loop)
    best_i = 0
    best_score = 1e9
    for i in range(n):
        prev_v = loop[i - 1]
        cur_v = loop[i]
        # Hem değerlerin sıfıra yakınlığını hem de komşu örnek farkının küçüklüğünü ödüllendir
        score = abs(cur_v) + abs(prev_v) + 2.5 * abs(cur_v - prev_v)
        if score < best_score:
            best_score = score
            best_i = i
    if best_i == 0:
        return loop
    return loop[best_i:] + loop[:best_i]


def make_amb_rain():
    """6.00 sn, 22050 Hz: Kesintisiz yumuşak bahçe yağmuru döngüsü (pembe yatak + damlalar + yaprak damlaları)."""
    rng = random.Random(4006)
    warm = int(0.20 * SR_AMB)
    xf = int(1.00 * SR_AMB)
    total = warm + RAIN_FRAMES + xf
    t_off = warm / SR_AMB

    # 1) Ferah, tıssız ve uğultusuz pembe yağmur perdesi (rain_patter ile aynı tınıda, tam 6.0 sn periyodik LFO)
    p1 = gs.onepole_lp(gs.pink_noise(total, rng), SR_AMB, 4600.0)
    p2 = gs.onepole_lp(gs.pink_noise(total, rng), SR_AMB, 5200.0)

    fc_lfo = gs.periodic_lfo_fn(RAIN_DUR, [(1, 140.0), (2, 85.0)], rng)
    amp_lfo = gs.periodic_lfo_fn(RAIN_DUR, [(1, 0.060), (2, 0.035)], rng)

    body = gs.svf_mod_filter(
        p1, SR_AMB, 'band',
        fc_fn=lambda t: 880.0 + fc_lfo(t - t_off),
        q_fn=lambda t: 0.65,
        norm_bp=True,
        ctrl_step=16,
    )
    sheen = gs.svf_mod_filter(
        p2, SR_AMB, 'band',
        fc_fn=lambda t: 2380.0 + 1.45 * fc_lfo(t - t_off - 0.35),
        q_fn=lambda t: 0.72,
        norm_bp=True,
        ctrl_step=16,
    )

    bed = [0.0] * total
    for i in range(total):
        t = (i - warm) / SR_AMB
        mod = 1.0 + amp_lfo(t)
        bed[i] = (body[i] * 0.72 + sheen[i] * 0.56) * mod

    # Eşit güçlü (equal-power) çapraz geçiş: son 1.0 sn -> baş 1.0 sn, sınırda sıfır kesinti
    loop = gs.crossfade_loop(bed, warm, RAIN_FRAMES, xf, hpf_fc=210.0)

    # 2) 260 adet yumuşak, rastgele yağmur damlası pıtırtısı (döngüsel sarmalamalı)
    for _ in range(260):
        t_pos = rng.uniform(0.0, RAIN_DUR)
        kind = rng.random()
        if kind < 0.68:
            # Yaprak/çimen üstüne ince yumuşak damla tıkı
            fc = rng.uniform(1550.0, 3850.0)
            dec = rng.uniform(0.0020, 0.0046)
            amp = rng.uniform(0.075, 0.210)
            q = rng.uniform(1.8, 2.8)
        else:
            # Tahta/toprak üstüne biraz daha dolgun damla pıtırtısı
            fc = rng.uniform(820.0, 1650.0)
            dec = rng.uniform(0.0036, 0.0072)
            amp = rng.uniform(0.065, 0.175)
            q = rng.uniform(1.5, 2.3)
        drop = _soft_rain_droplet(SR_AMB, rng, fc, dec, amp, q=q)
        gs.add_into(loop, drop, int(t_pos * SR_AMB), gain=1.0, wrap=True)

    # 3) 15 adet ara sıra duyulan tatlı yaprak damlası ('pıp/plip', döngüsel sarmalamalı)
    drip_slots = [0.28, 0.74, 1.18, 1.62, 2.04, 2.48, 2.91, 3.34, 3.76, 4.18, 4.58, 4.96, 5.32, 5.62, 5.88]
    for ts in drip_slots:
        t_pos = (ts + rng.uniform(-0.09, 0.09)) % RAIN_DUR
        f0 = rng.uniform(680.0, 1520.0)
        f1 = f0 * rng.uniform(1.26, 1.54)
        bd = rng.uniform(0.022, 0.042)
        amp = rng.uniform(0.032, 0.072)
        drip = gs.bubble_blip(bd, SR_AMB, f0, f1, amp=amp, harm2=0.04)
        drip_pad = drip + [0.0] * int(0.14 * SR_AMB)
        drip_rev = gs.soft_reverb(drip_pad, SR_AMB, mix_wet=0.22, decay=0.28, damp_fc=3000.0)
        drip_rev = gs.hpf_dc(drip_rev, SR_AMB, fc=240.0)
        gs.add_into(loop, drip_rev, int(t_pos * SR_AMB), gain=1.0, wrap=True)

    # Döngü sınırı korumalı yumuşak alçak geçirgen filtre (klik bırakmaz, sıcak kadifemsi yağmur)
    loop = gs.periodic_onepole_lp(loop, SR_AMB, 4600.0)

    assert len(loop) == RAIN_FRAMES
    mean = sum(loop) / RAIN_FRAMES
    zero_dc = [v - mean for v in loop]
    normed = gs.normalize_loudness(zero_dc, SR_AMB, target_rms_db=-22.0, max_peak_db=-3.0, gated=False)
    return _rotate_to_clean_seam(normed)


# ═══════════════════════════════════════════════════════════════════════════════
# Üretim, Doğrulama ve Referans Karşılaştırmalı Analiz
# ═══════════════════════════════════════════════════════════════════════════════

SOUNDS = [
    ('hammer_tap', make_hammer_tap, SR_ONE, 'one-shot', 'Küçük ahşap çekiç tahta "tok"u (yormayan)'),
    ('build_done', make_build_done, SR_ONE, 'one-shot', '3 notalı neşeli marimba/kalimba arpeji (C5-E5-G5)'),
    ('duckling_peep', make_duckling_peep, SR_ONE, 'one-shot', 'İki minik yüksek tatlı ördek yavrusu "piep piep"i'),
    ('hedgehog_sniff', make_hedgehog_sniff, SR_ONE, 'one-shot', '4 hızlı yumuşak kirpi koklaması'),
    ('rain_patter', make_rain_patter, SR_ONE, 'one-shot', 'Yağmur başlangıcı için yumuşak sağanak pıtırtısı'),
    ('amb_rain', make_amb_rain, SR_AMB, 'ambient', 'Kesintisiz 6.0 sn yumuşak bahçe yağmuru döngüsü'),
]

REF_ONESHOTS = [
    'bird_chirp.wav',
    'heart_pop.wav',
    'fence_tap.wav',
    'bulbs_twinkle.wav',
    'bush_rustle.wav',
]

REF_AMBIENTS = [
    'amb_birds.wav',
    'amb_snow.wav',
    'amb_water.wav',
]


def analyze_wav(path, is_ambient=False):
    """WAV dosyasının biçim, süre, tepe, aktif/tüm RMS, sınır klik/dikiş ve bant enerjilerini ölçer."""
    with wave.open(path, 'rb') as wf:
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        sr = wf.getframerate()
        nf = wf.getnframes()
        raw = wf.readframes(nf)
    pcm = array.array('h')
    pcm.frombytes(raw)
    if sys.byteorder == 'big':
        pcm.byteswap()
    floats = [s / 32767.0 for s in pcm]

    peak = max(abs(v) for v in floats) if floats else 0.0
    gated_rms = gs.measure_gated_rms(floats, sr, 30.0)
    whole_rms = gs.measure_whole_rms(floats)
    dc = sum(floats) / len(floats) if floats else 0.0
    seam = abs(floats[-1] - floats[0]) if floats else 0.0

    # Normal komşu örnek farkı (dikiş tıklamasını nesnel olarak kıyaslamak için)
    step_deltas = [abs(floats[i] - floats[i - 1]) for i in range(1, len(floats))]
    mean_step = sum(step_deltas) / max(1, len(step_deltas))
    max_step = max(step_deltas) if step_deltas else 0.0

    # Döngü kenar RMS dengesi (ilk 50 ms vs son 50 ms)
    edge_n = min(len(floats) // 4, max(1, int(0.050 * sr)))
    edge_start_db = gs.lin_to_db(gs.measure_whole_rms(floats[:edge_n]))
    edge_end_db = gs.lin_to_db(gs.measure_whole_rms(floats[-edge_n:]))

    lo = gs.svf_filter(floats, sr, 'low', 300.0, q=0.707)
    mid = gs.svf_filter(floats, sr, 'band', 700.0, q=0.8)
    himid = gs.svf_filter(floats, sr, 'band', 2100.0, q=0.8)
    hi = gs.svf_filter(floats, sr, 'high', 3500.0, q=0.707)
    tot = sum(v * v for v in floats) + 1e-12

    bins = 12
    step = max(1, len(floats) // bins)
    chars = ' .:-=+*#%@'
    mx = peak + 1e-12
    env = ''
    for b in range(bins):
        seg = floats[b * step:(b + 1) * step]
        r = math.sqrt(sum(v * v for v in seg) / max(1, len(seg))) / mx
        env += chars[min(len(chars) - 1, int(r * len(chars) * 1.4))]

    return {
        'ch': ch,
        'sw': sw,
        'sr': sr,
        'dur': nf / sr,
        'peak_db': gs.lin_to_db(peak),
        'gated_rms_db': gs.lin_to_db(gated_rms),
        'whole_rms_db': gs.lin_to_db(whole_rms),
        'rms_db': gs.lin_to_db(whole_rms if is_ambient else gated_rms),
        'dc': dc,
        'start': floats[0] if floats else 0.0,
        'end': floats[-1] if floats else 0.0,
        'seam': seam,
        'mean_step': mean_step,
        'max_step': max_step,
        'edge_diff_db': abs(edge_end_db - edge_start_db),
        'bands': (
            100.0 * sum(v * v for v in lo) / tot,
            100.0 * sum(v * v for v in mid) / tot,
            100.0 * sum(v * v for v in himid) / tot,
            100.0 * sum(v * v for v in hi) / tot,
        ),
        'env': env,
        'size': os.path.getsize(path),
    }


def print_row(tag, fname, st):
    b_lo, b_mid, b_hm, b_hi = st['bands']
    print(
        f"{tag:4s} {fname:20s} {st['ch']}ch/{st['sw']*8}b/{st['sr']:5d} "
        f"{st['dur']:6.3f}s {st['peak_db']:8.2f} {st['gated_rms_db']:7.2f} {st['whole_rms_db']:7.2f} "
        f"{st['seam']:8.5f} ({b_lo:4.1f}/{b_mid:4.1f}/{b_hm:4.1f}/{b_hi:4.1f}%) [{st['env']}]"
    )


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    generated = []
    for name, fn, sr, kind, _desc in SOUNDS:
        samples = fn()
        fname = name + '.wav'
        path = os.path.join(OUT_DIR, fname)
        gs.write_wav(path, samples, sr)
        generated.append((fname, path, sr, kind))

    header = (
        f"{'Tip':4s} {'Dosya':20s} {'Biçim':13s} "
        f"{'Süre':>7s} {'Tepe dB':>8s} {'gRMS dB':>7s} {'wRMS dB':>7s} "
        f"{'Seam Δ':>8s} {'Bantlar (L/M/HM/H)':>25s} {'Zarf':14s}"
    )
    print(header)
    print('-' * len(header))
    for fname in REF_ONESHOTS:
        path = os.path.join(OUT_DIR, fname)
        if os.path.exists(path):
            print_row('REF', fname, analyze_wav(path, is_ambient=False))
    for fname in REF_AMBIENTS:
        path = os.path.join(OUT_DIR, fname)
        if os.path.exists(path):
            print_row('REF', fname, analyze_wav(path, is_ambient=True))
    print('-' * len(header))

    rain_st = None
    for fname, path, sr, kind in generated:
        is_amb = (kind == 'ambient')
        st = analyze_wav(path, is_ambient=is_amb)
        assert st['ch'] == 1 and st['sw'] == 2 and st['sr'] == sr, f'Biçim uyuşmazlığı: {fname}'
        if not is_amb:
            assert abs(st['start']) < 1e-3 and abs(st['end']) < 1e-3, f'Uç klik riski: {fname}'
        else:
            rain_st = st
        print_row('NEW', fname, st)

    if rain_st is not None:
        print('-' * len(header))
        print(
            f"amb_rain.wav seam check: |sample[-1] - sample[0]| = {rain_st['seam']:.6f} "
            f"(start={rain_st['start']:+.6f}, end={rain_st['end']:+.6f}; "
            f"mean adjacent |Δ| = {rain_st['mean_step']:.6f}, max adjacent |Δ| = {rain_st['max_step']:.6f}; "
            f"50ms edge RMS diff = {rain_st['edge_diff_db']:.2f} dB; DC = {rain_st['dc']:+.6f})"
        )


if __name__ == '__main__':
    main()
