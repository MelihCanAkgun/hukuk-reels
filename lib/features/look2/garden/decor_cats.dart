// Kedi biçimli süsler: yosunlu taş heykel (16×23) ve kardan kedi (18×18).

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'things_kit.dart';

const _statue = {
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  'm': Tone.leaf3,
  'M': Tone.leaf2,
};

/// Yazıtlı kaide, üç yönde aynı.
const _plinth = [
  '.44444444444444.',
  '.43333333333321.',
  '.43331111113321.',
  '.22222222222211.',
];

Piece catStatuePiece(int dir, GardenSeason s) {
  final a = Art(16, 23)
    ..sprite(
        0,
        1,
        switch (dir) {
          // Profil, sağa bakar.
          1 => const [
              '........4...3...',
              '........43.332..',
              '........433332..',
              '........4333332.',
              '........43313321',
              '.........4333321',
              '........433332..',
              '.......433332...',
              '......4333332...',
              '.....43333332...',
              '....433333332...',
              '...4333333332...',
              '...4332223332...',
              '..433333323332..',
              '..433333323332..',
              '.4433333323332..',
              '.2113333323332..',
              '..22111444444...',
            ],
          // Sırt: omurga çizgisi ve sağda kıvrılan kuyruk.
          2 => const [
              '...4........3...',
              '...43......332..',
              '...4333333332...',
              '...4333333332...',
              '...4333333332...',
              '...4333333332...',
              '....43333332....',
              '.....432232.....',
              '....43333332....',
              '...4333333332...',
              '..433333233332..',
              '..433333233332..',
              '..433333233332..',
              '..433333333332..',
              '..433333333443..',
              '..433333311432..',
              '...43311144332..',
              '....444443322...',
            ],
          _ => const [
              '...4........3...',
              '...43......332..',
              '...4333333332...',
              '...4333333332...',
              '...4333333332...',
              '...4113331132...',
              '....43311332....',
              '.....433332.....',
              '....43333332....',
              '...4333333332...',
              '..433323323332..',
              '..433313313332..',
              '..433313313332..',
              '..432313313232..',
              '..432313313232..',
              '..443414414342..',
              '..443414414312..',
              '...1111111111...',
            ],
        },
        _statue)
    ..sprite(0, 19, _plinth, _statue)
    // Yosun: omuzda, kaidenin köşesinde.
    ..sprite(dir == 1 ? 8 : 3, 10, const ['mm.', 'Mm.', '.M.'], _statue)
    ..sprite(11, 20, const ['mm', 'MM'], _statue);
  switch (s) {
    case GardenSeason.winter:
      frost(a, 1, 14, thin: true);
      drift(a, 1, 19, '12221');
      drift(a, 11, 19, '1221');
    case GardenSeason.autumn:
      leaf(a, 0, 19, red: true);
      leaf(a, 11, 21);
    case GardenSeason.spring:
      bloom(a, 0, 20);
      bloom(a, 13, 20, pink: true);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: 8);
}

const _snow = {
  'W': Tone.cream,
  'w': Tone.stone4,
  'u': Tone.water3,
  'k': Tone.ink,
  'n': Tone.bloom1,
  't': Tone.wood2,
  'r': Tone.roof3,
  'R': Tone.roof2,
  'g': Tone.stone1,
};

Piece snowCatPiece(int dir, GardenSeason s) {
  final a = Art(18, 18)
    ..sprite(
        0,
        1,
        switch (dir) {
          1 => const [
              '......W.....W.....',
              '......WW...WW.....',
              '.....WWWWWWWW.....',
              '....WWWWWWWWWw....',
              '....WWWWWWWkWww...',
              '....WWWWWWWWWWnt..',
              '....wWWWWWWWWwtt..',
              '.....wwWWWWwww....',
              '.....rrrrrrrrr....',
              '......rrrrrrR.....',
              '.....WWWWWrrWWw...',
              '....WWWWWWrrWWWw..',
              '.WW.WWWWWWWrRWWwu.',
              '.WWWWWWWWWWWWWWwu.',
              '..WWwWWWWWWWWWwwu.',
              '...wwwWWWWWWWwwu..',
              '......uuuuuuuu....',
            ],
          2 => const [
              '....W.......W.....',
              '....WW.....WW.....',
              '....WWWWWWWWw.....',
              '...WWWWWWWWWWw....',
              '..WWWWWWWWWWWWw...',
              '..WWWWWWWWWWWWw...',
              '..wWWWWWWWWWWww...',
              '...wwWWWWWWwww....',
              '....rrrrrrrrR.....',
              '....rrrrrrrRR.....',
              '...WWWWWWWWWWww...',
              '..WWWWWWwWWWWWww..',
              '.WWWWWWwWWwWWWWwu.',
              '.WWWWWWWwwWWWWWwu.',
              '.wWWWWWWWWWWWWwwu.',
              '..wwWWWWWWWWWwwu..',
              '....uuuuuuuuuu....',
            ],
          _ => const [
              '....W.......W.....',
              '....WW.....WW.....',
              '....WWWWWWWWw.....',
              '...WWWWWWWWWWw....',
              '..WWkWWWWWWkWWw...',
              '.tWWWWWnnWWWWWwt..',
              '..tWWwWWWWwWWwt...',
              '...wwWWwwWWwww....',
              '....rrrrrrrrrR....',
              '....rrrrrrrrRR....',
              '...WWWWWWWWrrWw...',
              '..WWWWWWgWWrrWWw..',
              '.WWWWWWWWWWrRWWWu.',
              '.WWWWWWgWWWWWWWwu.',
              '.wWWWWWWWWWWWWwwu.',
              '..wwWWWWWWWWWwwu..',
              '....uuuuuuuuuu....',
            ],
        },
        _snow);
  switch (s) {
    case GardenSeason.winter:
      drift(a, 0, 17, '12321');
      drift(a, 13, 17, '2321');
    case GardenSeason.autumn:
      leaf(a, 0, 16, red: true);
      leaf(a, 14, 16);
    case GardenSeason.spring:
      bloom(a, 14, 15);
    case GardenSeason.summer:
      break;
  }
  return Piece(a, ax: dir == 1 ? 10 : 9);
}
