#!/usr/bin/env python3
"""Aşk Bahçesi (Cozy Garden) ek yaratık ses efektleri üreticisi.

Yalnız Python standart kütüphanesiyle çalışır ve DSP/WAV yardımcılarını
`tools/garden_sfx.py` dosyasından içe aktarır (`garden_sfx.py` değiştirilmez).

Üretilen dosyalar (16-bit mono PCM WAV, 44100 Hz):
  - assets/sfx/garden/duck_quack.wav       (~0.45 sn, yumuşak tatlı "vak-vak")
  - assets/sfx/garden/squirrel_chitter.wav (~0.35 sn, hızlı hafif sincap cıvıltısı)
  - assets/sfx/garden/bunny_hop.wav        (~0.18 sn, çok yumuşak boğuk zıplama + minik hışırtı)

Kullanım:
    python3 tools/garden_sfx_critters.py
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

SR = gs.SR_ONE
TWO_PI = gs.TWO_PI
OUT_DIR = gs.OUT_DIR


# ═══════════════════════════════════════════════════════════════════════════════
# 1) Ördek Vaklaması — duck_quack.wav (~0.45 sn, tamamen RNG'siz deterministik)
# ═══════════════════════════════════════════════════════════════════════════════


def _synth_duck_syllable(dur, f0_pts, f1_pts, f2_pts, f3_pts, env_pts,
                         flutter_hz=54.0, flutter_phase=0.0, amp=1.0):
    """Tek bir yumuşak, dostane yeşilbaş ördek 'vak' hecesi (sıfır rastgelelik).

    Yuvarlatılmış Rosenberg glottal darbe + deterministik hafif gırtlak titreşimi +
    kapalı gagadan açılan (u/w -> æ/a -> u) kayan nazal formantlar.
    """
    n = int(dur * SR)
    glottal = [0.0] * n
    sin = math.sin
    cos = math.cos
    interp = gs.interp_curve
    smoothstep = gs.smoothstep

    phase = 0.0
    prev_g = 0.0
    # Ördek sirinksi: yuvarlak ama canlı Rosenberg darbesi -> 800-2200 Hz nazal harmonikler sıcak,
    # sertlik ve sivri darbe tepesi olmadan dostane vaklama
    oq = 0.54
    tp = 0.76

    for i in range(n):
        t = i / SR
        u = t / dur
        f0 = interp(f0_pts, u)
        # Organik ama tamamen deterministik hafif ördek titreşimi
        f_wob = (
            0.015 * sin(TWO_PI * flutter_hz * t + flutter_phase)
            + 0.008 * sin(TWO_PI * (flutter_hz * 1.43) * t + flutter_phase + 0.9)
        )
        f0 *= 1.0 + f_wob

        phase += f0 / SR
        if phase >= 1.0:
            phase -= 1.0

        if phase < oq:
            gp = phase / oq
            if gp < tp:
                g_val = 0.5 * (1.0 - cos(math.pi * gp / tp))
            else:
                g_val = cos(0.5 * math.pi * (gp - tp) / (1.0 - tp))
        else:
            g_val = 0.0

        # Gaga/dudak ışıması türevi: alt bası hafifletip nazal orta-üst harmonikleri parlatır
        rad = g_val - 0.93 * prev_g
        prev_g = g_val

        # Hafif gırtlak pürüzü (amplitude flutter)
        fl_amp = 1.0 + 0.10 * sin(TWO_PI * flutter_hz * t + flutter_phase + 0.4)
        env = interp(env_pts, u) * fl_amp
        glottal[i] = math.tanh(rad * 3.4) * env

    # Alt uğultuyu temizle ki sevimli nazal formantlar (900-2200 Hz) öne çıksın
    glottal = gs.hpf_dc(glottal, SR, fc=240.0)

    # Kayan 3 gaga formantı + karakteristik nazal ördek rezonansı
    b1 = gs.svf_mod_filter(
        glottal, SR, 'band',
        fc_fn=lambda t: interp(f1_pts, t / dur),
        q_fn=lambda t: 4.8, norm_bp=True, ctrl_step=16,
    )
    b2 = gs.svf_mod_filter(
        glottal, SR, 'band',
        fc_fn=lambda t: interp(f2_pts, t / dur),
        q_fn=lambda t: 5.2, norm_bp=True, ctrl_step=16,
    )
    b3 = gs.svf_mod_filter(
        glottal, SR, 'band',
        fc_fn=lambda t: interp(f3_pts, t / dur),
        q_fn=lambda t: 5.8, norm_bp=True, ctrl_step=16,
    )
    nasal = gs.svf_filter(glottal, SR, 'band', 1420.0, q=3.4, norm_bp=True)

    out = [0.0] * n
    for i in range(n):
        u = i / n
        bill_open = smoothstep(u / 0.15)
        # Klatt paralel formant polaritesi (b1 - b2 + b3): darbe tepelerinin yığılmasını önler,
        # çok daha pürüzsüz, sıcak ve doğal bir ördek vaklaması verir
        body = b1[i] * 0.88 - b2[i] * 1.12 + nasal[i] * 0.62 + b3[i] * 0.24
        out[i] = body * (0.28 + 0.72 * bill_open) * amp

    return out


def make_duck_quack():
    """~0.45 sn: Sevimli, yumuşak yeşilbaş ördek 'vak-vak' (iki kısa nazal vaklama, RNG'siz)."""
    dur = 0.45
    n = int(dur * SR)
    out = [0.0] * n

    # 1. vaklama: neşeli ve tatlı açılış ('kv-aak')
    q1 = _synth_duck_syllable(
        dur=0.165,
        f0_pts=[(0.0, 295), (0.14, 348), (0.34, 332), (0.68, 272), (0.88, 232), (1.0, 214)],
        f1_pts=[(0.0, 440), (0.18, 1120), (0.48, 1020), (0.80, 780), (1.0, 580)],
        f2_pts=[(0.0, 1020), (0.20, 2180), (0.50, 1980), (0.80, 1600), (1.0, 1340)],
        f3_pts=[(0.0, 2750), (0.25, 3150), (0.70, 2920), (1.0, 2650)],
        env_pts=[(0.0, 0.0), (0.08, 0.74), (0.22, 1.00), (0.58, 0.86), (0.84, 0.28), (1.0, 0.0)],
        flutter_hz=55.0,
        flutter_phase=0.0,
        amp=1.00,
    )

    # 2. vaklama: biraz daha yumuşak, dostane yanıt ('vak')
    q2 = _synth_duck_syllable(
        dur=0.175,
        f0_pts=[(0.0, 282), (0.15, 326), (0.35, 308), (0.68, 250), (0.88, 214), (1.0, 198)],
        f1_pts=[(0.0, 420), (0.18, 1050), (0.48, 950), (0.80, 720), (1.0, 540)],
        f2_pts=[(0.0, 980), (0.22, 2040), (0.52, 1860), (0.82, 1500), (1.0, 1260)],
        f3_pts=[(0.0, 2680), (0.26, 3020), (0.72, 2800), (1.0, 2550)],
        env_pts=[(0.0, 0.0), (0.09, 0.70), (0.24, 0.98), (0.58, 0.82), (0.84, 0.26), (1.0, 0.0)],
        flutter_hz=51.0,
        flutter_phase=1.35,
        amp=0.92,
    )

    gs.add_into(out, q1, int(0.014 * SR))
    gs.add_into(out, q2, int(0.222 * SR))

    out = gs.hpf_dc(out, SR, fc=210.0)
    out = gs.onepole_lp(out, SR, 3200.0)
    out = gs.soft_clip_buf(out, drive=1.10)
    out = gs.soft_reverb(out, SR, mix_wet=0.11, decay=0.22, damp_fc=2400.0)
    return gs.finalize_oneshot(out, fade_in_ms=5.0, fade_out_ms=36.0)


# ═══════════════════════════════════════════════════════════════════════════════
# 2) Sincap Cıvıltısı — squirrel_chitter.wav (~0.35 sn, 6 hızlı tık-cıvıltı)
# ═══════════════════════════════════════════════════════════════════════════════


def _squirrel_syllable(dur, rng, f_start, f_peak, f_end, click_fc, amp=1.0):
    """Tek bir hafif sincap 'tık-ip' hecesi (minik diş/dil tıkı + hızlı yüksek cıvıltı)."""
    n = int(dur * SR)
    out = [0.0] * n
    sin = math.sin
    exp = math.exp
    lerp = gs.lerp
    smoothstep = gs.smoothstep

    # 1) Başlangıçtaki hafif 'tk/ç' tıkırtısı (yüksek bant geçiren kısa gürültü + minik rezonans)
    cn = min(n, int(0.011 * SR))
    click_raw = gs.svf_filter(
        gs.onepole_lp(gs.pink_noise(cn, rng), SR, 5800.0),
        SR, 'band', click_fc, q=2.2,
    )
    for i in range(cn):
        t = i / SR
        c_env = min(1.0, t / 0.0016) * exp(-t / 0.0025)
        out[i] += click_raw[i] * c_env * 0.72

    snap_modes = [
        (click_fc * 0.84, 0.55, 0.0032, 0.0),
        (click_fc * 1.22, 0.30, 0.0022, 0.8),
    ]
    snap = gs.modal_hit(min(dur, 0.014), SR, snap_modes, pitch_drop=0.18, drop_tau=0.003, attack_ms=1.0)
    gs.add_into(out, snap, 0, gain=0.22)

    # 2) Hızlı yüksek sincap cıvıltı gövdesi (hızlı yukarı sıçrama -> temiz aşağı kıvrım)
    chirp = [0.0] * n
    phase = 0.0
    fl_phi = rng.uniform(0.0, TWO_PI)
    for i in range(n):
        t = i / SR
        u = i / n
        if u < 0.28:
            f = lerp(f_start, f_peak, smoothstep(u / 0.28))
        else:
            f = lerp(f_peak, f_end, smoothstep((u - 0.28) / 0.72))
        f *= 1.0 + 0.014 * sin(TWO_PI * 86.0 * t + fl_phi)
        phase += TWO_PI * f / SR

        env = smoothstep(u / 0.14) * ((1.0 - smoothstep((u - 0.30) / 0.70)) ** 1.15)
        tone = sin(phase) + 0.10 * sin(2.0 * phase + 0.3) + 0.02 * sin(3.0 * phase)
        chirp[i] = tone * env

    # Doğal küçük memeli ses yolu tınısı için hafif bant-geçiren harman
    chirp_f = gs.svf_filter(chirp, SR, 'band', f_peak * 0.86, q=1.15, norm_bp=True)
    for i in range(n):
        out[i] = (out[i] + chirp[i] * 0.52 + chirp_f[i] * 0.48) * amp

    return out


def make_squirrel_chitter():
    """~0.35 sn: Hızlı, hafif sincap konuşması / cıvıltısı (6 hızlı tık-cıvıltı)."""
    rng = random.Random(3002)
    dur = 0.35
    n = int(dur * SR)
    out = [0.0] * n

    # 6 organik aralıklı hafif tık-cıvıltı (ortada hafif hızlanan doğal ritim)
    syllables = [
        (0.010, 0.032, 2320.0, 3520.0, 2140.0, 3100.0, 0.72),
        (0.056, 0.030, 2540.0, 3880.0, 2280.0, 3450.0, 0.94),
        (0.102, 0.029, 2660.0, 4080.0, 2380.0, 3620.0, 1.00),
        (0.146, 0.028, 2500.0, 3760.0, 2220.0, 3300.0, 0.86),
        (0.194, 0.031, 2620.0, 3940.0, 2300.0, 3480.0, 0.90),
        (0.248, 0.034, 2280.0, 3340.0, 1960.0, 2920.0, 0.62),
    ]
    for t0, sdur, f_st, f_pk, f_en, c_fc, amp in syllables:
        syl = _squirrel_syllable(sdur, rng, f_st, f_pk, f_en, c_fc, amp=amp)
        gs.add_into(out, syl, int(t0 * SR))

    out = gs.hpf_dc(out, SR, fc=260.0)
    out = gs.onepole_lp(out, SR, 4600.0)
    out = gs.soft_reverb(out, SR, mix_wet=0.14, decay=0.22, damp_fc=3200.0)
    out = gs.apply_oneshot_envelope(out, SR, fade_in_ms=4.0, fade_out_ms=34.0)
    # Yüksek frekanslı ses hafif kalsın diye -20.5 dBFS aktif RMS (bird_chirp ile uyumlu)
    return gs.normalize_loudness(out, SR, target_rms_db=-20.5, max_peak_db=-4.0, gated=True)


# ═══════════════════════════════════════════════════════════════════════════════
# 3) Tavşan Zıplaması — bunny_hop.wav (~0.18 sn, çok yumuşak boğuk pof + minik hışırtı)
# ═══════════════════════════════════════════════════════════════════════════════


def make_bunny_hop():
    """~0.18 sn: Çim/kar üstünde çok yumuşak, boğuk tavşan zıplama pıtırtısı ve minik hışırtı."""
    rng = random.Random(3003)
    dur = 0.18
    n = int(dur * SR)
    out = [0.0] * n

    # 1) Tüylü patinin çime/kara yumuşakça iniş darbesi (yavaş girişli, boğuk 'puf')
    thump = gs.modal_hit(
        0.115, SR,
        modes=[
            (118.0, 0.78, 0.028, 0.0),
            (192.0, 0.42, 0.020, 0.5),
            (295.0, 0.16, 0.014, 1.1),
        ],
        pitch_drop=0.38,
        drop_tau=0.017,
        attack_ms=7.5,
    )
    gs.add_into(out, thump, int(0.006 * SR), gain=0.42)

    # 2) Yumuşak çim/kar yastıklama sıkışması (340 Hz bantında kadifemsi hava)
    npad = int(0.115 * SR)
    p_pad = gs.pink_noise(npad, rng)
    b_pad = gs.brown_noise(npad, rng, leak=0.988)
    pad_mix = [0.65 * p_pad[i] + 0.35 * b_pad[i] for i in range(npad)]
    pad = gs.svf_filter(pad_mix, SR, 'band', 350.0, q=1.05)
    for i in range(npad):
        u = i / npad
        pad[i] *= (math.sin(math.pi * (u ** 0.72)) ** 1.35) * 0.75
    gs.add_into(out, pad, int(0.005 * SR))

    # 3) Minik çim/kar hışırtısı kuyruğu (yumuşak bant kayması + 14 minik tanecik)
    nr = int(0.145 * SR)
    rustle_n = gs.onepole_lp(gs.pink_noise(nr, rng), SR, 2800.0)
    rustle = gs.svf_mod_filter(
        rustle_n, SR, 'band',
        fc_fn=lambda t: gs.lerp(1750.0, 920.0, gs.clamp(t / 0.145, 0.0, 1.0)),
        q_fn=lambda t: 0.95,
    )
    for i in range(nr):
        u = i / nr
        rustle[i] *= (math.sin(math.pi * (u ** 0.72)) ** 1.25) * 0.88
    gs.add_into(out, rustle, int(0.020 * SR))

    grains = [0.0] * n
    for _ in range(14):
        pos = int(rng.uniform(0.018, 0.135) * SR)
        gl = rng.randint(75, 165)
        amp = rng.uniform(0.24, 0.50) * math.sin(math.pi * gs.clamp((pos / SR) / dur, 0.0, 1.0))
        g_lp = rng.uniform(0.26, 0.40)
        last = 0.0
        for j in range(gl):
            if pos + j < n:
                last += (rng.uniform(-1.0, 1.0) - last) * g_lp
                grains[pos + j] += last * amp * math.sin(math.pi * j / gl)
    grains = gs.svf_filter(grains, SR, 'band', 1420.0, q=0.90)
    gs.add_into(out, grains, 0, gain=0.85)

    out = gs.hpf_dc(out, SR, fc=65.0)
    out = gs.onepole_lp(out, SR, 2350.0)
    out = gs.apply_oneshot_envelope(out, SR, fade_in_ms=5.0, fade_out_ms=32.0)
    # Sessiz ve narin oturması için referanslardan ~2.5 dB daha sakin (-22.5 dBFS aktif RMS)
    return gs.normalize_loudness(out, SR, target_rms_db=-22.5, max_peak_db=-6.0, gated=True)


# ═══════════════════════════════════════════════════════════════════════════════
# Üretim ve Referans Karşılaştırmalı Analiz
# ═══════════════════════════════════════════════════════════════════════════════

CRITTERS = [
    ('duck_quack', make_duck_quack, 'Sevimli, yumuşak yeşilbaş ördek "vak-vak" (RNG\'siz)'),
    ('squirrel_chitter', make_squirrel_chitter, 'Hızlı, hafif 6 heceli sincap tık-cıvıltısı'),
    ('bunny_hop', make_bunny_hop, 'Çok yumuşak boğuk tavşan zıplama pıtırtısı + minik hışırtı'),
]

REFERENCES = [
    'bird_chirp.wav',
    'water_plop.wav',
    'bush_rustle.wav',
    'heart_pop.wav',
]


def analyze_file(path):
    """WAV dosyasının biçim, süre, tepe, aktif/tüm RMS, uç örnek ve bant enerjilerini ölçer."""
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

    gated_rms = gs.measure_gated_rms(floats, sr, 30.0)
    whole_rms = gs.measure_whole_rms(floats)
    peak = max(abs(v) for v in floats) if floats else 0.0
    dc = sum(floats) / len(floats) if floats else 0.0
    start_v = floats[0] if floats else 0.0
    end_v = floats[-1] if floats else 0.0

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
        'dc': dc,
        'start': start_v,
        'end': end_v,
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
        f"{tag:4s} {fname:22s} {st['ch']}ch/{st['sw']*8}b/{st['sr']} "
        f"{st['dur']:5.3f}s {st['peak_db']:7.2f} {st['gated_rms_db']:7.2f} {st['whole_rms_db']:7.2f} "
        f"({b_lo:4.1f}/{b_mid:4.1f}/{b_hm:4.1f}/{b_hi:4.1f}%) [{st['env']}] "
        f"ends=({st['start']:+.4f},{st['end']:+.4f})"
    )


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    generated = []
    for name, fn, _desc in CRITTERS:
        samples = fn()
        fname = name + '.wav'
        path = os.path.join(OUT_DIR, fname)
        gs.write_wav(path, samples, SR)
        generated.append((fname, path))

    print(
        f"{'Tip':4s} {'Dosya':22s} {'Biçim':13s} "
        f"{'Süre':>6s} {'Tepe':>7s} {'gRMS':>7s} {'wRMS':>7s} "
        f"{'Bantlar (L/M/HM/H)':>25s} {'Zarf':14s} {'Baş/Son'}"
    )
    print('-' * 124)
    for fname in REFERENCES:
        path = os.path.join(OUT_DIR, fname)
        if os.path.exists(path):
            print_row('REF', fname, analyze_file(path))
    print('-' * 124)
    for fname, path in generated:
        st = analyze_file(path)
        assert st['ch'] == 1 and st['sw'] == 2 and st['sr'] == SR, f'Biçim uyuşmazlığı: {fname}'
        assert abs(st['start']) < 1e-3 and abs(st['end']) < 1e-3, f'Uç klik riski: {fname}'
        print_row('NEW', fname, st)


if __name__ == '__main__':
    main()
