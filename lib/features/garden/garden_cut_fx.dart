import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show Canvas, Color, FilterQuality, Paint, Rect;

import 'garden_time.dart';
import 'garden_wood.dart';

/// Kesme ve temizleme canlandırması: balta, kazma ve elle koparma.
///
/// Dünya koordinatında çalışır, ekranı ve sunucuyu bilmez. Ekran [start]
/// der, her karede [update] çağırır ve [uids] içindekileri [depthOf]
/// sırasıyla [paint] ile çizer. Canlandırma sürerken eşyanın kendi resmi
/// [hides] ile gizlenir.
///
/// Kare başına nesne üretilmez: parçacıklar, damgalar ve dikdörtgenler
/// baştan ayrılır, yer değiştirme `translate` ile yapılır. Devrilen ağacın
/// açılı kareleri vuruşlar sürerken bir kez, piksel ızgarasına oturtularak
/// pişirilir; bu yüzden ağaç devrilirken bulanıklaşmaz.
class GardenCutFx {
  GardenCutFx({Random? rng}) : _rng = rng ?? Random();

  static const int maxActive = 8;

  final Random _rng;

  /// Hareket azaltılmış: tek toz bulutu, hemen biter.
  bool reduced = false;

  final List<_Cut> _slots = [for (var i = 0; i < maxActive; i++) _Cut()];
  final List<String> _uids = [];
  late final UnmodifiableListView<String> _view = UnmodifiableListView(_uids);

  /// [uid] eşyasını kesmeye başlar. [sprite] eşyanın o anki resmidir
  /// ([left], [top] sol üst köşesi); çağıran onu istediği an bırakabilir,
  /// burada kopyası tutulur. [onHit] her vuruşta (0'dan), [onDone] bitince
  /// bir kez çağrılır; [cancel] edilirse [onDone] çağrılmaz.
  ///
  /// Yer kalmadıysa en eski canlandırma hemen tamamlanır.
  void start(
    String uid,
    CutTool tool,
    ui.Image sprite, {
    required double left,
    required double top,
    required double footX,
    required double footY,
    int wood = 0,
    required GardenTime time,
    void Function(int hit)? onHit,
    VoidCallback? onDone,
  }) {
    if (_uids.contains(uid)) return;
    if (_uids.length >= maxActive) _finish(_slot(_uids.first)!);
    final s = _slots.firstWhere((s) => s.uid == null);
    final mode = reduced
        ? _Mode.puff
        : switch (tool) {
            CutTool.axe => fells(tool, sprite) ? _Mode.tree : _Mode.chop,
            CutTool.pick => _Mode.pick,
            CutTool.hand => _Mode.hand,
          };
    s.begin(uid, mode, sprite, left, top, footX, footY, wood, time, onHit,
        onDone, _rng);
    _uids.add(uid);
  }

  /// Bundan yüksek resimler ağaçtır, devrilir.
  static const _treeMin = 26;

  /// Bu resim baltayla devrilir mi (kütük ve dal yalnız parçalanır)?
  bool fells(CutTool tool, ui.Image sprite) =>
      !reduced && tool == CutTool.axe && sprite.height >= _treeMin;

  bool get active => _uids.isNotEmpty;

  /// Sürerken eşyanın kendi çizimi gizlenir.
  bool hides(String uid) => _slot(uid) != null;

  /// Sunucu reddetti: iz bırakmadan durur, eşya eski hâline döner.
  void cancel(String uid) {
    final s = _slot(uid);
    if (s == null) return;
    _uids.remove(uid);
    s.end();
  }

  void dispose() {
    _uids.clear();
    for (final s in _slots) {
      s.end();
    }
  }

  void update(double dt) {
    if (_uids.isEmpty) return;
    for (final s in _slots) {
      if (s.uid == null) continue;
      if (s.update(dt)) _finish(s);
    }
  }

  void _finish(_Cut s) {
    final done = s.onDone;
    _uids.remove(s.uid);
    s.end();
    done?.call();
  }

  /// Süren canlandırmalar (canlı görünüm, başlama sırasıyla).
  Iterable<String> get uids => _view;

  /// Derinlik sıralaması için ayak y'si.
  double depthOf(String uid) => _slot(uid)?.footY ?? 0;

  /// Dünya koordinatında çizer.
  void paint(Canvas canvas, String uid) => _slot(uid)?.paint(canvas);

  _Cut? _slot(String uid) {
    for (final s in _slots) {
      if (s.uid == uid) return s;
    }
    return null;
  }
}

typedef VoidCallback = void Function();

enum _Mode { tree, chop, pick, hand, puff }

/// Vuruş anları (saniye).
const _hits = {
  _Mode.tree: [.20, .55, .90],
  _Mode.chop: [.18, .50],
  _Mode.pick: [.20, .58],
  _Mode.hand: [.20],
  _Mode.puff: [0.0],
};
const _ends = {
  _Mode.tree: 2.25,
  _Mode.chop: 1.35,
  _Mode.pick: 1.25,
  _Mode.hand: .58,
  _Mode.puff: .26,
};

const double _fall0 = 1.0, _fall1 = 1.46, _logsAt = 1.58;

/// Ağacın yerde kalan kısa kütüğü (satır).
const int _stumpH = 4;

/// Devrilme kareleri: 0° … 90°.
const int _fallFrames = 11;

// Renk tablosundaki yerler.
const _cOut = 0, _cBark = 1, _cBarkLo = 2, _cWood = 3, _cRing = 4;
const _cSteelLo = 5, _cSteel = 6, _cHandle = 7, _cHandleLo = 8;
const _cDustHi = 9, _cDust = 10, _cDustLo = 11, _cSpark = 12, _cSoil = 13;
const _cLeaf = 14; // 14..17
const _cChip = 18; // 18..20
const _cN = 21;

/// Önceden hazırlanmış küçük resim: renk sırası + dikdörtgen.
class _Stamp {
  _Stamp(List<String> rows, {this.ox = 0, this.oy = 0}) {
    for (var y = 0; y < rows.length; y++) {
      final row = rows[y];
      var x = 0;
      while (x < row.length) {
        final ch = row[x];
        var e = x + 1;
        while (e < row.length && row[e] == ch) {
          e++;
        }
        final c = _key[ch];
        if (c != null) {
          rects.add(Rect.fromLTWH(
              (x - ox).toDouble(), (y - oy).toDouble(), (e - x).toDouble(), 1));
          colors.add(c);
        }
        x = e;
      }
    }
  }

  static const _key = {
    'o': _cOut, 'b': _cBark, 'B': _cBarkLo, 'w': _cWood, 'r': _cRing, //
    's': _cSteelLo, 'S': _cSteel, 'H': _cHandle, 'h': _cHandleLo,
    '1': _cDustHi, '2': _cDust, '3': _cDustLo, '*': _cSpark,
  };

  /// Resmin (0, 0) noktasına gelen piksel.
  final int ox, oy;
  final List<Rect> rects = [];
  final List<int> colors = [];

  void paint(Canvas c, List<Color> pal, Paint p) {
    for (var i = 0; i < rects.length; i++) {
      p.color = pal[colors[i]];
      c.drawRect(rects[i], p);
    }
  }
}

final _axeHit = _Stamp([
  '..oo.........',
  '.oSSo........',
  'osSSooooooo..',
  'osSSHHHHHHHo.',
  'osSShhhhhhho.',
  'osSSooooooo..',
  '.oso.........',
  '..o..........',
], oy: 4);
final _axeUp = _Stamp([
  '...ooo...',
  '..oSSSo..',
  '.osSSSHo.',
  'osSSSohHo',
  '.osso.hHo',
  '..oo.ohHo',
  '.....ohHo',
  '.....ohHo',
  '......oo.',
], ox: -4, oy: 11);
final _pickHit = _Stamp([
  '......ooo...',
  '....ooSSSo..',
  '...oSSoooo..',
  '..oSShHo....',
  '.osSohHo....',
  '.oso.ohHo...',
  'oso...ohHo..',
  'oo.....ohHo.',
  '........ohHo',
  '.........oo.',
], oy: 8);
final _logStamp = _Stamp([
  '.ooooooo.',
  'owwobbbbo',
  'owrobBbbo',
  'owwoBBBBo',
  '.ooooooo.',
], ox: 4, oy: 4);

/// Toz bulutunun büyüyüp dağılan kareleri.
final _puffs = [
  _Stamp(['.1.', '122', '.2.'], ox: 1, oy: 1),
  _Stamp(['.112.', '11222', '12223', '.233.'], ox: 2, oy: 2),
  _Stamp([
    '..111..',
    '.111222',
    '1112222',
    '1222223',
    '.222233',
    '..333..',
  ], ox: 3, oy: 3),
  _Stamp([
    '.11..22.',
    '111..222',
    '12.....2',
    '........',
    '22...233',
    '.22..33.',
  ], ox: 4, oy: 3),
  _Stamp(['1.....2', '.......', '.......', '2.....3'], ox: 3, oy: 2),
];
final _sparks = [
  _Stamp(['*'], ox: 0, oy: 0),
  _Stamp(['.*.', '***', '.*.'], ox: 1, oy: 1),
  _Stamp(['..*..', '.....', '*...*', '.....', '..*..'], ox: 2, oy: 2),
];

/// Parçacık boyları.
const _r1 = Rect.fromLTWH(0, 0, 1, 1), _r2h = Rect.fromLTWH(0, 0, 2, 1);
const _r2 = Rect.fromLTWH(0, 0, 2, 2), _r2v = Rect.fromLTWH(0, 0, 1, 2);

enum _P { chip, leaf, puff, log, spark }

/// Tek bir kesim (yeniden kullanılır).
class _Cut {
  static const _cap = 72;

  String? uid;
  double footY = 0;
  VoidCallback? onDone;
  void Function(int)? _onHit;

  _Mode _mode = _Mode.puff;
  ui.Image? _img, _atlas;
  double _left = 0, _top = 0, _footX = 0;
  double _t = 0;
  int _wood = 0, _event = 0, _run = 0;

  /// Ağaç nereye devrilir: 1 sağa, -1 sola. Alet öbür yandadır.
  int _dir = 1;
  late Random _rng;

  final Paint _px = Paint()..isAntiAlias = false;
  final Paint _im = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;
  final List<Color> _pal = List.filled(_cN, const Color(0xFF000000));

  // Resmin parçaları (kaynak ve (0, 0)'a göre hedef).
  Rect _full = Rect.zero, _up = Rect.zero, _low = Rect.zero;
  Rect _lowAt = Rect.zero;

  /// Gövdenin kesik yerindeki sol ve sağ kenarı (resim pikseli).
  int _tx0 = 0, _tx1 = 0;
  Rect _cutTop = Rect.zero, _cutRing = Rect.zero;

  // Devrilme atlası.
  int _fw = 0, _fh = 0, _fpx = 0, _fpy = 0;
  final List<Rect> _frames = List.filled(_fallFrames, Rect.zero);
  Rect _frameAt = Rect.zero;

  // Çatlak (resim içi pikseller) ve ayrılan parçalar.
  final List<Rect> _crack = [];
  int _pieces = 0;
  final List<Rect> _pSrc = List.filled(4, Rect.zero);
  final List<Rect> _pDst = List.filled(4, Rect.zero);
  final Float32List _pp = Float32List(16); // x, y, vx, vy

  // Parçacıklar.
  int _n = 0;
  final List<_P> _k = List.filled(_cap, _P.chip);
  final Float32List _x = Float32List(_cap), _y = Float32List(_cap);
  final Float32List _vx = Float32List(_cap), _vy = Float32List(_cap);
  final Float32List _age = Float32List(_cap), _life = Float32List(_cap);
  final Float32List _floor = Float32List(_cap);
  final Uint8List _col = Uint8List(_cap), _size = Uint8List(_cap);

  void begin(
      String id,
      _Mode mode,
      ui.Image sprite,
      double left,
      double top,
      double footX,
      double foot,
      int wood,
      GardenTime time,
      void Function(int)? hit,
      VoidCallback? done,
      Random rng) {
    uid = id;
    _mode = mode;
    _run++;
    _img = sprite.clone();
    _left = left.roundToDouble();
    _top = top.roundToDouble();
    _footX = footX.roundToDouble();
    footY = foot;
    _wood = wood;
    _onHit = hit;
    onDone = done;
    _rng = rng;
    _t = 0;
    _event = _n = _pieces = 0;
    _dir = rng.nextBool() ? 1 : -1;
    _crack.clear();
    final w = sprite.width, h = sprite.height;
    final wd = w.toDouble(), hd = h.toDouble();
    _full = Rect.fromLTWH(0, 0, wd, hd);
    _up = Rect.fromLTWH(0, 0, wd, hd - _stumpH);
    _low = Rect.fromLTWH(0, hd - _stumpH, wd, _stumpH.toDouble());
    _lowAt = _low;
    final mid = (_footX - _left).round().clamp(3, w - 3);
    _trunk(mid - 3, mid + 3);
    _palette(time);
    if (mode == _Mode.tree || mode == _Mode.pick || mode == _Mode.chop) {
      _readPixels(_run);
    }
  }

  void end() {
    uid = null;
    _onHit = null;
    onDone = null;
    _run++;
    _img?.dispose();
    _atlas?.dispose();
    _img = _atlas = null;
    _n = _pieces = 0;
  }

  void _palette(GardenTime t) {
    void set(int i, int argb) => _pal[i] = t.shade(Color(argb));
    set(_cOut, 0xFF3A2218);
    set(_cBark, 0xFF9A6238);
    set(_cBarkLo, 0xFF74452A);
    set(_cWood, 0xFFF0CB8C);
    set(_cRing, 0xFFC98F52);
    set(_cSteelLo, 0xFF8FA0B4);
    set(_cSteel, 0xFFD8E3EC);
    set(_cHandle, 0xFFC98A4A);
    set(_cHandleLo, 0xFF96602F);
    set(_cSoil, 0xFF7A4E30);
    set(_cSpark, 0xFFFFF2B0);
    final snow = t.season == GardenSeason.winter;
    set(_cDustHi, snow ? 0xFFFFFFFF : 0xFFF4E6C8);
    set(_cDust, snow ? 0xFFE4EEF8 : 0xFFDDC59A);
    set(_cDustLo, snow ? 0xFFB9CCE2 : 0xFFB6976B);
    final leaf = switch (t.season) {
      GardenSeason.winter => const [
          0xFFFFFFFF, 0xFFE4EEF8, 0xFFC4D6EA, 0xFF7A5638 //
        ],
      GardenSeason.spring => const [
          0xFF9BE05A, 0xFF6CC544, 0xFF4AA23A, 0xFFC4F07E //
        ],
      GardenSeason.summer => const [
          0xFF6CB84C, 0xFF479A3E, 0xFF2F7A36, 0xFF8CCB5C //
        ],
      GardenSeason.autumn => const [
          0xFFF0A63A, 0xFFDD7A28, 0xFFB4481E, 0xFFFFCF4A //
        ],
    };
    for (var i = 0; i < 4; i++) {
      set(_cLeaf + i, leaf[i]);
    }
    if (_mode == _Mode.pick) {
      set(_cChip, 0xFFB9BEC6);
      set(_cChip + 1, 0xFF8D94A0);
      set(_cChip + 2, 0xFF646B78);
    } else {
      set(_cChip, 0xFFF0CB8C);
      set(_cChip + 1, 0xFFD9A561);
      set(_cChip + 2, 0xFF9A6238);
    }
  }

  void _trunk(int x0, int x1) {
    _tx0 = x0;
    _tx1 = x1;
    final y = _full.height - _stumpH;
    _cutTop = Rect.fromLTRB(x0 + 1.0, y, x1 - 1.0, y + 1);
    final m = (x0 + x1) ~/ 2;
    _cutRing = Rect.fromLTWH(m - 1.0, y, 2, 1);
  }

  /// Resmin piksellerini bir kez okur: gövde kalınlığı, yaprak ve taş
  /// renkleri, çatlağın yolu ve devrilme kareleri buradan çıkar. Yetişmezse
  /// ağaç özgün resmi döndürülerek devrilir.
  Future<void> _readPixels(int run) async {
    final img = _img!;
    final w = img.width, h = img.height;
    final data = await img.toByteData();
    if (data == null || run != _run) return;
    final src = data.buffer.asUint32List(data.offsetInBytes, w * h);
    bool solid(int x, int y) =>
        x >= 0 && y >= 0 && x < w && y < h && (src[y * w + x] >> 24) > 127;
    Color at(int x, int y) {
      final v = src[y * w + x];
      return Color.fromARGB(255, v & 255, (v >> 8) & 255, (v >> 16) & 255);
    }

    // Dış hat dışındaki piksellerden örnek renkler.
    void sample(int first, int count, int y0, int y1) {
      var got = 0;
      for (var i = 0; i < 90 && got < count; i++) {
        final x = _rng.nextInt(w), y = y0 + _rng.nextInt(max(1, y1 - y0));
        if (!solid(x, y)) continue;
        final c = at(x, y);
        if (c.computeLuminance() < .05) continue;
        _pal[first + got++] = c;
      }
    }

    if (_mode == _Mode.pick) {
      sample(_cChip, 3, 0, h);
      var x = w ~/ 2, turn = 1;
      for (var y = 0; y < h - 1; y++) {
        if (solid(x, y) && solid(x, y - 1)) {
          _crack.add(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1));
          if (y == h ~/ 2) {
            _crack.add(Rect.fromLTWH(x + 1.0, y.toDouble(), 2, 1));
          }
        }
        if (y.isOdd) turn = -turn;
        x += turn;
      }
      return;
    }
    sample(_cLeaf, 4, 0, (h * .55).round());
    if (_mode != _Mode.tree) return;

    final cy = h - _stumpH, mid = (_footX - _left).round().clamp(1, w - 2);
    var x0 = mid, x1 = mid;
    while (solid(x0 - 1, cy)) {
      x0--;
    }
    while (solid(x1, cy)) {
      x1++;
    }
    if (x1 - x0 >= 3) _trunk(x0, x1);

    // Devrilme atlası: dayanak kesik yerinin ortası.
    final half = max(mid, w - mid) + 2, long = cy + 2;
    _fw = long + half;
    _fh = long + half;
    _fpx = _dir > 0 ? half : long;
    _fpy = long;
    final out = Uint32List(_fw * _fh * _fallFrames);
    for (var f = 0; f < _fallFrames; f++) {
      final a = _dir * pi / 2 * f / (_fallFrames - 1);
      final ca = cos(a), sa = sin(a), base = f * _fw * _fh;
      for (var y = 0; y < _fh; y++) {
        final dy = y + .5 - _fpy;
        for (var x = 0; x < _fw; x++) {
          final dx = x + .5 - _fpx;
          final sx = (dx * ca + dy * sa + mid).floor();
          final sy = (-dx * sa + dy * ca + cy).floor();
          if (sx < 0 || sy < 0 || sx >= w || sy >= cy) continue;
          out[base + y * _fw + x] = src[sy * w + sx];
        }
      }
      _frames[f] = Rect.fromLTWH(
          0, (f * _fh).toDouble(), _fw.toDouble(), _fh.toDouble());
    }
    _frameAt = Rect.fromLTWH(
        -_fpx.toDouble(), -_fpy.toDouble(), _fw.toDouble(), _fh.toDouble());
    ui.decodeImageFromPixels(out.buffer.asUint8List(), _fw, _fh * _fallFrames,
        ui.PixelFormat.rgba8888, (atlas) {
      if (run == _run) {
        _atlas = atlas;
      } else {
        atlas.dispose();
      }
    });
  }

  // ── Olaylar ──

  double _r(double a, double b) => a + (b - a) * _rng.nextDouble();

  void _add(_P k, double x, double y, double vx, double vy, double life,
      {int color = 0, int size = 0, double? floor}) {
    if (_n >= _cap) return;
    final i = _n++;
    _k[i] = k;
    _x[i] = x;
    _y[i] = y;
    _vx[i] = vx;
    _vy[i] = vy;
    _life[i] = life;
    _age[i] = 0;
    _col[i] = color;
    _size[i] = size;
    _floor[i] = floor ?? footY + _r(-1, 3);
  }

  void _chips(double x, double y, int n, double dir, {int color = _cChip}) {
    for (var i = 0; i < n; i++) {
      _add(
          _P.chip, x, y, dir * _r(8, 34) + _r(-6, 6), -_r(18, 48), _r(.45, .75),
          color: color == _cChip ? _cChip + _rng.nextInt(3) : color,
          size: _rng.nextInt(4));
    }
  }

  void _leaves(double x0, double x1, double y0, double y1, int n,
      {double burst = 0}) {
    for (var i = 0; i < n; i++) {
      _add(_P.leaf, _r(x0, x1), _r(y0, y1), _r(-6, 6) + _r(-burst, burst),
          _r(4, 12) - burst * _r(.4, 1.2), _r(.6, 1.1),
          color: _cLeaf + _rng.nextInt(4), size: _rng.nextInt(3));
    }
  }

  void _puff(double x, double y, {double vx = 0, double life = .42}) =>
      _add(_P.puff, x, y, vx, -_r(3, 8), life);

  void _logs(double x0, double x1, double y) {
    final n = min(6, _wood);
    for (var i = 0; i < n; i++) {
      final u = n == 1 ? .5 : i / (n - 1);
      _add(_P.log, x0 + (x1 - x0) * u, y, _r(-15, 15), -_r(38, 78),
          .52 + i * .035,
          floor: footY + (i.isEven ? 0 : 2));
    }
  }

  double get _bodyTop => _top + _full.height * .05;

  void _hit(int i) {
    final cutY = _top + _full.height - _stumpH;
    final side = -_dir.toDouble();
    final tx = _left + (side < 0 ? _tx0 : _tx1);
    switch (_mode) {
      case _Mode.tree:
        _chips(tx, cutY, 7, side);
        _leaves(_left + 3, _left + _full.width - 3, _bodyTop,
            _top + _full.height * .5, 3 + i);
      case _Mode.chop:
        _chips(_footX, _top + 2, 6, side);
        if (_wood <= 1) {
          _leaves(_left + 2, _left + _full.width - 2, _top, footY - 3,
              i == 0 ? 5 : 14,
              burst: i == 0 ? 8 : 26);
        }
        if (i == 1) {
          _puff(_left + 3, footY - 2, vx: -10);
          _puff(_left + _full.width - 3, footY - 2, vx: 10);
          if (_wood > 1) _split(1);
          _logs(_left + 4, _left + _full.width - 4, footY - 4);
        }
      case _Mode.pick:
        _chips(_footX, _top + 2, 5, side);
        _add(_P.spark, _footX, _top + 1, 0, 0, .16);
        if (i == 1) {
          _split(2);
          _chips(_footX, _top + 3, 6, 1);
          _chips(_footX, _top + 3, 6, -1);
          _puff(_footX - 5, footY - 2, vx: -12);
          _puff(_footX + 5, footY - 2, vx: 12);
          _puff(_footX, footY - 5);
        }
      case _Mode.hand:
        _chips(_footX, footY - 1, 4, 1, color: _cSoil);
        _chips(_footX, footY - 1, 4, -1, color: _cSoil);
      case _Mode.puff:
        _puff(_footX, footY - 4, life: .26);
    }
    _onHit?.call(i);
  }

  /// Resmi ortadan (ve [rows] 2 ise yatay) böler; parçalar dışa sıçrar.
  void _split(int rows) {
    final w = _full.width, h = _full.height;
    final mx = (w / 2).floorToDouble(), my = (h / 2).floorToDouble();
    _pieces = rows * 2;
    for (var i = 0; i < _pieces; i++) {
      final right = i.isOdd, low = i >= 2;
      _pSrc[i] = Rect.fromLTRB(right ? mx : 0, low ? my : 0, right ? w : mx,
          rows == 2 && !low ? my : h);
      _pDst[i] = Rect.fromLTWH(0, 0, _pSrc[i].width, _pSrc[i].height);
      final o = i * 4;
      _pp[o] = _left + _pSrc[i].left;
      _pp[o + 1] = _top + _pSrc[i].top;
      _pp[o + 2] = (right ? 1 : -1) * _r(16, 30);
      _pp[o + 3] = -(rows == 2 && !low ? _r(44, 60) : _r(20, 34));
    }
  }

  /// Bittiyse true.
  bool update(double dt) {
    _t += dt;
    final hits = _hits[_mode]!;
    while (_event < hits.length && _t >= hits[_event]) {
      _hit(_event++);
      if (uid == null) return false; // geri çağrı iptal etti
    }
    if (_mode == _Mode.tree) {
      if (_event == 3 && _t >= _fall1) {
        _event++;
        final len = _full.height - _stumpH;
        for (var i = 0; i < 5; i++) {
          _puff(_footX + _dir * len * (.2 + i * .18), footY + _r(-2, 2),
              vx: _dir * _r(-8, 14));
        }
        final a = _footX + _dir * len * .4, b = _footX + _dir * len;
        _leaves(min(a, b), max(a, b), footY - 14, footY - 2, 16, burst: 22);
      }
      if (_event == 4 && _t >= _logsAt) {
        _event++;
        final len = _full.height - _stumpH;
        for (var i = 0; i < 6; i++) {
          _puff(_footX + _dir * len * (.1 + i * .17), footY - 3 - _r(0, 5));
        }
        final a = _footX + _dir * 6, b = _footX + _dir * len * .8;
        _logs(min(a, b), max(a, b), footY - 5);
      }
    }
    _particles(dt);
    for (var i = 0; i < _pieces; i++) {
      final o = i * 4;
      _pp[o] += _pp[o + 2] * dt;
      _pp[o + 1] += _pp[o + 3] * dt;
      _pp[o + 3] += 260 * dt;
      final floor = footY - _pDst[i].height;
      if (_pp[o + 1] > floor && _pp[o + 3] > 0) {
        _pp[o + 1] = floor;
        _pp[o + 2] *= .5;
        _pp[o + 3] *= -.38;
      }
    }
    return _t >= _ends[_mode]!;
  }

  void _particles(double dt) {
    var i = 0;
    while (i < _n) {
      _age[i] += dt;
      if (_age[i] >= _life[i]) {
        if (_k[i] == _P.log) {
          // Kütük parıltı bırakıp kaybolur; yerini parıltı alır.
          _k[i] = _P.spark;
          _y[i] -= 2;
          _vx[i] = _vy[i] = 0;
          _age[i] = 0;
          _life[i] = .2;
          i++;
          continue;
        }
        final l = --_n;
        _k[i] = _k[l];
        _x[i] = _x[l];
        _y[i] = _y[l];
        _vx[i] = _vx[l];
        _vy[i] = _vy[l];
        _age[i] = _age[l];
        _life[i] = _life[l];
        _floor[i] = _floor[l];
        _col[i] = _col[l];
        _size[i] = _size[l];
        continue;
      }
      switch (_k[i]) {
        case _P.chip || _P.log:
          _vy[i] += 230 * dt;
          if (_y[i] >= _floor[i] && _vy[i] > 0) {
            _y[i] = _floor[i];
            _vy[i] *= _vy[i] > 24 ? -.42 : 0;
            _vx[i] *= .45;
          }
        case _P.leaf:
          // Hava direnci: patlasa da hemen süzülmeye döner.
          final drag = max(0.0, 1 - 4 * dt);
          _vx[i] *= drag;
          _vy[i] = 15 + (_vy[i] - 15) * drag;
          _x[i] += sin(_age[i] * 9 + i) * 11 * dt;
          if (_y[i] >= _floor[i]) _vx[i] = _vy[i] = 0;
        case _P.puff:
          _vx[i] *= max(0.0, 1 - 3 * dt);
        case _P.spark:
          break;
      }
      _x[i] += _vx[i] * dt;
      _y[i] += _vy[i] * dt;
      i++;
    }
  }

  // ── Çizim ──

  /// Son vuruştan beri geçen süre içinde bir piksellik titreme.
  double get _shake {
    if (_event == 0) return 0;
    final hits = _hits[_mode]!;
    final since = _t - hits[min(_event, hits.length) - 1];
    if (since > .2) return 0;
    return (since * 22).floor().isEven ? _dir.toDouble() : -_dir.toDouble();
  }

  void _image(Canvas c, ui.Image img, Rect src, Rect dst, double x, double y) {
    c.translate(x, y);
    c.drawImageRect(img, src, dst, _im);
    c.translate(-x, -y);
  }

  void _rect(Canvas c, Rect r, double x, double y, int color) {
    c.translate(x, y);
    _px.color = _pal[color];
    c.drawRect(r, _px);
    c.translate(-x, -y);
  }

  void _stamp(Canvas c, _Stamp s, double x, double y, {bool flip = false}) {
    c.translate(x, y);
    if (flip) c.scale(-1, 1);
    s.paint(c, _pal, _px);
    if (flip) c.scale(-1, 1);
    c.translate(-x, -y);
  }

  void paint(Canvas c) {
    final img = _img;
    if (img == null) return;
    switch (_mode) {
      case _Mode.tree:
        _paintTree(c, img);
      case _Mode.chop || _Mode.pick:
        if (_event < 2) {
          _image(c, img, _full, _full, _left + _shake, _top);
          if (_event == 1) {
            for (final r in _crack) {
              _rect(c, r, _left + _shake, _top, _cOut);
            }
          }
        } else {
          // Son anda parçalar sırayla söner.
          final left = _ends[_mode]! - _t;
          for (var i = 0; i < _pieces; i++) {
            if (left < .16 + i * .07) continue;
            _image(c, img, _pSrc[i], _pDst[i], _pp[i * 4].roundToDouble(),
                _pp[i * 4 + 1].roundToDouble());
          }
        }
      case _Mode.hand:
        _paintHand(c, img);
      case _Mode.puff:
        break;
    }
    for (var i = 0; i < _n; i++) {
      _paintParticle(c, i);
    }
    _paintTool(c);
  }

  void _paintTree(Canvas c, ui.Image img) {
    final cutY = _top + _full.height - _stumpH;
    final gone = _ends[_Mode.tree]! - _t;
    // Kalan kütük en sonda satır satır toprağa karışır.
    final sunk = gone < .32 ? ((.32 - gone) / .08).floor().toDouble() : 0.0;
    if (sunk < _stumpH) {
      if (sunk == 0) {
        _image(c, img, _low, _lowAt, _left, _top);
      } else {
        c.save();
        c.clipRect(_clip, doAntiAlias: false);
        _image(c, img, _low, _lowAt, _left, _top + sunk);
        c.restore();
      }
    }
    if (_t < _fall0) {
      final sx = _shake;
      _image(c, img, _up, _up, _left + sx, _top);
      // Çentik her vuruşta derinleşir.
      for (var i = 0; i < min(_event, 3); i++) {
        final x = _dir > 0 ? _tx0 + i : _tx1 - 1 - i;
        _rect(c, i == 0 ? _r2v : _r1, _left + x, cutY - 1, _cWood);
      }
      return;
    }
    if (sunk < _stumpH) {
      _rect(c, _cutTop, _left, _top + sunk, _cWood);
      _rect(c, _cutRing, _left, _top + sunk, _cRing);
    }
    if (_t >= _logsAt + .06) return;
    final u = min(1.0, (_t - _fall0) / (_fall1 - _fall0));
    final f = (pow(u, 2.3) * (_fallFrames - 1)).round();
    // Yere vurunca bir piksel seker; yatarken tacı toprağa gömülmesin.
    final since = _t - _fall1;
    final hop = since > .02 && since < .08 ? 1.0 : 0.0;
    final lift = (f / (_fallFrames - 1) * _full.width * .08).roundToDouble();
    final x = _footX, y = cutY - lift - hop;
    final atlas = _atlas;
    if (atlas != null) {
      _image(c, atlas, _frames[f], _frameAt, x, y);
      return;
    }
    c.save();
    c.translate(x, y);
    c.rotate(_dir * pi / 2 * f / (_fallFrames - 1));
    c.translate(-(_footX - _left), -(_full.height - _stumpH));
    c.drawImageRect(img, _up, _up, _im);
    c.restore();
  }

  /// Kütüğün gömüldüğü yerin üstü (toprak çizgisi).
  Rect get _clip =>
      Rect.fromLTRB(_left, _top, _left + _full.width, _top + _full.height);

  void _paintHand(Canvas c, ui.Image img) {
    if (_t < .2) {
      // Çekiştirme: sağa sola eğilip bir piksel yükselir.
      final k = (_t * 24).floor();
      final dx = k % 4 == 1 ? 1.0 : (k % 4 == 3 ? -1.0 : 0.0);
      _image(c, img, _full, _full, _left + dx, _top - (_t > .12 ? 1 : 0));
      return;
    }
    // "Pop": yay çizerek fırlar, tepede kaybolur.
    final u = (_t - .2) / .26;
    if (u >= 1) return;
    _image(c, img, _full, _full, (_left + _dir * 5 * u).roundToDouble(),
        (_top - 13 * (1 - (1 - u) * (1 - u))).roundToDouble());
  }

  void _paintParticle(Canvas c, int i) {
    final x = _x[i].roundToDouble(), y = _y[i].roundToDouble();
    final left = _life[i] - _age[i];
    switch (_k[i]) {
      case _P.chip:
        _rect(c, left < .12 ? _r1 : const [_r1, _r2h, _r2, _r2v][_size[i]], x,
            y, _col[i]);
      case _P.leaf:
        // Dönerek iner: genişliği değişir.
        final turn = ((_age[i] * 7).floor() + i).isEven;
        _rect(c, left < .15 || _size[i] == 0 ? _r1 : (turn ? _r2h : _r2v), x, y,
            _col[i]);
      case _P.puff:
        final f = (_age[i] / _life[i] * _puffs.length).floor();
        _stamp(c, _puffs[min(f, _puffs.length - 1)], x, y);
      case _P.log:
        _stamp(c, _logStamp, x, y);
      case _P.spark:
        final f = (_age[i] / _life[i] * _sparks.length).floor();
        _stamp(c, _sparks[min(f, _sparks.length - 1)], x, y);
    }
  }

  void _paintTool(Canvas c) {
    if (_mode == _Mode.hand || _mode == _Mode.puff) return;
    final hits = _hits[_mode]!;
    if (_t > hits.last + .1) return;
    var strike = false;
    for (final h in hits) {
      if (_t >= h - .03 && _t < h + .1) strike = true;
    }
    final right = _dir < 0; // alet devrilme yönünün tersinde
    final s = right ? 1.0 : -1.0;
    if (_mode == _Mode.tree) {
      final x = _left + (right ? _tx1 : _tx0) + (strike ? -s : s);
      final y = _top + _full.height - _stumpH;
      _stamp(c, strike ? _axeHit : _axeUp, x, y, flip: !right);
    } else if (_mode == _Mode.chop) {
      _stamp(c, strike ? _axeHit : _axeUp, _footX - s, _top + (strike ? 2 : 1),
          flip: !right);
    } else {
      _stamp(
          c, _pickHit, _footX + (strike ? 0 : 4 * s), _top + (strike ? 1 : -6),
          flip: !right);
    }
  }
}
