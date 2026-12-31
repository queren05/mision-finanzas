"""Disparos, cuarta tanda: SOLO grabaciones reales (CC0), enteras y con su cola. Nada generado con fórmulas.
python sonidos4.py [carpeta de salida]"""
import sys, os
sal = sys.argv[1] if len(sys.argv) > 1 else None; sys.argv = sys.argv[:1] + ['nada']
import sonidos3 as s3
from sonidos3 import *
if sal: s3.D = sal.rstrip('/') + '/'
def sube_cola(x, k, techo=9.0, ata=.0008, sue=.05):
    """compresión fuerte: el golpe se queda igual y el cuerpo y la cola suben, que es lo que hace que un tiro suene grande"""
    e = np.abs(x).max(1); a, b = np.exp(-1 / (F * ata)), np.exp(-1 / (F * sue)); h = 32; m = e[:len(e) // h * h].reshape(-1, h).max(1); a, b = a ** h, b ** h; o = np.empty_like(m); y = 0.0
    for i, v in enumerate(m): y = v + (y - v) * (a if v > y else b); o[i] = y
    g_ = np.minimum((np.maximum(o, 1e-4) / o.max()) ** (-k), techo); g_ = np.interp(np.arange(len(x)), np.arange(len(m)) * h + h, g_); return x * g_[:, None]
def limita(x, k):
    """referencia: la energía de los 6 ms más fuertes, no el pico de una sola muestra. Lo que sobra se recorta, como en cualquier mezcla de cine"""
    h = int(F * .006); e = np.sqrt((x[:len(x) // h * h].reshape(-1, h, x.shape[1]) ** 2).mean((1, 2))).max(); return np.tanh(x / e * k * .5)
def alinea(x, y):
    """pone el pico de y donde el de x"""
    a, b = np.abs(x).max(1).argmax(), np.abs(y).max(1).argmax(); y = y[b - a:] if b > a else np.pad(y, ((a - b, 0), (0, 0))); y = y[:len(x)]; return np.pad(y, ((0, len(x) - len(y)), (0, 0)))
#  cercanas, lejana, segundos, subida de la cola, grave, tono, apriete, chasquido prestado
R = {'pistola': (['Walther PPQ/X_39P.wav', '1911/A_42P.wav'], 'Walther PPQ/X_31P.wav', 1.1, .42, .55, .93, 2.0, .20), 'subfusil': (['Carl Gustav M45/G_31P.wav'], 'Carl Gustav M45/G_20P.wav', .9, .36, .50, .97, 1.8, .22),
     'fusil': (['AR-15/D_32P.wav'], 'AR-15/D_24P.wav', 1.1, .42, .60, .93, 2.2, .15), 'asalto': (['AK-47/C_28P.wav'], 'AK-47/C_31P.wav', 1.2, .42, .70, .94, 2.3, .15), 'escopeta': (['Mossberg/N_30P.wav', 'Nova/O_21P.wav'], 'Nova/O_17P.wav', 1.5, .45, .90, .90, 2.6, .10),
     'precision': (['Tikka/W_29P.wav', 'Mosin Nagant/M_21P.wav'], 'Tikka/W_24P.wav', 1.8, .48, .95, .88, 2.8, .12), 'ametralladora': (['1917/B_24P.wav'], '1917/B_16P.wav', 1.1, .40, .80, .92, 2.4, .18), 'revolver': (['Smith & Wesson 642/V_27P.wav'], 'Smith & Wesson 642/V_22P.wav', 1.4, .45, .80, .86, 2.5, .15)}
sala = nave(1.3, 5.2, 160, 4200, .008)
for n, (cer, lej, seg, k, gr, to, ap, cha) in R.items():
    for i in range(4):
        x = toma(cer[i % len(cer)], i // len(cer), seg + .15); o = alinea(x, toma(cer[-1], i + 1, seg + .1)); T = np.arange(len(x))[:, None] / F
        gra = alinea(x, baja(tono(toma(cer[0], i, seg + .1), .5), 260, 3)); gra /= np.abs(gra).max()          # la misma detonación una octava abajo: el puñetazo
        kk = np.zeros(int(F * .5)); r_ = np.random.default_rng(i + 3); kk[0] = 1
        for q in range(420): p = r_.random() ** 1.6 * .42; kk[int(F * (.004 + p))] += r_.choice([-1, 1]) * .55 * np.exp(-p * 5)      # el propio tiro rebotando en el suelo y en lo que hay cerca
        cu = np.stack([fftconvolve(baja(x, 5200)[:, c], np.roll(kk, c * 37))[:len(x)] for c in (0, 1)], 1); cu /= np.abs(cu).max(); xx = x / np.abs(x).max()
        me = alinea(x, baja(tono(toma(cer[0], i, seg + .1), .62), 1600)); me /= np.abs(me).max()
        z = xx + .8 * cu + .30 * o / np.abs(o).max() + .7 * me + gr * gra + cha * alta(o, 3000) * np.exp(-T * 60); z = alta(z, 42); z = z + 2.6 * gr * baja(z, 130) + .8 * baja(z, 420, 1) + .35 * alta(z, 2200, 1)
        # el volumen sigue una caída de cine; el timbre es todo de la grabación
        h = int(F * .012); a0 = np.abs(x).max(1).argmax(); e = np.sqrt(np.maximum(baja((z ** 2).mean(1, keepdims=True), 28, 2), 1e-10))[:, 0]; tt = np.maximum(0, (np.arange(len(z)) - a0) / F) / (seg / 1.1)
        ob = 10 ** (np.interp(tt, [0, .025, .06, .16, .36, .70, 1.1], [0, -.5, -2.5, -8, -17, -29, -43]) / 20); ga = ob / e; ga[:a0] = ga[a0]; ga = np.minimum(ga, ga[a0] * 60); z = z * baja(ga[:, None], 40, 1)
        z = tono(limita(z, ap * 1.7), to * (1 + .012 * (i - 1.5))); saca(f'tiro_{n}_{i + 1}', fin(z[:int(F * seg)], seg * .4), .95, 7)
    l = toma(lej, 0, 2.8); l = sube_cola(l, .30, 6); T = np.arange(len(l))[:, None] / F; l = tono(l * np.minimum(1, T / .02 + .25), to); saca(f'cola_{n}_f', fin(limita(l, 1.2)[:int(F * 2.6)], 1.2), .8, 6)
    d = eco(fin(toma(cer[0], 0, .5), .3), sala)[:int(F * 1.5)]; d /= np.abs(d).max(); saca(f'cola_{n}_d', fin(limita(tono(d, to), 1.3), .7), .8, 6)
