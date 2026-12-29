"""Lluvia, chapoteo, tierra que revienta y disparo por capas -> assets/sonido"""
import numpy as np, subprocess, sys, os
from scipy.signal import butter, sosfilt, fftconvolve
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sonido/'); F = 44100; g = np.random.default_rng(2)
def fil(x, a, b=None): return sosfilt(butter(2, a if b is None else [a, b], 'high' if b is None else 'band', fs=F, output='sos'), x, axis=0)
def baja(x, a): return sosfilt(butter(2, a, 'low', fs=F, output='sos'), x, axis=0)
def saca(n, x, q=5): x = x / np.abs(x).max() * .9; ch = 1 if x.ndim == 1 else 2; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(F), '-ac', str(ch), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), D + n + '.ogg'], input=x.astype('<f4').tobytes(), check=True)
N = F * 24; r = g.normal(size=(N + F, 2)); m = fil(r, 900, 7000) * .55 + fil(r, 250, 900) * .5 + baja(r, 220) * .8; lento = np.interp(np.arange(N + F) / F, np.arange(27), g.uniform(.75, 1.1, 27))[:, None]; m *= lento
for _ in range(5200):   # gotas sueltas sobre chapa y charcos
    i = g.integers(0, N); L = int(F * g.uniform(.008, .03)); t = np.arange(L) / F; f = g.uniform(900, 5200); s = np.sin(2 * np.pi * f * t * (1 + t * 6)) * np.exp(-t * g.uniform(150, 420)) * g.uniform(.15, 1.4) ** 2; p = g.uniform(.15, .85); m[i:i + L, 0] += s * p; m[i:i + L, 1] += s * (1 - p)
k = np.linspace(0, 1, F)[:, None]; m[:F] = m[:F] * k ** .5 + m[N:N + F] * (1 - k) ** .5; saca('lluvia', m[:N], 4)
t = np.arange(int(F * .28)) / F; x = fil(g.normal(size=len(t)), 700, 5200) * np.exp(-t * 26) * np.minimum(1, t * 160)
for _ in range(26): i = g.integers(0, int(F * .12)); q = np.arange(int(F * .03)) / F; x[i:i + len(q)] += .7 * np.sin(2 * np.pi * g.uniform(500, 1900) * q * (1 + 5 * q)) * np.exp(-q * 160)
saca('chof', x)
t = np.arange(int(F * 1.5)) / F; x = baja(g.normal(size=len(t)), 170) * np.exp(-t * 5) * 5 + np.sin(2 * np.pi * 46 * t * np.exp(-t)) * np.exp(-t * 7) * .8
for _ in range(120): i = int(F * min(1.35, g.exponential(.32))); L = int(F * g.uniform(.01, .06)); x[i:i + L] += (fil(g.normal(size=L), 300, 3500) * np.exp(-np.arange(L) / L * 5) * g.uniform(.1, .7))[:len(x[i:i + L])]
saca('tierra', x)
b = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', sys.argv[1], '-f', 'f32le', '-ar', str(F), '-ac', '1', '-'], capture_output=True).stdout, '<f4').copy(); n = int(F * .95); b = np.pad(b, (0, max(0, n - len(b))))[:n]; b /= np.abs(b).max(); t = np.arange(n) / F
x = b * np.exp(-t * 5) + .75 * np.sin(2 * np.pi * (58 + 95 * np.exp(-t * 48)) * t) * np.exp(-t * 21) + .6 * fil(g.normal(size=n), 1800, 9000) * np.exp(-t * 95) + .10 * fil(g.normal(size=n), 1200, 5000) * (np.abs(t - .055) < .007)   # crujido, golpe grave, mecánica
ir = g.normal(size=int(F * .85)) * np.exp(-np.arange(int(F * .85)) / F * 6.5); ir = fil(ir, 180, 2600); y = fftconvolve(x, ir)[:n]; y /= np.abs(y).max(); x = np.tanh(x * 1.7) + .30 * y * np.minimum(1, t * 30); x *= np.minimum(1, (n - np.arange(n)) / (F * .12)); saca('disparo', x, 6)
