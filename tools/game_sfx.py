#!/usr/bin/env python3
"""Flappy Silly Cat, Subway Silly ve Adliye Kulesi ses efektleri üreticisi.

Bağımlılıksız (yalnız standart kütüphane). Tüm efektler 44.1 kHz, mono,
16-bit WAV olarak `assets/sfx/` içine yazılır; tekrar çalıştırmak aynı
dosyaları (sabit tohumla) üretir.

    python3 tools/game_sfx.py
"""
import math
import os
import random
import struct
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


def sine_drop(dur, f0, f1, vol=0.5, decay=12.0):
    """Perdesi düşen sinüs (gövde darbesi)."""
    n = int(dur * SR)
    out, phase = [], 0.0
    for i in range(n):
        t = i / SR
        f = f1 + (f0 - f1) * math.exp(-t * 30)
        phase += f / SR
        out.append(math.sin(2 * math.pi * phase) * vol * math.exp(-decay * t)
                   * min(1.0, t / 0.001))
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
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, make in EFFECTS.items():
        path = write(name, make())
        with wave.open(path) as w:
            dur = w.getnframes() / SR
        print(f'{name:10s} {dur:5.2f}s  {os.path.getsize(path) / 1024:5.1f} KB')


if __name__ == '__main__':
    main()
