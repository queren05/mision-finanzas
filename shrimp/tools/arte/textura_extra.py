import sys; sys.argv = ['x', '../../assets/mapa/tex/']
import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G
D = sys.argv[1]; rg = np.random.default_rng(5); S = 512
r = lambda s: (lambda g: (g - g.min()) / np.ptp(g))(G(rg.random((S, S)), s, mode='wrap')); h = np.zeros((S, S)); Y, X = np.mgrid[0:S, 0:S]
for _ in range(900):
    x, y, q = rg.integers(0, S), rg.integers(0, S), rg.uniform(2, 13); dx = (X - x + S // 2) % S - S // 2; dy = (Y - y + S // 2) % S - S // 2; d = np.sqrt(np.maximum(0, 1 - (dx ** 2 + (dy * rg.uniform(.8, 1.5)) ** 2) / q ** 2)); h = np.maximum(h, d * q / 13 * rg.uniform(.5, 1))
t = h + .35 * r(4) + .25 * r(14); t /= t.max(); c = (.16 + .5 * t ** 1.4)[..., None] * np.array([1, .86, .72]) * (.75 + .5 * r(30))[..., None]
im = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')); im(c).save(D + 'tierra_c.jpg', quality=92)
dx = (np.roll(t, -1, 1) - np.roll(t, 1, 1)) * 5; dy = (np.roll(t, -1, 0) - np.roll(t, 1, 0)) * 5; v = np.dstack([-dx, dy, np.ones_like(t)]); im(v / np.linalg.norm(v, axis=2, keepdims=True) * .5 + .5).save(D + 'tierra_n.png'); im(np.dstack([.4 + .6 * t, np.full_like(t, .85), 0 * t])).save(D + 'tierra_orm.jpg', quality=92)
