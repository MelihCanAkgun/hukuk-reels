# Proje notları (hukuk_reels)

## Web yayını (GitHub Pages)

**Tek yol: `./yayinla.command`** (main dalında, temiz çalışma ağacıyla). Bu betik yereldir: `.gitignore` `/*.command` dosyalarını kasıtlı olarak dışarıda tutar, git'te yoktur. Betik sırayla şunları yapar:
1. Oynatma listesi dışındaki müzikleri derlemeden çıkarır.
2. analyze, test ve web derlemesini (`tools/build_web.py`) çalıştırır.
3. gh-pages'e içerik karşılaştırmalı kopyalar ve push eder.
4. Pages işini izler.
5. Canlı sitedeki sürüm kimliğini doğrular.

Elle yayın yapman gerekirse şu kurallar ŞART:

- **`rsync` her zaman `--checksum` ile.** Sürüm kimliği (`app-build`, service worker `VERSION`) hep 16 karakterdir, yani `index.html` ve `flutter_service_worker.js` dosyalarının boyutu değişmez. Derleme ile gh-pages worktree'si aynı saniyeye denk gelirse düz `rsync -a` bu iki dosyayı "değişmemiş" sayıp atlar. Oyun kodu yayına girer ama telefonlar sürüm değişmediği için güncellemeyi hiç teklif etmez. (2026-12-07'de yaşandı.)
- **Yayından sonra canlı sürümü doğrula.** Canlıdaki `flutter_service_worker.js` dosyasının `const VERSION = '…'` satırı, `build/web/index.html` içindeki `app-build` değerine eşit olmalı:
  ```sh
  curl -s "https://melihcanakgun.github.io/hukuk-reels/flutter_service_worker.js?v=$RANDOM" | sed -n 3p
  ```
  CDN 10 dakikaya kadar önbellek tutabilir.
- **Pages işi şu hatayla düşerse:**
  - "No artifacts named github-pages" veya "Deployment failed, try again later" geçicidir.
  - Tüm işi yeniden çalıştır: `gh run rerun <id>`.
  - `--failed` İŞE YARAMAZ, çünkü artifact build adımında üretilir.
- **Uygulama kendini otomatik güncellemez (kasıtlı).** Yeni sürüm arka planda iner, kullanıcı "Şimdi güncelle" kartına ya da Ayarlar → "Güncellemeleri denetle"ye basar. Kullanıcıya "yenile" deme; bunu anlat.
- **Zorunlu güncelleme (yalnız istenirse, tek yayınlık):** `HUKUK_FORCE_UPDATE=1 zsh ./yayinla.command`. Bu yayının service worker'ı dosyaları indirince sormadan devreye girer, açık uygulamayı `?guncellendi=<sürüm>` ile yeniden açar (update.js "Güncelleme tamamlandı" kartını gösterir). Telefondaki eski sürümde ek kod gerekmez. Sonraki yayınlar bayraksız yapılır, yani yine "Şimdi güncelle" kartıyla gelir. İlk kez 2026-12-07'de şipşak notları için kullanıldı.

## Backend (Cloudflare Worker + D1)

- Yayın: `cd backend && npx wrangler d1 migrations apply hukuk-games-social --remote && npx wrangler deploy`
- **Migration'dan önce D1 yedeği al.** Skorlar ve isimler asla kaybolmamalı:
  ```sh
  npx wrangler d1 export hukuk-games-social --remote --output ~/hukuk_reels_backups/d1-<tarih>.sql
  ```
  Migration'ı önce yedeğin sqlite kopyasında dene; uyguladıktan sonra canlıdaki satır sayılarını yedekle karşılaştır.
- Testler: `node --test $(ls test/*.test.js | grep -v battle-network)`. `battle-network` testi takılır.

## Kod

- `dart format` yalnız düzenlediğin dosyalara. Depoda biçimlendirilmemiş çok dosya var; toplu format gereksiz fark üretir.

## Aşk Bahçesi kuralları

- **Altın tutarı düz yazı olmaz.** "12 altın" gösteren her yazı `GoldText` (`lib/features/shop/gold_amount.dart`) ya da sayı + `GoldCoin` kullanır.
- `lib/features/farm/farm_rules.dart` ↔ `backend/src/farm_rules.js` birebir aynıdır (`test/farm_parity_test.dart`).
- **Native/tek kişilik sürüm:** Melih oyunu ileride Google Play ve App Store'a tek kişilik çıkarmak istiyor. Bu iş açıldığında ÖNCE `docs/NATIVE_TEK_KISILIK_NOTLARI.md` dosyasını oku ve oradaki soruları Melih'e yeniden sor; o zaman ayrıntılı anlatacak. Yeni özellik eklerken aynı dosyadaki ilkelere uy ve listeyi güncelle.

## Aşk Bahçesi: iki görünüm

- `newLook` (`lib/features/look2/look.dart`): varsayılan **Yeni**, ayarlardaki "Görünüm"den Klasik'e geçilir; seçim cihazdadır (`yeni_gorunum`), sunucuya gitmez. Bahçeyi `GardenDoor` açar, görünüm değişince ekran baştan kurulur.
- Çizimler tek kişilik oyundan (`~/ask_bahcesi`) alındı: `look2/garden/`, dört yön `garden_side_*.dart`, harita dışındaki orman `garden_frame.dart`. **Yalnız görünüm ortaktır**; hikâye, küçük oyunlar, ev seviyesi ve kurallar buraya alınmadı.
- Eşyanın yeri, ayak izi ve seviyesi görünümden bağımsızdır (`test/garden_look_switch_test.dart`). `kFourSidesSince`: dört yön gelmeden önce kaydedilmiş yönler, sonradan dönebilir olan türlerde yok sayılır; tarihi değiştirme.
- Güneydeki orman patikası `GardenVillage.trail`: `paths`'e girmez, koyma kuralını etkilemez; dokununca soru işareti fırlar (`_wonder`).
- Yeni görünümde satılmamış arazi ormandır (`GardenLayout.inForest`): hayvanlar orada gezmez.
- Bahçe, çiftlik, pazar ve rehberde yazı tipi Alagard'dır (`assets/fonts/Alagard-LISANS.txt`, CC BY 3.0; adı bahçe ayarlarının altında yazar, silinmez). Öteki oyunların yazısı değişmedi.
- Testler Klasik'te koşar; `--dart-define=GORUNUM=yeni` ile yeni görünümde. Orada eski çizimleri ölçen testler (`*_art_test`, `garden_side_*`, çit, toprak, arka plan) düşer, beklenen budur.

## Web görüntü motoru

- iPhone/iPad/Safari (WebKit) varsayılanı **JavaScript (CanvasKit)**, Chrome/Android varsayılanı WebAssembly (skwasm). Seçim `web/flutter_bootstrap.js` içinde, `hukuk_engine_v2` anahtarıyla.
- WebKit'te WebAssembly'yi varsayılan yapma: `skwasm_heavy` iPhone'da yazıları bozdu. Harfler kayboldu, satırlar yanlış kırıldı, "1.513" "1‿513" oldu (2026-12-07). Kullanıcı isterse Ayarlar → "Hızlı görüntü motoru" ile açabilir.
- Hata ayıklarken: Mac'teki Chrome iPhone'daki çizimi temsil etmez. iPhone'a özgü yazı ya da çizim hatasında önce motoru şüphele.
- **CanvasKit bellek sızıntısı yaması:** Flutter 3.41.6 `PathBuilder.setFillType` dönüşündeki gizli kopyayı silmiyor; bahçede saatte ~700 MB sızıyordu (2026-12-22). `web/flutter_bootstrap.js` kopyayı siler, `test/web_runtime_test.cjs` denetler. Flutter yükseltince gerekip gerekmediğine yeniden bak.
- Simülatörde bellek ölçerken önce çöpü toplat: `xcrun simctl spawn <udid> notifyutil -p org.WebKit.lowMemory`. Toplanmamış çöp dakikada ~13 MB artış gösterip sızıntı sanılabilir.
