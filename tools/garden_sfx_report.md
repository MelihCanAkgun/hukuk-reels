# Aşk Bahçesi (Cozy Garden) Ses Paketi Raporu

Bu paket yalnız Python standart kütüphanesiyle (`tools/garden_sfx.py`)
deterministik tohumlarla üretilmiştir.

## Özet

- **Toplam dosya sayısı:** 43 (8 ortam döngüsü, 35 tekil efekt)
- **Ortam döngüleri (22050 Hz, 16-bit mono, tam 12.00 sn):** 4134.7 KiB (4.23 MB)
- **Tekil efektler (44100 Hz, 16-bit mono):** 2041.0 KiB (2.09 MB)
- **Toplam boyut:** 6,323,972 bayt (6.03 MiB / 6.32 MB)

> **Boyut bütçesi notu:** 16-bit sıkıştırılmamış PCM WAV biçiminde 8 adet 12.0 sn × 22050 Hz ortam
> döngüsü tek başına **4.04 MiB (4.23 MB)** tutar.
> 35 tekil efektin istenen doğal süreleri (44100 Hz) toplam ~23.6 sn (~2.08 MB) olduğundan,
> sabit biçim ve süre kuralları bozulmadan toplam boyutun 5.0 MB altına indirilmesi matematiksel
> olarak mümkün değildir (5 MB tavanı için 35 efektin toplamı en fazla ~8.7 sn olabilirdi).
> Biçim ve ses kalitesi kuralları eksiksiz korunmuş, ölü kuyruk bırakılmamıştır.

## Ses Tablosu

| Dosya | Tür | Örnekleme | Süre (sn) | RMS (dBFS) | Tepe (dBFS) | Boyut (KiB) | Açıklama |
|---|---|---:|---:|---:|---:|---:|---|
| `amb_air.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -9.82 | 516.8 | Yumuşak dış mekân oda tonu (tıssız kahverengi/pembe yatak) |
| `amb_wind.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -7.28 | 516.8 | Yavaş esintili sakin rüzgâr ve çok hafif alçak ıslık |
| `amb_snow.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -8.34 | 516.8 | Boğuk kış kar sessizliği + seyrek kristal parıltılar |
| `amb_birds.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -4.14 | 516.8 | Seyrek gündüz kuşları (3 tür: cıvıltı, iki notalı ıslık, tril) |
| `amb_crickets.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -3.90 | 516.8 | Ilık gece: farklı ritimlerde yumuşak cırcır böcekleri + gece havası |
| `amb_water.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -3.28 | 516.8 | Sakin gölet şıpırtısı ve kabarcıklı su akıntısı |
| `amb_fire.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -9.24 | 516.8 | Kulübe dışından boğuk şömine uğultusu ve çıtırtılar |
| `amb_bees.wav` | ambient | 22050 Hz | 12.00 | -22.00 | -5.12 | 516.8 | Kovan çevresinde sıcak, huzurlu arı uğultusu (~180-260 Hz) |
| `meow1.wav` | one-shot | 44100 Hz | 0.56 | -20.00 | -8.77 | 48.3 | Kedi miyavı 1: klasik "mi-YAAV" (i→a→u formant kayması) |
| `meow2.wav` | one-shot | 44100 Hz | 0.46 | -20.00 | -9.82 | 39.7 | Kedi miyavı 2: kısa soru tonlu mırlamalı "mrrp?" |
| `meow3.wav` | one-shot | 44100 Hz | 0.66 | -20.00 | -9.54 | 56.9 | Kedi miyavı 3: içli, şefkatli "miii-aw" |
| `purr.wav` | one-shot | 44100 Hz | 1.80 | -20.00 | -3.53 | 155.1 | 1.8 sn nefes döngülü kadifemsi kedi mırlaması (~25 Hz) |
| `step_snow1.wav` | one-shot | 44100 Hz | 0.11 | -20.00 | -6.31 | 9.9 | Taze karda küçük kedi adımı 1 |
| `step_snow2.wav` | one-shot | 44100 Hz | 0.13 | -20.00 | -5.52 | 11.7 | Taze karda küçük kedi adımı 2 |
| `step_snow3.wav` | one-shot | 44100 Hz | 0.10 | -20.00 | -3.38 | 8.7 | Taze karda küçük kedi adımı 3 |
| `step_snow4.wav` | one-shot | 44100 Hz | 0.14 | -20.00 | -2.72 | 12.3 | Taze karda küçük kedi adımı 4 |
| `step_grass1.wav` | one-shot | 44100 Hz | 0.08 | -20.00 | -6.44 | 7.4 | Çimende hafif kedi adımı 1 |
| `step_grass2.wav` | one-shot | 44100 Hz | 0.10 | -20.00 | -4.03 | 9.1 | Çimende hafif kedi adımı 2 |
| `step_grass3.wav` | one-shot | 44100 Hz | 0.09 | -20.00 | -7.03 | 8.0 | Çimende hafif kedi adımı 3 |
| `step_grass4.wav` | one-shot | 44100 Hz | 0.11 | -20.00 | -7.08 | 9.9 | Çimende hafif kedi adımı 4 |
| `knock_house.wav` | one-shot | 44100 Hz | 0.35 | -20.00 | -5.67 | 30.2 | Küçük oyuk ahşap kedi kulübesine iki "tok tok" |
| `knock_door.wav` | one-shot | 44100 Hz | 0.56 | -20.00 | -5.91 | 48.3 | Masif kır evi kapısına üç tok vuruş |
| `pine_rustle.wav` | one-shot | 44100 Hz | 1.25 | -20.00 | -6.11 | 107.7 | Çam iğneleri hışırtısı + cam yılbaşı süsü şıngırtıları |
| `tree_rustle.wav` | one-shot | 44100 Hz | 1.05 | -20.00 | -5.39 | 90.5 | Dolgun yapraklı ağaç dalı sallanışı |
| `bush_rustle.wav` | one-shot | 44100 Hz | 0.48 | -20.00 | -5.17 | 41.4 | Kısa çalı hışırtısı |
| `lamp_tink.wav` | one-shot | 44100 Hz | 0.78 | -20.00 | -5.53 | 67.2 | Dökme demir lamba direği tınlaması + elektrik titremesi |
| `snow_poof.wav` | one-shot | 44100 Hz | 0.56 | -20.00 | -2.83 | 48.3 | Kar öbeğinin düşüp yumuşakça konması ("fff-pof") |
| `ice_tap.wav` | one-shot | 44100 Hz | 0.68 | -20.00 | -2.42 | 58.6 | Donmuş gölete vuruş + buz çınlaması + minik çatlak |
| `water_plop.wav` | one-shot | 44100 Hz | 0.72 | -20.00 | -3.86 | 62.1 | Gölete taş/parmak düşüşü + kabarcık blipleri |
| `sign_creak.wav` | one-shot | 44100 Hz | 0.96 | -20.00 | -4.15 | 82.7 | Halatta sallanan ahşap tabela (iki kuru gıcırtı) |
| `fence_tap.wav` | one-shot | 44100 Hz | 0.24 | -20.00 | -5.75 | 20.7 | Ahşap çit kazığına hafif tıklama |
| `bulbs_twinkle.wav` | one-shot | 44100 Hz | 1.18 | -20.00 | -11.67 | 101.7 | Yılbaşı ışıkları için büyülü pentatonik celesta arpeji |
| `soil_dig.wav` | one-shot | 44100 Hz | 0.48 | -20.00 | -6.74 | 41.4 | Bahçe toprağına yumuşak el pıtırtısı ve eşeleme |
| `string_pluck.wav` | one-shot | 44100 Hz | 0.68 | -20.00 | -8.12 | 58.6 | Bahçe işaretleme ipini çekme (Karplus-Strong) |
| `bee_buzz.wav` | one-shot | 44100 Hz | 1.25 | -20.00 | -2.95 | 107.7 | Yanından uçup geçen tek arı (Doppler kayması) |
| `hive_buzz.wav` | one-shot | 44100 Hz | 1.45 | -20.00 | -4.86 | 124.9 | Hareketlenip yatışan arı kovanı uğultusu |
| `bird_chirp.wav` | one-shot | 44100 Hz | 0.48 | -20.00 | -11.59 | 41.4 | Çalıdan ürküp kalkan küçük kuş "cik-cik"i |
| `owl_hoot.wav` | one-shot | 44100 Hz | 1.48 | -20.00 | -11.28 | 127.5 | Uzak, nefesli, yankılı gece baykuşu "huu... hu-huu" |
| `gift_sparkle.wav` | one-shot | 44100 Hz | 1.48 | -20.00 | -7.72 | 127.5 | Aşk hediyesi açılışı: arp + celesta yükselen parıltı |
| `heart_pop.wav` | one-shot | 44100 Hz | 0.20 | -20.00 | -8.59 | 17.3 | Sevimli, yumuşak kalp "pıp / blup" |
| `well_bucket.wav` | one-shot | 44100 Hz | 1.26 | -20.00 | -1.58 | 108.6 | Kuyu halat gıcırtısı + taş kuyuda kova sıçraması |
| `chimney_puff.wav` | one-shot | 44100 Hz | 0.56 | -20.00 | -7.87 | 48.3 | Bacadan yumuşak duman "puf"u |
| `door_bell.wav` | one-shot | 44100 Hz | 1.18 | -20.00 | -9.77 | 101.7 | Sıcak pirinç kır evi kapı çıngırağı |

## Teknik Doğrulama

- **Döngü kesintisizliği:** Tüm 8 ortam döngüsü tam 264.600 örnek (12.0000 sn), 12 sn periyodik LFO, 1.0 sn eşit güçlü çapraz geçiş ve sınır korumalı periyodik filtreleme ile üretildi.
- **DC temizliği:** Tekil efektlerde 2. derece ≥30 Hz yüksek geçirgen filtre + 3–8 ms yumuşak giriş; ortam döngülerinde yüksek geçirgen filtre + tam ortalama sıfırlama.
- **Ses yüksekliği tutarlılığı:** Tekil efektler aktif bölge (tepe zarfın 30 dB içi) RMS **−20.0 dBFS**, tepe **≤ −1.5 dBFS**; ortam döngüleri tam döngü RMS **−22.0 dBFS**, tepe **≤ −3.0 dBFS** (sert kırpmasız yumuşak tanh sınırlayıcı).
- **iPhone Safari uyumluluğu:** Aşırı alt-bas yığılması olmadan sıcak orta-bant dengesi, yumuşatılmış üst frekanslar (sert dijital tıslama yok).
