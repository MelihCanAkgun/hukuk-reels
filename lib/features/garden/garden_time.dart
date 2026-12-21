import 'package:flutter/painting.dart';

enum GardenSeason { winter, spring, summer, autumn }

enum GardenPhase { night, dawn, day, dusk }

/// Cihaz saatine göre mevsim ve gün evresi (Türkiye: cihaz saati yereldir).
class GardenTime {
  const GardenTime(this.season, this.phase, this.christmas, this.sky);

  /// [season] verilirse takvim yerine o mevsim (bahçe ayarı).
  factory GardenTime.at(DateTime t, {GardenSeason? season}) {
    final m = t.month;
    season ??= m == 12 || m <= 2
        ? GardenSeason.winter
        : m <= 5
            ? GardenSeason.spring
            : m <= 8
                ? GardenSeason.summer
                : GardenSeason.autumn;
    final h = t.hour + t.minute / 60;
    final phase = h < 5.5 || h >= 20.5
        ? GardenPhase.night
        : h < 7.5
            ? GardenPhase.dawn
            : h < 17.5
                ? GardenPhase.day
                : GardenPhase.dusk;
    // Güneş 6→20.5, ay 20.5→5.5 arasında yay çizer (yarım saatlik adım:
    // sahne en fazla yarım saatte bir yeniden çizilir).
    final step = (h * 2).floor() / 2;
    final sky = phase == GardenPhase.night
        ? (((step - 20.5) % 24 + 24) % 24 / 9).clamp(0.0, 1.0)
        : ((step - 6) / 14.5).clamp(0.0, 1.0);
    return GardenTime(
        season,
        phase,
        season == GardenSeason.winter && (m == 12 || (m == 1 && t.day <= 6)),
        sky.toDouble());
  }

  final GardenSeason season;
  final GardenPhase phase;

  /// Aralık ve 6 Ocak'a kadar: süslü çam, çelenkler, ampul dizileri.
  final bool christmas;

  /// Güneşin (gece ayın) yay üzerindeki yeri, 0..1.
  final double sky;

  bool get night => phase == GardenPhase.night;

  /// Akşam ve gece: lambalar ve pencereler yanar.
  bool get dark => night || phase == GardenPhase.dusk;
  bool get winter => season == GardenSeason.winter;

  /// Gün evresine göre renk (gece ay ışığı mavisi, akşam mor).
  Color shade(Color c) => _mix(c, 1);

  /// Yarım gölge: ön plandaki hediyeler, tabelalar ve kedi lamba ışığında
  /// gibi okunur kalır.
  Color soft(Color c) => _mix(c, .5);

  Color _mix(Color c, double k) => switch (phase) {
        GardenPhase.day => c,
        GardenPhase.dawn => Color.lerp(c, const Color(0xFF7A6A9E), .14 * k)!,
        GardenPhase.dusk => Color.lerp(c, const Color(0xFF5A4078), .26 * k)!,
        GardenPhase.night => Color.lerp(c, const Color(0xFF1E2452), .42 * k)!,
      };

  @override
  bool operator ==(Object other) =>
      other is GardenTime &&
      other.season == season &&
      other.phase == phase &&
      other.christmas == christmas &&
      other.sky == sky;

  @override
  int get hashCode => Object.hash(season, phase, christmas, sky);
}
