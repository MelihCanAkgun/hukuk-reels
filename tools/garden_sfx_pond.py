#!/usr/bin/env python3
"""Aşk Bahçesi (Cozy Garden) gölet ve kış fırtınası ses efektleri üreticisi.

Yalnız Python standart kütüphanesiyle çalışır ve DSP/WAV yardımcılarını
`tools/garden_sfx.py` ile `tools/garden_sfx_more.py` dosyalarından içe aktarır
(mevcut araç dosyaları değiştirilmez).

Üretilen dosyalar (16-bit mono PCM WAV):
  - assets/sfx/garden/frog_croak.wav     (44100 Hz, ~0.35 sn, iki hızlı sıcak kurbağa "rib-bit"i)
  - assets/sfx/garden/fish_splash.wav    (44100 Hz, ~0.45 sn, küçük balığın sıçrayıp parlak damlacıklarla suya düşüşü)
  - assets/sfx/garden/amb_storm_wind.wav (22050 Hz,  8.00 sn, kesintisiz yumuşak kış tipi rüzgârı döngüsü)

Kullanım:
    python3 tools/garden_sfx_pond.py
"""

import math
import os
import random
import sys
import wave

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

import garden_sfx as gs       # noqa: E402
import garden_sfx_more as gsm  # noqa: E402

SR_ONE = gs.SR_ONE      # 44100 Hz (tüm tekil efektlerle birebir aynı)
SR_AMB = gs.SR_AMB      # 22050 Hz (amb_wind.wav ile birebir aynı)
STORM_DUR = 8.0
STORM_FRAMES = int(STORM_DUR * SR_AMB)  # 176400 örnek (tam 8.000 sn)
TWO_PI = gs.TWO_PI
OUT_DIR = gs.OUT_DIR


# ═══════════════════════════════════════════════════════════════════════════════
# 1) frog_croak.wav — Sevimli küçük bahçe kurbağası "rib-bit!" (~0.35 sn)
# ═══════════════════════════════════════════════════════════════════════════════


def _frog_croak_syllable(dur, sr, rng, pulse_pts, f1_pts, f2_pts, env_pts, amp=1.0):
    """Tek bir sıcak, sevimli küçük kurbağa vıraklama hecesi.

    Yuvarlatılmış ses teli darbeleri (~54-88 Hz) küçük şişkin ses kesesini
    (F1 ~540-1060 Hz, F2 ~1380-2280 Hz) belirgin vıraklama nabızlarıyla çınlatır;
    alt bas uğultusu ve sert vızıltı olmadan dostane, canlı bir "rib" / "bit" verir.
    """
    n = int(dur * sr)
    exc = [0.0] * n
    sac_tone = [0.0] * n
    breath_gate = [0.0] * n

    sin = math.sin
    exp = math.exp
    interp = gs.interp_curve

    pulse_phase = 0.0
    prev_glottal = 0.0
    pulse_amp = 1.0
    pulse_env = 0.0
    pulse_decay = exp(-1.0 / (0.0038 * sr))
    sac_phase = 0.0
    sac_phase2 = 0.0

    for i in range(n):
        u = i / n
        f_pulse = interp(pulse_pts, u)
        f1 = interp(f1_pts, u)
        env = interp(env_pts, u)

        pulse_phase += f_pulse / sr
        if pulse_phase >= 1.0:
            pulse_phase -= 1.0
            pulse_amp = rng.uniform(0.88, 1.12)
            pulse_env = 1.0
        else:
            pulse_env *= pulse_decay

        # Dar ama yumuşak yuvarlatılmış ses teli darbesi + hafif ağız ışıması türevi
        # (F2'yi parlaklaştırıp net 'rib-bit' tınısı verir, sert testere vızıltısı üretmez)
        if pulse_phase < 0.28:
            gp = pulse_phase / 0.28
            glottal = (sin(math.pi * gp) ** 1.65) * pulse_amp
        else:
            glottal = 0.0

        rad = glottal - 0.68 * prev_glottal
        prev_glottal = glottal
        exc[i] = rad * env

        # Darbeyle canlanan sıcak ses kesesi (vocal sac) rezonansı
        sac_phase += TWO_PI * f1 / sr
        sac_phase2 += TWO_PI * (f1 * 2.02) / sr
        p_mod = 0.08 + 0.92 * pulse_env
        sac_tone[i] = (sin(sac_phase) + 0.26 * sin(sac_phase2 + 0.35)) * p_mod * env * pulse_amp
        breath_gate[i] = p_mod * env

    # Kayan 3 ses kesesi / ağız boşluğu formantı (Klatt paralel polarite: sıcak ve temiz)
    b1 = gs.svf_mod_filter(
        exc, sr, 'band',
        fc_fn=lambda t: interp(f1_pts, gs.clamp(t / dur, 0.0, 1.0)),
        q_fn=lambda t: 6.2,
        norm_bp=True,
        ctrl_step=16,
    )
    b2 = gs.svf_mod_filter(
        exc, sr, 'band',
        fc_fn=lambda t: interp(f2_pts, gs.clamp(t / dur, 0.0, 1.0)),
        q_fn=lambda t: 5.2,
        norm_bp=True,
        ctrl_step=16,
    )
    b_mid = gs.svf_mod_filter(
        exc, sr, 'band',
        fc_fn=lambda t: interp(f1_pts, gs.clamp(t / dur, 0.0, 1.0)) * 1.52,
        q_fn=lambda t: 4.4,
        norm_bp=True,
        ctrl_step=16,
    )

    # Organik canlılık için çok hafif gırtlak hava dokusu
    air = gs.svf_filter(gs.onepole_lp(gs.pink_noise(n, rng), sr, 3000.0), sr, 'band', 1700.0, q=1.5)

    out = [0.0] * n
    for i in range(n):
        formants = b1[i] * 1.12 - b2[i] * 1.08 + b_mid[i] * 0.40
        out[i] = (formants * 1.35 + sac_tone[i] * 0.17 + air[i] * breath_gate[i] * 0.08) * amp

    return out


def make_frog_croak():
    """~0.35 sn: Küçük sevimli gölet kurbağasının iki hızlı, sıcak darbeli 'rib-bit!'i."""
    rng = random.Random(5001)
    dur = 0.35
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1. hece ("rib-"): kısa, sıcak, belirgin darbeli ve hafifçe yükselen vıraklama
    c1 = _frog_croak_syllable(
        dur=0.095, sr=SR_ONE, rng=rng,
        pulse_pts=[(0.0, 54.0), (0.55, 66.0), (1.0, 74.0)],
        f1_pts=[(0.0, 520.0), (0.35, 680.0), (0.76, 830.0), (1.0, 770.0)],
        f2_pts=[(0.0, 1340.0), (0.40, 1680.0), (0.80, 1940.0), (1.0, 1800.0)],
        env_pts=[(0.0, 0.0), (0.14, 0.85), (0.46, 1.00), (0.78, 0.72), (1.0, 0.0)],
        amp=0.92,
    )

    # 2. hece ("-bit!"): biraz daha hızlı nabızlı, parlak ve neşeli yukarı kıvrılan karşılık
    c2 = _frog_croak_syllable(
        dur=0.116, sr=SR_ONE, rng=rng,
        pulse_pts=[(0.0, 64.0), (0.50, 78.0), (1.0, 90.0)],
        f1_pts=[(0.0, 595.0), (0.32, 785.0), (0.72, 1020.0), (0.90, 1080.0), (1.0, 965.0)],
        f2_pts=[(0.0, 1500.0), (0.36, 1920.0), (0.75, 2280.0), (1.0, 2060.0)],
        env_pts=[(0.0, 0.0), (0.12, 0.82), (0.44, 1.00), (0.78, 0.76), (1.0, 0.0)],
        amp=1.00,
    )

    gs.add_into(out, c1, int(0.014 * SR_ONE))
    gs.add_into(out, c2, int(0.156 * SR_ONE))

    # Alt uğultuyu tamamen temizle (kaba/boğuk olmasın), sıcak ve dostane kalsın
    out = gs.hpf_dc(out, SR_ONE, fc=245.0)
    out = gs.onepole_lp(out, SR_ONE, 3400.0)
    out = gs.soft_clip_buf(out, drive=1.08)
    out = gs.soft_reverb(out, SR_ONE, mix_wet=0.14, decay=0.23, damp_fc=2600.0)
    out = gs.apply_oneshot_envelope(out, SR_ONE, fade_in_ms=4.5, fade_out_ms=36.0)
    return gs.normalize_loudness(out, SR_ONE, target_rms_db=-20.4, max_peak_db=-5.0, gated=True)


# ═══════════════════════════════════════════════════════════════════════════════
# 2) fish_splash.wav — Küçük balığın göletten sıçrayıp suya plop düşüşü (~0.45 sn)
# ═══════════════════════════════════════════════════════════════════════════════


def _water_bead(sr, rng, fc, decay_s, amp, q=2.4):
    """Tek bir ince, parlak su sıçrama damlacığı taneciği."""
    dur = max(0.008, decay_s * 5.0)
    n = int(dur * sr)
    atk = max(1, int(0.0010 * sr))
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


def make_fish_splash():
    """~0.45 sn: Küçük balığın hafif sıçrayışı, kısa hava anı ve parlak damlacıklı 'plop' düşüşü."""
    rng = random.Random(5002)
    dur = 0.45
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Sudan çıkış / kuyruk çırpışı (0.005..0.105 sn): canlı yukarı açılan su fışırtısı + parlak damlacıklar
    nl = int(0.088 * SR_ONE)
    lp_p = gs.pink_noise(nl, rng)
    lp_w = [rng.uniform(-1.0, 1.0) for _ in range(nl)]
    leap_raw = gs.onepole_lp([0.68 * lp_p[i] + 0.32 * lp_w[i] for i in range(nl)], SR_ONE, 5200.0)
    leap_swish = gs.svf_mod_filter(
        leap_raw, SR_ONE, 'band',
        fc_fn=lambda t: gs.lerp(1120.0, 3050.0, gs.clamp(t / 0.088, 0.0, 1.0)),
        q_fn=lambda t: 1.15,
        norm_bp=True,
        ctrl_step=16,
    )
    for i in range(nl):
        u = i / nl
        leap_swish[i] *= (math.sin(math.pi * (u ** 0.62)) ** 1.30) * 0.64
    gs.add_into(out, leap_swish, int(0.006 * SR_ONE))

    # Yüzeyi yırtan hafif parlak sıçrama kabarcığı + havaya saçılan 3 parlak damlacık
    gs.add_into(
        out,
        gs.bubble_blip(0.042, SR_ONE, 740.0, 1520.0, amp=0.58, harm2=0.05),
        int(0.009 * SR_ONE),
    )
    for td, f0, f1, bd, amp in (
        (0.032, 1480.0, 2240.0, 0.026, 0.42),
        (0.056, 1880.0, 2760.0, 0.022, 0.38),
        (0.082, 1620.0, 2360.0, 0.024, 0.28),
    ):
        gs.add_into(out, gs.bubble_blip(bd, SR_ONE, f0, f1, amp=amp, harm2=0.04), int(td * SR_ONE))

    for _ in range(11):
        t_pos = rng.uniform(0.014, 0.095)
        bead = _water_bead(
            SR_ONE, rng,
            fc=rng.uniform(2300.0, 4400.0),
            decay_s=rng.uniform(0.0018, 0.0040),
            amp=rng.uniform(0.22, 0.44),
            q=rng.uniform(2.0, 3.0),
        )
        gs.add_into(out, bead, int(t_pos * SR_ONE))

    # 2) Kısa havada süzülme anında düşen tek minik parlak damla (~0.128 sn)
    gs.add_into(
        out,
        gs.bubble_blip(0.022, SR_ONE, 2120.0, 2940.0, amp=0.20, harm2=0.03),
        int(0.128 * SR_ONE),
    )

    # 3) Suya sevimli 'plop!' dönüşü (0.168..0.340 sn)
    # Yumuşak küçük gövde su teması (taş gibi ağır değil, küçük balık dokunuşu)
    entry = gs.modal_hit(
        0.068, SR_ONE,
        [(205.0, 0.52, 0.017, 0.0), (335.0, 0.24, 0.011, 0.6)],
        pitch_drop=0.32, drop_tau=0.010, attack_ms=2.8,
    )
    gs.add_into(out, entry, int(0.168 * SR_ONE), gain=0.22)

    # Ana parlak Minnaert su boşluğu 'plop!'u (dengeli seviye: damlacıkları bastırmaz)
    main_plop = gs.bubble_blip(0.092, SR_ONE, 520.0, 1280.0, amp=0.80, harm2=0.06)
    gs.add_into(out, main_plop, int(0.178 * SR_ONE))

    # İkincil canlı taç kabarcığı
    crown_b = gs.bubble_blip(0.056, SR_ONE, 960.0, 1740.0, amp=0.62, harm2=0.04)
    gs.add_into(out, crown_b, int(0.212 * SR_ONE))

    # Yumuşak, parlak su tacı sıçrama spreyi
    ns = int(0.145 * SR_ONE)
    sp_p = gs.pink_noise(ns, rng)
    sp_w = [rng.uniform(-1.0, 1.0) for _ in range(ns)]
    sp_raw = gs.onepole_lp([0.65 * sp_p[i] + 0.35 * sp_w[i] for i in range(ns)], SR_ONE, 5400.0)
    crown_spray = gs.svf_mod_filter(
        sp_raw, SR_ONE, 'band',
        fc_fn=lambda t: gs.lerp(2800.0, 1260.0, gs.clamp(t / 0.145, 0.0, 1.0)),
        q_fn=lambda t: 0.95,
        norm_bp=True,
        ctrl_step=16,
    )
    for i in range(ns):
        u = i / ns
        crown_spray[i] *= min(1.0, u / 0.08) * math.exp(-3.3 * u) * 0.58
    gs.add_into(out, crown_spray, int(0.170 * SR_ONE))

    # 4) Gölete geri düşen parlak, şen damlacıklar (0.240..0.415 sn)
    for td, f0, f1, bd, amp in (
        (0.244, 1360.0, 2140.0, 0.044, 0.56),
        (0.280, 1780.0, 2680.0, 0.036, 0.50),
        (0.318, 1240.0, 1920.0, 0.038, 0.38),
        (0.352, 2120.0, 3060.0, 0.030, 0.34),
        (0.385, 1640.0, 2420.0, 0.032, 0.22),
    ):
        gs.add_into(out, gs.bubble_blip(bd, SR_ONE, f0, f1, amp=amp, harm2=0.04), int(td * SR_ONE))

    for _ in range(22):
        t_pos = rng.uniform(0.185, 0.394)
        fade = 1.0 - 0.62 * gs.clamp((t_pos - 0.185) / 0.21, 0.0, 1.0)
        bead = _water_bead(
            SR_ONE, rng,
            fc=rng.uniform(2250.0, 4600.0),
            decay_s=rng.uniform(0.0018, 0.0042),
            amp=rng.uniform(0.20, 0.44) * fade,
            q=rng.uniform(1.9, 3.0),
        )
        gs.add_into(out, bead, int(t_pos * SR_ONE))

    out = gs.hpf_dc(out, SR_ONE, fc=165.0)
    out = gs.onepole_lp(out, SR_ONE, 5800.0)
    out = gs.soft_clip_buf(out, drive=1.05)
    out = gs.soft_reverb(out, SR_ONE, mix_wet=0.18, decay=0.28, damp_fc=3800.0)
    out = gs.apply_oneshot_envelope(out, SR_ONE, fade_in_ms=3.5, fade_out_ms=42.0)
    return gs.normalize_loudness(out, SR_ONE, target_rms_db=-20.4, max_peak_db=-5.0, gated=True)


# ═══════════════════════════════════════════════════════════════════════════════
# 3) amb_storm_wind.wav — Kesintisiz yumuşak kış tipi rüzgârı (8.00 sn, 22050 Hz)
# ═══════════════════════════════════════════════════════════════════════════════


def make_amb_storm_wind():
    """8.00 sn, 22050 Hz: Yumuşak kış tipi rüzgârı — esintili, havadar, alt uğultusuz kesintisiz döngü."""
    rng = random.Random(5003)
    warm = int(0.25 * SR_AMB)
    xf = int(1.50 * SR_AMB)
    total = warm + STORM_FRAMES + xf
    t_off = warm / SR_AMB

    # Yumuşatılmış bağımsız gürültü katmanları (sert statik tıslama olmadan kadifemsi kar esintisi)
    p1 = gs.pink_noise(total, rng)
    p2 = gs.pink_noise(total, rng)
    p3 = gs.pink_noise(total, rng)
    p4 = gs.pink_noise(total, rng)
    w1 = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    w2 = [rng.uniform(-1.0, 1.0) for _ in range(total)]

    n_body = gs.onepole_lp(p1, SR_AMB, 3000.0)
    n_air = gs.onepole_lp([0.78 * p2[i] + 0.22 * w1[i] for i in range(total)], SR_AMB, 3500.0)
    n_wh1 = gs.onepole_lp(p3, SR_AMB, 2400.0)
    n_wh2 = gs.onepole_lp(p4, SR_AMB, 2700.0)
    n_snow = gs.onepole_lp([0.72 * p2[i] + 0.28 * w2[i] for i in range(total)], SR_AMB, 3700.0)

    # Tam 8.0 sn periyodik, iki belirgin esinti dalgalı organik kış sağanağı LFO'ları
    def gust_main(t):
        th = TWO_PI * t / STORM_DUR
        # İki doğal esinti tepesi (~1.8 sn orta esinti, ~5.7 sn ana tipi esintisi) + organik dalgalanma
        return (
            0.34 * math.sin(th - 1.85)
            + 0.44 * math.sin(2.0 * th - 1.15)
            + 0.16 * math.sin(3.0 * th + 0.65)
            + 0.08 * math.sin(5.0 * th - 0.30)
        )

    gust_alt = gs.periodic_lfo_fn(STORM_DUR, [(1, 0.32), (2, 0.38), (4, 0.14)], rng)
    fc_body_lfo = gs.periodic_lfo_fn(STORM_DUR, [(1, 120.0), (2, 115.0), (3, 48.0)], rng)
    fc_air_lfo = gs.periodic_lfo_fn(STORM_DUR, [(1, 260.0), (2, 240.0), (4, 95.0)], rng)
    wh1_lfo = gs.periodic_lfo_fn(STORM_DUR, [(1, 68.0), (2, 48.0), (3, 22.0)], rng)
    wh2_lfo = gs.periodic_lfo_fn(STORM_DUR, [(1, 95.0), (2, 65.0)], rng)

    # 1) Orta-havadar rüzgâr gövdesi (alt uğultu yok, 460-840 Hz arası sürüklenen esinti)
    body = gs.svf_mod_filter(
        n_body, SR_AMB, 'band',
        fc_fn=lambda t: 575.0 + fc_body_lfo(t - t_off),
        q_fn=lambda t: 1.35,
        norm_bp=True,
        ctrl_step=16,
    )
    # 2) Havadar savrulan kar/tipi perdesi (1050-2100 Hz, hafif faz gecikmeli)
    airy = gs.svf_mod_filter(
        n_air, SR_AMB, 'band',
        fc_fn=lambda t: 1480.0 + fc_air_lfo(t - t_off - 0.26),
        q_fn=lambda t: 0.96,
        norm_bp=True,
        ctrl_step=16,
    )
    # 3) Çam dallarından ve saçaklardan geçen yumuşak kış ıslığı (tiz/siren gibi değil, nefesli)
    whistle1 = gs.svf_mod_filter(
        n_wh1, SR_AMB, 'band',
        fc_fn=lambda t: 685.0 + wh1_lfo(t - t_off),
        q_fn=lambda t: 10.0,
        norm_bp=True,
        ctrl_step=16,
    )
    whistle2 = gs.svf_mod_filter(
        n_wh2, SR_AMB, 'band',
        fc_fn=lambda t: 1140.0 + wh2_lfo(t - t_off - 0.42),
        q_fn=lambda t: 11.0,
        norm_bp=True,
        ctrl_step=16,
    )
    # 4) Yumuşak donmuş kar tozu esintisi (2000-2900 Hz, tıssız kadifemsi hava)
    snow_sheen = gs.svf_mod_filter(
        n_snow, SR_AMB, 'band',
        fc_fn=lambda t: 2380.0 + 0.72 * fc_air_lfo(t - t_off - 0.14),
        q_fn=lambda t: 1.25,
        norm_bp=True,
        ctrl_step=16,
    )

    out = [0.0] * total
    clamp = gs.clamp
    smoothstep = gs.smoothstep
    for i in range(total):
        t = (i - warm) / SR_AMB
        g = clamp(0.56 + 0.46 * gust_main(t), 0.22, 1.16)
        g_lag = clamp(0.54 + 0.46 * gust_main(t - 0.28), 0.20, 1.14)
        g_alt = clamp(0.54 + 0.42 * gust_alt(t), 0.22, 1.08)
        w1_env = smoothstep((g - 0.56) / 0.48) ** 1.40
        w2_env = smoothstep((g_alt - 0.62) / 0.40) ** 1.60
        out[i] = (
            body[i] * g * 0.84
            + airy[i] * g_lag * 0.72
            + snow_sheen[i] * g_lag * 0.24
            + whistle1[i] * w1_env * 0.17
            + whistle2[i] * w2_env * 0.09
        )

    # 205 Hz yüksek geçirgen: alt uğultuyu tamamen keser; eşit güçlü çapraz geçişle kesintisiz 8.0 sn
    loop = gs.crossfade_loop(out, warm, STORM_FRAMES, xf, hpf_fc=205.0)
    # Döngü sınırı korumalı yumuşak alçak geçirgen (sert dijital tıslama olmadan yumuşak tipi)
    loop = gs.periodic_onepole_lp(loop, SR_AMB, 3300.0)

    assert len(loop) == STORM_FRAMES
    mean = sum(loop) / STORM_FRAMES
    zero_dc = [v - mean for v in loop]
    # amb_wind.wav ile birebir aynı RMS (-22.0 dBFS) ve güvenli tepe sınırı (<= -3.0 dBFS)
    normed = gs.normalize_loudness(zero_dc, SR_AMB, target_rms_db=-22.0, max_peak_db=-3.0, gated=False)
    return gsm._rotate_to_clean_seam(normed)


# ═══════════════════════════════════════════════════════════════════════════════
# Üretim, Referans Ölçümü ve Doğrulama Tablosu
# ═══════════════════════════════════════════════════════════════════════════════

SOUNDS = [
    ('frog_croak', make_frog_croak, SR_ONE, 'one-shot', 'Küçük kurbağa iki darbeli sıcak "rib-bit!"'),
    ('fish_splash', make_fish_splash, SR_ONE, 'one-shot', 'Küçük balık sıçrayışı ve parlak damlacıklı "plop"'),
    ('amb_storm_wind', make_amb_storm_wind, SR_AMB, 'ambient', 'Kesintisiz 8.0 sn yumuşak kış tipi rüzgârı'),
]

REF_ONESHOTS = [
    'duckling_peep.wav',
    'bird_chirp.wav',
    'duck_quack.wav',
    'water_plop.wav',
]

REF_AMBIENTS = [
    'amb_wind.wav',
    'amb_snow.wav',
]


def _read_pcm16_seam(path):
    """16-bit PCM örneklerinde ham |sample[-1] - sample[0]| farkını döndürür."""
    with wave.open(path, 'rb') as wf:
        nf = wf.getnframes()
        raw = wf.readframes(nf)
    import array
    pcm = array.array('h')
    pcm.frombytes(raw)
    if sys.byteorder == 'big':
        pcm.byteswap()
    return abs(pcm[-1] - pcm[0]), pcm[0], pcm[-1]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)

    # amb_wind.wav örnekleme hızını ve RMS'ini doğrulayıp birebir eşleşmeyi güvenceye al
    amb_wind_path = os.path.join(OUT_DIR, 'amb_wind.wav')
    if os.path.exists(amb_wind_path):
        aw = gsm.analyze_wav(amb_wind_path, is_ambient=True)
        assert aw['sr'] == SR_AMB, f"amb_wind.wav sr={aw['sr']} != SR_AMB={SR_AMB}"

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
            gsm.print_row('REF', fname, gsm.analyze_wav(path, is_ambient=False))
    for fname in REF_AMBIENTS:
        path = os.path.join(OUT_DIR, fname)
        if os.path.exists(path):
            gsm.print_row('REF', fname, gsm.analyze_wav(path, is_ambient=True))
    print('-' * len(header))

    storm_st = None
    storm_path = None
    for fname, path, sr, kind in generated:
        is_amb = (kind == 'ambient')
        st = gsm.analyze_wav(path, is_ambient=is_amb)
        assert st['ch'] == 1 and st['sw'] == 2 and st['sr'] == sr, f'Biçim uyuşmazlığı: {fname}'
        if not is_amb:
            assert abs(st['start']) < 1e-3 and abs(st['end']) < 1e-3, f'Uç klik riski: {fname}'
        else:
            storm_st = st
            storm_path = path
        gsm.print_row('NEW', fname, st)

    if storm_st is not None and storm_path is not None:
        pcm_seam, pcm_s0, pcm_sn = _read_pcm16_seam(storm_path)
        print('-' * len(header))
        print(
            f"amb_storm_wind.wav seam check: |sample[-1] - sample[0]| = {storm_st['seam']:.6f} "
            f"(PCM16: |{pcm_sn} - {pcm_s0}| = {pcm_seam} / 32767; "
            f"mean adjacent |Δ| = {storm_st['mean_step']:.6f}, max adjacent |Δ| = {storm_st['max_step']:.6f}; "
            f"50ms edge RMS diff = {storm_st['edge_diff_db']:.2f} dB; DC = {storm_st['dc']:+.6f})"
        )


if __name__ == '__main__':
    main()
