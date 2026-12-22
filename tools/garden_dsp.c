// Aşk Bahçesi sesleri için küçük hesap çekirdeği (tools/garden_sounds.py derler).
// Hepsi mono, double; fs çağırandan gelir.
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define PI 3.14159265358979323846

static uint64_t S = 88172645463325252ull;
void seed(uint64_t s) {
  S = s * 0x9E3779B97F4A7C15ull + 0x1234567ull;
  if (!S) S = 1;
}
static double u01(void) {
  S ^= S << 13; S ^= S >> 7; S ^= S << 17;
  return (double)(S >> 11) / 9007199254740992.0;
}
static double bi(void) { return u01() * 2 - 1; }
double rnd(void) { return u01(); }

// Durum değişkenli süzgeç (TPT): kesim her örnekte değişebilir.
typedef struct { double a, b; } Svf;
static inline void svf(Svf *s, double x, double g, double k, double *lp, double *bp) {
  double a1 = 1 / (1 + g * (g + k));
  double v3 = x - s->b;
  double v1 = a1 * s->a + g * a1 * v3;
  double v2 = s->b + g * v1;
  s->a = 2 * v1 - s->a; s->b = 2 * v2 - s->b;
  *lp = v2; *bp = v1 * k;
}
static inline double warp(double f, double fs) {
  if (f > fs * .45) f = fs * .45;
  if (f < 5) f = 5;
  return tan(PI * f / fs);
}

void noise(double *o, int n) { for (int i = 0; i < n; i++) o[i] = bi(); }

// Pembe gürültü (Kellet).
void pink(double *o, int n) {
  double a = 0, b = 0, c = 0;
  for (int i = 0; i < n; i++) {
    double w = bi();
    a = .99765 * a + w * .0990460; b = .96300 * b + w * .2965164;
    c = .57000 * c + w * 1.0526913;
    o[i] = (a + b + c + w * .1848) * .25;
  }
}

// mode 0 alçak, 1 bant, 2 yüksek geçiren; f örnek başına kesim dizisi.
void filt(double *x, int n, const double *f, double q, int mode, double fs) {
  Svf s = {0, 0};
  double k = 1 / q, lf = -1, g = 0;
  for (int i = 0; i < n; i++) {
    if (f[i] != lf) { lf = f[i]; g = warp(lf, fs); }
    double lp, bp, in = x[i];
    svf(&s, in, g, k, &lp, &bp);
    x[i] = mode == 0 ? lp : mode == 1 ? bp : in - lp - bp;
  }
}

// Kırık çizgi: yumuşak (kosinüs) geçişli zarf.
void curve(double *o, int n, const double *t, const double *v, int m, double fs) {
  int j = 0;
  for (int i = 0; i < n; i++) {
    double x = i / fs;
    while (j < m - 2 && x >= t[j + 1]) j++;
    double k = (x - t[j]) / (t[j + 1] - t[j] + 1e-12);
    if (k < 0) k = 0;
    if (k > 1) k = 1;
    k = .5 - .5 * cos(PI * k);
    o[i] = v[j] + (v[j + 1] - v[j]) * k;
  }
}

void addto(double *o, int n, const double *x, int m, int at, double g) {
  for (int i = 0; i < m; i++)
    if (at + i >= 0 && at + i < n) o[at + i] += x[i] * g;
}
void mul(double *o, const double *e, int n) { for (int i = 0; i < n; i++) o[i] *= e[i]; }

// Temas kuvveti: yarım kosinüs darbe + içinde pürüz. contact ms, rough 0..1.
void strike(double *x, int n, int at, double contact, double rough, double g, double fs) {
  int m = (int)(contact * fs / 1000);
  if (m < 3) m = 3;
  for (int i = 0; i < m && at + i < n; i++) {
    double w = .5 - .5 * cos(2 * PI * (i + .5) / m);
    x[at + i] += g * w * (1 - rough + rough * 2.2 * bi());
  }
}

// Kip bankası: uyarım [x] her kipi sürer. t60 sn. Kip başına hafif titreşim
// ikilisi (beat) gerçek cisimlerdeki bakışımsızlığı verir.
void modal(double *o, const double *x, int n, const double *f, const double *a,
           const double *t60, int m, double split, double fs) {
  for (int k = 0; k < m; k++)
    for (int d = 0; d < (split > 0 ? 2 : 1); d++) {
      double fr = f[k] * (d ? 1 + split * (.5 + u01()) : 1);
      if (fr > fs * .42) continue;
      double r = exp(-6.907755 / (t60[k] * (d ? .8 : 1) * fs));
      double w = 2 * PI * fr / fs, c1 = 2 * r * cos(w), c2 = -r * r;
      double g = a[k] * sin(w) * (d ? .45 : 1), y1 = 0, y2 = 0;
      for (int i = 0; i < n; i++) {
        double y = g * x[i] + c1 * y1 + c2 * y2;
        y2 = y1; y1 = y; o[i] += y;
      }
    }
}

// Taneli gürültü: yoğunluk [dens] (tane/sn) izler. Her tane kısa bir çarpma;
// genlik üslü dağılır (çok küçük, seyrek büyük) — yaprak, kar, toprak, köz.
void grains(double *o, int n, const double *dens, const double *f, double spread,
            double qmin, double qmax, double msMin, double msMax, double power,
            double fs) {
  for (int i = 0; i < n; i++) {
    if (u01() >= dens[i] / fs) continue;
    double amp = pow(u01() + 1e-4, power) * (u01() < .5 ? -1 : 1);
    double fc = f[i] * pow(2, bi() * spread);
    double ms = msMin * pow(msMax / msMin, u01());
    double k = 1 / (qmin + (qmax - qmin) * u01()), g = warp(fc, fs);
    int len = (int)(ms * fs / 1000 * 4) + 8, atk = (int)(ms * fs / 1000 * .22) + 2;
    double dec = exp(-1 / (ms * fs / 1000)), e = 1;
    Svf s = {0, 0};
    for (int j = 0; j < len && i + j < n; j++) {
      double w = j < atk ? (double)j / atk : (e *= dec);
      double lp, bp;
      svf(&s, j < len / 2 ? bi() * w : 0, g, k, &lp, &bp);
      o[i + j] += amp * bp * (j > len - 16 ? (len - j) / 16.0 : 1);
    }
  }
}

// Minnaert kabarcığı: r mm. Yüzeye yaklaştıkça perde [rise] kadar yükselir.
void bubble(double *o, int n, int at, double r, double rise, double g, double fs) {
  double f0 = 3260 / r;
  double d = .13 / r * 1000 * .5 + .0072 * pow(1000 / r, 1.5) * .25;
  if (d < 9) d = 9;
  int len = (int)(6.2 / d * fs);
  double ph = 0;
  int atk = (int)(fs * .0025);
  for (int i = 0; i < len && at + i < n; i++) {
    double t = i / fs, f = f0 * (1 + rise * (1 - exp(-t * d * .7)));
    ph += 2 * PI * f / fs;
    double e = exp(-d * t) * (i < atk ? (.5 - .5 * cos(PI * i / atk)) : 1);
    if (at + i >= 0) o[at + i] += g * e * sin(ph);
  }
}

// Gırtlak kaynağı + nefes, sonra kayan formantlar (paralel).
// f0, breath, press (0 yumuşak .. 1 gergin) örnek başına; F: nf adet dizi arka arkaya.
void voice(double *o, int n, const double *f0, const double *breath,
           const double *press, const double *F, const double *A, const double *Q,
           int nf, double jitter, double rough, double fs) {
  enum { OS = 4 };
  double ph = u01(), jit = 0, shim = 1, sub = 1, last = 0, wander = 0;
  Svf *s = calloc(nf, sizeof(Svf));
  double z1 = 0, z2 = 0, br = 0, drift = 0;
  int cyc = 0;
  for (int i = 0; i < n; i++) {
    double acc = 0, open = 0;
    wander += (bi() - wander) * .0009; drift = wander * 14;
    for (int j = 0; j < OS; j++) {
      ph += f0[i] * (1 + jit + drift * jitter) / (fs * OS);
      if (ph >= 1) {
        ph -= 1; cyc++;
        jit = jitter * bi(); shim = 1 - jitter * 5 * u01();
        sub = (cyc & 1) ? 1 - rough * (.5 + .5 * u01()) : 1;
      }
      // Rosenberg akışı: açılış, daha hızlı kapanış.
      double oq = .72 - .3 * press[i], cl = .30 - .17 * press[i], flow;
      if (ph < oq) flow = .5 - .5 * cos(PI * ph / oq);
      else if (ph < oq + cl) flow = cos(PI * .5 * (ph - oq) / cl);
      else flow = 0;
      acc += flow * shim * sub; open += flow;
    }
    acc /= OS; open /= OS;
    double dv = acc - last; last = acc;
    // Kaynak eğimi: gergin seste parlak, yumuşak seste koyu.
    double c = .22 + .55 * press[i];
    z1 += c * (dv - z1); z2 += c * (z1 - z2);
    br += .55 * (bi() - br);
    double src = z2 * 9 + br * breath[i] * (.25 + .75 * open) * .5;
    double y = 0;
    for (int k = 0; k < nf; k++) {
      double lp, bp;
      svf(&s[k], src, warp(F[k * n + i], fs), 1 / Q[k], &lp, &bp);
      y += bp * A[k] * ((k & 1) ? -1 : 1);
    }
    o[i] += y + src * .06;
  }
  free(s);
}

// Kuş ıslığı (sirinks): neredeyse saf ton ama perde, genlik ve nefes birlikte
// oynar; 2. harmonik perdeyle azalır.
void whistle(double *o, int n, const double *f, const double *e, double h2,
             double air, double jitter, double fs) {
  double ph = 0, w = 0, w2 = 0, b = 0;
  for (int i = 0; i < n; i++) {
    w += (bi() - w) * .004; w2 += (bi() - w2) * .012;
    ph += 2 * PI * f[i] * (1 + w * jitter) / fs;
    b += .4 * (bi() - b);
    double a = e[i] * (1 + w2 * 1.6);
    o[i] += a * (sin(ph) + h2 * sin(2 * ph + .4) + air * b * (.4 + .6 * sin(ph)));
  }
}

// Tutup bırakan sürtünme (gıcırtı): dişli darbe treni kip bankasını sürer.
void stick(double *x, int n, const double *rate, const double *force, double irr,
           double fs) {
  double ph = 0, next = 1;
  for (int i = 0; i < n; i++) {
    ph += rate[i] / fs;
    if (ph >= next) {
      ph -= next; next = 1 + irr * bi();
      double g = force[i] * (.55 + .45 * u01());
      int m = 5 + (int)(u01() * 7);
      for (int j = 0; j < m && i + j < n; j++)
        x[i + j] += g * sin(PI * (j + .5) / m) * (1 - .5 * u01());
    }
    x[i] += force[i] * bi() * .02;
  }
}

// Açık hava: birkaç seyrek yansıma (duvar, ağaç, yer) + kısa, koyu dağılma.
void outdoor(double *o, const double *x, int n, int m, double wet, double size,
             double fs) {
  static const double tap[7] = {.0071, .0117, .0173, .0261, .0379, .0533, .0719};
  static const double ga[7] = {.50, -.38, .33, -.27, .20, -.15, .11};
  static const double dl[4] = {.0297, .0371, .0433, .0531};
  for (int i = 0; i < n; i++) o[i] = i < m ? x[i] : 0;
  double *w = calloc(n, sizeof(double));
  for (int k = 0; k < 7; k++) {
    int d = (int)(tap[k] * size * fs);
    double lp = 0, c = .62 - .06 * k;
    for (int i = d; i < n; i++) {
      double v = i - d < m ? x[i - d] : 0;
      lp += c * (v - lp); w[i] += lp * ga[k];
    }
  }
  double *b[4]; int L[4], p[4] = {0}; double z[4] = {0};
  for (int k = 0; k < 4; k++) { L[k] = (int)(dl[k] * size * fs); b[k] = calloc(L[k], sizeof(double)); }
  for (int i = 0; i < n; i++) {
    double y[4], sum = 0;
    for (int k = 0; k < 4; k++) { z[k] += .38 * (b[k][p[k]] - z[k]); y[k] = z[k]; sum += y[k]; }
    double in = w[i] * .5;
    for (int k = 0; k < 4; k++) {
      b[k][p[k]] = in + .62 * (y[k] - .5 * sum);
      if (++p[k] >= L[k]) p[k] = 0;
    }
    o[i] += wet * (w[i] + .55 * sum);
  }
  for (int k = 0; k < 4; k++) free(b[k]);
  free(w);
}

// Hafif doygunluk: sert tepeleri yuvarlar (bant/ahşap sıcaklığı).
void warm(double *x, int n, double drive) {
  for (int i = 0; i < n; i++) x[i] = tanh(x[i] * drive) / drive;
}

double peak(const double *x, int n) {
  double p = 0;
  for (int i = 0; i < n; i++) if (fabs(x[i]) > p) p = fabs(x[i]);
  return p;
}

// Kulağa yakın yükseklik: K ağırlığı benzeri süzme, 50 ms pencerenin en yükseği.
double loud(const double *x, int n, double fs) {
  Svf a = {0, 0}, b = {0, 0};
  double g1 = warp(110, fs), g2 = warp(1700, fs), best = 0, acc = 0;
  int w = (int)(.05 * fs);
  double *q = calloc(n + 1, sizeof(double));
  for (int i = 0; i < n; i++) {
    double lp, bp;
    svf(&a, x[i], g1, 1.41, &lp, &bp);
    double h = x[i] - lp - bp;
    svf(&b, h, g2, 1.41, &lp, &bp);
    h += (h - lp - bp) * .58;
    q[i] = h * h; acc += q[i];
    if (i >= w) acc -= q[i - w];
    if (acc > best) best = acc;
  }
  free(q);
  return sqrt(best / w);
}
