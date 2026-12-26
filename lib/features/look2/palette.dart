// Tonun ekrandaki rengi: mevsim (yalnız bitki ve zeminde) ve gün evresi.

import 'dart:typed_data';

import '../garden/garden_time.dart';
import 'kit.dart';

/// Yalnız bitki ve zemin piksellerine uygulanan renkler.
const Map<GardenSeason, Map<Tone, int>> kSeasonTones = {
  GardenSeason.spring: {
    Tone.grass0: 0xFF33564A,
    Tone.grass1: 0xFF4A7A4B,
    Tone.grass2: 0xFF6E9F4E,
    Tone.grass3: 0xFF93BC5C,
    Tone.grass4: 0xFFBBD574,
    Tone.leaf1: 0xFF35624A,
    Tone.leaf2: 0xFF558A4C,
    Tone.leaf3: 0xFF82AF55,
    Tone.leaf4: 0xFFB4D16E,
    Tone.roof3: 0xFFF6CBC4,
    Tone.roof4: 0xFFFBF3DF,
  },
  GardenSeason.summer: {},
  GardenSeason.autumn: {
    Tone.grass0: 0xFF4A4636,
    Tone.grass1: 0xFF6B6440,
    Tone.grass2: 0xFF8B8248,
    Tone.grass3: 0xFFAB9C56,
    Tone.grass4: 0xFFC9B56A,
    Tone.leaf0: 0xFF4A2433,
    Tone.leaf1: 0xFF7A3A35,
    Tone.leaf2: 0xFFA9572F,
    Tone.leaf3: 0xFFCF8038,
    Tone.leaf4: 0xFFE8B25A,
    Tone.bloom1: 0xFF9C4650,
    Tone.bloom2: 0xFFC0645A,
  },
  GardenSeason.winter: {
    Tone.grass0: 0xFF5F7690,
    Tone.grass1: 0xFF8AA0B4,
    Tone.grass2: 0xFFB9CAD6,
    Tone.grass3: 0xFFDCE6EA,
    Tone.grass4: 0xFFF1F5F3,
    Tone.earth0: 0xFF594A4B,
    Tone.earth1: 0xFF7D6962,
    Tone.earth2: 0xFFA59187,
    Tone.earth3: 0xFFC9BCB0,
    Tone.earth4: 0xFFDFD6CB,
    Tone.leaf0: 0xFF22343F,
    Tone.leaf1: 0xFF34505A,
    Tone.leaf2: 0xFF4F6F72,
    Tone.leaf3: 0xFF86A3A5,
    Tone.leaf4: 0xFFD3E0E2,
    Tone.bloom1: 0xFFB9CAD6,
    Tone.bloom2: 0xFFDCE6EA,
    Tone.bloom3: 0xFFF1F5F3,
  },
};

/// Hücre numarasındaki bu bit, pikselin mevsimle değiştiğini söyler.
const int kWildBit = 64;

int _channel(double v) => (v * 255).round().clamp(0, 255);

/// [argb] renginin [phase] ışığındaki hâli; [k] 1 tam, .5 yarım (kişiler ve
/// hayvanlar karanlıkta da okunsun).
int phaseColor(int argb, GardenPhase phase, [double k = 1]) {
  if (phase == GardenPhase.day) return argb;
  final r = (argb >> 16 & 255) / 255, g = (argb >> 8 & 255) / 255;
  final b = (argb & 255) / 255, l = .3 * r + .59 * g + .11 * b;
  // Doygunluk, kanal çarpanları, kanal ekleri.
  final (sat, (mr, mg, mb), (ar, ag, ab)) = switch (phase) {
    GardenPhase.night => (.72, (.50, .58, .78), (.02, .03, .07)),
    GardenPhase.dusk => (.88, (.90, .72, .74), (.05, .02, .07)),
    _ => (.86, (.92, .88, .94), (.05, .03, .04)),
  };
  double one(double v, double m, double a) {
    final to = (v * sat + l * (1 - sat)) * m + a;
    return v + (to - v) * k;
  }

  return 0xFF000000 |
      _channel(one(r, mr, ar)) << 16 |
      _channel(one(g, mg, ag)) << 8 |
      _channel(one(b, mb, ab));
}

final _tables = <(GardenSeason, GardenPhase, bool), Uint32List>{};

/// Hücre numarasından renge: [Tone.index], bitkide `| kWildBit`.
Uint32List toneTable(GardenTime t, {bool soft = false}) =>
    _tables[(t.season, t.phase, soft)] ??= () {
      final out = Uint32List(kWildBit * 2);
      for (final tone in Tone.values) {
        for (final wild in const [false, true]) {
          final base =
              (wild ? kSeasonTones[t.season]![tone] : null) ?? tone.argb;
          final c = tone == Tone.glow0 || tone == Tone.glow1
              ? base
              : phaseColor(base, t.phase, soft ? .5 : 1);
          out[tone.index | (wild ? kWildBit : 0)] =
              0xFF000000 | (c & 255) << 16 | (c & 0xFF00) | (c >> 16 & 255);
        }
      }
      return out;
    }();
