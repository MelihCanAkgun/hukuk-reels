import 'dart:math' as math;

/// Silly Yumak kuralları: halka üretimi, puanlama ve zorluk eğrisi.
///
/// Flutter'a bağlı değildir; oyun ekranı da testler de buradan okur.
/// Birimler "sanat pikseli"dir (oyun ~150 piksel genişlikte bir tuvale
/// çizilip büyütülür). Açılar radyandır; 0 = kameraya bakan ön taraf.

/// Bir halkadaki dilim sayısı (30°'lik dilimler).
const int kYumakSectors = 12;
const double kYumakSectorAngle = 2 * math.pi / kYumakSectors;

/// Her aşama bu kadar halkadır; aşama değişince renk teması değişir.
const int kYumakRingsPerStage = 10;

/// Art arda bu kadar halka sekmeden geçilince yumak alev alır.
const int kYumakFireCombo = 3;

/// Dilim türleri.
enum YumakCell {
  /// Üstünde sekilir.
  felt,

  /// Boşluk: içinden düşülür.
  gap,

  /// Salatalık dilimi: değilirse oyun biter (alevliyken kırılır).
  cucumber,
}

/// Kuledeki bir halka (kat).
class YumakRing {
  YumakRing(this.index, this.cells,
      {this.spinAmp = 0, this.spinSpeed = 0, this.spinPhase = 0});

  /// 0 = en üst halka; aşağı indikçe artar.
  final int index;

  /// Kule çerçevesindeki dilimler (dilim i: [i·30°, (i+1)·30°)).
  final List<YumakCell> cells;

  /// Halkanın kendi salınımı (kuleye göre ileri geri döner); 0 = sabit.
  final double spinAmp, spinSpeed, spinPhase;

  /// Yumak bu halkayı geçti (boşluktan ya da kırarak).
  bool passed = false;

  /// Alevli yumak kırdı; [breakT] parçaların uçuşma süresi.
  bool broken = false;
  double breakT = 0;

  /// Yumak bu halkada salatalığa değdi (ölüm işareti / ikinci şans).
  bool squashed = false;

  int get stage => index ~/ kYumakRingsPerStage;

  /// [t] anındaki salınım açısı.
  double offsetAt(double t) =>
      spinAmp == 0 ? 0 : spinAmp * math.sin(spinPhase + t * spinSpeed);

  /// Kule [rot] kadar dönmüşken [t] anında öndeki (yumağın altındaki) dilim.
  int frontSector(double rot, double t) => sectorAt(-(rot + offsetAt(t)));

  YumakCell frontCell(double rot, double t) => cells[frontSector(rot, t)];

  /// Halka çerçevesinde [angle] açısının düştüğü dilim.
  static int sectorAt(double angle) {
    final a = angle % (2 * math.pi);
    return (a / kYumakSectorAngle).floor() % kYumakSectors;
  }

  /// İkinci şans: salatalıklar keçeye döner (halka güvenli olur).
  void defuse() {
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] == YumakCell.cucumber) cells[i] = YumakCell.felt;
    }
  }
}

/// Geçilen halkanın puanı: aşama arttıkça taban puan artar, kombo (sekmeden
/// art arda geçilen halka sayısı, 1'den) çarpan olur.
int yumakPoints(int combo, int stage) => (1 + stage) * math.max(1, combo);

/// [n]. halkanın boşluk genişliği (dilim). İlerledikçe kademeli daralır:
/// ilk 15 halka hep 3 dilim; 15–60 arası 3 dilimin olasılığı %100'den %30'a
/// iner (gerisi 2); 60–120 hep 2; 120'den sonra tek dilimlik dar boşluk
/// yavaşça belirir (en çok %35). [roll] 0..1 arası rastgele sayıdır.
/// Boşluğun üstteki boşlukla hizalanma olasılığı (kombo zincirleri).
/// Başta yüksek, derinde biraz düşer ama hep cömert kalır.
double yumakAlignChance(int n) => n < 40 ? 0.5 : (n < 120 ? 0.42 : 0.35);

int yumakGapWidth(int n, double roll) {
  if (n < 15) return 3;
  if (n < 60) return roll < 1 - 0.7 * (n - 15) / 45 ? 3 : 2;
  if (n < 120) return 2;
  return roll < math.min(0.35, (n - 120) / 400) ? 1 : 2;
}

/// Halka üreticisi: aynı tohum aynı kuleyi üretir. Halkalar sırayla
/// istenmelidir (her halka bir öncekinin boşluğuna bakar).
class YumakLevel {
  YumakLevel([int? seed]) : _rng = math.Random(seed);

  final math.Random _rng;
  final List<YumakRing> _rings = [];

  YumakRing ring(int index) {
    while (_rings.length <= index) {
      _rings.add(_make(_rings.length));
    }
    return _rings[index];
  }

  /// Bellekte tutulan en eski halkaları bırakmaz; kule sonsuz ama halka
  /// nesnesi küçük (12 öğe). 10 000 halka ≈ birkaç yüz KB: sorun değil.
  int get generated => _rings.length;

  YumakRing _make(int n) {
    final cells = List.filled(kYumakSectors, YumakCell.felt);
    if (n == 0) {
      // Başlangıç halkası: güvenli, öndeki dilimin hemen yanında geniş boşluk.
      for (final i in [2, 3, 4]) {
        cells[i] = YumakCell.gap;
      }
      return YumakRing(0, cells);
    }
    final prev = _rings[n - 1];

    final gapW = yumakGapWidth(n, _rng.nextDouble());
    // Kombo fırsatı: boşluk sık sık bir üstteki halkanın boşluğuyla hizalanır,
    // böylece yumak tek düşüşte birkaç halka geçebilir. Salınan halkalarda
    // hizalama anlamsız (boşluk kayar), orada rastgele.
    var gapStart = _rng.nextInt(kYumakSectors);
    final prevGap = prev.cells.indexOf(YumakCell.gap);
    if (prevGap >= 0 &&
        prev.spinAmp == 0 &&
        _rng.nextDouble() < yumakAlignChance(n)) {
      gapStart = (prevGap + _rng.nextInt(2)) % kYumakSectors;
    }
    for (var i = 0; i < gapW; i++) {
      cells[(gapStart + i) % kYumakSectors] = YumakCell.gap;
    }
    // Derinde bazen ikinci bir boşluk (seçenek artar, kombo kolaylaşır).
    if (n >= 12 && _rng.nextDouble() < 0.3) {
      final at = (gapStart + 5 + _rng.nextInt(3)) % kYumakSectors;
      cells[at] = YumakCell.gap;
    }

    // Salınım: 25. halkadan sonra artan olasılıkla.
    var spinAmp = 0.0, spinSpeed = 0.0, spinPhase = 0.0;
    if (n >= 25 && _rng.nextDouble() < math.min(0.45, 0.15 + (n - 25) / 150)) {
      spinAmp = 0.35 + _rng.nextDouble() * 0.45;
      spinSpeed = 1.1 + _rng.nextDouble() * 0.9;
      spinPhase = _rng.nextDouble() * math.pi * 2;
    }

    // Salatalıklar: 3. halkadan sonra, derinleştikçe çoğalır (en çok 5).
    var cucumbers = n < 3 ? 0 : math.min(5, 1 + (n - 3) ~/ 9);
    if (cucumbers > 0 && _rng.nextDouble() < 0.35) cucumbers--;
    if (spinAmp > 0) cucumbers = math.max(0, cucumbers - 1);

    // Adalet: önceki halkanın boşluğunun altına (ve iki komşusuna)
    // salatalık konmaz; düşen yumak dönmeye fırsat bulmadan ölmesin. Halkalar
    // salınıyorsa boşluğun düşebileceği alan salınım payı kadar genişler.
    final margin = 1 + ((prev.spinAmp + spinAmp) / kYumakSectorAngle).ceil();
    final forbidden = <int>{};
    for (var i = 0; i < kYumakSectors; i++) {
      if (prev.cells[i] != YumakCell.gap) continue;
      for (var d = -margin; d <= margin; d++) {
        forbidden.add((i + d) % kYumakSectors);
      }
    }

    // Salatalıklar küme küme (1–2 dilim) dizilir: göz yormayan düzen.
    var tries = 0;
    while (cucumbers > 0 && tries++ < 40) {
      final at = _rng.nextInt(kYumakSectors);
      final len = math.min(cucumbers, _rng.nextDouble() < 0.5 ? 1 : 2);
      var ok = true;
      for (var i = 0; i < len; i++) {
        final s = (at + i) % kYumakSectors;
        if (cells[s] != YumakCell.felt || forbidden.contains(s)) ok = false;
      }
      if (!ok) continue;
      for (var i = 0; i < len; i++) {
        cells[(at + i) % kYumakSectors] = YumakCell.cucumber;
      }
      cucumbers -= len;
    }

    // Her halkada en az 3 güvenli keçe dilimi kalsın.
    var felt = cells.where((c) => c == YumakCell.felt).length;
    for (var i = 0; felt < 3 && i < kYumakSectors; i++) {
      if (cells[i] == YumakCell.cucumber) {
        cells[i] = YumakCell.felt;
        felt++;
      }
    }
    return YumakRing(n, cells,
        spinAmp: spinAmp, spinSpeed: spinSpeed, spinPhase: spinPhase);
  }
}

/// Aşamanın renk teması (her 10 halkada bir sırayla).
class YumakTheme {
  const YumakTheme(this.name, this.felt, this.feltLight, this.feltSide,
      this.feltDark, this.skyTop, this.skyBottom, this.speck);
  final String name;
  final int felt, feltLight, feltSide, feltDark;
  final int skyTop, skyBottom, speck;
}

const List<YumakTheme> kYumakThemes = [
  YumakTheme('Lila', 0xFFB9A2F0, 0xFFDCCFFF, 0xFF7E62C9, 0xFF42307A, 0xFF25183F,
      0xFF110B21, 0xFF4E3C86),
  // Tehlike dilimleri kırmızı: kırmızıya yakın (pembe) tema yok.
  YumakTheme('Nane', 0xFF8FD9B6, 0xFFC4F2DC, 0xFF4E9E7C, 0xFF24553F, 0xFF12302A,
      0xFF07140F, 0xFF2E5E4E),
  YumakTheme('Gök', 0xFF8CC4F2, 0xFFC6E4FF, 0xFF4F86C2, 0xFF233F6E, 0xFF13223F,
      0xFF09111F, 0xFF2C4878),
  YumakTheme('Şeftali', 0xFFF7B98A, 0xFFFFDDB8, 0xFFC9774E, 0xFF74391F,
      0xFF3A1F17, 0xFF1B0D09, 0xFF6A3B28),
  YumakTheme('Krem', 0xFFF1DDB6, 0xFFFFF3DA, 0xFFC29E6A, 0xFF6E5030, 0xFF2E1B26,
      0xFF150B12, 0xFF5A3A46),
];

YumakTheme yumakTheme(int stage) => kYumakThemes[stage % kYumakThemes.length];
