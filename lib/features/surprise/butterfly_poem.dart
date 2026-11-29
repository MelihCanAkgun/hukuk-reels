/// Kelebek sürprizi şiiri için veri modeli.
class Poem {
  const Poem({required this.title, required this.stanzas});

  /// Şiirin başlığı.
  final String title;

  /// Kıta listesi; her kıta satırlardan oluşur.
  final List<List<String>> stanzas;

  /// Tüm satırlar sırayla (kıtalar düzleştirilmiş).
  List<String> get lines => [
        for (final stanza in stanzas) ...stanza,
      ];
}

/// Kelebek sürprizinde daktilo efektiyle gösterilen şiir.
const Poem kButterflyPoem = Poem(
  title: 'BİR VEDA BİN ÖMÜR',
  stanzas: [
    [
      'Vedalar çok zor oluyor,',
      'Tüm veda saydıklarım seninle olanlar.',
      'Elin elimden çekilince bir mevsim kuruyor,',
      'Ardından sararıp dökülüyor bütün zamanlar.',
    ],
    [
      'Sen gidince sesin perdelerde uyuyor,',
      'Geride bir ben kalıyorum, bir de gemisiz limanlar.',
      'Kokun yastığımda hâlâ seni soruyor,',
      'Sensiz, kalabalığında bile ıssız bütün meydanlar.',
    ],
    [
      'Bir bakışınla içimde kurumuş bir nehir doluyor,',
      'Senden önce bilmezdim, bir kalbe sığarmış tufanlar.',
      'Adın dilimde bir dua gibi büyüyor,',
      'Dokunuşun yıllardır aradığım dermanlar.',
    ],
    [
      'Her vedayı tespih tanesi gibi kalbim tutuyor,',
      'Çekip duruyorum, bitmiyor sensiz geçen anlar.',
      'Çünkü her gidişinde bir yanım da yola koyuluyor,',
      'Sen gidince benden de gidiyor, beni ben yapanlar.',
    ],
  ],
);
