# Aşk Bahçesi sesleri

Hepsi `python3 tools/garden_sounds.py` ile üretilir (hesap çekirdeği
`tools/garden_dsp.c`, clang ile kendiliğinden derlenir). Kayıt ya da örnek yok;
aynı tohum aynı sesi verir. Eski `garden_sfx*.py` betikleri artık
kullanılmıyor: çalıştırılırlarsa yeni seslerin üstüne yazarlar.

## Eskiler neden yapaydı (ölçüm)

- **Vuruşlar neredeyse saf sinüstü.** `fence_tap`, `knock_*`, `lamp_tink`,
  `cake_ding`, `place_snap`: enerjinin %98-100'ü yalnız 12 frekans diliminde;
  temas pürüzü yok.
- **Hışırtılar düz gürültü bloğuydu.** `bush_rustle`, `sign_creak`
  spektrogramda baştan sona aynı dolu dikdörtgen; içinde tek tek yaprak ya da
  sürtünme yok.
- **Hayvanlar org gibiydi.** `meow*`, `cow_moo`, `sheep_baa`: kusursuz düzgün
  harmonikler, çok az nefes, titreme ve formant kayması.
- **Parıltı fazlaydı.** `gift_sparkle`, `bulbs_twinkle`, `season_chime` farklı
  çalgı ve dizilerde cam gibi çınlıyordu; çam ve lambaya da süs çanı eklenmişti.
- **Her ses kuruydu ve hep aynı kayıttı**; tek değişken rastgele perdeydi.
- **Denge dosyadan dosyaya oynuyordu** (yükseklik -11 ile -21 dB arası).
  Pazar, görev defteri ve ayarlar sesi karışım tablosunu hiç kullanmadan tam
  seviyede çalıyordu.

## Şimdi

- Tahta, taş, metal, buz: uyumsuz kipler, kip başına sönüm, kısa temas darbesi.
- Yaprak, kar, çimen, toprak, yem: binlerce küçük çarpma, gezen süzgeç.
- Su: Minnaert kabarcıkları. Gıcırtı ve testere: tutup bırakan sürtünme.
- Hayvanlar: gırtlak kaynağı, nefes, titreme, kayan formant.
- Ödüller: tek kalimba, tek dizi (sol pentatonik).
- Ortak son işlem: açık hava yansıması, sese göre 3-9 kHz üstü yumuşatma, 3 ms
  açılış, sıfırda biten kuyruk, eşit yükseklik (-19 dB, tepe en çok -3,6 dBFS).
- Denge yalnız `GardenAudio.mix` tablosunda; çeşitleri `SfxService` seçer.

Toplam 146 dosya, 9.06 MB (eskisi 61 dosya, 7,94 MB).

| Ses | Çeşit | Süre (sn) | Tepe (dBFS) | Karışım | KB |
|---|--:|--:|--:|--:|--:|
| `place_snap` | 3 | 0.11 | -5.5 | 0.12 | 16 |
| `settings_tap` | 2 | 0.13 | -5.9 | 0.12 | 12 |
| `ui_tick` | 3 | 0.08 | -4.9 | 0.12 | 11 |
| `ui_pop` | 3 | 0.15 | -12.8 | 0.1 | 21 |
| `step_snow1` | 1 | 0.15 | -7.7 | 0.14 | 7 |
| `step_snow2` | 1 | 0.16 | -7.8 | 0.14 | 8 |
| `step_snow3` | 1 | 0.14 | -5.6 | 0.14 | 7 |
| `step_snow4` | 1 | 0.17 | -8.9 | 0.14 | 8 |
| `step_grass1` | 1 | 0.11 | -6.0 | 0.12 | 5 |
| `step_grass2` | 1 | 0.12 | -7.3 | 0.12 | 6 |
| `step_grass3` | 1 | 0.11 | -5.9 | 0.12 | 5 |
| `step_grass4` | 1 | 0.13 | -8.3 | 0.12 | 6 |
| `heart_pop` | 3 | 0.43 | -10.3 | 0.46 | 58 |
| `gift_sparkle` | 2 | 0.77 | -11.6 | 0.5 | 72 |
| `bulbs_twinkle` | 3 | 0.78 | -10.3 | 0.46 | 105 |
| `build_done` | 2 | 0.97 | -10.6 | 0.5 | 90 |
| `cake_ding` | 1 | 0.65 | -12.2 | 0.46 | 31 |
| `season_chime` | 1 | 1.61 | -12.7 | 0.5 | 75 |
| `door_bell` | 2 | 0.57 | -10.1 | 0.38 | 54 |
| `merchant_bell` | 1 | 0.79 | -7.6 | 0.38 | 37 |
| `coins_pay` | 3 | 0.54 | -5.5 | 0.46 | 75 |
| `fence_tap` | 4 | 0.38 | -4.8 | 0.42 | 71 |
| `knock_house` | 2 | 0.50 | -7.4 | 0.42 | 49 |
| `knock_door` | 2 | 0.78 | -4.6 | 0.42 | 73 |
| `tree_rustle` | 3 | 1.22 | -6.3 | 0.36 | 176 |
| `bush_rustle` | 4 | 0.61 | -8.2 | 0.36 | 126 |
| `pine_rustle` | 2 | 1.15 | -6.8 | 0.36 | 111 |
| `snow_poof` | 2 | 0.68 | -4.0 | 0.36 | 63 |
| `soil_dig` | 4 | 0.51 | -7.8 | 0.42 | 101 |
| `lamp_tink` | 2 | 0.38 | -5.8 | 0.36 | 36 |
| `ice_tap` | 3 | 0.52 | -5.0 | 0.42 | 72 |
| `water_plop` | 4 | 0.50 | -13.7 | 0.42 | 107 |
| `fish_splash` | 2 | 0.70 | -10.7 | 0.36 | 70 |
| `well_bucket` | 1 | 1.75 | -12.3 | 0.42 | 82 |
| `rain_patter` | 2 | 1.27 | -5.4 | 0.36 | 117 |
| `sign_creak` | 3 | 1.04 | -4.5 | 0.42 | 143 |
| `string_pluck` | 3 | 0.42 | -8.7 | 0.36 | 53 |
| `hammer_tap` | 3 | 0.32 | -6.5 | 0.24 | 45 |
| `chimney_puff` | 2 | 0.77 | -9.0 | 0.36 | 73 |
| `bunny_hop` | 2 | 0.35 | -4.4 | 0.32 | 33 |
| `meow1` | 1 | 0.94 | -8.7 | 0.38 | 44 |
| `meow2` | 1 | 0.67 | -9.0 | 0.4 | 31 |
| `meow3` | 1 | 0.87 | -8.8 | 0.46 | 41 |
| `purr` | 1 | 2.40 | -6.1 | 0.24 | 113 |
| `cow_moo` | 2 | 1.47 | -9.4 | 0.32 | 138 |
| `sheep_baa` | 2 | 0.89 | -9.2 | 0.32 | 83 |
| `duck_quack` | 2 | 0.58 | -6.1 | 0.32 | 56 |
| `duckling_peep` | 2 | 0.38 | -16.1 | 0.32 | 36 |
| `frog_croak` | 2 | 0.66 | -5.5 | 0.32 | 62 |
| `owl_hoot` | 2 | 1.89 | -14.9 | 0.32 | 174 |
| `squirrel_chitter` | 2 | 0.63 | -6.3 | 0.32 | 57 |
| `hedgehog_sniff` | 2 | 0.58 | -7.1 | 0.32 | 56 |
| `bird_chirp` | 4 | 0.48 | -16.8 | 0.32 | 108 |
| `bee_buzz` | 2 | 1.29 | -10.4 | 0.24 | 122 |
| `hive_buzz` | 1 | 1.46 | -10.1 | 0.32 | 68 |
| `axe_hit` | 3 | 0.51 | -5.4 | 0.52 | 73 |
| `tree_fall` | 1 | 1.89 | -7.0 | 0.52 | 89 |
| `wood_drop` | 3 | 0.69 | -5.8 | 0.42 | 94 |
| `pick_hit` | 3 | 0.46 | -5.6 | 0.52 | 65 |
| `rock_break` | 2 | 0.99 | -7.1 | 0.52 | 92 |
| `pluck` | 3 | 0.41 | -9.2 | 0.42 | 58 |
| `feed_pour` | 2 | 1.02 | -5.4 | 0.42 | 96 |
| `eat_munch` | 3 | 0.67 | -7.9 | 0.42 | 100 |
| `craft_saw` | 2 | 1.20 | -6.6 | 0.42 | 111 |
| `amb_air` | 1 | 8.00 | -8.5 |  | 345 |
| `amb_wind` | 1 | 12.00 | -9.6 |  | 517 |
| `amb_snow` | 1 | 8.00 | -5.9 |  | 345 |
| `amb_birds` | 1 | 22.00 | -9.6 |  | 948 |
| `amb_crickets` | 1 | 11.00 | -9.6 |  | 474 |
| `amb_water` | 1 | 11.00 | -8.9 |  | 474 |
| `amb_fire` | 1 | 10.00 | -4.7 |  | 431 |
| `amb_bees` | 1 | 10.00 | -8.7 |  | 431 |
| `amb_rain` | 1 | 7.00 | -6.6 |  | 302 |
| `amb_storm_wind` | 1 | 8.00 | -8.6 |  | 345 |

## Kayıttan gelen sesler (CC0)

Melih'in isteğiyle kedi sentezden kayda geçti (22.12.2026). İkisi de CC0:
kaynak göstermek gerekmez, yine de buraya yazıldı.

| Dosya | Kaynak | Kesit |
|---|---|---|
| `meow1` | [Kitten meows, Luke100000](https://freesound.org/people/Luke100000/sounds/476918/) | 37,76-38,70 sn |
| `meow2` | aynı kayıt | 36,83-37,50 sn |
| `meow3` | aynı kayıt | 39,13-40,00 sn |
| `purr` | [Cat Purr & Meow](https://opengameart.org/content/cat-purr-meow), `cat_purrsleepy_loop.wav` | 0,3-2,7 sn |

İşlem: 250 Hz (mırıltıda 40 Hz) altını kes, 12 ms aç, 90 ms kapat, tepeyi
-9 dB (mırıltı -6 dB) yap, 24 kHz tek kanal.

## Sentezin yetmediği yerler ve CC0 adayları

Miyav, inek, koyun ve kuş sentezle "gerçek" olmaz; en iyi ihtimalle sevimli
durur. Ördek, sincap ve ağaç devrilmesi sınırda. Aşağıdakiler İNDİRİLMEDİ;
lisans ve boyut 22.12.2026'da kendi sayfalarından okundu.

| Ses | Kaynak | Lisans | Boyut |
|---|---|---|---|
| Miyav, mırlama (kullanıldı) | [Cat Purr & Meow](https://opengameart.org/content/cat-purr-meow) | CC0 | 6 dosya, 99-733 KB |
| Yavru kedi (kullanıldı) | [Kitten meows, Luke100000](https://freesound.org/people/Luke100000/sounds/476918/) | CC0 | 1,9 MB |
| İnek | [Cow moo #1, spurioustransients](https://freesound.org/s/513559/) | CC0 | 2,2 MB |
| İnek (yedek) | [Mournful Cows, kilgore54](https://freesound.org/s/353682/) | CC0 | 2,4 MB |
| Koyun, keçi | [Goats and sheep, Garuda1982](https://freesound.org/people/Garuda1982/sounds/755876/) | CC0 | 45,6 MB |
| Kuşlar | [Forest bird sounds](https://opengameart.org/content/forest-bird-sounds) | CC0 | 2,7 MB |
| Kuş ve dere ortamı | [Park ambiences](https://opengameart.org/content/park-ambiences) | CC0 | 74-99 MB |
| Tahta kırılma, düşme | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx) | CC0 | 2 MB |

Boyutlar kaynağınki; kırpılıp tek kanala inince her biri 30-150 KB tutar.
Aramada çıkan şu kayıtlar CC0 DEĞİL: Benboncan "Cow" (CC BY), arnaud coutancier
"Sheeps bleating" (CC BY-NC), "Tree Falling (Yo Frankie!)" (CC BY).
