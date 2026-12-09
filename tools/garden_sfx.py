#!/usr/bin/env python3
"""Aşk Bahçesi (Cozy Garden) ses efektleri ve ortam döngüleri üreticisi.

Yalnız Python standart kütüphanesiyle çalışır (bağımlılıksız, deterministik).
Tüm dosyalar 16-bit mono PCM WAV olarak `assets/sfx/garden/` altına yazılır:
  - Ortam döngüleri: 22050 Hz, tam 12.0 sn, kesintisiz (eşit güçlü çapraz geçiş),
    RMS -22 dBFS, tepe <= -3 dBFS.
  - Tekil efektler : 44100 Hz, aktif RMS -20 dBFS (tepeden 30 dB altı sessizlik
    hariç), tepe <= -1.5 dBFS.

Kullanım:
    python3 tools/garden_sfx.py                  # tüm 43 sesi üretir + raporu yazar
    python3 tools/garden_sfx.py meow1 owl_hoot   # yalnız seçilen sesleri üretir
"""

import array
import math
import os
import random
import sys
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, 'assets', 'sfx', 'garden')
REPORT_PATH = os.path.join(ROOT, 'tools', 'garden_sfx_report.md')

SR_ONE = 44100
SR_AMB = 22050
AMB_DUR = 12.0
AMB_FRAMES = int(AMB_DUR * SR_AMB)  # 264600 örnek (tam 12.0 sn)
TWO_PI = 2.0 * math.pi


# ═══════════════════════════════════════════════════════════════════════════════
# Temel Yardımcılar ve DSP Yapı Taşları
# ═══════════════════════════════════════════════════════════════════════════════


def db_to_lin(db):
    return 10.0 ** (db / 20.0)


def lin_to_db(val):
    return 20.0 * math.log10(max(1e-12, abs(val)))


def midi_hz(n):
    """MIDI nota numarasını Hz frekansına çevirir."""
    return 440.0 * (2.0 ** ((n - 69.0) / 12.0))


def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def lerp(a, b, t):
    return a + (b - a) * t


def smoothstep(t):
    t = clamp(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def interp_curve(pts, t):
    """(zaman, değer) noktaları arasında yumuşak (kosinüs) geçiş."""
    if t <= pts[0][0]:
        return pts[0][1]
    if t >= pts[-1][0]:
        return pts[-1][1]
    for i in range(len(pts) - 1):
        t0, v0 = pts[i]
        t1, v1 = pts[i + 1]
        if t0 <= t <= t1:
            u = (t - t0) / max(1e-9, t1 - t0)
            s = 0.5 - 0.5 * math.cos(math.pi * u)
            return v0 + (v1 - v0) * s
    return pts[-1][1]


def pink_noise(n, rng):
    """Paul Kellet 7-kademeli pembe gürültü (1/f spektrumlu, sıcak)."""
    b0 = b1 = b2 = b3 = b4 = b5 = b6 = 0.0
    out = [0.0] * n
    uni = rng.uniform
    for i in range(n):
        w = uni(-1.0, 1.0)
        b0 = 0.99886 * b0 + w * 0.0555179
        b1 = 0.99332 * b1 + w * 0.0750759
        b2 = 0.96900 * b2 + w * 0.1538520
        b3 = 0.86650 * b3 + w * 0.3104856
        b4 = 0.55000 * b4 + w * 0.5329522
        b5 = -0.7616 * b5 - w * 0.0168980
        out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11
        b6 = w * 0.115926
    return out


def brown_noise(n, rng, leak=0.995):
    """Sızıntılı entegratörlü kahverengi gürültü (sürüklenmesiz)."""
    y = 0.0
    out = [0.0] * n
    uni = rng.uniform
    scale = math.sqrt(1.0 - leak * leak)
    for i in range(n):
        y = leak * y + uni(-1.0, 1.0) * scale
        out[i] = y
    return out


def onepole_lp(buf, sr, fc):
    """Yumuşak tek-kutuplu alçak geçirgen filtre (gürültü sertliğini alır)."""
    fc = clamp(fc, 5.0, 0.48 * sr)
    a = 1.0 - math.exp(-TWO_PI * fc / sr)
    y = 0.0
    out = [0.0] * len(buf)
    for i, x in enumerate(buf):
        y += a * (x - y)
        out[i] = y
    return out


def periodic_onepole_lp(buf, sr, fc):
    """Döngü sınırında klik bırakmayan (ön-ısınmalı) tek-kutuplu alçak geçirgen."""
    fc = clamp(fc, 5.0, 0.48 * sr)
    a = 1.0 - math.exp(-TWO_PI * fc / sr)
    n = len(buf)
    warm = min(n, max(256, int(sr / max(20.0, fc) * 6)))
    y = 0.0
    for i in range(n - warm, n):
        y += a * (buf[i] - y)
    out = [0.0] * n
    for i, x in enumerate(buf):
        y += a * (x - y)
        out[i] = y
    return out


def hpf_dc(buf, sr, fc=30.0):
    """DC kaymasını gideren 2. derece kademeli yüksek geçirgen filtre."""
    a = 1.0 / (1.0 + TWO_PI * fc / sr)
    out = list(buf)
    for _ in range(2):
        y = 0.0
        px = 0.0
        for i, x in enumerate(out):
            y = a * (y + x - px)
            px = x
            out[i] = y
    return out


def svf_filter(buf, sr, mode, fc, q=0.707, norm_bp=True):
    """Sabit parametreli Cytomic TPT Durum Değişkenli Filtre (low/band/high)."""
    fc = clamp(fc, 10.0, 0.45 * sr)
    q = max(0.2, q)
    g = math.tan(math.pi * fc / sr)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    ic1 = 0.0
    ic2 = 0.0
    out = [0.0] * len(buf)
    bp_gain = k if norm_bp else 1.0
    if mode == 'low':
        for i, x in enumerate(buf):
            v3 = x - ic2
            v1 = a1 * ic1 + a2 * v3
            v2 = ic2 + a2 * ic1 + a3 * v3
            ic1 = 2.0 * v1 - ic1
            ic2 = 2.0 * v2 - ic2
            out[i] = v2
    elif mode == 'band':
        for i, x in enumerate(buf):
            v3 = x - ic2
            v1 = a1 * ic1 + a2 * v3
            v2 = ic2 + a2 * ic1 + a3 * v3
            ic1 = 2.0 * v1 - ic1
            ic2 = 2.0 * v2 - ic2
            out[i] = v1 * bp_gain
    else:  # high
        for i, x in enumerate(buf):
            v3 = x - ic2
            v1 = a1 * ic1 + a2 * v3
            v2 = ic2 + a2 * ic1 + a3 * v3
            ic1 = 2.0 * v1 - ic1
            ic2 = 2.0 * v2 - ic2
            out[i] = x - k * v1 - v2
    return out


def svf_mod_filter(buf, sr, mode, fc_fn, q_fn=None, norm_bp=True, ctrl_step=16):
    """Zamanla değişen frekans/Q destekli kararlı TPT SVF (rüzgâr ve formantlar)."""
    n = len(buf)
    out = [0.0] * n
    ic1 = 0.0
    ic2 = 0.0
    tan = math.tan
    pi_sr = math.pi / sr
    max_fc = 0.44 * sr
    a1 = a2 = a3 = k = bp_gain = 0.0
    for i, x in enumerate(buf):
        if i % ctrl_step == 0:
            t = i / sr
            fc = fc_fn(t)
            if fc < 15.0:
                fc = 15.0
            elif fc > max_fc:
                fc = max_fc
            q = q_fn(t) if q_fn is not None else 1.0
            if q < 0.25:
                q = 0.25
            g = tan(pi_sr * fc)
            k = 1.0 / q
            a1 = 1.0 / (1.0 + g * (g + k))
            a2 = g * a1
            a3 = g * a2
            bp_gain = k if norm_bp else 1.0
        v3 = x - ic2
        v1 = a1 * ic1 + a2 * v3
        v2 = ic2 + a2 * ic1 + a3 * v3
        ic1 = 2.0 * v1 - ic1
        ic2 = 2.0 * v2 - ic2
        if mode == 'low':
            out[i] = v2
        elif mode == 'band':
            out[i] = v1 * bp_gain
        else:
            out[i] = x - k * v1 - v2
    return out


def soft_reverb(buf, sr, mix_wet=0.22, decay=0.45, damp_fc=2600.0,
                delays_ms=(29.3, 37.1, 43.7, 53.3)):
    """Sıcak, kısa geri-beslemeli gecikme yankısı (metalik tını olmadan)."""
    n = len(buf)
    damp = 1.0 - math.exp(-TWO_PI * clamp(damp_fc, 200.0, 0.45 * sr) / sr)
    wet = [0.0] * n
    inv_c = 1.0 / len(delays_ms)

    # 4 paralel sönümlü tarak (comb) gecikme hattı
    for d_ms in delays_ms:
        d = max(16, int(d_ms * 0.001 * sr))
        ring = [0.0] * d
        idx = 0
        lp = 0.0
        fb = decay
        for i in range(n):
            delayed = ring[idx]
            lp += damp * (delayed - lp)
            ring[idx] = buf[i] + lp * fb
            wet[i] += delayed * inv_c
            idx += 1
            if idx == d:
                idx = 0

    # 2 kısa tüm-geçiren (all-pass) yayıcı — pürüzsüz kuyruk için
    for ap_ms, g in ((5.3, 0.45), (8.7, 0.42)):
        d = max(8, int(ap_ms * 0.001 * sr))
        ring = [0.0] * d
        idx = 0
        for i in range(n):
            x = wet[i]
            delayed = ring[idx]
            v = x + g * delayed
            ring[idx] = v
            wet[i] = delayed - g * v
            idx += 1
            if idx == d:
                idx = 0

    dry = 1.0 - 0.35 * mix_wet
    return [buf[i] * dry + wet[i] * mix_wet for i in range(n)]


def add_into(dst, src, offset_samples=0, gain=1.0, wrap=False):
    """src tamponunu dst içine toplar (isteğe bağlı döngüsel sarmalama)."""
    n_dst = len(dst)
    if wrap:
        for i, v in enumerate(src):
            dst[(offset_samples + i) % n_dst] += v * gain
    else:
        start = max(0, -offset_samples)
        end = min(len(src), n_dst - offset_samples)
        for i in range(start, end):
            dst[offset_samples + i] += src[i] * gain


def soft_clip_buf(buf, drive=1.0):
    """Toplama sırasında dijital sertliği önleyen yumuşak tanh doygunluğu."""
    tanh = math.tanh
    inv = 1.0 / drive
    return [tanh(v * drive) * inv for v in buf]


def periodic_lfo_fn(period, freqs_amps, rng):
    """Tam period (12 sn) boyunca periyodik, organik yavaş modülasyon."""
    terms = []
    for k, amp in freqs_amps:
        phi = rng.uniform(0.0, TWO_PI)
        w = TWO_PI * k / period
        terms.append((w, amp, phi))
    sin = math.sin

    def fn(t):
        s = 0.0
        for w, amp, phi in terms:
            s += amp * sin(w * t + phi)
        return s

    return fn


def modal_hit(dur, sr, modes, pitch_drop=0.0, drop_tau=0.015, attack_ms=2.0):
    """İnharmonik kısmi sesler bankası (tahta, cam, pirinç, dökme demir)."""
    n = int(dur * sr)
    out = [0.0] * n
    atk = max(1, int(attack_ms * 0.001 * sr))
    sin = math.sin
    exp = math.exp
    for freq, amp, tau, phase0 in modes:
        if freq >= 0.47 * sr:
            continue
        inv_tau = 1.0 / max(1e-4, tau)
        phase = phase0
        for i in range(n):
            t = i / sr
            f = freq * (1.0 + pitch_drop * exp(-t / drop_tau)) if pitch_drop else freq
            phase += TWO_PI * f / sr
            env = exp(-t * inv_tau)
            if i < atk:
                env *= i / atk
            out[i] += amp * sin(phase) * env
    return out


def bubble_blip(dur, sr, f0, f1, amp=1.0, harm2=0.08):
    """Minnaert rezonanslı yükselen su kabarcığı (gerçekçi sıvı tınısı)."""
    n = int(dur * sr)
    out = [0.0] * n
    sin = math.sin
    exp = math.exp
    atk = max(1, int(0.003 * sr))
    phase = 0.0
    inv_dur = 1.0 / max(1e-4, dur)
    for i in range(n):
        t = i / sr
        u = t * inv_dur
        f = f0 + (f1 - f0) * (u ** 1.15)
        phase += TWO_PI * f / sr
        env = exp(-4.6 * u) * (1.0 - u * 0.12)
        if i < atk:
            env *= 0.5 - 0.5 * math.cos(math.pi * i / atk)
        v = sin(phase) + harm2 * sin(2.0 * phase)
        out[i] = v * env * amp
    return out


def karplus_strong(dur, sr, freq, rng, damping=0.996, brightness=0.5,
                   pluck_pos=0.25, pitch_sag=0.0):
    """Kesirli gecikmeli Karplus-Strong çekilmiş tel sentezi (ip/arp)."""
    n = int(dur * sr)
    out = [0.0] * n
    delay_f = sr / freq
    dl_len = int(delay_f) + 4
    # Parmak çekimi: alçak geçirgen pembe gürültü + çekim noktası tarak filtresi
    exc = onepole_lp(pink_noise(dl_len + 32, rng), sr, 1200.0 + 4800.0 * brightness)
    comb_k = max(2, int(delay_f * pluck_pos))
    buf = [0.0] * dl_len
    for i in range(dl_len):
        buf[i] = exc[i + 16] - 0.65 * exc[max(0, i + 16 - comb_k)]
    m = sum(buf) / dl_len
    buf = [v - m for v in buf]

    idx = 0
    prev = 0.0
    w_cur = 0.55 + 0.30 * brightness
    w_prv = 1.0 - w_cur
    exp = math.exp
    for i in range(n):
        t = i / sr
        f_now = freq * (1.0 + pitch_sag * exp(-t / 0.035)) if pitch_sag else freq
        d_now = clamp(sr / f_now, 2.0, dl_len - 2.0)
        rpos = idx - d_now
        while rpos < 0.0:
            rpos += dl_len
        i0 = int(rpos)
        frac = rpos - i0
        i1 = (i0 + 1) % dl_len
        sample = buf[i0] * (1.0 - frac) + buf[i1] * frac
        out[i] = sample
        filt = (w_cur * sample + w_prv * prev) * damping
        prev = sample
        buf[idx] = filt
        idx += 1
        if idx == dl_len:
            idx = 0
    return out


def celesta_note(dur, sr, freq, amp=1.0, warmth=0.6):
    """Büyülü, yumuşak celesta/glockenspiel notası."""
    n = int(dur * sr)
    out = [0.0] * n
    sin = math.sin
    exp = math.exp
    atk = max(1, int(0.0025 * sr))
    partials = [
        (1.000, 1.00, 0.35 * dur),
        (2.000, 0.28 * (1.1 - 0.3 * warmth), 0.18 * dur),
        (3.985, 0.15 * (1.15 - 0.35 * warmth), 0.10 * dur),
        (6.180, 0.05 * (1.1 - 0.45 * warmth), 0.045 * dur),
    ]
    inv_taus = [1.0 / max(0.012, tau) for _, _, tau in partials]
    omegas = [TWO_PI * freq * r / sr for r, _, _ in partials]
    amps = [a for _, a, _ in partials]
    for i in range(n):
        t = i / sr
        v = 0.0
        for k in range(4):
            if omegas[k] < math.pi * 0.92:
                v += amps[k] * sin(omegas[k] * i) * exp(-t * inv_taus[k])
        if i < atk:
            v *= i / atk
        out[i] = v * amp
    return out


def _bee_buzz_sample(phase, wing_air):
    """Gerçekçi, kâğıtsı-tüylü arı kanat vızıltısı (pirinç/org akoru olmadan)."""
    sin = math.sin
    p = TWO_PI * phase
    # Küçük arı kanatları alt harmoniklerde zayıf, 4-12. harmoniklerde (800-2400 Hz) vızıldar
    harm = (
        0.26 * sin(p)
        + 0.24 * sin(2.0 * p + 0.5)
        + 0.30 * sin(3.0 * p + 1.3)
        + 0.52 * sin(4.0 * p + 2.1)
        + 0.68 * sin(5.0 * p + 0.4)
        + 0.70 * sin(6.0 * p + 1.7)
        + 0.62 * sin(7.0 * p + 2.6)
        + 0.48 * sin(8.0 * p + 0.9)
        + 0.36 * sin(9.0 * p + 2.0)
        + 0.26 * sin(10.0 * p + 0.2)
        + 0.18 * sin(11.0 * p + 1.4)
        + 0.12 * sin(12.0 * p + 2.5)
    ) * 0.26
    # Kanat çırpışıyla kesikleşen ince hava vızıltısı
    flap = 0.22 + 0.78 * (0.5 + 0.5 * sin(p)) ** 3
    return harm + wing_air * flap * 0.85


def stick_slip_creak(dur, sr, rate_fn, f_sweep, rng, noise_mix=0.28):
    """Kuru ahşap / kendir halat sürtünme (stick-slip) gıcırtısı (kayan rezonanslı)."""
    n = int(dur * sr)
    exc = [0.0] * n
    # Düzensiz yapış-kay (stick-slip) hız değişimi ve minik takılmalar
    stutter = onepole_lp([rng.uniform(-1.0, 1.0) for _ in range(n)], sr, 14.0)
    phase = 0.0
    uni = rng.uniform
    tick_decay = math.exp(-1.0 / (0.0009 * sr))
    tick = 0.0
    for i in range(n):
        u = i / n
        rate = max(10.0, rate_fn(u) * (1.0 + 0.55 * stutter[i]))
        phase += rate / sr
        if phase >= 1.0:
            phase -= 1.0
            # Keskin kuru ahşap lif kayması tıkı
            tick = uni(0.45, 1.0) * (1.0 if rng.random() > 0.35 else -0.8)
        else:
            tick *= tick_decay
        env = (math.sin(math.pi * u) ** 0.80) * (0.65 + 0.35 * abs(stutter[i]))
        exc[i] = tick * env

    # Lifli kendir halat / kuru tahta sürtünme dokusu
    fric = svf_filter(onepole_lp(pink_noise(n, rng), sr, 4600.0), sr, 'band', 2350.0, q=1.0)
    for i in range(n):
        u = i / n
        exc[i] += fric[i] * noise_mix * (math.sin(math.pi * u) ** 0.85)

    # Gerilim değiştikçe perdesi kayan 3 kuru ahşap/halat rezonansı (vokal/ördek tınısız)
    f1_a, f1_b = f_sweep
    m1 = svf_mod_filter(
        exc, sr, 'band',
        fc_fn=lambda t: lerp(f1_a, f1_b, smoothstep(clamp(t / dur, 0.0, 1.0))),
        q_fn=lambda t: 14.0, norm_bp=True, ctrl_step=16,
    )
    m2 = svf_mod_filter(
        exc, sr, 'band',
        fc_fn=lambda t: lerp(f1_a * 1.78, f1_b * 1.72, smoothstep(clamp(t / dur, 0.0, 1.0))),
        q_fn=lambda t: 16.0, norm_bp=True, ctrl_step=16,
    )
    m3 = svf_filter(exc, sr, 'band', f1_a * 2.55, q=10.0, norm_bp=True)

    out = [m1[i] * 0.85 + m2[i] * 0.72 + m3[i] * 0.35 + fric[i] * 0.16 * (math.sin(math.pi * i / n) ** 0.85)
           for i in range(n)]
    out = hpf_dc(out, sr, fc=480.0)
    return onepole_lp(out, sr, 4400.0)


# ═══════════════════════════════════════════════════════════════════════════════
# Ses Yüksekliği Ölçümü, Yumuşak Sınırlayıcı ve Son İşleme
# ═══════════════════════════════════════════════════════════════════════════════


def sliding_rms_envelope(buf, sr, win_ms=10.0):
    """O(N) kayan pencereli kısa süreli RMS zarfı (aktif bölge tespiti)."""
    n = len(buf)
    w = max(1, int(win_ms * 0.001 * sr))
    half = w // 2
    csum = [0.0] * (n + 1)
    acc = 0.0
    for i, v in enumerate(buf):
        acc += v * v
        csum[i + 1] = acc
    env = [0.0] * n
    sqrt = math.sqrt
    for i in range(n):
        lo = i - half
        if lo < 0:
            lo = 0
        hi = i + half + 1
        if hi > n:
            hi = n
        env[i] = sqrt((csum[hi] - csum[lo]) / (hi - lo))
    return env


def measure_gated_rms(buf, sr, gate_db=30.0):
    """Tepe zarfın 30 dB içindeki örneklerin RMS'ini hesaplar."""
    env = sliding_rms_envelope(buf, sr, win_ms=10.0)
    max_env = max(env) if env else 0.0
    if max_env <= 1e-12:
        return 1e-12
    thresh = max_env * db_to_lin(-gate_db)
    sq_sum = 0.0
    cnt = 0
    for v, e in zip(buf, env):
        if e >= thresh:
            sq_sum += v * v
            cnt += 1
    if cnt == 0:
        return 1e-12
    return math.sqrt(sq_sum / cnt)


def measure_whole_rms(buf):
    """Tüm tampon üzerinden RMS."""
    if not buf:
        return 1e-12
    return math.sqrt(sum(v * v for v in buf) / len(buf))


def soft_limit(buf, ceiling, knee_ratio=0.72):
    """Yumuşak dizli tanh sınırlayıcı (sert kırpma olmadan tavan koruması)."""
    knee = ceiling * knee_ratio
    headroom = ceiling - knee
    inv_hr = 1.0 / headroom
    tanh = math.tanh
    out = [0.0] * len(buf)
    for i, v in enumerate(buf):
        av = abs(v)
        if av <= knee:
            out[i] = v
        else:
            lim = knee + headroom * tanh((av - knee) * inv_hr)
            out[i] = lim if v >= 0.0 else -lim
    return out


def normalize_loudness(buf, sr, target_rms_db, max_peak_db, gated=True):
    """Hedef RMS'e normalize eder; tepe sınırı aşılırsa yumuşak sınırlayıcı uygular."""
    target_rms = db_to_lin(target_rms_db)
    ceiling = db_to_lin(max_peak_db)
    measure = (lambda b: measure_gated_rms(b, sr, 30.0)) if gated else measure_whole_rms

    cur_rms = measure(buf)
    if cur_rms <= 1e-12:
        return list(buf)

    gain = target_rms / cur_rms
    scaled = [v * gain for v in buf]
    peak = max(abs(v) for v in scaled)
    if peak <= ceiling:
        return scaled

    safe_ceil = ceiling * 0.992
    for _ in range(8):
        candidate = soft_limit([v * gain for v in buf], safe_ceil)
        r = measure(candidate)
        err = target_rms / max(1e-12, r)
        if abs(err - 1.0) < 0.004:
            return candidate
        gain *= clamp(err, 0.5, 1.8)
    return soft_limit([v * gain for v in buf], safe_ceil)


def apply_oneshot_envelope(buf, sr, fade_in_ms=4.5, fade_out_ms=32.0):
    """3-8 ms giriş yumuşatması + pürüzsüz üstel/kosinüs bitiş (sıfır klik)."""
    n = len(buf)
    out = list(buf)
    fi = min(n // 3, max(1, int(fade_in_ms * 0.001 * sr)))
    for i in range(fi):
        u = i / fi
        out[i] *= 0.5 - 0.5 * math.cos(math.pi * u)

    fo = min(n // 2, max(1, int(fade_out_ms * 0.001 * sr)))
    for i in range(fo):
        u = i / fo
        gain = math.exp(-4.2 * u) * (1.0 - u) + (0.5 + 0.5 * math.cos(math.pi * u)) * 0.25 * (1.0 - u)
        out[n - fo + i] *= (gain / 1.25)

    micro = min(n, max(1, int(0.003 * sr)))
    for i in range(micro):
        out[n - micro + i] *= (micro - 1 - i) / micro
    return out


def finalize_oneshot(buf, fade_in_ms=4.5, fade_out_ms=30.0):
    """Tekil efekt son işleme: ~30 Hz HPF, yumuşak zarf, -20 dBFS RMS / -1.5 dBFS tepe."""
    clean = hpf_dc(buf, SR_ONE, fc=30.0)
    shaped = apply_oneshot_envelope(clean, SR_ONE, fade_in_ms=fade_in_ms, fade_out_ms=fade_out_ms)
    return normalize_loudness(shaped, SR_ONE, target_rms_db=-20.0, max_peak_db=-1.5, gated=True)


def crossfade_loop(bed_with_warmup, warmup_n, loop_n, xfade_n, hpf_fc=30.0):
    """Isınmalı ~13.15 sn tampondan eşit güçlü çapraz geçişle tam 12.0 sn döngü üretir."""
    clean = hpf_dc(bed_with_warmup, SR_AMB, fc=hpf_fc)
    bed = clean[warmup_n:warmup_n + loop_n + xfade_n]
    out = bed[:loop_n]
    # Eşit güçlü (equal-power) çapraz geçiş: i=0'da out[0]=bed[loop_n] -> sıfır kesinti
    half_pi = 0.5 * math.pi
    sin = math.sin
    cos = math.cos
    for i in range(xfade_n):
        theta = half_pi * (i / xfade_n)
        out[i] = sin(theta) * bed[i] + cos(theta) * bed[loop_n + i]
    return out


def finalize_ambient(loop_buf):
    """Ortam döngüsü son işleme: tam 12 sn, sıfır DC, -22 dBFS RMS / -3 dBFS tepe."""
    assert len(loop_buf) == AMB_FRAMES
    mean = sum(loop_buf) / AMB_FRAMES
    zero_dc = [v - mean for v in loop_buf]
    return normalize_loudness(zero_dc, SR_AMB, target_rms_db=-22.0, max_peak_db=-3.0, gated=False)


# ═══════════════════════════════════════════════════════════════════════════════
# ORTAM DÖNGÜLERİ (8 adet — 22050 Hz, tam 12.0 sn, kesintisiz)
# ═══════════════════════════════════════════════════════════════════════════════


def make_amb_air():
    """Hafif, tıssız dış mekân oda tonu (yumuşak kahverengi/pembe bahçe havası)."""
    rng = random.Random(1001)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf

    p = pink_noise(total, rng)
    b = brown_noise(total, rng, leak=0.992)
    mix_n = [0.58 * p[i] + 0.42 * b[i] for i in range(total)]
    mix_n = onepole_lp(mix_n, SR_AMB, 1350.0)

    lfo_fc = periodic_lfo_fn(AMB_DUR, [(1, 110.0), (2, 60.0), (3, 30.0)], rng)
    lfo_amp = periodic_lfo_fn(AMB_DUR, [(1, 0.11), (2, 0.06)], rng)
    t_off = warm / SR_AMB

    filt = svf_mod_filter(
        mix_n, SR_AMB, 'low',
        fc_fn=lambda t: 560.0 + lfo_fc(t - t_off),
        q_fn=lambda t: 0.70,
    )
    for i in range(total):
        t = (i - warm) / SR_AMB
        filt[i] *= (1.0 + lfo_amp(t))

    # 85 Hz HPF: uğultu olmadan açık hava bahçe sessizliği (iPhone dostu)
    loop = crossfade_loop(filt, warm, AMB_FRAMES, xf, hpf_fc=85.0)
    return finalize_ambient(loop)


def make_amb_wind():
    """Yavaş esintili sakin rüzgâr + nadiren duyulan çok hafif alçak ıslık."""
    rng = random.Random(1002)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf
    t_off = warm / SR_AMB

    n1 = onepole_lp(pink_noise(total, rng), SR_AMB, 2400.0)
    n2 = onepole_lp(pink_noise(total, rng), SR_AMB, 3200.0)
    n3 = onepole_lp(pink_noise(total, rng), SR_AMB, 1800.0)

    gust_lfo = periodic_lfo_fn(AMB_DUR, [(1, 0.55), (2, 0.35), (3, 0.15)], rng)
    fc_lfo = periodic_lfo_fn(AMB_DUR, [(1, 130.0), (2, 75.0), (4, 35.0)], rng)
    whistle_fc = periodic_lfo_fn(AMB_DUR, [(1, 45.0), (2, 22.0)], rng)

    body = svf_mod_filter(
        n1, SR_AMB, 'band',
        fc_fn=lambda t: 380.0 + fc_lfo(t - t_off),
        q_fn=lambda t: 1.5,
    )
    airy = svf_mod_filter(
        n2, SR_AMB, 'band',
        fc_fn=lambda t: 940.0 + 1.4 * fc_lfo(t - t_off - 0.35),
        q_fn=lambda t: 1.2,
    )
    whistle = svf_mod_filter(
        n3, SR_AMB, 'band',
        fc_fn=lambda t: 435.0 + whistle_fc(t - t_off),
        q_fn=lambda t: 18.0,
        norm_bp=True,
    )

    out = [0.0] * total
    for i in range(total):
        t = (i - warm) / SR_AMB
        g = clamp(0.55 + 0.42 * gust_lfo(t), 0.22, 1.05)
        g_lag = clamp(0.52 + 0.42 * gust_lfo(t - 0.35), 0.18, 1.0)
        w_env = smoothstep((g - 0.68) / 0.32) ** 1.6
        out[i] = body[i] * g * 0.95 + airy[i] * g_lag * 0.28 + whistle[i] * w_env * 0.14

    loop = crossfade_loop(out, warm, AMB_FRAMES, xf, hpf_fc=70.0)
    return finalize_ambient(loop)


def make_amb_snow():
    """Kış kar sessizliği: boğuk, hafif parlak kadifemsi hava + seyrek kristal parıltılar."""
    rng = random.Random(1003)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf
    t_off = warm / SR_AMB

    p = pink_noise(total, rng)
    w = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    raw = [0.62 * p[i] + 0.38 * w[i] for i in range(total)]
    raw = onepole_lp(raw, SR_AMB, 3000.0)

    lfo_fc = periodic_lfo_fn(AMB_DUR, [(1, 240.0), (2, 110.0)], rng)
    lfo_amp = periodic_lfo_fn(AMB_DUR, [(1, 0.09), (3, 0.05)], rng)

    muffled = svf_mod_filter(
        raw, SR_AMB, 'low',
        fc_fn=lambda t: 1950.0 + lfo_fc(t - t_off),
        q_fn=lambda t: 0.65,
    )
    cushion = svf_filter(p, SR_AMB, 'band', 340.0, q=0.9)
    bed = [0.0] * total
    for i in range(total):
        t = (i - warm) / SR_AMB
        bed[i] = (muffled[i] * 0.85 + cushion[i] * 0.32) * (1.0 + lfo_amp(t))

    # 135 Hz HPF: uğultusuz, kadifemsi kar sessizliği
    loop = crossfade_loop(bed, warm, AMB_FRAMES, xf, hpf_fc=135.0)

    # Çok seyrek, zar zor duyulan minik kristal kar parıltıları (6 adet)
    glint_times = [1.4, 3.6, 5.8, 7.9, 9.7, 11.2]
    for gt in glint_times:
        f0 = rng.uniform(3500.0, 5600.0)
        modes = [
            (f0, 1.0, rng.uniform(0.065, 0.115), rng.uniform(0, TWO_PI)),
            (f0 * 1.84, 0.35, rng.uniform(0.03, 0.06), rng.uniform(0, TWO_PI)),
        ]
        glint = modal_hit(0.30, SR_AMB, modes, attack_ms=4.0)
        glint = soft_reverb(glint, SR_AMB, mix_wet=0.40, decay=0.46, damp_fc=4200.0)
        glint = hpf_dc(glint, SR_AMB, fc=300.0)
        add_into(loop, glint, int(gt * SR_AMB), gain=rng.uniform(0.018, 0.030), wrap=True)

    return finalize_ambient(loop)


def _bird_tweet(sr, rng, f_base, dur=0.10, rise=1.55, drop=1.18):
    """Tür A: Hızlı FM cıvıltı (serçe/kızılgerdan benzeri)."""
    n = int(dur * sr)
    out = [0.0] * n
    phase = 0.0
    sin = math.sin
    for i in range(n):
        u = i / n
        arch = math.sin(math.pi * (u ** 0.78))
        f = f_base * (1.0 + (rise - 1.0) * arch - (rise - drop) * (u ** 2) * 0.45)
        f *= 1.0 + 0.016 * sin(TWO_PI * 52.0 * (i / sr))
        phase += TWO_PI * f / sr
        env = (math.sin(math.pi * u) ** 1.15) * (1.0 - 0.25 * u)
        out[i] = (sin(phase) + 0.12 * sin(2.0 * phase)) * env
    return out


def _bird_whistle_pair(sr, rng, f1, f2):
    """Tür B: İki notalı tatlı bahçe kuşu ıslığı."""
    d1 = rng.uniform(0.11, 0.15)
    gap = rng.uniform(0.04, 0.07)
    d2 = rng.uniform(0.18, 0.24)
    tot = int((d1 + gap + d2) * sr)
    out = [0.0] * tot
    sin = math.sin

    for start_s, dur_s, fa, fb in ((0.0, d1, f1 * 0.96, f1), (d1 + gap, d2, f2 * 1.04, f2 * 0.95)):
        n = int(dur_s * sr)
        st = int(start_s * sr)
        phase = 0.0
        for i in range(n):
            u = i / n
            f = lerp(fa, fb, smoothstep(u)) * (1.0 + 0.008 * sin(TWO_PI * 14.0 * i / sr))
            phase += TWO_PI * f / sr
            env = math.sin(math.pi * u) ** 0.85
            out[st + i] += (sin(phase) + 0.06 * sin(2.0 * phase)) * env
    return out


def _bird_trill(sr, rng, f_base, dur=0.40, rate=25.0):
    """Tür C: Doğal hızı hafifçe esneyen melodik bahçe kuşu trili."""
    n = int(dur * sr)
    out = [0.0] * n
    phase = 0.0
    tr_phase = 0.0
    sin = math.sin
    for i in range(n):
        u = i / n
        # Tril hızı başta biraz hızlı, sonda hafifçe gevşer (canlı kuş hissi)
        r_now = rate * (1.10 - 0.22 * u)
        tr_phase += TWO_PI * r_now / sr
        tr = sin(tr_phase)
        f = f_base * (0.94 + 0.13 * math.sin(math.pi * u)) + f_base * 0.11 * tr
        phase += TWO_PI * f / sr
        pulse = 0.65 + 0.35 * sin(tr_phase - 0.4)
        env = (math.sin(math.pi * u) ** 0.95) * pulse
        out[i] = (sin(phase) + 0.09 * sin(2.0 * phase)) * env
    return out


def make_amb_birds():
    """İlkbahar/yaz gündüz kuşları: seyrek, 3 farklı tür, aralarında sakin sessizlik."""
    rng = random.Random(1004)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf

    # Hafif, sıcak güneşli bahçe hava yatağı (alçak uğultusuz)
    air = onepole_lp(pink_noise(total, rng), SR_AMB, 760.0)
    air = svf_filter(air, SR_AMB, 'low', 620.0, q=0.7)
    bed = [v * 0.065 for v in air]
    loop = crossfade_loop(bed, warm, AMB_FRAMES, xf, hpf_fc=110.0)

    phrases = [
        (0.65, 'tweet_pair', 0.15),
        (2.85, 'whistle', 0.60),
        (5.10, 'trill', 0.25),
        (7.45, 'tweet_triple', 0.72),
        (9.35, 'whistle', 0.20),
        (10.95, 'tweet_pair', 0.55),
    ]

    for t0, kind, dist in phrases:
        if kind == 'tweet_pair':
            c1 = _bird_tweet(SR_AMB, rng, rng.uniform(2700, 3200), dur=0.095, rise=1.48)
            c2 = _bird_tweet(SR_AMB, rng, rng.uniform(2950, 3450), dur=0.11, rise=1.42)
            ev = [0.0] * int(0.65 * SR_AMB)
            add_into(ev, c1, 0, 1.0)
            add_into(ev, c2, int(0.15 * SR_AMB), 0.92)
        elif kind == 'tweet_triple':
            ev = [0.0] * int(0.80 * SR_AMB)
            base = rng.uniform(2500, 2900)
            for k in range(3):
                c = _bird_tweet(SR_AMB, rng, base * (1.0 + 0.06 * k), dur=0.085, rise=1.45)
                add_into(ev, c, int(k * 0.135 * SR_AMB), 1.0 - 0.1 * k)
        elif kind == 'whistle':
            f1 = rng.uniform(3400, 4100)
            f2 = f1 * rng.uniform(0.76, 0.84)
            core = _bird_whistle_pair(SR_AMB, rng, f1, f2)
            ev = core + [0.0] * int(0.35 * SR_AMB)
        else:
            core = _bird_trill(SR_AMB, rng, rng.uniform(3100, 3600), dur=0.40, rate=rng.uniform(22, 27))
            ev = core + [0.0] * int(0.35 * SR_AMB)

        if dist > 0.35:
            ev = onepole_lp(ev, SR_AMB, lerp(5200.0, 2900.0, dist))
        ev = soft_reverb(ev, SR_AMB, mix_wet=lerp(0.16, 0.44, dist), decay=lerp(0.32, 0.56, dist), damp_fc=3000.0)
        ev = hpf_dc(ev, SR_AMB, fc=220.0)
        gain = lerp(0.46, 0.18, dist)
        add_into(loop, ev, int(t0 * SR_AMB), gain=gain, wrap=True)

    return finalize_ambient(loop)


def _cricket_chirp(sr, carrier_hz, pulses, pulse_rate, amp=1.0):
    """Yumuşak, uykulu cırcır böceği cıvıltı öbeği."""
    dur = pulses / pulse_rate + 0.03
    n = int(dur * sr)
    out = [0.0] * n
    sin = math.sin
    p_len = 1.0 / pulse_rate
    for i in range(n):
        t = i / sr
        p_idx = int(t / p_len)
        if p_idx >= pulses:
            break
        u = (t - p_idx * p_len) / p_len
        p_env = math.sin(math.pi * u) ** 1.5
        phrase_env = 0.78 + 0.22 * math.sin(math.pi * (p_idx + 0.5) / pulses)
        f = carrier_hz * (1.0 - 0.008 * u)
        v = sin(TWO_PI * f * t) + 0.04 * sin(TWO_PI * 2.0 * f * t)
        out[i] = v * p_env * phrase_env * amp
    return onepole_lp(out, sr, 5400.0)


def make_amb_crickets():
    """Ilık gece: farklı ritim/perdelerde yumuşak cırcır böcekleri + hafif gece havası."""
    rng = random.Random(1005)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf

    # Hafif, sıcak gece havası (cırcırları bastırmadan altta nefes alır)
    b = brown_noise(total, rng, leak=0.992)
    p = pink_noise(total, rng)
    night = onepole_lp([0.50 * b[i] + 0.50 * p[i] for i in range(total)], SR_AMB, 520.0)
    bed = [v * 0.13 for v in night]
    loop = crossfade_loop(bed, warm, AMB_FRAMES, xf, hpf_fc=90.0)

    voices = [
        (4160.0, 3, 28.0, 1.0, 0.12, 0.26, 0.20),
        (4580.0, 4, 33.0, 1.5, 0.68, 0.18, 0.30),
        (3860.0, 2, 24.0, 2.0, 1.25, 0.14, 0.38),
    ]
    for fc, npulse, prate, period, phase, amp, wet in voices:
        count = int(round(AMB_DUR / period))
        for k in range(count):
            t_hit = phase + k * period + rng.uniform(-0.035, 0.035)
            if k == count - 2 and period == 1.5:
                continue
            ch = _cricket_chirp(
                SR_AMB,
                fc * rng.uniform(0.994, 1.006),
                npulse,
                prate * rng.uniform(0.97, 1.03),
                amp=amp * rng.uniform(0.84, 1.08),
            )
            ch_pad = ch + [0.0] * int(0.22 * SR_AMB)
            ch_rev = soft_reverb(ch_pad, SR_AMB, mix_wet=wet, decay=0.38, damp_fc=3600.0)
            ch_rev = hpf_dc(ch_rev, SR_AMB, fc=300.0)
            add_into(loop, ch_rev, int(t_hit * SR_AMB), gain=1.0, wrap=True)

    return finalize_ambient(loop)


def make_amb_water():
    """Sakin gölet şıpırtısı ve hafif akıntı: yumuşak dalgacıklar + kabarcıklı sıvı dokusu."""
    rng = random.Random(1006)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf
    t_off = warm / SR_AMB

    n1 = onepole_lp(pink_noise(total, rng), SR_AMB, 2400.0)
    n2 = onepole_lp(pink_noise(total, rng), SR_AMB, 3400.0)

    # Sakin gölet kıyısında yavaş nefes alan dalgacıklar
    lap_lfo = periodic_lfo_fn(AMB_DUR, [(3, 0.42), (5, 0.28), (2, 0.22)], rng)
    trickle_fc = periodic_lfo_fn(AMB_DUR, [(2, 240.0), (4, 150.0)], rng)

    lap = svf_mod_filter(
        n1, SR_AMB, 'band',
        fc_fn=lambda t: 360.0 + 110.0 * lap_lfo(t - t_off),
        q_fn=lambda t: 1.5,
    )
    trickle = svf_mod_filter(
        n2, SR_AMB, 'band',
        fc_fn=lambda t: 1250.0 + trickle_fc(t - t_off),
        q_fn=lambda t: 1.25,
    )

    bed = [0.0] * total
    for i in range(total):
        t = (i - warm) / SR_AMB
        g = clamp(0.56 + 0.36 * lap_lfo(t), 0.18, 1.0)
        bed[i] = lap[i] * g * 0.48 + trickle[i] * (0.20 + 0.14 * g)

    loop = crossfade_loop(bed, warm, AMB_FRAMES, xf, hpf_fc=95.0)

    # 115 adet yumuşak, sıvı gölet kabarcığı ve küçük şıpırtı öbeği
    for _ in range(115):
        t_pos = rng.uniform(0.0, AMB_DUR)
        kind = rng.random()
        if kind < 0.58:
            f0 = rng.uniform(860.0, 1950.0)
            f1 = f0 * rng.uniform(1.24, 1.56)
            dur = rng.uniform(0.024, 0.048)
            amp = rng.uniform(0.065, 0.16)
        else:
            f0 = rng.uniform(380.0, 780.0)
            f1 = f0 * rng.uniform(1.32, 1.72)
            dur = rng.uniform(0.040, 0.075)
            amp = rng.uniform(0.095, 0.22)
        b = bubble_blip(dur, SR_AMB, f0, f1, amp=amp, harm2=0.05)
        add_into(loop, b, int(t_pos * SR_AMB), gain=1.0, wrap=True)

    # Döngü sınırı dostu yumuşak LPF (klik bırakmaz)
    loop = periodic_onepole_lp(loop, SR_AMB, 3800.0)
    return finalize_ambient(loop)


def make_amb_fire():
    """Kulübe dışından duyulan boğuk şömine: sıcak uğultu + yumuşak odun çıtırtıları."""
    rng = random.Random(1007)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf
    t_off = warm / SR_AMB

    b = brown_noise(total, rng, leak=0.992)
    p = pink_noise(total, rng)

    flicker = periodic_lfo_fn(AMB_DUR, [(3, 0.26), (7, 0.18), (11, 0.12), (17, 0.08)], rng)
    rumble = svf_filter(b, SR_AMB, 'low', 220.0, q=0.78)
    flame = svf_mod_filter(
        p, SR_AMB, 'band',
        fc_fn=lambda t: 410.0 + 120.0 * flicker(t - t_off),
        q_fn=lambda t: 1.05,
    )

    bed = [0.0] * total
    for i in range(total):
        t = (i - warm) / SR_AMB
        fl = clamp(0.76 + 0.30 * flicker(t), 0.40, 1.15)
        bed[i] = rumble[i] * fl * 0.90 + flame[i] * (0.42 * fl)

    loop = crossfade_loop(bed, warm, AMB_FRAMES, xf, hpf_fc=65.0)

    # 68 adet kulübe duvarından süzülüp boğuklaşmış odun çıtırtısı ve sıcak patlama
    for _ in range(68):
        t_pos = rng.uniform(0.0, AMB_DUR)
        is_pop = rng.random() < 0.32
        if is_pop:
            dur = rng.uniform(0.018, 0.036)
            n_ev = int(dur * SR_AMB)
            raw = [rng.uniform(-1.0, 1.0) * math.exp(-i / (0.0045 * SR_AMB)) for i in range(n_ev)]
            ev = svf_filter(raw, SR_AMB, 'band', rng.uniform(620.0, 1300.0), q=2.0)
            ev = onepole_lp(ev, SR_AMB, 1750.0)
            gain = rng.uniform(0.36, 0.72)
        else:
            dur = rng.uniform(0.009, 0.022)
            n_ev = int(dur * SR_AMB)
            raw = [rng.uniform(-1.0, 1.0) * math.exp(-i / (0.0030 * SR_AMB)) for i in range(n_ev)]
            ev = svf_filter(raw, SR_AMB, 'band', rng.uniform(1050.0, 2050.0), q=1.7)
            ev = onepole_lp(ev, SR_AMB, 2150.0)
            gain = rng.uniform(0.24, 0.54)
        add_into(loop, ev, int(t_pos * SR_AMB), gain=gain, wrap=True)

    # Döngü sınırı korumalı sıcak duvar boğukluğu
    loop = periodic_onepole_lp(loop, SR_AMB, 2250.0)
    return finalize_ambient(loop)


def make_amb_bees():
    """Kovan çevresinde sıcak, huzurlu arı uğultusu (~180-260 Hz, org değil gerçek kanat dokusu)."""
    rng = random.Random(1008)
    warm = int(0.15 * SR_AMB)
    xf = int(1.0 * SR_AMB)
    total = warm + AMB_FRAMES + xf

    bee_specs = [
        (184.0, 0.060, 0.74, 2.2),
        (206.0, 0.072, 0.88, 6.0),
        (225.0, 0.065, 0.82, 9.7),
        (241.0, 0.052, 0.56, None),
        (256.0, 0.058, 0.52, None),
    ]
    bed = [0.0] * total
    sin = math.sin

    for idx, (f0, p_dep, vg, pass_t) in enumerate(bee_specs):
        pitch_lfo = periodic_lfo_fn(AMB_DUR, [(1, p_dep), (2, p_dep * 0.70), (5 + idx, p_dep * 0.42)], rng)
        amp_lfo = periodic_lfo_fn(AMB_DUR, [(1, 0.34), (2, 0.24), (3 + idx % 2, 0.16)], rng)
        jit = onepole_lp([rng.uniform(-1.0, 1.0) for _ in range(total)], SR_AMB, 16.0)
        wing_n = svf_filter(onepole_lp(pink_noise(total, rng), SR_AMB, 3000.0), SR_AMB, 'band', 1450.0, q=0.9)
        fl_hz = rng.uniform(14.0, 23.0)
        fl_phi = rng.uniform(0.0, TWO_PI)
        phase = rng.uniform(0.0, 1.0)

        for i in range(total):
            t = (i - warm) / SR_AMB
            prox = 1.0
            if pass_t is not None:
                dt = ((t - pass_t + 6.0) % AMB_DUR) - 6.0
                prox = 0.50 + 1.05 * math.exp(-(dt / 1.35) ** 2)
            f = f0 * (1.0 + pitch_lfo(t) + 0.052 * jit[i])
            phase += f / SR_AMB
            if phase >= 1.0:
                phase -= 1.0
            a = clamp(0.58 + amp_lfo(t), 0.15, 1.15) * prox
            fl = 1.0 + 0.20 * sin(TWO_PI * fl_hz * t + fl_phi)
            bed[i] += _bee_buzz_sample(phase, wing_n[i]) * a * fl * vg

    bed = onepole_lp(bed, SR_AMB, 2350.0)
    body = svf_filter(bed, SR_AMB, 'band', 1100.0, q=0.85)
    bed = [bed[i] * 0.72 + body[i] * 0.40 for i in range(total)]

    loop = crossfade_loop(bed, warm, AMB_FRAMES, xf, hpf_fc=115.0)
    return finalize_ambient(loop)


# ═══════════════════════════════════════════════════════════════════════════════
# TEKİL EFEKTLER (35 adet — 44100 Hz, aktif RMS -20 dBFS, tepe <= -1.5 dBFS)
# ═══════════════════════════════════════════════════════════════════════════════


def _synth_meow(dur, f0_pts, formants_pts, env_pts, rng,
                vibrato_hz=6.8, vibrato_depth=0.012,
                trill_hz=0.0, trill_end=0.0, trill_amp_depth=0.0, trill_f_depth=0.0,
                breath_level=0.085, nasal_end=0.055):
    """Kaynak-filtre (yumuşak glottal darbe + kayan 3 formant + nefes) gerçekçi kedi miyavı."""
    n = int(dur * SR_ONE)
    jitter_raw = onepole_lp([rng.uniform(-1.0, 1.0) for _ in range(n)], SR_ONE, 26.0)

    glottal = [0.0] * n
    breath = svf_filter(onepole_lp(pink_noise(n, rng), SR_ONE, 3800.0), SR_ONE, 'band', 1650.0, q=0.85)
    phase = 0.0
    prev_g = 0.0
    cos = math.cos
    sin = math.sin
    # Daha yumuşak, tatlı kedi sesi için yuvarlak Rosenberg glottal oranları
    oq = 0.72
    tp = 0.76

    for i in range(n):
        t = i / SR_ONE
        u = t / dur
        f0 = interp_curve(f0_pts, u)
        vib_env = smoothstep((u - 0.12) / 0.25) * (1.0 - 0.4 * smoothstep((u - 0.75) / 0.25))
        f0 *= 1.0 + vibrato_depth * vib_env * sin(TWO_PI * vibrato_hz * t)
        f0 *= 1.0 + 0.020 * jitter_raw[i]

        tr_amp = 1.0
        if trill_hz > 0.0 and u < trill_end:
            tr_fade = 1.0 - smoothstep((u - trill_end * 0.65) / (trill_end * 0.35))
            tr_wave = sin(TWO_PI * trill_hz * t)
            f0 *= 1.0 + trill_f_depth * tr_fade * tr_wave
            tr_amp = 1.0 - trill_amp_depth * tr_fade * (0.5 - 0.5 * tr_wave)

        phase += f0 / SR_ONE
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

        # Yumuşak dudak ışıması (kazoo sertliği olmadan doğal vokal sıcaklığı)
        rad = g_val - 0.78 * prev_g
        prev_g = g_val

        env = interp_curve(env_pts, u) * tr_amp
        b_env = breath_level * (0.55 + 0.9 * (1.0 - smoothstep(u / 0.22)) + 0.85 * smoothstep((u - 0.65) / 0.35))
        glottal[i] = (rad * 2.1 + breath[i] * b_env) * env

    f1_pts, f2_pts, f3_pts = formants_pts
    b1 = svf_mod_filter(glottal, SR_ONE, 'band',
                        fc_fn=lambda t: interp_curve(f1_pts, t / dur),
                        q_fn=lambda t: 4.3, norm_bp=True, ctrl_step=16)
    b2 = svf_mod_filter(glottal, SR_ONE, 'band',
                        fc_fn=lambda t: interp_curve(f2_pts, t / dur),
                        q_fn=lambda t: 4.9, norm_bp=True, ctrl_step=16)
    b3 = svf_mod_filter(glottal, SR_ONE, 'band',
                        fc_fn=lambda t: interp_curve(f3_pts, t / dur),
                        q_fn=lambda t: 5.6, norm_bp=True, ctrl_step=16)
    nasal = svf_filter(glottal, SR_ONE, 'band', 450.0, q=3.0, norm_bp=True)

    out = [0.0] * n
    for i in range(n):
        u = i / n
        mouth_open = smoothstep(u / max(0.01, nasal_end))
        vocal = b1[i] * 1.00 + b2[i] * 0.56 + b3[i] * 0.20
        out[i] = vocal * (0.28 + 0.72 * mouth_open) + nasal[i] * (0.45 * (1.0 - 0.75 * mouth_open))

    out = onepole_lp(out, SR_ONE, 4100.0)
    out = soft_clip_buf(out, drive=1.12)
    out = soft_reverb(out, SR_ONE, mix_wet=0.09, decay=0.22, damp_fc=2600.0)
    return out


def make_meow1():
    """Tatlı klasik miyav: 'mi-YAAV' (i → a → u ünlü kayması)."""
    rng = random.Random(2001)
    dur = 0.56
    f0_pts = [(0.0, 505), (0.09, 575), (0.24, 790), (0.38, 755), (0.64, 590), (0.86, 465), (1.0, 425)]
    f1_pts = [(0.0, 460), (0.16, 590), (0.40, 1150), (0.68, 900), (1.0, 570)]
    f2_pts = [(0.0, 1650), (0.18, 2520), (0.42, 1840), (0.72, 1320), (1.0, 1100)]
    f3_pts = [(0.0, 3150), (0.20, 3650), (0.45, 3300), (1.0, 2880)]
    env_pts = [(0.0, 0.0), (0.06, 0.42), (0.22, 0.88), (0.40, 1.0), (0.72, 0.68), (0.92, 0.16), (1.0, 0.0)]
    raw = _synth_meow(dur, f0_pts, (f1_pts, f2_pts, f3_pts), env_pts, rng,
                      vibrato_hz=7.0, vibrato_depth=0.014, breath_level=0.08, nasal_end=0.10)
    return finalize_oneshot(raw, fade_in_ms=6.0, fade_out_ms=46.0)


def make_meow2():
    """Kısa, sevimli soru tonlu 'mrrp?' (mırlamalı yükseliş + yumuşak bitiş)."""
    rng = random.Random(2002)
    dur = 0.46
    f0_pts = [(0.0, 385), (0.22, 445), (0.48, 565), (0.72, 765), (0.86, 855), (1.0, 800)]
    f1_pts = [(0.0, 450), (0.35, 620), (0.64, 940), (0.86, 680), (1.0, 600)]
    f2_pts = [(0.0, 1350), (0.40, 1780), (0.68, 2220), (0.88, 2460), (1.0, 2200)]
    f3_pts = [(0.0, 2950), (0.50, 3350), (0.84, 3680), (1.0, 3450)]
    env_pts = [(0.0, 0.0), (0.08, 0.56), (0.42, 0.78), (0.68, 1.0), (0.83, 0.56), (0.94, 0.14), (1.0, 0.0)]
    raw = _synth_meow(dur, f0_pts, (f1_pts, f2_pts, f3_pts), env_pts, rng,
                      vibrato_hz=8.0, vibrato_depth=0.008,
                      trill_hz=28.0, trill_end=0.60, trill_amp_depth=0.46, trill_f_depth=0.040,
                      breath_level=0.095, nasal_end=0.34)
    return finalize_oneshot(raw, fade_in_ms=5.0, fade_out_ms=42.0)


def make_meow3():
    """İçli, şefkatli 'miii-aw' (uzun i → yumuşak inişli aw)."""
    rng = random.Random(2003)
    dur = 0.66
    f0_pts = [(0.0, 540), (0.10, 640), (0.28, 725), (0.48, 700), (0.70, 560), (0.88, 445), (1.0, 400)]
    f1_pts = [(0.0, 480), (0.14, 560), (0.42, 600), (0.64, 1080), (0.84, 760), (1.0, 550)]
    f2_pts = [(0.0, 1850), (0.16, 2620), (0.46, 2520), (0.68, 1740), (0.88, 1200), (1.0, 1060)]
    f3_pts = [(0.0, 3250), (0.20, 3720), (0.50, 3620), (0.76, 3200), (1.0, 2850)]
    env_pts = [(0.0, 0.0), (0.07, 0.50), (0.22, 0.92), (0.48, 0.96), (0.70, 0.76), (0.90, 0.22), (1.0, 0.0)]
    raw = _synth_meow(dur, f0_pts, (f1_pts, f2_pts, f3_pts), env_pts, rng,
                      vibrato_hz=6.2, vibrato_depth=0.016, breath_level=0.09, nasal_end=0.09)
    return finalize_oneshot(raw, fade_in_ms=7.0, fade_out_ms=52.0)


def make_purr():
    """1.8 sn kadifemsi kedi mırlaması (~25 Hz darbeli göğüs nefesi + nefes döngüsü)."""
    rng = random.Random(2004)
    dur = 1.80
    n = int(dur * SR_ONE)
    sin = math.sin

    # Motor tınısı yerine sıcak, kadifemsi göğüs/gırtlak nefesi dokusu
    p1 = onepole_lp(pink_noise(n, rng), SR_ONE, 900.0)
    b1 = brown_noise(n, rng, leak=0.990)
    chest_lo = svf_filter(b1, SR_ONE, 'band', 145.0, q=1.5)
    chest_mid = svf_filter(p1, SR_ONE, 'band', 285.0, q=1.4)
    soft_air = svf_filter(p1, SR_ONE, 'band', 560.0, q=1.1)
    # Çok hafif organik ritim canlılığı
    jitter = onepole_lp([rng.uniform(-1.0, 1.0) for _ in range(n)], SR_ONE, 7.0)

    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SR_ONE
        u = t / dur
        if u < 0.48:
            br = math.sin(math.pi * u / 0.48) ** 0.72
            br_env = 0.24 + 0.76 * br
            p_hz = 25.5 + 0.9 * br
            bright = 1.00
        else:
            v = (u - 0.48) / 0.52
            br = math.sin(math.pi * v) ** 0.80
            br_env = 0.20 + 0.70 * br
            p_hz = 24.3 - 0.7 * v
            bright = 0.68

        p_hz *= 1.0 + 0.03 * jitter[i]
        phase += p_hz / SR_ONE
        if phase >= 1.0:
            phase -= 1.0

        # Yumuşak ~25 Hz nefes titreşimi + çok hafif alçak gırtlak sıcaklığı
        p = TWO_PI * phase
        pulse = (0.5 + 0.5 * sin(p)) ** 1.85
        pulse_env = 0.22 + 0.78 * pulse
        thrum = (0.14 * sin(p) + 0.08 * sin(2.0 * p + 0.4))
        velvet = chest_lo[i] * 0.82 + chest_mid[i] * 0.95 + soft_air[i] * 0.26 * bright

        outer = math.sin(math.pi * u) ** 0.42
        out[i] = (velvet * pulse_env + thrum * (0.4 + 0.6 * pulse)) * br_env * outer

    out = onepole_lp(out, SR_ONE, 820.0)
    return finalize_oneshot(out, fade_in_ms=8.0, fade_out_ms=70.0)


def _make_step_snow(seed, dur, grains_n, lp_fc):
    """Taze karda minik kedi patisi adımı (yumuşak granüler kar kıtırtısı)."""
    rng = random.Random(seed)
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Hafif kar sıkışma yastığı (boğuk ama aşırı bas değil)
    pad = svf_filter(pink_noise(n, rng), SR_ONE, 'band', rng.uniform(280.0, 420.0), q=1.15)
    for i in range(n):
        u = i / n
        env = math.sin(math.pi * (u ** 0.75)) ** 1.4
        out[i] += pad[i] * env * 0.36

    # 2) Taze kar kristali minik kıtırtı tanecikleri (450-2400 Hz)
    crunch = [0.0] * n
    for _ in range(grains_n):
        pos = int((rng.random() ** 1.15) * (n - 260))
        gl = rng.randint(85, 220)
        amp = rng.uniform(0.40, 1.0) * (1.0 - 0.40 * (pos / n))
        g_lp = rng.uniform(0.24, 0.44)
        last = 0.0
        for j in range(gl):
            u = j / gl
            last += (rng.uniform(-1.0, 1.0) - last) * g_lp
            crunch[pos + j] += last * amp * math.sin(math.pi * u) * 0.58
    crunch = svf_filter(crunch, SR_ONE, 'band', rng.uniform(1150.0, 1650.0), q=0.85)
    add_into(out, crunch, 0, gain=0.95)

    out = hpf_dc(out, SR_ONE, fc=140.0)
    out = onepole_lp(out, SR_ONE, lp_fc)
    return finalize_oneshot(out, fade_in_ms=4.0, fade_out_ms=26.0)


def make_step_snow1():
    return _make_step_snow(2011, 0.115, 24, 2400.0)


def make_step_snow2():
    return _make_step_snow(2012, 0.135, 30, 2150.0)


def make_step_snow3():
    return _make_step_snow(2013, 0.100, 21, 2600.0)


def make_step_snow4():
    return _make_step_snow(2014, 0.142, 28, 2280.0)


def _make_step_grass(seed, dur, bp_fc, ticks_n):
    """Çimende tüy gibi hafif minik kedi patisi hışırtısı."""
    rng = random.Random(seed)
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) İnce çim yaprağı sürtünmesi (ağır bas olmadan zarif hışırtı)
    swish = svf_filter(onepole_lp(pink_noise(n, rng), SR_ONE, 4400.0), SR_ONE, 'band', bp_fc, q=1.10)
    soft_pad = svf_filter(pink_noise(n, rng), SR_ONE, 'band', 380.0, q=1.2)
    for i in range(n):
        u = i / n
        env = math.sin(math.pi * (u ** 0.78)) ** 1.3
        out[i] = swish[i] * env * 1.05 + soft_pad[i] * env * 0.14

    # 2) İnce çim sapı dokunuş tanecikleri
    for _ in range(ticks_n):
        pos = int(rng.uniform(0.06, 0.72) * (n - 180))
        gl = rng.randint(55, 150)
        amp = rng.uniform(0.30, 0.70)
        last = 0.0
        for j in range(gl):
            last += (rng.uniform(-1.0, 1.0) - last) * 0.38
            out[pos + j] += last * amp * math.sin(math.pi * j / gl) * 0.55

    out = hpf_dc(out, SR_ONE, fc=240.0)
    out = onepole_lp(out, SR_ONE, 3900.0)
    return finalize_oneshot(out, fade_in_ms=4.0, fade_out_ms=22.0)


def make_step_grass1():
    return _make_step_grass(2021, 0.085, 2250.0, 8)


def make_step_grass2():
    return _make_step_grass(2022, 0.105, 1950.0, 10)


def make_step_grass3():
    return _make_step_grass(2023, 0.092, 2500.0, 9)


def make_step_grass4():
    return _make_step_grass(2024, 0.115, 2100.0, 11)


def _wood_knock(sr, rng, base_hz, body_decay, tap_fc, gain=1.0):
    """Tek tahta tıklaması (kuru ahşap gövde modları + parmak boğumu vuruşu)."""
    dur = max(0.15, body_decay * 4.5)
    modes = [
        (base_hz * 1.00, 1.00, body_decay * 1.00, 0.0),
        (base_hz * 1.63, 0.64, body_decay * 0.70, 0.4),
        (base_hz * 2.61, 0.36, body_decay * 0.45, 1.1),
        (base_hz * 4.15, 0.18, body_decay * 0.26, 2.0),
    ]
    body = modal_hit(dur, sr, modes, pitch_drop=0.14, drop_tau=0.009, attack_ms=2.0)

    tn = int(0.025 * sr)
    tap_raw = [rng.uniform(-1.0, 1.0) * math.exp(-i / (0.0032 * sr)) for i in range(tn)]
    tap = svf_filter(onepole_lp(tap_raw, sr, 3800.0), sr, 'band', tap_fc, q=1.45)
    add_into(body, tap, 0, gain=0.74)
    return [v * gain for v in body]


def make_knock_house():
    """Küçük oyuk ahşap kedi kulübesine iki hızlı 'tok tok' vuruş."""
    rng = random.Random(2031)
    dur = 0.35
    out = [0.0] * int(dur * SR_ONE)
    k1 = _wood_knock(SR_ONE, rng, 288.0, 0.036, 1180.0, gain=1.0)
    k2 = _wood_knock(SR_ONE, rng, 302.0, 0.033, 1280.0, gain=0.86)
    add_into(out, k1, int(0.004 * SR_ONE))
    add_into(out, k2, int(0.146 * SR_ONE))
    out = soft_reverb(out, SR_ONE, mix_wet=0.11, decay=0.22, damp_fc=2000.0)
    return finalize_oneshot(out, fade_in_ms=3.0, fade_out_ms=28.0)


def make_knock_door():
    """Masif kır evi kapısına üç tok, daha derin vuruş."""
    rng = random.Random(2032)
    dur = 0.56
    out = [0.0] * int(dur * SR_ONE)
    hits = [
        (0.004, 134.0, 0.92),
        (0.168, 128.0, 1.00),
        (0.326, 138.0, 0.84),
    ]
    for t_h, f0, g in hits:
        k = _wood_knock(SR_ONE, rng, f0, 0.049, 760.0, gain=g)
        thump = modal_hit(0.13, SR_ONE, [(f0 * 0.74, 0.50, 0.042, 0.0)], pitch_drop=0.24, drop_tau=0.014, attack_ms=2.2)
        add_into(k, thump, 0, gain=g)
        add_into(out, k, int(t_h * SR_ONE))
    out = soft_reverb(out, SR_ONE, mix_wet=0.16, decay=0.30, damp_fc=1650.0)
    return finalize_oneshot(out, fade_in_ms=3.0, fade_out_ms=36.0)


def _foliage_swish(dur, sr, rng, bp_lo, bp_hi, grains_n, grain_lp=0.35, flutter_hz=14.0):
    """Organik yaprak/dal sallanma hışırtısı (yaprak çırpınması modülasyonlu)."""
    n = int(dur * sr)
    p = onepole_lp(pink_noise(n, rng), sr, bp_hi * 1.4)
    sw = svf_mod_filter(
        p, sr, 'band',
        fc_fn=lambda t: lerp(bp_lo, bp_hi, math.sin(math.pi * clamp(t / dur, 0.0, 1.0))),
        q_fn=lambda t: 1.05,
    )
    fl_phi = rng.uniform(0.0, TWO_PI)
    sin = math.sin
    out = [0.0] * n
    for i in range(n):
        t = i / sr
        u = i / n
        env = math.sin(math.pi * (u ** 0.72)) ** 1.32
        fl = 0.78 + 0.22 * sin(TWO_PI * flutter_hz * t + fl_phi)
        out[i] = sw[i] * env * fl

    for _ in range(grains_n):
        pos = int(rng.uniform(0.04, 0.86) * (n - 350))
        gl = rng.randint(100, 290)
        amp = rng.uniform(0.22, 0.62) * math.sin(math.pi * (pos / n))
        last = 0.0
        for j in range(gl):
            last += (rng.uniform(-1.0, 1.0) - last) * grain_lp
            out[pos + j] += last * amp * math.sin(math.pi * j / gl) * 0.50
    return out


def make_pine_rustle():
    """~1.25 sn: Çam iğneleri hışırtısı + minik cam yılbaşı süslerinin şıngırtısı."""
    rng = random.Random(2041)
    dur = 1.25
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 3 örtüşen çam dalı sallanışı (iğne dokusu belirgin)
    for t0, d, g in ((0.0, 0.52, 1.12), (0.28, 0.56, 1.22), (0.62, 0.52, 0.80)):
        sw = _foliage_swish(d, SR_ONE, rng, 1550.0, 3600.0, 28, grain_lp=0.44, flutter_hz=16.0)
        add_into(out, sw, int(t0 * SR_ONE), gain=g)

    wood = svf_filter(pink_noise(int(0.45 * SR_ONE), rng), SR_ONE, 'band', 300.0, q=2.4)
    for i in range(len(wood)):
        wood[i] *= math.sin(math.pi * i / len(wood)) * 0.28
    add_into(out, wood, int(0.08 * SR_ONE))

    # 6 adet parlak, zarif cam yılbaşı süsü şıngırtısı
    clinks = [
        (0.14, 2840.0, 0.32),
        (0.28, 3520.0, 0.40),
        (0.43, 3110.0, 0.28),
        (0.59, 4180.0, 0.36),
        (0.77, 3360.0, 0.26),
        (0.96, 3890.0, 0.20),
    ]
    for tc, f0, g in clinks:
        modes = [
            (f0, 1.0, 0.14, rng.uniform(0, TWO_PI)),
            (f0 * 2.28, 0.45, 0.08, rng.uniform(0, TWO_PI)),
            (f0 * 3.68, 0.18, 0.04, rng.uniform(0, TWO_PI)),
        ]
        cl = modal_hit(0.30, SR_ONE, modes, attack_ms=1.8)
        add_into(out, cl, int(tc * SR_ONE), gain=g)

    out = onepole_lp(out, SR_ONE, 7200.0)
    out = soft_reverb(out, SR_ONE, mix_wet=0.16, decay=0.34, damp_fc=4200.0)
    return finalize_oneshot(out, fade_in_ms=5.0, fade_out_ms=55.0)


def make_tree_rustle():
    """~1.05 sn: Dolgun yapraklı ağaç dalı sallanışı."""
    rng = random.Random(2042)
    dur = 1.05
    n = int(dur * SR_ONE)
    out = [0.0] * n

    for t0, d, lo, hi, g, fl in (
        (0.00, 0.48, 720.0, 2000.0, 0.88, 13.0),
        (0.22, 0.54, 880.0, 2400.0, 1.02, 16.0),
        (0.50, 0.50, 640.0, 1750.0, 0.70, 11.5),
    ):
        sw = _foliage_swish(d, SR_ONE, rng, lo, hi, 32, grain_lp=0.33, flutter_hz=fl)
        add_into(out, sw, int(t0 * SR_ONE), gain=g)

    whoosh = svf_filter(pink_noise(int(0.60 * SR_ONE), rng), SR_ONE, 'band', 280.0, q=1.2)
    for i in range(len(whoosh)):
        whoosh[i] *= math.sin(math.pi * i / len(whoosh)) ** 1.3 * 0.30
    add_into(out, whoosh, int(0.06 * SR_ONE))

    out = onepole_lp(out, SR_ONE, 4300.0)
    out = soft_reverb(out, SR_ONE, mix_wet=0.10, decay=0.22, damp_fc=2400.0)
    return finalize_oneshot(out, fade_in_ms=6.0, fade_out_ms=50.0)


def make_bush_rustle():
    """~0.48 sn: Kısa, yakın çalı hışırtısı."""
    rng = random.Random(2043)
    dur = 0.48
    n = int(dur * SR_ONE)
    out = [0.0] * n
    sw1 = _foliage_swish(0.26, SR_ONE, rng, 1250.0, 3200.0, 22, grain_lp=0.40, flutter_hz=18.0)
    sw2 = _foliage_swish(0.28, SR_ONE, rng, 1020.0, 2700.0, 18, grain_lp=0.36, flutter_hz=15.0)
    add_into(out, sw1, 0, gain=1.0)
    add_into(out, sw2, int(0.16 * SR_ONE), gain=0.74)
    out = onepole_lp(out, SR_ONE, 4400.0)
    return finalize_oneshot(out, fade_in_ms=4.0, fade_out_ms=35.0)


def make_lamp_tink():
    """~0.78 sn: Dökme demir lamba direğine parmak vuruşu + kesik elektrik cızırtısı."""
    rng = random.Random(2051)
    dur = 0.78
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Dökme demir boru metalik tınlaması (inharmonik silindir modları)
    modes = [
        (312.0, 0.44, 0.20, 0.0),
        (688.0, 0.92, 0.28, 0.2),
        (1896.0, 0.56, 0.19, 0.9),
        (3718.0, 0.28, 0.10, 1.7),
        (5920.0, 0.09, 0.045, 2.3),
    ]
    ping = modal_hit(0.62, SR_ONE, modes, attack_ms=1.5)
    tn = int(0.014 * SR_ONE)
    tap = svf_filter([rng.uniform(-1.0, 1.0) * math.exp(-i / (0.0022 * SR_ONE)) for i in range(tn)],
                     SR_ONE, 'band', 2500.0, q=1.6)
    add_into(ping, tap, 0, gain=0.52)
    add_into(out, ping, 0, gain=0.80)

    # 2) Belirgin düzensiz kesik 50 Hz ampul titreme vızıltısı + minik flaman çıtları
    buzz_bursts = [
        (0.10, 0.18, 0.82),
        (0.23, 0.30, 0.68),
        (0.34, 0.50, 1.00),
        (0.56, 0.71, 0.76),
    ]
    sin = math.sin
    arc_noise = svf_filter(onepole_lp(pink_noise(n, rng), SR_ONE, 3400.0), SR_ONE, 'band', 1850.0, q=1.8)
    for t_s, t_e, amp in buzz_bursts:
        i0 = int(t_s * SR_ONE)
        i1 = min(n, int(t_e * SR_ONE))
        span = max(1, i1 - i0)
        for i in range(i0, i1):
            t = i / SR_ONE
            u = (i - i0) / span
            env = min(1.0, u / 0.10) * min(1.0, (1.0 - u) / 0.14)
            hum = (
                0.45 * sin(TWO_PI * 50.0 * t)
                + 0.85 * sin(TWO_PI * 100.0 * t + 0.3)
                + 0.78 * sin(TWO_PI * 150.0 * t + 0.8)
                + 0.52 * sin(TWO_PI * 250.0 * t + 1.2)
                + 0.32 * sin(TWO_PI * 350.0 * t + 1.9)
                + 0.20 * sin(TWO_PI * 550.0 * t + 0.5)
                + 0.12 * sin(TWO_PI * 750.0 * t + 1.4)
            ) * 0.22
            out[i] += (hum + arc_noise[i] * 0.26) * env * amp * 0.78

    out = soft_reverb(out, SR_ONE, mix_wet=0.14, decay=0.28, damp_fc=3400.0)
    return finalize_oneshot(out, fade_in_ms=3.0, fade_out_ms=42.0)


def make_snow_poof():
    """~0.56 sn: Kar öbeğinin düşüp yumuşakça konması ('fff-pof')."""
    rng = random.Random(2052)
    dur = 0.56
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Düşerken net duyulan yumuşak kar tozu 'fff' kayışı
    nf = int(0.24 * SR_ONE)
    fall_n = onepole_lp(pink_noise(nf, rng), SR_ONE, 2600.0)
    fall = svf_mod_filter(fall_n, SR_ONE, 'band',
                          fc_fn=lambda t: lerp(1750.0, 680.0, clamp(t / 0.24, 0.0, 1.0)),
                          q_fn=lambda t: 0.95)
    for i in range(nf):
        u = i / nf
        fall[i] *= (math.sin(math.pi * u) ** 0.95) * 1.45
    add_into(out, fall, 0)

    # 2) Yastık gibi yumuşak 'pof-thump' konma darbesi (iPhone'da da dolgun)
    t_land = int(0.18 * SR_ONE)
    thump = modal_hit(0.20, SR_ONE, [
        (112.0, 0.78, 0.048, 0.0),
        (185.0, 0.45, 0.032, 0.5),
    ], pitch_drop=0.55, drop_tau=0.022, attack_ms=6.0)
    add_into(out, thump, t_land, gain=0.68)

    np = int(0.35 * SR_ONE)
    poof = svf_mod_filter(onepole_lp(pink_noise(np, rng), SR_ONE, 1800.0), SR_ONE, 'band',
                          fc_fn=lambda t: lerp(880.0, 340.0, clamp(t / 0.35, 0.0, 1.0)),
                          q_fn=lambda t: 0.85)
    for i in range(np):
        u = i / np
        env = min(1.0, u / 0.07) * math.exp(-3.4 * u)
        poof[i] *= env * 1.35
    add_into(out, poof, t_land)

    # 3) Minik yerleşen kar taneleri
    for _ in range(22):
        pos = t_land + int(rng.uniform(0.02, 0.26) * SR_ONE)
        gl = rng.randint(100, 220)
        amp = rng.uniform(0.14, 0.32)
        last = 0.0
        for j in range(gl):
            if pos + j < n:
                last += (rng.uniform(-1.0, 1.0) - last) * 0.25
                out[pos + j] += last * amp * math.sin(math.pi * j / gl)

    out = hpf_dc(out, SR_ONE, fc=65.0)
    out = onepole_lp(out, SR_ONE, 2600.0)
    return finalize_oneshot(out, fade_in_ms=6.0, fade_out_ms=45.0)


def make_ice_tap():
    """~0.68 sn: Donmuş gölete dokunma — boğuk darbe + şarkı söyleyen buz 'piyu' + minik çatlak."""
    rng = random.Random(2053)
    dur = 0.68
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Kalın buza boğuk vuruş
    thud = modal_hit(0.18, SR_ONE, [
        (152.0, 0.95, 0.038, 0.0),
        (275.0, 0.48, 0.024, 0.7),
    ], pitch_drop=0.45, drop_tau=0.014, attack_ms=2.2)
    add_into(out, thud, 0, gain=0.82)

    # 2) İkonik donmuş göl dispersif aşağı kayan buz çınlaması ('pew')
    np = int(0.56 * SR_ONE)
    ping = [0.0] * np
    sin = math.sin
    exp = math.exp
    ph1 = ph2 = ph3 = 0.0
    for i in range(np):
        t = i / SR_ONE
        f1 = 560.0 + 1680.0 * exp(-t / 0.055)
        f2 = 980.0 + 2500.0 * exp(-t / 0.042)
        f3 = 1480.0 + 3100.0 * exp(-t / 0.030)
        ph1 += TWO_PI * f1 / SR_ONE
        ph2 += TWO_PI * f2 / SR_ONE
        ph3 += TWO_PI * f3 / SR_ONE
        atk = min(1.0, t / 0.004)
        ping[i] = atk * (
            0.78 * sin(ph1) * exp(-t / 0.165)
            + 0.36 * sin(ph2) * exp(-t / 0.105)
            + 0.16 * sin(ph3) * exp(-t / 0.065)
        )
    add_into(out, ping, int(0.004 * SR_ONE), gain=0.80)

    # 3) Minik kılcal buz çatlağı (3 ince kırılgan çıtırtı)
    for tc, fc, g in ((0.042, 3300.0, 0.52), (0.082, 4200.0, 0.38), (0.145, 2900.0, 0.28)):
        cn = int(0.018 * SR_ONE)
        raw = [rng.uniform(-1.0, 1.0) * exp(-i / (0.0022 * SR_ONE)) for i in range(cn)]
        cr = svf_filter(onepole_lp(raw, SR_ONE, 5800.0), SR_ONE, 'band', fc, q=2.6)
        add_into(out, cr, int(tc * SR_ONE), gain=g)

    out = soft_reverb(out, SR_ONE, mix_wet=0.22, decay=0.38, damp_fc=3400.0)
    return finalize_oneshot(out, fade_in_ms=3.0, fade_out_ms=48.0)


def make_water_plop():
    """~0.72 sn: Gölete küçük taş/parmak düşüşü + birkaç kabarcık blipi."""
    rng = random.Random(2054)
    dur = 0.72
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Su yüzeyine ilk temas
    imp = modal_hit(0.09, SR_ONE, [(150.0, 0.62, 0.022, 0.0)], pitch_drop=0.42, drop_tau=0.012, attack_ms=2.5)
    add_into(out, imp, 0, gain=0.48)
    sn = int(0.070 * SR_ONE)
    spl = svf_filter(onepole_lp(pink_noise(sn, rng), SR_ONE, 3600.0), SR_ONE, 'band', 1750.0, q=1.1)
    for i in range(sn):
        spl[i] *= math.exp(-i / (0.018 * SR_ONE)) * 0.32
    add_into(out, spl, int(0.003 * SR_ONE))

    # 2) Ana 'plop!' boşluk kabarcığı
    main_b = bubble_blip(0.120, SR_ONE, 330.0, 860.0, amp=0.95, harm2=0.07)
    add_into(out, main_b, int(0.020 * SR_ONE))

    # 3) Canlı ikincil kabarcık blipleri
    for tb, f0, f1, bd, amp in (
        (0.165, 760.0, 1320.0, 0.070, 0.62),
        (0.305, 1020.0, 1620.0, 0.062, 0.46),
        (0.455, 840.0, 1290.0, 0.065, 0.32),
    ):
        b = bubble_blip(bd, SR_ONE, f0, f1, amp=amp, harm2=0.04)
        add_into(out, b, int(tb * SR_ONE))

    out = soft_reverb(out, SR_ONE, mix_wet=0.22, decay=0.38, damp_fc=2800.0)
    return finalize_oneshot(out, fade_in_ms=3.5, fade_out_ms=55.0)


def make_sign_creak():
    """~0.96 sn: Halatlarda sallanan ahşap tabela — iki kuru ahşap/halat gıcırtısı."""
    rng = random.Random(2055)
    dur = 0.96
    n = int(dur * SR_ONE)
    out = [0.0] * n

    c1 = stick_slip_creak(
        0.39, SR_ONE,
        rate_fn=lambda u: 16.0 + 34.0 * (math.sin(math.pi * (u ** 0.85)) ** 1.15),
        f_sweep=(1180.0, 920.0), rng=rng, noise_mix=0.28,
    )
    c2 = stick_slip_creak(
        0.37, SR_ONE,
        rate_fn=lambda u: 14.0 + 28.0 * (math.sin(math.pi * (u ** 0.95)) ** 1.20),
        f_sweep=(1020.0, 840.0), rng=rng, noise_mix=0.30,
    )
    add_into(out, c1, int(0.02 * SR_ONE), gain=1.0)
    add_into(out, c2, int(0.51 * SR_ONE), gain=0.78)

    out = soft_reverb(out, SR_ONE, mix_wet=0.14, decay=0.26, damp_fc=2600.0)
    return finalize_oneshot(out, fade_in_ms=6.0, fade_out_ms=48.0)


def make_fence_tap():
    """~0.24 sn: Ahşap çit kazığına hafif tıklama."""
    rng = random.Random(2056)
    dur = 0.24
    out = [0.0] * int(dur * SR_ONE)
    k = _wood_knock(SR_ONE, rng, 380.0, 0.030, 1560.0, gain=1.0)
    add_into(out, k, int(0.003 * SR_ONE))
    out = soft_reverb(out, SR_ONE, mix_wet=0.11, decay=0.22, damp_fc=2600.0)
    return finalize_oneshot(out, fade_in_ms=3.0, fade_out_ms=26.0)


def make_bulbs_twinkle():
    """~1.18 sn: Yılbaşı ışıkları için büyülü yükselen camsı pentatonik parıltı arpeji."""
    rng = random.Random(2061)
    dur = 1.18
    n = int(dur * SR_ONE)
    out = [0.0] * n

    notes = [79, 81, 83, 86, 88, 91, 95]
    offsets = [0.00, 0.072, 0.145, 0.220, 0.295, 0.375, 0.460]
    for idx, (m, off) in enumerate(zip(notes, offsets)):
        vel = 0.72 + 0.05 * idx
        nd = min(0.68, dur - off - 0.02)
        c = celesta_note(nd, SR_ONE, midi_hz(m), amp=vel, warmth=0.52)
        add_into(out, c, int(off * SR_ONE))

    # İnce cam peri tozu parıltıları
    for k in range(8):
        off = 0.18 + k * 0.075
        f_sh = midi_hz(rng.choice([91, 95, 98, 100, 103]))
        gl = celesta_note(0.30, SR_ONE, f_sh, amp=0.16, warmth=0.30)
        add_into(out, gl, int(off * SR_ONE))

    out = soft_clip_buf(out, drive=1.05)
    out = soft_reverb(out, SR_ONE, mix_wet=0.33, decay=0.50, damp_fc=4400.0)
    return finalize_oneshot(out, fade_in_ms=4.0, fade_out_ms=85.0)


def make_soil_dig():
    """~0.48 sn: Bahçe toprağına yumuşak el pıtırtısı ve hafif eşeleme."""
    rng = random.Random(2062)
    dur = 0.48
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Nemli toprağa yumuşak el pıtırtısı (dengeli, eşelemeyi bastırmaz)
    pat = modal_hit(0.13, SR_ONE, [(124.0, 0.72, 0.032, 0.0), (210.0, 0.36, 0.020, 0.6)],
                    pitch_drop=0.40, drop_tau=0.016, attack_ms=5.0)
    add_into(out, pat, int(0.005 * SR_ONE), gain=0.52)

    # 2) Toprak sıyırma/eşeleme gövdesi
    ns = int(0.40 * SR_ONE)
    scrape = svf_mod_filter(
        onepole_lp(pink_noise(ns, rng), SR_ONE, 2600.0), SR_ONE, 'band',
        fc_fn=lambda t: 620.0 + 620.0 * math.sin(math.pi * clamp(t / 0.40, 0.0, 1.0)),
        q_fn=lambda t: 0.95,
    )
    for i in range(ns):
        u = i / ns
        scrape[i] *= (math.sin(math.pi * (u ** 0.72)) ** 1.1) * 1.45
    add_into(out, scrape, int(0.05 * SR_ONE))

    # 3) Minik çakıl ve nemli toprak tanecikleri (55 adet)
    for _ in range(55):
        pos = int(rng.uniform(0.04, 0.40) * SR_ONE)
        gl = rng.randint(80, 210)
        amp = rng.uniform(0.28, 0.72) * math.sin(math.pi * clamp((pos / SR_ONE) / dur, 0.0, 1.0))
        g_lp = rng.uniform(0.18, 0.36)
        last = 0.0
        for j in range(gl):
            if pos + j < n:
                last += (rng.uniform(-1.0, 1.0) - last) * g_lp
                out[pos + j] += last * amp * math.sin(math.pi * j / gl) * 0.65

    out = hpf_dc(out, SR_ONE, fc=75.0)
    out = onepole_lp(out, SR_ONE, 2800.0)
    return finalize_oneshot(out, fade_in_ms=5.0, fade_out_ms=42.0)


def make_string_pluck():
    """~0.68 sn: Bahçe işaretleme ipini çekme (Karplus-Strong yumuşak alçak tınlama)."""
    rng = random.Random(2063)
    dur = 0.68
    ks = karplus_strong(dur, SR_ONE, 152.0, rng, damping=0.9946, brightness=0.35,
                        pluck_pos=0.28, pitch_sag=0.035)
    stake = _wood_knock(SR_ONE, rng, 235.0, 0.025, 840.0, gain=0.10)
    out = list(ks)
    add_into(out, stake, 0)

    out = onepole_lp(out, SR_ONE, 2900.0)
    out = soft_reverb(out, SR_ONE, mix_wet=0.10, decay=0.22, damp_fc=1800.0)
    return finalize_oneshot(out, fade_in_ms=3.5, fade_out_ms=55.0)


def make_bee_buzz():
    """~1.25 sn: Yanından uçup geçen tek arı (gerçekçi kanat vızıltısı + Doppler)."""
    rng = random.Random(2064)
    dur = 1.25
    n = int(dur * SR_ONE)
    out = [0.0] * n
    sin = math.sin

    v_speed = 7.0
    r_min = 1.10
    t_mid = 0.56
    f_rest = 214.0
    phase = 0.0
    wiggle_raw = onepole_lp([rng.uniform(-1.0, 1.0) for _ in range(n)], SR_ONE, 14.0)
    wing_n = svf_filter(onepole_lp(pink_noise(n, rng), SR_ONE, 3400.0), SR_ONE, 'band', 1450.0, q=0.9)

    for i in range(n):
        t = i / SR_ONE
        u = t / dur
        x = v_speed * (t - t_mid)
        dist = math.sqrt(x * x + r_min * r_min)
        v_rad = -v_speed * (x / dist)
        doppler = 1.0 + 0.095 * (v_rad / v_speed)
        f = f_rest * doppler * (1.0 + 0.035 * wiggle_raw[i])
        phase += f / SR_ONE
        if phase >= 1.0:
            phase -= 1.0

        prox = (r_min / dist) ** 1.30
        frame = math.sin(math.pi * u) ** 0.72
        flutter = 1.0 + 0.18 * sin(TWO_PI * 21.0 * t)
        out[i] = _bee_buzz_sample(phase, wing_n[i]) * prox * frame * flutter

    # Yaklaşırken hava emilimi azalır (daha net vızıltı), uzaklaşırken yumuşar
    out = svf_mod_filter(
        out, SR_ONE, 'low',
        fc_fn=lambda t: 950.0 + 1750.0 * math.exp(-((t - t_mid) / 0.34) ** 2),
        q_fn=lambda t: 0.75,
    )
    out = hpf_dc(out, SR_ONE, fc=110.0)
    return finalize_oneshot(out, fade_in_ms=7.0, fade_out_ms=65.0)


def make_hive_buzz():
    """~1.45 sn: Hareketlenen kovan — arı uğultusu kabarıp yumuşakça yatışır."""
    rng = random.Random(2065)
    dur = 1.45
    n = int(dur * SR_ONE)
    out = [0.0] * n
    sin = math.sin

    voices = [178.0, 195.0, 211.0, 224.0, 238.0, 251.0, 264.0]
    for f0 in voices:
        phase = rng.uniform(0.0, 1.0)
        fl_hz = rng.uniform(14.0, 23.0)
        fl_phi = rng.uniform(0.0, TWO_PI)
        jit = onepole_lp([rng.uniform(-1.0, 1.0) for _ in range(n)], SR_ONE, 15.0)
        wing_n = svf_filter(onepole_lp(pink_noise(n, rng), SR_ONE, 3200.0), SR_ONE, 'band', 1450.0, q=0.9)
        vg = rng.uniform(0.75, 1.10)
        # Her arı biraz farklı anda canlanır (koro gibi kilitlenmez)
        peak_shift = rng.uniform(-0.08, 0.08)

        for i in range(n):
            t = i / SR_ONE
            u = clamp(t / dur + peak_shift, 0.0, 1.0)
            swell = math.sin(math.pi * (u ** 0.65)) ** 1.35
            f = f0 * (1.0 + 0.085 * swell + 0.052 * jit[i])
            phase += f / SR_ONE
            if phase >= 1.0:
                phase -= 1.0
            fl = 1.0 + 0.17 * sin(TWO_PI * fl_hz * t + fl_phi)
            out[i] += _bee_buzz_sample(phase, wing_n[i]) * (0.24 + 0.76 * swell) * fl * vg

    out = svf_mod_filter(
        out, SR_ONE, 'low',
        fc_fn=lambda t: 920.0 + 1350.0 * (math.sin(math.pi * (clamp(t / dur, 0.0, 1.0) ** 0.65)) ** 1.4),
        q_fn=lambda t: 0.78,
    )
    out = hpf_dc(out, SR_ONE, fc=95.0)
    out = soft_reverb(out, SR_ONE, mix_wet=0.12, decay=0.24, damp_fc=1750.0)
    return finalize_oneshot(out, fade_in_ms=8.0, fade_out_ms=95.0)


def make_bird_chirp():
    """~0.48 sn: Çalıdan ürküp kalkan küçük kuşun 'cik-cik' ötüşü."""
    rng = random.Random(2066)
    dur = 0.48
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # Başlangıçta kısa çalı/kanat hışırtısı
    flutter = _foliage_swish(0.18, SR_ONE, rng, 1500.0, 3300.0, 12, grain_lp=0.35, flutter_hz=20.0)
    add_into(out, flutter, 0, gain=0.28)

    c1 = _bird_tweet(SR_ONE, rng, 2850.0, dur=0.105, rise=1.56, drop=1.18)
    c2 = _bird_tweet(SR_ONE, rng, 3180.0, dur=0.122, rise=1.52, drop=1.22)
    add_into(out, c1, int(0.040 * SR_ONE), gain=0.95)
    add_into(out, c2, int(0.205 * SR_ONE), gain=1.00)

    out = soft_reverb(out, SR_ONE, mix_wet=0.20, decay=0.34, damp_fc=3600.0)
    return finalize_oneshot(out, fade_in_ms=4.0, fade_out_ms=48.0)


def _owl_note(dur, sr, f_pts, rng, amp=1.0):
    """Yumuşak, nefesli uzak baykuş 'huu' notası."""
    n = int(dur * sr)
    out = [0.0] * n
    sin = math.sin
    phase = 0.0
    breath = svf_filter(onepole_lp(pink_noise(n, rng), sr, 1250.0), sr, 'band', 405.0, q=2.5)
    for i in range(n):
        t = i / sr
        u = i / n
        f = interp_curve(f_pts, u) * (1.0 + 0.011 * sin(TWO_PI * 5.6 * t))
        phase += TWO_PI * f / sr
        env = smoothstep(u / 0.18) * (1.0 - smoothstep((u - 0.58) / 0.42))
        tone = sin(phase) + 0.08 * sin(2.0 * phase + 0.3) + 0.02 * sin(3.0 * phase)
        out[i] = (tone * 0.88 + breath[i] * 0.32) * env * amp
    return out


def make_owl_hoot():
    """~1.48 sn: Uzak gece baykuşu 'huu... hu-huu' (alçak, nefesli, yankılı)."""
    rng = random.Random(2067)
    dur = 1.48
    n = int(dur * SR_ONE)
    out = [0.0] * n

    n1 = _owl_note(0.38, SR_ONE, [(0.0, 368), (0.28, 412), (0.72, 392), (1.0, 348)], rng, amp=0.92)
    n2 = _owl_note(0.17, SR_ONE, [(0.0, 355), (0.55, 405), (1.0, 380)], rng, amp=0.78)
    n3 = _owl_note(0.42, SR_ONE, [(0.0, 398), (0.30, 418), (0.75, 368), (1.0, 326)], rng, amp=1.00)

    add_into(out, n1, int(0.03 * SR_ONE))
    add_into(out, n2, int(0.58 * SR_ONE))
    add_into(out, n3, int(0.80 * SR_ONE))

    out = onepole_lp(out, SR_ONE, 1900.0)
    out = soft_reverb(out, SR_ONE, mix_wet=0.45, decay=0.60, damp_fc=1500.0,
                      delays_ms=(43.1, 59.3, 73.7, 89.3))
    return finalize_oneshot(out, fade_in_ms=7.0, fade_out_ms=90.0)


def make_gift_sparkle():
    """~1.48 sn: Aşk hediyesi açılışı — sıcak arp + celesta yükselen glissando ve parıltı kuyruğu."""
    rng = random.Random(2068)
    dur = 1.48
    n = int(dur * SR_ONE)
    out = [0.0] * n

    chord = [72, 76, 79, 83, 86, 88, 91, 96]

    for idx, m in enumerate(chord):
        off = idx * 0.052
        nd = min(0.82, dur - off - 0.03)
        hp = karplus_strong(nd, SR_ONE, midi_hz(m), rng, damping=0.9965, brightness=0.58, pluck_pos=0.22)
        add_into(out, hp, int(off * SR_ONE), gain=0.50 + 0.03 * idx)

    cel_notes = [(0.11, 79, 0.55), (0.21, 83, 0.62), (0.31, 86, 0.70), (0.41, 91, 0.78), (0.50, 96, 0.86)]
    for off, m, g in cel_notes:
        nd = min(0.88, dur - off - 0.02)
        c = celesta_note(nd, SR_ONE, midi_hz(m), amp=g * 0.56, warmth=0.56)
        add_into(out, c, int(off * SR_ONE))

    # Romantik peri parıltısı kuyruğu
    for k in range(11):
        off = 0.36 + k * 0.062
        f_tw = midi_hz(rng.choice([91, 95, 96, 98, 100, 103]))
        tw = celesta_note(0.36, SR_ONE, f_tw, amp=0.19 * (1.0 - 0.055 * k), warmth=0.35)
        add_into(out, tw, int(off * SR_ONE))

    out = soft_clip_buf(out, drive=1.08)
    out = soft_reverb(out, SR_ONE, mix_wet=0.39, decay=0.56, damp_fc=4400.0,
                      delays_ms=(33.7, 47.3, 61.1, 79.3))
    return finalize_oneshot(out, fade_in_ms=5.0, fade_out_ms=110.0)


def make_heart_pop():
    """~0.20 sn: Sevimli, yumuşak kalp 'pıp / blup' sesi."""
    rng = random.Random(2069)
    dur = 0.20
    n = int(dur * SR_ONE)
    out = [0.0] * n
    sin = math.sin
    exp = math.exp

    phase = 0.0
    for i in range(n):
        t = i / SR_ONE
        u = t / dur
        f = 340.0 + 430.0 * (1.0 - exp(-t / 0.019)) - 85.0 * smoothstep((u - 0.24) / 0.50)
        phase += TWO_PI * f / SR_ONE
        env = min(1.0, t / 0.005) * exp(-t / 0.044)
        out[i] = (sin(phase) + 0.16 * sin(2.0 * phase + 0.2)) * env * 0.90

    pn = int(0.020 * SR_ONE)
    pop_n = svf_filter(onepole_lp(pink_noise(pn, rng), SR_ONE, 2400.0), SR_ONE, 'band', 1050.0, q=2.2)
    for i in range(pn):
        pop_n[i] *= exp(-i / (0.004 * SR_ONE)) * 0.24
    add_into(out, pop_n, int(0.004 * SR_ONE))

    spark = celesta_note(0.14, SR_ONE, midi_hz(88), amp=0.16, warmth=0.68)
    add_into(out, spark, int(0.022 * SR_ONE))

    return finalize_oneshot(out, fade_in_ms=3.5, fade_out_ms=28.0)


def make_well_bucket():
    """~1.26 sn: Kuyu çıkrığı halat gıcırtısı + kovanın suya dalış sıçraması (taş kuyu yankılı)."""
    rng = random.Random(2070)
    dur = 1.26
    n = int(dur * SR_ONE)
    out = [0.0] * n

    # 1) Kuru ahşap çıkrık ve kendir halat gıcırtısı (0.00..0.46 sn)
    creak = stick_slip_creak(
        0.45, SR_ONE,
        rate_fn=lambda u: 18.0 + 32.0 * math.sin(math.pi * u),
        f_sweep=(1240.0, 960.0), rng=rng, noise_mix=0.30,
    )
    add_into(out, creak, int(0.01 * SR_ONE), gain=1.15)

    # 2) Kovanın derin taş kuyudaki suya dalışı (0.48..1.24 sn)
    t_sp = int(0.48 * SR_ONE)
    well_ev = [0.0] * (n - t_sp)

    dip = modal_hit(0.16, SR_ONE, [(155.0, 0.72, 0.044, 0.0), (265.0, 0.36, 0.028, 0.5)],
                    pitch_drop=0.38, drop_tau=0.018, attack_ms=4.5)
    add_into(well_ev, dip, 0, gain=0.52)

    sn = int(0.32 * SR_ONE)
    splash = svf_mod_filter(
        onepole_lp(pink_noise(sn, rng), SR_ONE, 3200.0), SR_ONE, 'band',
        fc_fn=lambda t: lerp(1650.0, 720.0, clamp(t / 0.32, 0.0, 1.0)),
        q_fn=lambda t: 1.0,
    )
    for i in range(sn):
        u = i / sn
        splash[i] *= min(1.0, u / 0.07) * math.exp(-3.2 * u) * 0.68
    add_into(well_ev, splash, int(0.008 * SR_ONE))

    for tb, f0, f1, bd, amp in (
        (0.036, 360.0, 820.0, 0.095, 0.66),
        (0.130, 620.0, 1140.0, 0.072, 0.46),
        (0.235, 880.0, 1460.0, 0.062, 0.34),
        (0.355, 740.0, 1180.0, 0.058, 0.24),
    ):
        add_into(well_ev, bubble_blip(bd, SR_ONE, f0, f1, amp=amp), int(tb * SR_ONE))

    # Taş kuyu boşluğu yankısı
    well_ev = soft_reverb(well_ev, SR_ONE, mix_wet=0.46, decay=0.58, damp_fc=2100.0,
                          delays_ms=(19.3, 27.1, 35.7, 46.3))
    well_ev = soft_clip_buf(well_ev, drive=1.15)
    add_into(out, well_ev, t_sp, gain=0.88)

    return finalize_oneshot(out, fade_in_ms=6.0, fade_out_ms=65.0)


def make_chimney_puff():
    """~0.56 sn: Bacadan çıkan yumuşak duman 'puf/fvuş'u."""
    rng = random.Random(2071)
    dur = 0.56
    n = int(dur * SR_ONE)

    p = pink_noise(n, rng)
    b = brown_noise(n, rng, leak=0.990)
    raw = onepole_lp([0.68 * p[i] + 0.32 * b[i] for i in range(n)], SR_ONE, 2100.0)

    # Baca dumanı genişleyip dağılırken açılıp kapanan yumuşak hava zarfı
    puff = svf_mod_filter(
        raw, SR_ONE, 'band',
        fc_fn=lambda t: 280.0 + 620.0 * (math.sin(math.pi * (clamp(t / dur, 0.0, 1.0) ** 0.60)) ** 1.3),
        q_fn=lambda t: 0.72,
    )
    flue = svf_filter(b, SR_ONE, 'band', 185.0, q=2.2)

    out = [0.0] * n
    for i in range(n):
        u = i / n
        env = math.sin(math.pi * (u ** 0.56)) ** 1.45
        out[i] = (puff[i] * 1.15 + flue[i] * 0.24) * env

    out = hpf_dc(out, SR_ONE, fc=95.0)
    return finalize_oneshot(out, fade_in_ms=7.5, fade_out_ms=55.0)


def make_door_bell():
    """~1.18 sn: Kır evi / küçük dükkân kapısı sıcak pirinç çıngırağı."""
    rng = random.Random(2072)
    dur = 1.18
    n = int(dur * SR_ONE)
    out = [0.0] * n

    strikes = [
        (0.004, 1340.0, 1.00),
        (0.112, 1348.0, 0.72),
        (0.248, 1336.0, 0.48),
        (0.415, 1344.0, 0.26),
    ]
    for ts, f0, vel in strikes:
        rem = min(0.88, dur - ts - 0.02)
        modes = [
            (f0 * 1.000, 1.00, 0.42, 0.0),
            (f0 * 2.000, 0.54, 0.28, 0.5),
            (f0 * 2.412, 0.36, 0.22, 1.2),
            (f0 * 3.015, 0.22, 0.14, 1.9),
            (f0 * 4.160, 0.11, 0.08, 2.6),
        ]
        hit = modal_hit(rem, SR_ONE, modes, attack_ms=2.2)
        tn = int(0.010 * SR_ONE)
        cl = svf_filter([rng.uniform(-1.0, 1.0) * math.exp(-i / (0.0018 * SR_ONE)) for i in range(tn)],
                        SR_ONE, 'band', 3200.0, q=2.0)
        add_into(hit, cl, 0, gain=0.14)
        add_into(out, hit, int(ts * SR_ONE), gain=vel * 0.65)

    out = onepole_lp(out, SR_ONE, 6200.0)
    out = soft_clip_buf(out, drive=1.06)
    out = soft_reverb(out, SR_ONE, mix_wet=0.26, decay=0.42, damp_fc=3600.0)
    return finalize_oneshot(out, fade_in_ms=3.0, fade_out_ms=85.0)


# ═══════════════════════════════════════════════════════════════════════════════
# Kayıt Defteri, WAV Yazımı, Doğrulama ve Raporlama
# ═══════════════════════════════════════════════════════════════════════════════

AMBIENTS = [
    ('amb_air', make_amb_air, 'Yumuşak dış mekân oda tonu (tıssız kahverengi/pembe yatak)'),
    ('amb_wind', make_amb_wind, 'Yavaş esintili sakin rüzgâr ve çok hafif alçak ıslık'),
    ('amb_snow', make_amb_snow, 'Boğuk kış kar sessizliği + seyrek kristal parıltılar'),
    ('amb_birds', make_amb_birds, 'Seyrek gündüz kuşları (3 tür: cıvıltı, iki notalı ıslık, tril)'),
    ('amb_crickets', make_amb_crickets, 'Ilık gece: farklı ritimlerde yumuşak cırcır böcekleri + gece havası'),
    ('amb_water', make_amb_water, 'Sakin gölet şıpırtısı ve kabarcıklı su akıntısı'),
    ('amb_fire', make_amb_fire, 'Kulübe dışından boğuk şömine uğultusu ve çıtırtılar'),
    ('amb_bees', make_amb_bees, 'Kovan çevresinde sıcak, huzurlu arı uğultusu (~180-260 Hz)'),
]

ONESHOTS = [
    ('meow1', make_meow1, 'Kedi miyavı 1: klasik "mi-YAAV" (i→a→u formant kayması)'),
    ('meow2', make_meow2, 'Kedi miyavı 2: kısa soru tonlu mırlamalı "mrrp?"'),
    ('meow3', make_meow3, 'Kedi miyavı 3: içli, şefkatli "miii-aw"'),
    ('purr', make_purr, '1.8 sn nefes döngülü kadifemsi kedi mırlaması (~25 Hz)'),
    ('step_snow1', make_step_snow1, 'Taze karda küçük kedi adımı 1'),
    ('step_snow2', make_step_snow2, 'Taze karda küçük kedi adımı 2'),
    ('step_snow3', make_step_snow3, 'Taze karda küçük kedi adımı 3'),
    ('step_snow4', make_step_snow4, 'Taze karda küçük kedi adımı 4'),
    ('step_grass1', make_step_grass1, 'Çimende hafif kedi adımı 1'),
    ('step_grass2', make_step_grass2, 'Çimende hafif kedi adımı 2'),
    ('step_grass3', make_step_grass3, 'Çimende hafif kedi adımı 3'),
    ('step_grass4', make_step_grass4, 'Çimende hafif kedi adımı 4'),
    ('knock_house', make_knock_house, 'Küçük oyuk ahşap kedi kulübesine iki "tok tok"'),
    ('knock_door', make_knock_door, 'Masif kır evi kapısına üç tok vuruş'),
    ('pine_rustle', make_pine_rustle, 'Çam iğneleri hışırtısı + cam yılbaşı süsü şıngırtıları'),
    ('tree_rustle', make_tree_rustle, 'Dolgun yapraklı ağaç dalı sallanışı'),
    ('bush_rustle', make_bush_rustle, 'Kısa çalı hışırtısı'),
    ('lamp_tink', make_lamp_tink, 'Dökme demir lamba direği tınlaması + elektrik titremesi'),
    ('snow_poof', make_snow_poof, 'Kar öbeğinin düşüp yumuşakça konması ("fff-pof")'),
    ('ice_tap', make_ice_tap, 'Donmuş gölete vuruş + buz çınlaması + minik çatlak'),
    ('water_plop', make_water_plop, 'Gölete taş/parmak düşüşü + kabarcık blipleri'),
    ('sign_creak', make_sign_creak, 'Halatta sallanan ahşap tabela (iki kuru gıcırtı)'),
    ('fence_tap', make_fence_tap, 'Ahşap çit kazığına hafif tıklama'),
    ('bulbs_twinkle', make_bulbs_twinkle, 'Yılbaşı ışıkları için büyülü pentatonik celesta arpeji'),
    ('soil_dig', make_soil_dig, 'Bahçe toprağına yumuşak el pıtırtısı ve eşeleme'),
    ('string_pluck', make_string_pluck, 'Bahçe işaretleme ipini çekme (Karplus-Strong)'),
    ('bee_buzz', make_bee_buzz, 'Yanından uçup geçen tek arı (Doppler kayması)'),
    ('hive_buzz', make_hive_buzz, 'Hareketlenip yatışan arı kovanı uğultusu'),
    ('bird_chirp', make_bird_chirp, 'Çalıdan ürküp kalkan küçük kuş "cik-cik"i'),
    ('owl_hoot', make_owl_hoot, 'Uzak, nefesli, yankılı gece baykuşu "huu... hu-huu"'),
    ('gift_sparkle', make_gift_sparkle, 'Aşk hediyesi açılışı: arp + celesta yükselen parıltı'),
    ('heart_pop', make_heart_pop, 'Sevimli, yumuşak kalp "pıp / blup"'),
    ('well_bucket', make_well_bucket, 'Kuyu halat gıcırtısı + taş kuyuda kova sıçraması'),
    ('chimney_puff', make_chimney_puff, 'Bacadan yumuşak duman "puf"u'),
    ('door_bell', make_door_bell, 'Sıcak pirinç kır evi kapı çıngırağı'),
]


def write_wav(path, samples, sr):
    """16-bit mono PCM WAV yazar."""
    pcm = array.array('h', (int(round(clamp(v, -1.0, 1.0) * 32767.0)) for v in samples))
    if sys.byteorder == 'big':
        pcm.byteswap()
    with wave.open(path, 'wb') as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def inspect_wav(path, gated):
    """Yazılan WAV dosyasını `wave` ile geri okuyup süre, RMS, tepe ve DC ölçer."""
    with wave.open(path, 'rb') as wf:
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        sr = wf.getframerate()
        nf = wf.getnframes()
        raw = wf.readframes(nf)
    assert ch == 1 and sw == 2, f'Beklenmeyen biçim: ch={ch}, sw={sw}'
    pcm = array.array('h')
    pcm.frombytes(raw)
    if sys.byteorder == 'big':
        pcm.byteswap()
    floats = [s / 32767.0 for s in pcm]
    rms = measure_gated_rms(floats, sr, 30.0) if gated else measure_whole_rms(floats)
    peak = max(abs(v) for v in floats) if floats else 0.0
    dc = sum(floats) / len(floats) if floats else 0.0
    seam = abs(floats[-1] - floats[0]) if floats else 0.0
    return {
        'sr': sr,
        'frames': nf,
        'dur': nf / sr,
        'rms_db': lin_to_db(rms),
        'peak_db': lin_to_db(peak),
        'dc': dc,
        'seam': seam,
        'size': os.path.getsize(path),
    }


def write_report(rows):
    """Ölçülen tüm ses istatistiklerini ve tasarım notlarını Markdown raporuna yazar."""
    total_bytes = sum(r['size'] for r in rows)
    amb_bytes = sum(r['size'] for r in rows if r['kind'] == 'ambient')
    one_bytes = sum(r['size'] for r in rows if r['kind'] == 'one-shot')
    amb_count = sum(1 for r in rows if r['kind'] == 'ambient')
    one_count = sum(1 for r in rows if r['kind'] == 'one-shot')

    lines = [
        '# Aşk Bahçesi (Cozy Garden) Ses Paketi Raporu',
        '',
        'Bu paket yalnız Python standart kütüphanesiyle (`tools/garden_sfx.py`)',
        'deterministik tohumlarla üretilmiştir.',
        '',
        '## Özet',
        '',
        f'- **Toplam dosya sayısı:** {len(rows)} ({amb_count} ortam döngüsü, {one_count} tekil efekt)',
        f'- **Ortam döngüleri (22050 Hz, 16-bit mono, tam 12.00 sn):** {amb_bytes / 1024:.1f} KiB ({amb_bytes / 1_000_000:.2f} MB)',
        f'- **Tekil efektler (44100 Hz, 16-bit mono):** {one_bytes / 1024:.1f} KiB ({one_bytes / 1_000_000:.2f} MB)',
        f'- **Toplam boyut:** {total_bytes:,} bayt ({total_bytes / (1024 * 1024):.2f} MiB / {total_bytes / 1_000_000:.2f} MB)',
        '',
        '> **Boyut bütçesi notu:** 16-bit sıkıştırılmamış PCM WAV biçiminde 8 adet 12.0 sn × 22050 Hz ortam',
        f'> döngüsü tek başına **{amb_bytes / (1024 * 1024):.2f} MiB ({amb_bytes / 1_000_000:.2f} MB)** tutar.',
        '> 35 tekil efektin istenen doğal süreleri (44100 Hz) toplam ~23.6 sn (~2.08 MB) olduğundan,',
        '> sabit biçim ve süre kuralları bozulmadan toplam boyutun 5.0 MB altına indirilmesi matematiksel',
        '> olarak mümkün değildir (5 MB tavanı için 35 efektin toplamı en fazla ~8.7 sn olabilirdi).',
        '> Biçim ve ses kalitesi kuralları eksiksiz korunmuş, ölü kuyruk bırakılmamıştır.',
        '',
        '## Ses Tablosu',
        '',
        '| Dosya | Tür | Örnekleme | Süre (sn) | RMS (dBFS) | Tepe (dBFS) | Boyut (KiB) | Açıklama |',
        '|---|---|---:|---:|---:|---:|---:|---|',
    ]
    for r in rows:
        lines.append(
            f"| `{r['file']}` | {r['kind']} | {r['sr']} Hz | {r['dur']:.2f} | "
            f"{r['rms_db']:.2f} | {r['peak_db']:.2f} | {r['size'] / 1024:.1f} | {r['desc']} |"
        )

    lines += [
        '',
        '## Teknik Doğrulama',
        '',
        '- **Döngü kesintisizliği:** Tüm 8 ortam döngüsü tam 264.600 örnek (12.0000 sn), 12 sn periyodik LFO, 1.0 sn eşit güçlü çapraz geçiş ve sınır korumalı periyodik filtreleme ile üretildi.',
        '- **DC temizliği:** Tekil efektlerde 2. derece ≥30 Hz yüksek geçirgen filtre + 3–8 ms yumuşak giriş; ortam döngülerinde yüksek geçirgen filtre + tam ortalama sıfırlama.',
        '- **Ses yüksekliği tutarlılığı:** Tekil efektler aktif bölge (tepe zarfın 30 dB içi) RMS **−20.0 dBFS**, tepe **≤ −1.5 dBFS**; ortam döngüleri tam döngü RMS **−22.0 dBFS**, tepe **≤ −3.0 dBFS** (sert kırpmasız yumuşak tanh sınırlayıcı).',
        '- **iPhone Safari uyumluluğu:** Aşırı alt-bas yığılması olmadan sıcak orta-bant dengesi, yumuşatılmış üst frekanslar (sert dijital tıslama yok).',
        '',
    ]
    with open(REPORT_PATH, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))


def main(args):
    all_specs = [(n, fn, d, 'ambient', SR_AMB) for n, fn, d in AMBIENTS] + [
        (n, fn, d, 'one-shot', SR_ONE) for n, fn, d in ONESHOTS
    ]
    by_name = {s[0]: s for s in all_specs}
    if args:
        unknown = [a for a in args if a not in by_name]
        if unknown:
            sys.exit(f"Bilinmeyen ses(ler): {', '.join(unknown)}")
        selected = [by_name[a] for a in args]
    else:
        selected = all_specs

    os.makedirs(OUT_DIR, exist_ok=True)

    print(f"{'Dosya':22s} {'Tür':9s} {'Süre':>6s} {'RMS dBFS':>10s} {'Tepe dBFS':>10s} {'Boyut':>9s}")
    print('-' * 72)

    rows = []
    for name, fn, desc, kind, sr in selected:
        samples = fn()
        fname = name + '.wav'
        path = os.path.join(OUT_DIR, fname)
        write_wav(path, samples, sr)
        st = inspect_wav(path, gated=(kind == 'one-shot'))
        rows.append({
            'file': fname,
            'kind': kind,
            'desc': desc,
            **st,
        })
        print(
            f"{fname:22s} {kind:9s} {st['dur']:5.2f}s "
            f"{st['rms_db']:10.2f} {st['peak_db']:10.2f} {st['size'] / 1024:7.1f} KB"
        )

    total_bytes = sum(r['size'] for r in rows)
    print('-' * 72)
    print(f"Toplam: {len(rows)} dosya, {total_bytes:,} bayt ({total_bytes / (1024 * 1024):.2f} MiB / {total_bytes / 1_000_000:.2f} MB)")

    if not args:
        write_report(rows)
        print(f"Rapor yazıldı: {REPORT_PATH}")


if __name__ == '__main__':
    main(sys.argv[1:])
