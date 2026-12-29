"""Prepara las texturas del mapa: las de Poly Haven (CC0) ajustadas y las propias (escamas, hielo, cuerda, red...)."""
import os, sys, numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter as G
P = os.path.expanduser('~/shrimp-arte/ph/'); D = sys.argv[1]; rg = np.random.default_rng(3)
def lee(n): return np.asarray(Image.open(P + n + '.jpg').convert('RGB')).astype(float) / 255
def guarda(n, c=None, h=None, no=None, orm=None, fuerza=3.0, a=None):
    im = lambda x: Image.fromarray((np.clip(x, 0, 1) * 255).astype('uint8'))
    if c is not None:
        if a is not None: im(np.dstack([c, a])).save(D + n + '_c.png')
        else: im(c).save(D + n + '_c.jpg', quality=92)
    if h is not None: dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * fuerza; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * fuerza; v = np.dstack([-dx, dy, np.ones_like(h)]); no = v / np.linalg.norm(v, axis=2, keepdims=True) * .5 + .5
    if no is not None: im(no).resize((512, 512), 1).save(D + n + '_n.png')
    if orm is not None: im(orm).resize((512, 512), 1).save(D + n + '_orm.jpg', quality=92)
for n in ('muelle', 'suelo', 'hormigon', 'azulejo', 'chapa', 'oxido', 'madera', 'ladrillo', 'yeso', 'asfalto', 'tablas', 'pintura'):
    c, no, orm = lee(n + '_c'), lee(n + '_n'), lee(n + '_orm'); L = c.mean(2, keepdims=True)
    if n == 'pintura':   # el color de la pintura pasa a neutro para teñirlo por pieza; el óxido se queda
        rojo = np.clip((c[..., :1] - c[..., 2:]) * 4.2 - .35, 0, 1); L = c @ np.array([.5, .3, .2]); m = np.median(L); neu = np.clip(L / m * .84, 0, 1)[..., None]; rojo = np.clip(rojo + .45 * (rojo < .99), 0, 1); neu = np.clip(neu, .6, 1); c = neu * rojo + np.clip(c * 1.6, 0, 1) * np.array([1, .85, .75]) * (1 - rojo); orm[..., 2] = .0 + (1 - rojo[..., 0]) * .2; orm[..., 1] = np.clip(orm[..., 1] * .8, .3, 1)
    if n == 'madera': c = c / c.mean() * .5; c = (c * .15 + c.mean(2, keepdims=True) * .85) * np.array([1.14, 1.0, .84])
    if n == 'tablas': c = np.clip(c * 1.5, 0, 1)
    if n == 'suelo': c = np.clip(c * 1.15, 0, 1); g = G(rg.random((1024, 1024)), 60, mode='wrap'); g = (g - g.min()) / np.ptp(g); c *= (.78 + .4 * g)[..., None]
    if n == 'hormigon': c = c * .3 + L * .7
    if n == 'ladrillo': c = (c * .55 + L * .45) * np.array([.86, .8, .78])
    if n == 'yeso': c = np.clip((c * .8 + L * .2) * 1.12, 0, 1)
    if n == 'oxido': c = np.clip(c * np.array([.62, .55, .52]) , 0, 1); orm[..., 2] *= .6
    guarda(n, c, no=no, orm=orm)
S = 512; Y, X = np.mgrid[0:S, 0:S] / S; ruido = lambda s: (lambda g: (g - g.min()) / np.ptp(g))(G(rg.random((S, S)), s, mode='wrap')); U = np.ones((S, S))
# escamas
h = np.zeros((S, S)); N = 32
for f in (0, 1): u = (X * N + .5 * f) % 1 - .5; v = (Y * N / 1 + .5 * f) % 1 - .5; h = np.maximum(h, np.clip(1 - (u * u + (v + .1) ** 2) * 3.4, 0, 1) * (.8 + .2 * f))
c = (.62 + .38 * h) * (.8 + .3 * ruido(24)); guarda('pescado', np.dstack([c, c, c * 1.02]), h, orm=np.dstack([U, .24 + .22 * ruido(10), U * .15]), fuerza=1.6)
h = ruido(3) * .5 + ruido(8); c = .74 + .2 * (h / h.max()); guarda('hielo', np.dstack([c * .9, c * .97, c]), h, orm=np.dstack([U, .22 + .3 * ruido(6), U * 0]), fuerza=9)
h = ruido(40) * .2 + ruido(1.2) * .12; c = .86 + .1 * ruido(30) - .22 * (ruido(6) > .74) * ruido(3); guarda('plastico', np.dstack([c, c, c]), h, orm=np.dstack([U, .42 + .25 * ruido(14), U * 0]), fuerza=1)
c = .055 + .05 * ruido(8); guarda('goma', np.dstack([c, c, c * 1.03]), ruido(2), orm=np.dstack([U, .72 + .2 * ruido(12), U * 0]), fuerza=1)
h = np.abs(np.sin((X * 4 + Y * 24) * np.pi)); c = .55 + .45 * h * (.7 + .3 * ruido(2)); guarda('cuerda', np.dstack([c] * 3), h, orm=np.dstack([.5 + .5 * h, U * .95, U * 0]), fuerza=3)
def red(N, g): a = np.abs(((X + Y) * N) % 1 - .5); b = np.abs(((X - Y) * N) % 1 - .5); k = np.maximum(a, b); return np.clip((k - (.5 - g)) / .02, 0, 1), k
a, k = red(8, .055); guarda('red', np.dstack([U * .85] * 3), a=a)
h = np.zeros((S, S))
for N_, o in ((10, 0), (14, .3), (18, .6)): a, _ = red(N_, .1); h = np.maximum(h, G(np.roll(a, int(o * 90), 1), .8, mode='wrap') * (1 - o * .5))
c = .1 + .85 * h * (.75 + .25 * ruido(9)); guarda('malla', np.dstack([c] * 3), h, orm=np.dstack([.3 + .7 * h, U * .85, U * 0]), fuerza=3)

suc = ruido(30) * .6 + ruido(5) * .4; bajo = G((rg.random((1, S)) > .93).astype(float).repeat(S, 0) * ruido(20), (30, 1.2), mode='wrap'); j = np.minimum(np.abs((X * 2) % 1 - .5) * -2 + 1, 1); junta = np.clip(1 - np.abs(((X * 2) % 1) - .5) / .008, 0, 1)
c = .93 - .2 * suc ** 2 - .5 * bajo - .45 * junta; guarda('panel', np.dstack([c, c * .995, c * .98]), -G(junta, 1) + ruido(30) * .1, orm=np.dstack([1 - .5 * junta, .34 + .25 * suc, U * 0]), fuerza=2)
c = .84 + .12 * ruido(20) - .35 * (ruido(4) > .72) * ruido(8) - .3 * bajo; guarda('persiana', np.dstack([c, c * .98, c * .96]), ruido(20) * .2 + ruido(2) * .05, orm=np.dstack([U, .42 + .25 * ruido(10), U * .1]), fuerza=1)
lin = ((np.floor(Y * 18) % 3 > 0) & (np.abs(X - .5) < .36 - .2 * rg.random((18, 1)).repeat(S // 18 + 1, 0)[:S]) & (Y > .45) & (Y < .92)) * .55 + (((X - .5) ** 2 + (Y - .24) ** 2) < .02) * .6
c = (.9 - lin) * (.75 + .3 * ruido(20)); guarda('papel', np.dstack([c, c, c * .97]), ruido(12), orm=np.dstack([U, U * .8, U * 0]), fuerza=2)
