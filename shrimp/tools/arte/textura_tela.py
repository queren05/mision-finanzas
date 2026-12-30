"""Tela vieja de sábana y colchón: python textura_tela.py -> assets/mapa/tex/tela_{c,n,orm}"""
import os, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/tex/'); g = np.random.default_rng(9); S = 1024; Y, X = np.mgrid[0:S, 0:S] / S * 2 * np.pi
def r(s, a=1): q = G(g.random((S, S)), (s, s * a), mode='wrap'); return (q - q.min()) / np.ptp(q)
tr = .5 + .25 * np.sin(X * 170) * np.sign(np.sin(Y * 85)) + .25 * np.sin(Y * 170) * np.sign(np.sin(X * 85)); hilo = r(1.2, 14) * .5 + r(1.2, 1 / 14) * .5
arr = 1 - np.abs(r(26) - .5) * 5; arr = np.clip(arr, 0, 1) ** 2 * .5 + (1 - np.clip(np.abs(r(60, .4) - .5) * 6, 0, 1)) ** 2 * .5; arr = G(arr, 3, mode='wrap')
ma = np.clip((r(70) * .6 + r(22) * .4 - .52) * 5, 0, 1); borde = np.clip(1 - np.abs(ma - .35) * 4, 0, 1) * (ma > .02); pol = r(9)
c = (.70 + .08 * tr + .10 * (hilo - .5) + .08 * (pol - .5))[..., None] * np.array([1, .975, .92]); c = c * (1 - ma[..., None] * np.array([.22, .33, .46])) * (1 - borde[..., None] * np.array([.12, .18, .24])); c *= (.86 + .14 * arr)[..., None]
h = arr * 22 + tr * .55 + hilo * 1.2; dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5; n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
im = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')); im(c).save(D + 'tela_c.jpg', quality=93); im(n * .5 + .5).save(D + 'tela_n.png'); im(np.dstack([.75 + .25 * arr, .93 - .12 * ma, 0 * h])).save(D + 'tela_orm.jpg', quality=93)
