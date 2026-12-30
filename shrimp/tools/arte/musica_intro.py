"""Banda sonora de la introducción, sintetizada. Uso: python musica_intro.py salida.wav"""
import numpy as np, sys, wave
from scipy.signal import butter, sosfilt, fftconvolve
F = 44100; g = np.random.default_rng(11); T = 54.2; N = int(F * T); x = np.zeros(N + F * 8); t = np.arange(len(x)) / F
CORTES = [3.2, 8.2, 12.6, 17.2, 22.2, 27.0]; TIROS = [31.8, 33.5, 34.5, 35.7, 37.6, 39.6, 42.6, 44.3, 45.6, 47.5]; TITULO = 49.02
fil = lambda y, a, k='low', o=2: sosfilt(butter(o, a, k, fs=F, output='sos'), y)
def pon(y, s, v=1.): i = int(s * F); y = y[:len(x) - i]; x[i:i + len(y)] += y * v
def cuerdas(f, s, sube=1.2, cae=1.5, br=900):
    n = int(F * s); q = np.arange(n) / F; y = np.zeros(n)
    for d in (-.35, -.17, .0, .2, .38):
        fr = f * 2 ** (d / 12 * .5) * (1 + .0022 * np.sin(2 * np.pi * (4.3 + d) * q + d * 9)); p = np.cumsum(fr) / F; y += 2 * (p % 1) - 1
    e = np.clip(q / sube, 0, 1) ** 1.6 * np.clip((s - q) / cae, 0, 1); return fil(y, br) * e / 5
def golpe(f0=78, f1=31, cae=1.6, s=4., ruido=.5):
    q = np.arange(int(F * s)) / F; fr = f1 + (f0 - f1) * np.exp(-q * 16); y = np.sin(2 * np.pi * np.cumsum(fr) / F) * np.exp(-q * cae); y = np.tanh(y * 2.4) * .8
    return y + ruido * fil(g.normal(size=len(q)), 1400) * np.exp(-q * 11)
def metal(s=3.): q = np.arange(int(F * s)) / F; return sum(np.sin(2 * np.pi * h * q + g.uniform(0, 6)) * np.exp(-q * (1.3 + k * .5)) / (k + 1.5) for k, h in enumerate((211, 347, 522, 781, 1130, 1693)))
def sube(s): q = np.arange(int(F * s)) / F; k = q / s; r = g.normal(size=len(q)); y = fil(r, 5200, 'high') * k ** 3 * .5 + fil(r, [300, 1500], 'band') * k ** 2.2; return y + .5 * np.sin(2 * np.pi * np.cumsum(90 * 2 ** (k * 2.6)) / F) * k ** 2.5
# colchón grave
y = np.sin(2 * np.pi * 36.7 * t) * .5 + fil(g.normal(size=len(t)), [45, 130], 'band') * 1.3; e = np.interp(t, [0, 3, 17, 31, 47.8, 47.9, 49.0, 70], [0, .22, .34, .55, .6, 0, 0, 0]); x += y * e
# acordes: re menor que se va cerrando
for s, ns in zip([2.6] + CORTES[1:], ([73.4, 110], [73.4, 116.5, 174.6], [69.3, 110, 164.8], [73.4, 103.8, 146.8, 220], [58.3, 87.3, 146.8, 233.1], [55, 82.4, 138.6, 220, 277.2])):
    for f in ns: pon(cuerdas(f, 6.0, br=700 + f * 3), s, .20)
# latido, cada vez más deprisa
s = 9.0
while s < 31.5: pon(golpe(66, 40, 9, .6, .1), s, .42); pon(golpe(60, 38, 11, .5, .05), s + .24, .28); s += 1.5 - .75 * (s - 9) / 22.5
for c in CORTES: pon(golpe(), c, .72); pon(metal(), c, .09)
pon(sube(4.6), 27.2, .55); pon(sube(1.9), 45.6, .45); pon(sube(2.6), 39.9, .30)
for c in TIROS: pon(golpe(95, 36, 3.2, 1.4, .9), c, .8); pon(metal(1.2), c, .14)
pon(golpe(88, 27, .75, 6.5, 1.0), TITULO, 1.25); pon(metal(5), TITULO, .22)
for f in (36.7, 73.4, 110, 146.8, 174.6): pon(cuerdas(f, 5.0, .02, 3.8, 1500), TITULO, .26)
ir = [g.normal(size=int(F * 2.8)) * np.exp(-np.arange(int(F * 2.8)) / F * 2.1) for _ in (0, 1)]; can = []
for r in ir: w = fftconvolve(x, fil(r, [160, 3400], 'band'))[:len(x)]; can.append(x + w / np.abs(w).max() * np.abs(x).max() * .30)
z = np.stack(can, 1)[:N]; z = np.tanh(z / np.percentile(np.abs(z), 99.7) * .85); z[-int(F * 1.0):] *= np.linspace(1, 0, int(F * 1.0))[:, None]; z *= .9 / np.abs(z).max()
w = wave.open(sys.argv[1], 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(F); w.writeframes((z * 32767).astype('<i2').tobytes()); w.close()
for a in range(0, 54, 4): print(a, round(20 * np.log10(np.sqrt((z[a * F:(a + 4) * F] ** 2).mean()) + 1e-6), 1), end=' | ')
