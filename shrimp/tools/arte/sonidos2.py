"""Segunda tanda: un disparo por arma, pasos, recargas a su volumen, escopeta, reja, generador, radio, sirena, rebotes y más voces de infectado.
sonidos2.py <carpeta con las grabaciones de partida>"""
import numpy as np, subprocess, sys, os
from scipy.signal import butter, sosfilt, fftconvolve, resample
E = sys.argv[1] + '/'; D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sonido/'); F = 44100; g = np.random.default_rng(11)
def lee(n, r=E): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', r + n + '.ogg', '-f', 'f32le', '-ar', str(F), '-ac', '1', '-'], capture_output=True).stdout, '<f4').copy()
def saca(n, x, pico=.9, q=5): x = x / np.abs(x).max() * pico; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(F), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), D + n + '.ogg'], input=x.astype('<f4').tobytes(), check=True)
def ban(x, a, b): return sosfilt(butter(2, [a, b], 'band', fs=F, output='sos'), x)
def baja(x, a): return sosfilt(butter(2, a, 'low', fs=F, output='sos'), x)
def alta(x, a): return sosfilt(butter(2, a, 'high', fs=F, output='sos'), x)
def tono(x, k): return resample(x, int(len(x) / k))
def cola(x, seg, cae, b=2600, a=180): ir = g.normal(size=int(F * seg)) * np.exp(-np.arange(int(F * seg)) / F * cae); return fftconvolve(x, ban(ir, a, b))
def fin(x, s=.1): n = int(F * s); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); return x
def onda(f, s): return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, int(F * s))) / F)
def tiro(sal, base, dur, sub, golpe, chas, reverb, dis=1.7, mec=.10, bajo=0):
    b = lee(base); n = int(F * dur); b = np.pad(b, (0, max(0, n - len(b))))[:n]; i = np.argmax(np.abs(b) > .2 * np.abs(b).max()); b = np.roll(b, -max(0, i - 40)); b /= np.abs(b).max(); t = np.arange(n) / F
    x = b * np.exp(-t * 4.5 / dur) + golpe * np.sin(2 * np.pi * np.cumsum(sub + sub * 1.7 * np.exp(-t * 45)) / F) * np.exp(-t * 17 / dur ** .5) + chas * ban(g.normal(size=n), 1800, 9500) * np.exp(-t * 90) + mec * ban(g.normal(size=n), 1300, 5200) * (np.abs(t - .06) < .006)
    if bajo: x = baja(x, bajo)
    y = cola(x, dur * .9, 6.0 / dur ** .6)[:n]; y /= np.abs(y).max(); x = np.tanh(x * dis) + reverb * y * np.minimum(1, t * 30); saca(sal, fin(x, .15), .9, 6)
tiro('tiro_pistola', 'shot_pistol', .75, 78, .55, .55, .26, 1.6, .12); tiro('tiro_subfusil', 'shot_smg', .55, 92, .55, .28, .20, 1.4, .30, 5200)   # el subfusil lleva silenciador
tiro('tiro_escopeta', 'shot_shotgun', 1.25, 44, 1.0, .70, .42, 2.1, .04); tiro('tiro_precision', 'shot_sniper', 1.6, 48, .9, .9, .50, 2.0, .06); tiro('tiro_ametralladora', 'shot_lmg', .85, 54, .85, .55, .30, 1.9, .16)
# pasos: bota sobre suelo duro con un punto de tacón, puntera y arenilla (ocho distintos)
for i in range(8):
    b = lee(f'boot_{i}'); b = b[:int(F * .30)]; b = np.pad(b, (0, int(F * .34) - len(b))); b /= np.abs(b).max(); t = np.arange(len(b)) / F; ar = ban(g.normal(size=len(b)), 1500, 6500) * (np.exp(-((t - .035) / .02) ** 2) * .06 + np.exp(-((t - .10) / .03) ** 2) * .05); saca(f'step_{i}', fin(baja(b, 6500) * .9 + .5 * onda(np.full(len(b), 74.), len(b) / F)[:len(b)] * np.exp(-t * 34) + ar, .06), .8)
def clic(f, s, k, n=1): t = np.arange(int(F * s)) / F; return sum(np.sin(2 * np.pi * f * m * t + g.uniform(0, 6)) * np.exp(-t * k * m ** .5) / m for m in (1, 1.52, 2.31, 3.17)) + .6 * ban(g.normal(size=len(t)), 1500, 9000) * np.exp(-t * k * 2)
def pon(x, y, s, v=1.0): i = int(F * s); x[i:i + len(y)] += (y * v)[:len(x) - i]
# cargador fuera y dentro: la grabación, a su volumen, más un golpe seco de metal y polímero
for n, h in (('load1', 1), ('load2', .72)):
    b = lee(n); b = np.pad(b / np.abs(b).max(), (0, int(F * .12))); t = np.arange(len(b)) / F; i = np.argmax(np.abs(b)); q = clic(820 * h, .09, 70) * .35; pon(b, q, max(0, i / F - .004)); b += .8 * np.sin(2 * np.pi * 135 * h * t) * np.exp(-np.maximum(0, t - i / F) * 55) * (t >= i / F); saca(n, fin(np.tanh(b * 1.3), .05), .85)
p = lee('shotgun_pump'); p /= np.abs(p).max(); m = len(p) // 2; saca('bomba1', fin(p[:m], .03), .9); saca('bomba2', fin(p[m:], .03), .9)
x = np.zeros(int(F * .30)); pon(x, clic(1150, .06, 80), .0, .5); pon(x, ban(g.normal(size=int(F * .10)), 900, 4200) * np.hanning(int(F * .10)), .03, .22); pon(x, clic(640, .12, 48), .14, 1.0); saca('cartucho', fin(x, .05), .8)
for i in range(3):   # bala contra chapa u hormigón
    t = np.arange(int(F * .5)) / F; x = ban(g.normal(size=len(t)), 1800, 9000) * np.exp(-t * 75) + .35 * baja(g.normal(size=len(t)), 420) * np.exp(-t * 40) * 3; f = g.uniform(1500, 2600)
    if i: x += .30 * np.sin(2 * np.pi * np.cumsum(f * np.exp(-t * g.uniform(1.0, 2.2))) / F) * np.exp(-t * 9) * np.minimum(1, t * 60)
    saca('rebote' if i == 0 else f'rebote{i}', fin(x), .85)
x = np.zeros(int(F * 2.1)); t = np.arange(len(x)) / F   # reja que corre por su guía y pega al final
x += ban(g.normal(size=len(x)), 250, 2400) * .10 * np.clip(t * 6, 0, 1) * (t < 1.52); [pon(x, clic(g.uniform(380, 720), .12, 45), .08 + i * .062 + g.uniform(-.01, .01), g.uniform(.08, .2)) for i in range(23)]; pon(x, clic(900, .15, 45), .0, .8); pon(x, clic(210, .55, 11), 1.5, 1.2); y = cola(x, .9, 6)[:len(x)]; saca('reja', fin(x + .5 * y / np.abs(y).max(), .2), .9)
x = np.zeros(int(F * 6.0)); t = np.arange(len(x)) / F; r = np.clip((t - .5) / 2.6, 0, 1); f = 9 + 26 * r; fa = np.cumsum(f) / F   # generador: palanca, dos intentos y arranca
pul = np.exp(-((fa % 1) * 9)) ; x += (baja(g.normal(size=len(x)), 260) * 3.2 * pul + .5 * np.sin(2 * np.pi * np.cumsum(f * 2) / F) + .22 * np.sin(2 * np.pi * np.cumsum(f * 4.02) / F)) * np.clip((t - .45) * 3, 0, 1) * np.clip((6 - t) / 1.6, 0, 1); pon(x, clic(300, .4, 18), 0, 1.6); pon(x, clic(180, .6, 9), 3.3, 1.8); saca('generador', np.tanh(x * 1.1), .9)
x = np.zeros(int(F * 2.6)); t = np.arange(len(x)) / F; rui = ban(g.normal(size=len(x)), 500, 3000); hab = np.repeat(np.clip(g.normal(.5, .5, 27), 0, 1.4), int(F * .1))[:len(x)]; hab = np.pad(baja(hab, 14), (0, len(x) - len(hab))); voz = sum(np.sin(2 * np.pi * np.cumsum(k * (125 + 18 * np.sin(t * 5.1) + 9 * np.sin(t * 13))) / F) / k for k in range(1, 22)); x = np.tanh(ban(voz * hab, 420, 2700) * 2.6) * .55 + rui * .16; x[:int(F * .07)] += onda(1250., .07) * .5; x[-int(F * .1):] += onda(950., .1)[:int(F * .1)] * .5; saca('radio', fin(x, .02), .8)
t = np.arange(int(F * 5)) / F; f = 118 + 1.5 * np.sin(t * 4); x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / F + k) / k ** .8 for k in range(1, 9)) * np.clip(t * 5, 0, 1) * np.clip((2.9 - t) * 4, 0, 1); y = cola(x, 2.2, 1.8, 1200, 70)[:len(x)]; saca('sirena', fin(np.tanh(x * .5) * .55 + .7 * y / np.abs(y).max(), .5), .85)   # bocina de la lancha
# gruñidos: a partir de los que hay, más graves y rasgados, para que no se repitan siempre los tres mismos
fu = [lee(n) for n in ('z_roar1', 'z_roar2', 'z_roar3', 'z_hit1', 'z_hit2')]
for i, (k, v) in enumerate(((0, .80), (1, .74), (2, .82), (1, 1.12), (3, .66), (4, .70), (2, .68), (0, .64))):
    x = tono(fu[k] / np.abs(fu[k]).max(), v); t = np.arange(len(x)) / F; x = x * (1 + .35 * np.sin(2 * np.pi * (27 + 5 * i) * t)); x = np.tanh(baja(x, 5200) * 1.25); y = cola(x, .5, 9, 1800)[:len(x)]; x = x + .25 * y / np.abs(y).max(); e = np.minimum(1, np.minimum(np.arange(len(x)) / (F * .02), np.arange(len(x))[::-1] / (F * .12))); saca(f'gru_{i}', x * e, .8)
t = np.arange(int(F * .16)) / F; saca('killmark', (np.sin(2 * np.pi * 1450 * t) * np.exp(-t * 55) + .8 * np.sin(2 * np.pi * 980 * np.maximum(0, t - .045)) * np.exp(-np.maximum(0, t - .045) * 48) * (t > .045) + .25 * ban(g.normal(size=len(t)), 2500, 8000) * np.exp(-t * 200)), .7); t = np.arange(int(F * .05)) / F; saca('hitmark', np.sin(2 * np.pi * 1900 * t) * np.exp(-t * 130) + .5 * ban(g.normal(size=len(t)), 2500, 8000) * np.exp(-t * 260), .6)
for i, n in enumerate(('hit_flesh1', 'hit_flesh2')):   # impacto en carne: golpe grave y húmedo
    b = lee(n); b /= np.abs(b).max(); t = np.arange(len(b)) / F; saca(n, fin(np.tanh((b + .7 * np.sin(2 * np.pi * (95 + 20 * i) * t) * np.exp(-t * 38) + .25 * ban(g.normal(size=len(b)), 600, 2600) * np.exp(-t * 30)) * 1.4), .06), .85)
