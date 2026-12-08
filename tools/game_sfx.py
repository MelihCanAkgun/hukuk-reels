#!/usr/bin/env python3
"""Flappy Silly Cat, Subway Silly, Adliye Kulesi ve Silly Yumak ses efektleri üreticisi.

Bağımlılıksız (yalnız standart kütüphane). Tüm efektler 44.1 kHz, mono,
16-bit WAV olarak `assets/sfx/` içine yazılır; tekrar çalıştırmak aynı
dosyaları (sabit tohumla) üretir.

    python3 tools/game_sfx.py                      # hepsini üretir
    python3 tools/game_sfx.py yumak_bounce yumak_pass   # yalnız seçilenleri
"""
import math
import os
import random
import struct
import sys
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'sfx')
SR = 44100


def square(phase, duty=0.5):
    return 1.0 if (phase % 1.0) < duty else -1.0


def triangle(phase):
    p = phase % 1.0
    return 4 * p - 1 if p < 0.5 else 3 - 4 * p


def tone(dur, f0, f1=None, wave_fn=square, duty=0.5, vol=0.5,
         attack=0.004, release=None, curve=1.0, vibrato=0.0):
    """Frekansı f0→f1 kayan (curve üssüyle) tek ses."""
    f1 = f0 if f1 is None else f1
    n = int(dur * SR)
    release = dur * 0.6 if release is None else release
    out, phase = [], 0.0
    for i in range(n):
        t = i / SR
        k = (t / dur) ** curve
        f = f0 + (f1 - f0) * k
        if vibrato:
            f *= 1 + vibrato * math.sin(2 * math.pi * 18 * t)
        phase += f / SR
        s = wave_fn(phase, duty) if wave_fn is square else wave_fn(phase)
        env = min(1.0, t / attack) if attack else 1.0
        if t > dur - release:
            env *= max(0.0, (dur - t) / release)
        out.append(s * env * vol)
    return out


def noise(dur, vol=0.5, decay=8.0, lowpass=0.5, seed=1):
    rng = random.Random(seed)
    n = int(dur * SR)
    out, last = [], 0.0
    for i in range(n):
        t = i / SR
        last += (rng.uniform(-1, 1) - last) * lowpass
        out.append(last * vol * math.exp(-decay * t))
    return out


def mix(*tracks, offsets=None):
    offsets = offsets or [0.0] * len(tracks)
    n = max(int(o * SR) + len(t) for t, o in zip(tracks, offsets))
    out = [0.0] * n
    for t, o in zip(tracks, offsets):
        s = int(o * SR)
        for i, v in enumerate(t):
            out[s + i] += v
    return out


def seq(*notes, gap=0.0):
    out = []
    for n in notes:
        out += n + [0.0] * int(gap * SR)
    return out


def write(name, samples, gain=0.85):
    peak = max(1e-9, max(abs(v) for v in samples))
    k = gain / peak if peak > gain else 1.0
    # Klik olmasın: son 3 ms'yi sıfıra indir.
    fade = int(0.003 * SR)
    for i in range(1, min(fade, len(samples)) + 1):
        samples[-i] *= i / fade
    path = os.path.join(OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(
            struct.pack('<h', int(max(-1, min(1, v * k)) * 32767)) for v in samples))
    return path


def bell(dur, f, vol=0.4, partials=((1, 1.0, 1.0), (2.0, 0.5, 1.6), (2.76, 0.35, 2.3),
                                    (5.4, 0.18, 3.5), (8.93, 0.08, 5.0)), decay=5.0):
    """Zil / çan: inharmonik kısmi seslerin üstel sönümü (yumuşak atak)."""
    n = int(dur * SR)
    out = []
    for i in range(n):
        t = i / SR
        v = 0.0
        for ratio, amp, dk in partials:
            v += amp * math.sin(2 * math.pi * f * ratio * t) * math.exp(-decay * dk * t)
        out.append(v * vol * min(1.0, t / 0.002))
    return out


def sine_drop(dur, f0, f1, vol=0.5, decay=12.0, attack=0.001):
    """Perdesi düşen sinüs (gövde darbesi)."""
    n = int(dur * SR)
    out, phase = [], 0.0
    for i in range(n):
        t = i / SR
        f = f1 + (f0 - f1) * math.exp(-t * 30)
        phase += f / SR
        out.append(math.sin(2 * math.pi * phase) * vol * math.exp(-decay * t)
                   * min(1.0, t / attack))
    return out


def grains(dur, count, vol=0.3, seed=1, lowpass=0.5):
    """Taş ufalanması: rastgele zamanlı kısa gürültü taneleri."""
    rng = random.Random(seed)
    n = int(dur * SR)
    out = [0.0] * n
    for _ in range(count):
        at = int(rng.random() ** 1.6 * (n - 2000))
        ln = rng.randint(200, 900)
        g = rng.uniform(0.4, 1.0) * vol * (1 - at / n)
        last = 0.0
        for i in range(ln):
            last += (rng.uniform(-1, 1) - last) * lowpass
            out[at + i] += last * g * (1 - i / ln)
    return out


def echo(samples, delay=0.11, feedback=0.32, taps=4):
    """Basit çoklu yankı (taş salon hissi)."""
    d = int(delay * SR)
    out = samples + [0.0] * (d * taps)
    for k in range(1, taps + 1):
        g = feedback ** k
        for i, v in enumerate(samples):
            out[i + d * k] += v * g
    return out


def taper(samples, fade_in=0.002, fade_out=0.03):
    """Başı/sonu yumuşat (kısaltılmış çan, gürültü vb. için klik önleyici)."""
    out = list(samples)
    fi, fo = int(fade_in * SR), int(fade_out * SR)
    for i in range(min(fi, len(out))):
        out[i] *= i / fi
    for i in range(1, min(fo, len(out)) + 1):
        out[-i] *= i / fo
    return out


def sine(phase):
    return math.sin(2 * math.pi * phase)


def whoosh(dur, vol=0.3, peak_at=0.4, lp0=0.05, lp1=0.3, seed=1):
    """Şişip sönen "fvuş": gürültü, zarf peak_at'te tepe yapar, filtre açılır."""
    rng = random.Random(seed)
    n = int(dur * SR)
    out, last = [], 0.0
    for i in range(n):
        k = i / n
        # yumuşak çan zarfı: tepe öncesi sin², sonrası kosinüs sönümü
        if k < peak_at:
            env = math.sin(0.5 * math.pi * k / peak_at) ** 2
        else:
            env = math.cos(0.5 * math.pi * (k - peak_at) / (1 - peak_at)) ** 2
        lp = lp0 + (lp1 - lp0) * math.sin(math.pi * k)
        last += (rng.uniform(-1, 1) - last) * lp
        out.append(last * env * vol)
    return out


def note(n):
    """MIDI notası → Hz."""
    return 440.0 * 2 ** ((n - 69) / 12)


EFFECTS = {
    # Flappy: hafif kanat "fıp" (yukarı süpürme + nefes gürültüsü).
    'flap': lambda: mix(
        tone(0.09, 380, 820, duty=0.25, vol=0.30, curve=0.6),
        noise(0.08, vol=0.18, decay=30, lowpass=0.35, seed=3)),
    # Boru geçildi: klasik iki notalı "ding".
    'point': lambda: seq(
        tone(0.06, note(83), duty=0.5, vol=0.35, release=0.02),
        tone(0.16, note(88), duty=0.5, vol=0.35, release=0.12)),
    # Çarpma: alçak darbe + gürültü.
    'hit': lambda: mix(
        tone(0.18, 220, 55, duty=0.5, vol=0.55, curve=0.5),
        noise(0.16, vol=0.55, decay=22, lowpass=0.6, seed=5)),
    # Düşüş ıslığı (çarpmadan sonra yere iniş).
    'fall': lambda: tone(0.42, 900, 160, wave_fn=triangle, vol=0.35, curve=0.8),
    # Altın balık / coin: parlak iki nota arpej.
    'coin': lambda: seq(
        tone(0.045, note(88), duty=0.5, vol=0.28, release=0.01),
        tone(0.12, note(95), duty=0.5, vol=0.28, release=0.1)),
    # Zıplama: yükselen kare.
    'jump': lambda: tone(0.16, 260, 640, duty=0.5, vol=0.32, curve=0.7),
    # Kayma: kısa gürültü süpürmesi.
    'slide': lambda: mix(
        noise(0.22, vol=0.4, decay=9, lowpass=0.12, seed=7),
        tone(0.2, 300, 150, wave_fn=triangle, vol=0.12)),
    # Şerit değiştirme: çok kısa hava "fşş".
    'swoosh': lambda: noise(0.1, vol=0.3, decay=26, lowpass=0.22, seed=11),
    # Yere/trene iniş.
    'land': lambda: mix(
        tone(0.06, 160, 90, duty=0.5, vol=0.3),
        noise(0.05, vol=0.2, decay=50, lowpass=0.3, seed=13)),
    # Güçlendirme alındı: hızlı yükselen arpej.
    'power': lambda: seq(*[
        tone(0.05, note(n), duty=0.25, vol=0.3, release=0.015)
        for n in (72, 76, 79, 84, 88, 91)]) + tone(0.2, note(96), duty=0.25, vol=0.3, vibrato=0.01),
    # Tökezleme (yan çarpma): kısa "bonk" + ikinci yarım.
    'stumble': lambda: mix(
        tone(0.12, 330, 140, duty=0.5, vol=0.45),
        noise(0.1, vol=0.3, decay=30, lowpass=0.5, seed=17)),
    # Yakalandın / tren çarpması: alçalan üç nota + gürültü.
    'crash': lambda: mix(
        seq(tone(0.12, note(64), duty=0.5, vol=0.4, release=0.04),
            tone(0.12, note(60), duty=0.5, vol=0.4, release=0.04),
            tone(0.32, note(52), duty=0.5, vol=0.4, vibrato=0.02)),
        noise(0.25, vol=0.5, decay=14, lowpass=0.55, seed=19)),
    # Madalya / rekor: kısa fanfar.
    'medal': lambda: seq(
        tone(0.09, note(72), vol=0.3, release=0.03),
        tone(0.09, note(76), vol=0.3, release=0.03),
        tone(0.09, note(79), vol=0.3, release=0.03),
        tone(0.34, note(84), vol=0.3, vibrato=0.012)),
    # Güçlendirme bitiyor.
    'powerdown': lambda: seq(*[
        tone(0.06, note(n), duty=0.25, vol=0.25, release=0.02) for n in (84, 79, 76, 72)]),
    # ── Adliye Kulesi ──
    # Kat yerleşti: taş gövde darbesi + kısa tık + hafif salon yankısı.
    'stack': lambda: echo(mix(
        sine_drop(0.22, 210, 70, vol=0.6, decay=16),
        noise(0.05, vol=0.35, decay=70, lowpass=0.55, seed=23),
        tone(0.03, 900, 500, duty=0.5, vol=0.08)), delay=0.07, feedback=0.18, taps=2),
    # Mükemmel: berrak çan (seri boyunca rate ile yarım ton yükselir).
    'perfect': lambda: echo(mix(
        bell(0.9, note(76), vol=0.42, decay=3.2),
        bell(0.6, note(88), vol=0.10, decay=5)), delay=0.12, feedback=0.25, taps=3),
    # Taşan parça kesildi: ufalanan taş + düşen ton.
    'slice': lambda: mix(
        grains(0.45, 26, vol=0.42, seed=29),
        noise(0.08, vol=0.3, decay=40, lowpass=0.7, seed=31),
        tone(0.3, 420, 120, wave_fn=triangle, vol=0.12, curve=0.7)),
    # Kat genişledi: yükselen çan arpeji + parıltı.
    'grow': lambda: echo(mix(*[
        bell(0.5, note(n), vol=0.28, decay=4.5) for n in (72, 76, 79, 84, 88)],
        offsets=[0, 0.06, 0.12, 0.18, 0.24]), delay=0.1, feedback=0.3, taps=3),
    # Yeni dönem (başka ülkenin adalet sarayı): kısa pirinç fanfar.
    'era': lambda: echo(seq(
        mix(tone(0.11, note(67), duty=0.35, vol=0.22, release=0.04, vibrato=0.006),
            tone(0.11, note(55), wave_fn=triangle, vol=0.25, release=0.04)),
        mix(tone(0.11, note(72), duty=0.35, vol=0.22, release=0.04, vibrato=0.006),
            tone(0.11, note(60), wave_fn=triangle, vol=0.25, release=0.04)),
        mix(tone(0.42, note(76), duty=0.35, vol=0.24, release=0.3, vibrato=0.01),
            tone(0.42, note(64), wave_fn=triangle, vol=0.25, release=0.3),
            bell(0.42, note(88), vol=0.08, decay=4))), delay=0.13, feedback=0.25, taps=3),
    # Kaçırılan kat düşüyor: uzun alçalan ıslık + uzaktan gümbürtü.
    'miss': lambda: mix(
        tone(0.75, 820, 110, wave_fn=triangle, vol=0.3, curve=0.75, vibrato=0.01),
        sine_drop(0.5, 120, 45, vol=0.5, decay=7),
        grains(0.5, 18, vol=0.3, seed=37),
        offsets=[0, 0.62, 0.62]),
    # Avukat kız kuleye kondu: yumuşak "pof" + iki parıltı notası.
    'girl': lambda: mix(
        sine_drop(0.16, 260, 110, vol=0.4, decay=20),
        noise(0.12, vol=0.22, decay=30, lowpass=0.2, seed=41),
        bell(0.5, note(91), vol=0.14, decay=5),
        bell(0.6, note(96), vol=0.12, decay=4.5),
        offsets=[0, 0, 0.08, 0.17]),
    # Kelebek sürprizi — dokunuş: üç hızlı kanat hışırtısı + iki ışıltılı,
    # yumuşak çan notası (pentatonik), hafif yankı.
    'kelebek': lambda: echo(mix(
        noise(0.05, vol=0.22, decay=70, lowpass=0.12, seed=51),
        noise(0.05, vol=0.18, decay=70, lowpass=0.12, seed=52),
        noise(0.05, vol=0.14, decay=70, lowpass=0.12, seed=53),
        bell(0.45, note(88), vol=0.13, decay=6),
        bell(0.5, note(95), vol=0.10, decay=5.5),
        offsets=[0, 0.045, 0.09, 0.03, 0.1]), delay=0.09, feedback=0.22, taps=2),
    # Kelebek yakalandı: yükselen parıltı arpeji + kanat hışırtısı + ışıltı.
    'kelebek_yakala': lambda: echo(mix(
        noise(0.06, vol=0.2, decay=60, lowpass=0.12, seed=61),
        noise(0.06, vol=0.16, decay=60, lowpass=0.12, seed=62),
        bell(0.6, note(84), vol=0.12, decay=4.5),
        bell(0.6, note(88), vol=0.12, decay=4.5),
        bell(0.6, note(91), vol=0.12, decay=4.5),
        bell(0.7, note(96), vol=0.12, decay=4.0),
        bell(0.9, note(100), vol=0.11, decay=3.2),
        grains(0.7, 22, vol=0.05, seed=63, lowpass=0.6),
        offsets=[0, 0.05, 0.02, 0.08, 0.14, 0.2, 0.27, 0.1]),
        delay=0.11, feedback=0.25, taps=3),
    # Buruşuk kâğıt açılıyor: hışırtı taneleri + iki yumuşak kâğıt "şırp"ı.
    'kagit': lambda: mix(
        grains(1.1, 90, vol=0.32, seed=71, lowpass=0.55),
        grains(0.6, 40, vol=0.22, seed=72, lowpass=0.35),
        noise(0.16, vol=0.18, decay=14, lowpass=0.08, seed=73),
        noise(0.2, vol=0.16, decay=10, lowpass=0.06, seed=74),
        offsets=[0, 0.35, 0.05, 0.55]),
    # ── Aşk Bahçesi ──
    # Bahçe kedisi: "mi" (kısa yükselen) + "yaav" (titreyen iniş); üçgen
    # dalga + ince kare dalga genizliği, yumuşak nefes.
    'miyav': lambda: mix(
        tone(0.13, 560, 830, wave_fn=triangle, vol=0.30, attack=0.02,
             release=0.03, curve=0.7),
        tone(0.13, 560, 830, duty=0.2, vol=0.05, attack=0.02, release=0.03,
             curve=0.7),
        tone(0.34, 830, 470, wave_fn=triangle, vol=0.30, attack=0.01,
             release=0.18, curve=1.3, vibrato=0.014),
        tone(0.34, 830, 470, duty=0.2, vol=0.05, attack=0.01, release=0.18,
             curve=1.3, vibrato=0.014),
        noise(0.12, vol=0.03, decay=20, lowpass=0.15, seed=91),
        offsets=[0, 0, 0.12, 0.12, 0.02]),
    # Kedi kulübesine vurma: iki tahta "tok".
    'tok': lambda: mix(
        sine_drop(0.09, 210, 120, vol=0.32, decay=38, attack=0.002),
        noise(0.03, vol=0.10, decay=90, lowpass=0.3, seed=92),
        sine_drop(0.09, 200, 115, vol=0.28, decay=38, attack=0.002),
        noise(0.03, vol=0.08, decay=90, lowpass=0.3, seed=93),
        offsets=[0, 0, 0.13, 0.13]),
    # ── Silly Yumak ──
    # Top keçe halıya sekti: yumuşak, alçak "puf" + minik yukarı "boing".
    # Dakikalarca ~2 kez/sn çalar; kısa, yuvarlak, düşük seviyeli.
    'yumak_bounce': lambda: mix(
        sine_drop(0.13, 150, 62, vol=0.30, decay=24, attack=0.006),
        noise(0.04, vol=0.05, decay=60, lowpass=0.10, seed=81),
        tone(0.1, 330, 400, wave_fn=triangle, vol=0.07, attack=0.008,
             release=0.08),
        offsets=[0, 0, 0.012]),
    # Halkadan geçiş: çok kısa havalı "fıs" + tek perdeli küçük parlak blip
    # (tek perde: rate ile yükselince gam gibi duyulur).
    'yumak_pass': lambda: mix(
        noise(0.085, vol=0.16, decay=28, lowpass=0.2, seed=83),
        tone(0.085, note(84), wave_fn=sine, vol=0.17, attack=0.004,
             release=0.065),
        tone(0.085, note(96), wave_fn=sine, vol=0.04, attack=0.004,
             release=0.065),
        offsets=[0, 0.008, 0.008]),
    # Ateş topu: şişip sönen alev "fvuş" + hızlı yükselen 3 notalı parıltı.
    'yumak_fire': lambda: echo(mix(
        whoosh(0.38, vol=0.50, peak_at=0.35, lp0=0.04, lp1=0.32, seed=85),
        tone(0.2, 150, 320, wave_fn=triangle, vol=0.08, attack=0.05,
             release=0.1),
        taper(bell(0.2, note(79), vol=0.17, decay=8), 0.04),
        taper(bell(0.2, note(84), vol=0.17, decay=8), 0.04),
        taper(bell(0.22, note(88), vol=0.17, decay=8), 0.05),
        offsets=[0, 0, 0.05, 0.10, 0.15]), delay=0.04, feedback=0.25, taps=1),
    # Ateş topu halkayı kırdı: ufalanan tanecikler + darbe + kısa parlak çan.
    'yumak_smash': lambda: mix(
        taper(grains(0.34, 30, vol=0.32, seed=87, lowpass=0.45), 0.003, 0.02),
        taper(noise(0.09, vol=0.26, decay=38, lowpass=0.35, seed=89), 0.002),
        sine_drop(0.22, 170, 52, vol=0.46, decay=14, attack=0.003),
        taper(bell(0.3, note(91), vol=0.14, decay=8), 0.002, 0.06),
        offsets=[0, 0, 0, 0.035]),
    # Salatalığa değdi: yumuşak "şlap" (alçak geçirgen gürültü + yalpalayan
    # düşen sinüs) ardından kısa, üzgün alçalan 3 notalı üçgen dalga.
    'yumak_die': lambda: echo(mix(
        taper(noise(0.16, vol=0.34, decay=22, lowpass=0.09, seed=91), 0.004),
        tone(0.26, 240, 70, wave_fn=sine, vol=0.40, attack=0.006,
             release=0.15, curve=0.6, vibrato=0.05),
        seq(tone(0.09, note(72), wave_fn=triangle, vol=0.20, attack=0.01,
                 release=0.04),
            tone(0.09, note(67), wave_fn=triangle, vol=0.20, attack=0.01,
                 release=0.04),
            tone(0.22, note(60), wave_fn=triangle, vol=0.22, attack=0.01,
                 release=0.16, vibrato=0.008)),
        offsets=[0, 0, 0.18]), delay=0.07, feedback=0.25, taps=1),
    # Yeni renk evresi (her 10 halka): pentatonik 4 notalı çan arpeji + yankı.
    'yumak_stage': lambda: echo(mix(*[
        taper(bell(0.24, note(n), vol=0.24, decay=8), 0.002, 0.07)
        for n in (74, 79, 81, 86)],
        offsets=[0, 0.07, 0.14, 0.21]), delay=0.07, feedback=0.3, taps=2),
}


def main(names):
    """names boşsa tüm efektler, doluysa yalnız seçilenler üretilir."""
    unknown = [n for n in names if n not in EFFECTS]
    if unknown:
        sys.exit(f'Bilinmeyen efekt: {", ".join(unknown)}\n'
                 f'Geçerli: {", ".join(EFFECTS)}')
    os.makedirs(OUT, exist_ok=True)
    for name, make in EFFECTS.items():
        if names and name not in names:
            continue
        path = write(name, make())
        with wave.open(path) as w:
            dur = w.getnframes() / SR
        print(f'{name:14s} {dur:5.2f}s  {os.path.getsize(path) / 1024:5.1f} KB')


if __name__ == '__main__':
    main(sys.argv[1:])
