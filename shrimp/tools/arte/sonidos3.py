"""Tercera tanda, desde grabaciones reales libres de derechos (CC0, ver LICENCIAS.md): armas por capas con varias tomas y eco según el sitio, lluvia, viento, truenos, goteras, voces, pasos e impactos.
~/shrimp-arte/v/bin/python sonidos3.py [grupo]"""
import numpy as np, subprocess, sys, os, glob
from scipy.signal import butter, sosfilt, fftconvolve, resample
F = 48000; B = os.path.expanduser('~/shrimp-arte/sonidos_cc0/'); AR = B + 'armas/Prepared SFX Library/'; W = B + 'web/'; D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sonido/'); g = np.random.default_rng(5); solo = sys.argv[1] if len(sys.argv) > 1 else ''
def lee(f, c=2): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-f', 'f32le', '-ar', str(F), '-ac', str(c), '-'], capture_output=True).stdout, '<f4').reshape(-1, c).copy().astype(np.float64)
def saca(n, x, pico=.9, q=6):
    x = x if x.ndim > 1 else x[:, None]; m = np.abs(x).max(); x = x / m * pico
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(F), '-ac', str(x.shape[1]), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), D + n + '.ogg'], input=x.astype('<f4').tobytes(), check=True); r = 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9); print(f'{n:22s} {len(x) / F:6.2f} s  media {r:6.1f} dB  caras {x.shape[1]}')
def fil(x, t, f, o=2): return sosfilt(butter(o, f, t, fs=F, output='sos'), x, axis=0)
def baja(x, f, o=2): return fil(x, 'low', f, o)
def alta(x, f, o=2): return fil(x, 'high', f, o)
def ban(x, a, b): return fil(x, 'band', [a, b])
def tono(x, k): return resample(x, int(len(x) / k), axis=0)
def fin(x, s=.1, e=0.0):
    x = x.copy(); n = min(len(x), int(F * s)); x[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5
    if e: n = int(F * e); x[:n] *= np.linspace(0, 1, n)[:, None]
    return x
def onda(f): return np.sin(2 * np.pi * np.cumsum(f) / F)
def satura(x, k): return np.tanh(x * k) / np.tanh(k)
def nave(seg, cae, a, b, pre=.012, n=2):
    """eco de una nave de hormigón: rebotes sueltos al principio y cola densa después"""
    t = np.arange(int(F * seg)) / F; y = np.stack([ban(g.normal(size=len(t))[:, None], a, b)[:, 0] for _ in range(n)], 1) * np.exp(-t * cae)[:, None] * np.minimum(1, t / .05)[:, None] * .5
    for i in range(14): k = int(F * (pre + .085 * (i / 14) ** 1.3 + g.uniform(0, .006))); y[k, g.integers(n)] += (1 - i / 16) * g.choice([-1, 1]) * 9
    return baja(y, b)
def eco(x, ir): return np.stack([fftconvolve(x[:, min(c, x.shape[1] - 1)], ir[:, c]) for c in range(ir.shape[1])], 1)
def golpes(x, um=.3, sep=.3):
    e = np.abs(x).max(1); h = 240; m = e[:len(e) // h * h].reshape(-1, h).max(1); pk = m.max(); o = []
    for i in range(1, len(m)):
        if m[i] > um * pk and m[max(0, i - 8):i].max() < .45 * m[i] and (not o or (i - o[-1]) * h > sep * F): o.append(i)
    return [max(0, i * h - 90) for i in o]
def toma(f, i, seg):
    x = lee(AR + f); o = golpes(x); a = o[i % len(o)]; y = x[a:a + int(F * seg)]; y = np.pad(y, ((0, max(0, int(F * seg) - len(y))), (0, 0))); return y / np.abs(y).max()
# ---------------------------------------------------------------- armas
#  nombre: tomas cercanas, tomas lejanas, otra arma que le presta chasquido, segundos, grave (Hz, cuánto), saturación, cierre, filtro, tono
ARMAS = {'pistola': (['1911/A_42P.wav', 'Walther PPQ/X_39P.wav'], '1911/A_34P.wav', 'Bersa/F_47P.wav', .42, 82, .50, 1.9, .10, 0, .97), 'subfusil': (['Carl Gustav M45/G_31P.wav'], 'Carl Gustav M45/G_20P.wav', 'Ruger Mark III/R_35P.wav', .30, 96, .45, 1.5, .22, 6200, 1.0),
    'fusil': (['AK-47/C_28P.wav'], 'AK-47/C_31P.wav', 'AR-15/D_32P.wav', .40, 66, .62, 2.1, .13, 0, .98), 'escopeta': (['Nova/O_21P.wav', 'Mossberg/N_30P.wav'], 'Nova/O_17P.wav', 'CD/H_21P.wav', .62, 48, .95, 2.4, .0, 0, .94), 'precision': (['Tikka/W_29P.wav', 'Mosin Nagant/M_21P.wav'], 'Tikka/W_24P.wav', '1917/B_24P.wav', .75, 46, .90, 2.4, .0, 0, .92),
    'ametralladora': (['1917/B_24P.wav', 'AK-47/C_28P.wav'], '1917/B_16P.wav', 'AR-15/D_32P.wav', .42, 56, .80, 2.3, .16, 0, .93), 'revolver': (['Smith & Wesson 642/V_27P.wav', '1911/A_42P.wav'], 'Smith & Wesson 642/V_22P.wav', 'Ruger Single Six/S_14P.wav', .60, 54, .85, 2.3, .0, 0, .90), 'asalto': (['AR-15/D_32P.wav'], 'AR-15/D_24P.wav', 'SKS/U_14P.wav', .36, 72, .55, 2.0, .14, 0, 1.03)}
def clic(f, s, k): t = np.arange(int(F * s)) / F; return (sum(np.sin(2 * np.pi * f * m * t + g.uniform(0, 6)) * np.exp(-t * k * m ** .5) / m for m in (1, 1.52, 2.31, 3.17)))[:, None] + .5 * ban(g.normal(size=(len(t), 1)), 1500, 9000) * np.exp(-t * k * 2)[:, None]
def armas():
    cel = nave(2.6, 2.9, 170, 3400); cam = nave(2.2, 3.4, 120, 2100, .06)
    for n, (cer, lej, cha, seg, hz, cu, sat, cie, lp, to) in ARMAS.items():
        for k in range(4):
            y = toma(cer[0], k, seg + .1); y = y if k < 2 or len(cer) > 9 else y[:, ::-1]; o = toma(cer[-1], k // 2, seg + .1); tr = toma(cha, k // 2, seg + .1); N = len(y); t = np.arange(N) / F; T = t[:, None]
            x = y * np.exp(-T * 3.4 / seg) + .35 * baja(o, 900) * np.exp(-T * 6 / seg) + .30 * alta(tr, 2600) * np.exp(-T * 38)          # cuerpo, grano de otra toma y chasquido
            x += cu * (onda(hz + hz * 1.9 * np.exp(-t * 42)) * np.exp(-t * 11 / seg ** .5) * np.minimum(1, t * 900))[:, None]                 # grave
            if cie: q = clic(1450 if n != 'ametralladora' else 980, .07, 75) * cie; a = int(F * (.034 if n != 'subfusil' else .026)); x[a:a + len(q)] += q[:max(0, N - a)]   # el cierre
            x = satura(x, sat); x = alta(x, 34)
            if lp: x = baja(x, lp)
            x = tono(x, to * (1 + .012 * (k - 1.5))); saca(f'tiro_{n}_{k + 1}', fin(x, .12), .92)
        z = toma(lej, 0, 2.6); T = np.arange(len(z))[:, None] / F; sol = np.minimum(1, np.maximum(0, T - .05) / .10)
        f = baja(z, 5200) * sol; f /= np.abs(f).max(); e = eco(baja(toma(cer[0], 0, .25), 2600), cam)[:len(z)]; e /= np.abs(e).max(); e = np.pad(e, ((0, len(z) - len(e)), (0, 0))); saca(f'cola_{n}_f', fin(tono(f * .8 + e * .55 * sol, to), .7), .8, 5)
        d = eco(fin(toma(cer[0], 0, .20), .1), cel); d = d[:int(F * 2.4)]; T = np.arange(len(d))[:, None] / F; saca(f'cola_{n}_d', fin(tono(d * np.minimum(1, T / .03), to), .7), .8, 5)
# ---------------------------------------------------------------- tiempo y sitio
def bucle(x, cr=2.0): n = int(F * cr); r = np.sin(np.linspace(0, np.pi / 2, n))[:, None]; y = x[:-n].copy(); y[:n] = y[:n] * r + x[-n:] * r[::-1]; return y
def nivel(x, db): return x * 10 ** (db / 20) / np.sqrt((x ** 2).mean())
def tiempo():
    a = lee(W + 'amb-rain-loop-1/amb_rain_loop_1.wav'); r = lee(W + 'rain-loopable/3.ogg'); c = lee(W + 'rain-gutter-loop/rain-gutter-loop_0.mp3'); v = lee(W + 'rain-on-window-loop/rain_on_window_loop.wav'); n = int(F * 40); rep = lambda x: np.tile(x, (int(np.ceil(n / len(x))), 1))[:n]
    m = nivel(alta(rep(a), 60), -22) + nivel(alta(rep(r), 300), -27) + nivel(alta(rep(c), 200), -31); saca('lluvia', bucle(m), .7, 5)
    m = nivel(baja(alta(rep(v), 90), 3200), -23) + nivel(baja(rep(c), 1700), -29) + nivel(baja(rep(a), 420), -23); saca('lluvia_dentro', bucle(m), .6, 5)
    m = nivel(ban(np.roll(rep(v), 9999, 0), 700, 7000), -22) + nivel(alta(rep(c), 500), -25); saca('lluvia_chapa', bucle(m[:int(F * 14)].mean(1, keepdims=True)), .7, 4)
    w = lee(W + 'wind1/wind2.wav'); saca('viento', bucle(baja(alta(w[:int(F * 42)], 50), 1800)), .6, 4)
    h = lee(W + '100-cc0-sfx-2/sfx100v2_loop_ambient_02.ogg'); h = np.tile(h, (int(np.ceil(F * 24 / len(h))), 1))[:int(F * 24)]; saca('sala', bucle(baja(alta(h, 35), 900)), .5, 4)
    t = lee(W + 'rain-long-thunder/rain-thunder.ogg'); e = baja(t, 160); h = 4800; m = np.abs(e[:len(e) // h * h]).max(1).reshape(-1, h).max(1); i0 = int(np.argmax(m)); print('trueno en', i0 / 10, 's'); a = max(0, (i0 - 12) * h); z = t[a:a + int(F * 13)]
    cam = nave(5, .9, 40, 500, .1); u = lee(W + '100-cc0-sfx-2/sfx100v2_thunder_01.ogg')
    for k, (x, q) in enumerate(((z, 1.0), (u, .8), (z, .78))): x = baja(x, 700 - 170 * k, 3); x = x / np.abs(x).max(); y = eco(x[:int(F * 8)], cam); y = y / np.abs(y).max() * .7; y[:min(len(x), len(y))] += x[:len(y)] * .8; saca(f'trueno_{k + 1}', fin(tono(satura(y, 1.4), q)[:int(F * 11)], 4, .05), .85, 5)
    go = nave(1.1, 5.5, 400, 5200, .01, 1)
    for k, f in enumerate(('bubble_01', 'bubble_02', 'bubble_03', 'slime_03')): x = lee(W + f'40-cc0-water-splash-slime-sfx/{f}.ogg', 1); o = golpes(x, .4, .05); x = x[o[0] if o else 0:][:int(F * .14)]; x = tono(fin(x, .08), 1.5); y = eco(alta(x, 500), go); y = y / np.abs(y).max() * .35; y[:len(x)] += x / np.abs(x).max(); saca(f'gotera_{k}', fin(y, .3), .7, 4)
# ---------------------------------------------------------------- voces
def trozos(x, mn=.35, mx=2.6, um=.10):
    e = np.sqrt(np.maximum(0, baja(np.abs(x).max(1, keepdims=True) ** 2, 12)))[:, 0]; on = e > um * e.max(); d = np.flatnonzero(np.diff(np.concatenate([[0], on.astype(int), [0]]))); return [x[max(0, a - 1200):min(len(x), b + 4000)] for a, b in zip(d[::2], d[1::2]) if mn * F < b - a < mx * F]
def garganta(x, k, aire=.12, sucio=1.7, sala=.18):
    """la voz, otra más grave debajo, aire, flema y un poco de sala"""
    x = alta(x.mean(1, keepdims=True), 70); x /= np.abs(x).max(); y = tono(x, k); n = len(y); lo = resample(y, n, axis=0); b = tono(x, k * .62); b = np.pad(b, ((0, max(0, n - len(b))), (0, 0)))[:n]; e = np.sqrt(np.maximum(baja(y ** 2, 14), 0)); a = ban(g.normal(size=(n, 1)), 600, 4200) * e; t = np.arange(n) / F
    tr = 1 + .35 * np.sin(2 * np.pi * (27 + 6 * np.sin(t * 5)) * t)[:, None]; z = satura(lo * tr + .55 * b + aire * a, sucio); z += .25 * ban(z, 1800, 4200); ir = nave(.8, 7, 200, 3500, .008, 1); r = eco(z, ir); r = r / np.abs(r).max() * sala; r[:n] += z; return fin(r[:n + int(F * .35)], .3, .01)
def voces():
    V = []
    for f in sorted(glob.glob(W + 'undead-moans/*.ogg')) + sorted(glob.glob(W + 'zombie-moans-01*/**/ZombieM*.wav', recursive=True)) + [W + 'zombie-moans/darsycho__zombie-moans.ogg', W + 'hungry-ghoul/hungry-ghoul.ogg'] + sorted(glob.glob(W + 'zomby-sfx-pack/0*.mp3')): V += trozos(lee(f))
    V = [v for v in V if len(v) > F * .6]; V.sort(key=len, reverse=True); print('gemidos', len(V), [round(len(v) / F, 1) for v in V]); V = V[:14]
    for i, v in enumerate(V): saca(f'gru_{i}', garganta(v, [.86, .92, .80, .97][i % 4]), .85, 5)
    Z = [f for f in sorted(glob.glob(W + 'zombies-sound-pack/**/zombie-*.wav', recursive=True)) if '__MAC' not in f and not os.path.basename(f).startswith('.')]; Z = [lee(f) for f in Z]; Z = [z for z in Z if len(z)]; Z.sort(key=len); print('gritos', len(Z))
    for i, v in enumerate(Z[:8]): saca(f'ata_{i}', garganta(v, [.88, .80, .94][i % 3], .16, 2.4), .9, 5)
    for i, v in enumerate(Z[-6:]): saca(f'mue_{i}', garganta(v, [.74, .82][i % 2], .2, 1.9, .24), .85, 5)
    for i, f in enumerate(('roar_01', 'roar_02', 'roar_03')): saca(f'z_roar{i + 1}', garganta(lee(W + f'80-cc0-creature-sfx/{f}.ogg'), .74, .2, 2.4, .35), .92, 5)
# ---------------------------------------------------------------- golpes, pasos y manejo
def golpe():
    L = lambda d, f, c=1: (lambda x: x / np.abs(x).max())(lee(W + d + '/' + f, c)); S = '40-cc0-water-splash-slime-sfx'; M = '100-cc0-metal-and-wood-sfx'; X = '100-cc0-sfx-2'
    def junta(*q):
        n = max(len(x) + int(F * s) for x, v, s in q); y = np.zeros((n, 1))
        for x, v, s in q: a = int(F * s); y[a:a + len(x)] += x * v
        return y
    cr = trozos(lee(glob.glob(W + '2-wooden*/crack.mp3')[0], 1), .03, 1.0, .12); print('crujidos', len(cr))
    for i in range(4):
        t = np.arange(int(F * .16)) / F; th = (onda(95 + 120 * np.exp(-t * 60)) * np.exp(-t * 34))[:, None]; sl = L(S, f'slime_{i * 3 + 2:02d}.ogg')[:int(F * .32)]
        saca(f'hit_flesh{i + 1}', fin(satura(junta((th, .9, 0), (fin(sl, .15), .6, .004), (ban(g.normal(size=(int(F * .03), 1)), 800, 5000), .35, 0)), 1.6), .1), .9, 5)
        c = cr[i % len(cr)][:int(F * .35)] if cr else sl; c = c / np.abs(c).max(); sp = L(S, f'splash_{i * 3 + 1:02d}.ogg')[:int(F * .6)]; saca(f'headshot{i + 1}', fin(satura(junta((th, 1.0, 0), (fin(c, .1), .8, 0), (fin(sl, .15), .7, .02), (fin(sp, .3), .35, .05)), 1.9), .2), .92, 5)
    for i in range(6):   # chapoteos
        f = [f'{X}/sfx100v2_footstep_wet_0{k}.ogg' for k in (1, 2, 3)][i % 3]; x = lee(W + f, 1); x /= np.abs(x).max(); s = L(S, f'splash_{i + 2:02d}.ogg')[:int(F * .35)]; saca(f'paso_agua_{i}', fin(tono(junta((x[:int(F * .5)], 1, 0), (fin(alta(s, 500), .2), .35, .02)), 1 + .05 * (i % 3 - 1)), .15), .8, 4)
    for i in range(6):   # chapa: bota y resonancia
        b = lee(D + f'step_{i}.ogg', 1); b /= np.abs(b).max(); m = L(M, f'metal_sheet_0{i + 1}.ogg')[:int(F * .4)]; saca(f'paso_chapa_{i}', fin(junta((b, 1, 0), (fin(baja(m, 2400), .25), .30, .004)), .15), .8, 4)
    saca('tabla_rompe', fin(junta((L(M, 'wood_breaking_01.ogg'), 1, 0), (L(M, 'wood_cracking_02.ogg'), .5, .05)), .2), .9, 5); saca('tabla_pone', fin(junta((L(M, 'wood_hammer_01.ogg'), 1, 0), (L(M, 'wood_hit_03.ogg'), .6, .0)), .2), .85, 5)
    saca('puerta', fin(junta((L(X, 'sfx100v2_door_03.ogg'), 1, 0), (L(M, 'metal_slam_01.ogg'), .7, .25)), .3), .9, 5); saca('interruptor', fin(junta((L(X, 'sfx100v2_switch_01.ogg'), 1, 0), (L(M, 'metal_close_01.ogg'), .5, .02)), .2), .85, 5)
    saca('lata', fin(junta((L(X, 'sfx100v2_air_01.ogg')[:int(F * .7)], .7, .12), (L(X, 'sfx100v2_metal_03.ogg')[:int(F * .3)], 1, 0)), .2), .85, 5); saca('vidrio', fin(L(X, 'sfx100v2_glass_02.ogg'), .2), .85, 5); saca('moneda', fin(L(M, 'keys_03.ogg')[:int(F * .7)], .2), .8, 5); saca('maquina', bucle(np.tile(lee(W + X + '/sfx100v2_loop_machine_02.ogg', 1), (3, 1))[:int(F * 9)], 1), .6, 4)
def quejas():
    """quejidos al recibir un tiro y arrastre de los que van por el suelo"""
    V = sorted(glob.glob(W + 'zombie-skeleton*/*/zombieYell*.wav')); V = [lee(f) for f in V if '__MAC' not in f]; V.sort(key=len, reverse=True)
    for i, v in enumerate(V[:8]): saca(f'due_{i}', garganta(v, [.80, .72, .86, .77][i % 4], .18, 1.9, .16), .85, 5)
    for i in range(4):
        s = lee(W + f'40-cc0-water-splash-slime-sfx/slime_{i * 3 + 3:02d}.ogg', 1); s = tono(s[:int(F * .5)] / np.abs(s).max(), .6); n = len(s); t = np.arange(n) / n
        r = ban(g.normal(size=(n, 1)), 180, 1500) * (np.sin(np.pi * t ** .7) ** 1.5)[:, None]; r = r * (1 + .6 * baja(g.normal(size=(n, 1)), 22) / .03 * .1); r /= np.abs(r).max(); saca(f'arrastra_{i}', fin(baja(s, 1800) * .5 + r * .55, .2, .05), .75, 4)
for n, f in (('armas', armas), ('tiempo', tiempo), ('voces', voces), ('golpe', golpe), ('quejas', quejas)):
    if not solo or solo == n: f()
