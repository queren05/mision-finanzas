"""Infectados, paso 2 de 3: podredumbre, heridas, venas, suciedad y ropa rota, punto a punto sobre el atlas.
~/shrimp-arte/v/bin/python persona_b.py <tipo>  ->  ~/shrimp-arte/persona/<tipo>_{c,n,orm}.png"""
import sys, os, numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image, ImageDraw, ImageFont
from escultor import Ruido, celdas
from persona_tipos import TIPOS
F = np.float32; tipo = sys.argv[1]; P = TIPOS[tipo]; O = os.path.expanduser('~/shrimp-arte/persona/'); M = np.load(O + tipo + '_mapas.npz'); T = M['pos'].shape[0]
idm = np.rint(M['id'][..., 0] * 32).astype(int) - 1; yy, xx = np.where(idm >= 0); CL = [str(c) for c in M['clases']]; cl = np.array(CL)[idm[yy, xx]]
p = M['pos'][yy, xx].astype(F); n = M['nor'][yy, xx].astype(F); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-6; foto = np.clip(M['foto'][yy, xx], 0, 1); alfa = M['alfa'][yy, xx, 0]; ao = M['ao'][yy, xx, 0]; ojos = M['ojos']
S = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-6) ** (1 / 2.4) - .055).astype(F)
foto = S(foto) if foto.max() <= 1 else foto
R = Ruido(P.get('sem', 3)); N = len(p); un = np.ones((N, 3), F); C = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], F) / 255
def mz(a, b, t): return a + (b - a) * np.clip(t, 0, 1).astype(F)[:, None]
def sua(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def bola(c, r): return np.linalg.norm((p - np.array(c, F)) / (np.array(r, F) if np.ndim(r) else r), axis=1)
gordo, med, fino, poro = R(p, 5, 3), R(p, 16, 4), R(p, 90, 3), R(p, 420, 2); fl = R(p * [1, 1, .22], 26, 4)
col = foto.copy(); rug = np.full(N, .7, F); met = np.zeros(N, F); h = np.zeros(N, F); al = np.ones(N, F); carne = np.zeros(N, F)
piel, tela, pelo, bota, ojo, die, len_ = (cl == k for k in ('piel', 'tela', 'pelo', 'bota', 'ojo', 'diente', 'lengua'))
concha = cl == 'concha'
cab = p[:, 2] > 1.52
# ---------------------------------------------------------------- piel muerta
g = foto @ np.array([.3, .59, .11], F); s = foto * .25 + g[:, None] * .75; s = s / max(.12, float(np.median(g[piel]))) * P.get('tono', .62)
s = s * mz(un * C('#b9b59a') * 1.25, un * C('#8e9a7c') * 1.2, med + .5); s = mz(s, s * C('#a07a8c') * 1.35, sua(.0, .5, gordo) * .75)           # lividez
s = mz(s, s * C('#6f7a52') * 1.3, sua(.12, .55, R(p + 3, 8, 4)) * .8)                                                                   # manchas verdosas
q = p + .010 * np.stack([R(p, 22, 2), R(p + 5, 22, 2), R(p + 9, 22, 2)], 1); v1 = np.abs(R(q, 15, 1)); v2 = np.abs(R(q + 2, 34, 1)); mv = sua(-.15, .35, R(p + 7, 6, 2))
ven = np.exp(-(v1 / .030) ** 2) * mv + .6 * np.exp(-(v2 / .035) ** 2) * mv; s = mz(s, un * C('#3d2b3f'), ven * .72); h += piel * ven * .0007
c1, _ = celdas(p[piel], .0016, 5); cp = np.ones(N, F); cp[piel] = c1; h += piel * (.00022 * np.clip(.5 - cp, 0, 1) * -1 + .00018 * fino + .0009 * med)
arru = 1 - np.abs(R(p * [1, 1, 2.6], 34, 2)) * 3; h += piel * cab * np.clip(arru, 0, 1) * .0006
# cuencas hundidas y oscuras, labios secos
do = np.minimum(bola(ojos[0], (.030, .05, .023)), bola(ojos[1], (.030, .05, .023))); cu = np.exp(-(do / 1.0) ** 2); s = mz(s, un * C('#2c1620'), cu * .88 * piel); 
bz = float(M['jaw'][2]) - .0; bo = np.array([0, float(ojos[0][1]) - .012, float(ojos[0][2]) - .075], F); db = bola(bo, (.036, .045, .020)); s = mz(s, un * C('#3a1216'), np.exp(-db ** 2) * .85); dentro = piel & (p[:, 1] > bo[1] + .016) & (np.abs(p[:, 0]) < .032) & (np.abs(p[:, 2] - bo[2]) < .028) & cab & (n[:, 1] > -.2)
# úlceras: el borde se levanta y dentro hay carne
ul = R(p + 11, 17, 4) + .30 * R(p, 70, 2); u0 = P.get('ulcera', .30); ulc = sua(u0, u0 + .10, ul); bor = np.exp(-((ul - u0) / .05) ** 2); carne = np.maximum(carne, ulc * piel)
for c, r in P.get('heridas', []): d = bola(c, r) + .35 * med + .12 * fino; w = 1 - sua(.80, 1.0, d); carne = np.maximum(carne, w * piel); bor = np.maximum(bor, np.exp(-((d - .95) / .10) ** 2))
roto = np.full(N, 9., F)
for c, r in P.get('rotos', []): roto = np.minimum(roto, bola(c, r))
carne = np.maximum(carne, piel * (1 - sua(.35, .75, roto + .4 * med))); ao = np.where(piel & (p[:, 2] < 1.50), np.maximum(ao, .62), ao); ao = np.where(concha, .45 + .55 * ao, ao)
h += piel * (bor * .0009 - carne * (.0030 + .0016 * R(p, 60, 3))); s = mz(s, un * C('#5a2a22'), bor * .7)
fib = R(p * [1, 1, .25], 120, 2); car = mz(un * C('#5e1410'), un * C('#1d0507'), med * 1.4 + .5); car = mz(car, un * C('#8f3a2a'), np.clip(fib, 0, 1)); car = mz(car, un * C('#a58a5a'), sua(.35, .6, R(p + 21, 30, 3)) * .6)
s = mz(s, car, carne); s[dentro] = mz(un * C('#2a0a0c'), un * C('#120304'), med + .5)[dentro]
rp = .52 + .13 * med - .10 * cu; rp = rp + (.24 + .12 * fino - rp) * carne; rp = rp - .16 * sua(.1, .5, R(p + 31, 7, 3))   # zonas sudadas
col[piel] = s[piel]; rug[piel] = rp[piel]
# ---------------------------------------------------------------- ropa
if tela.any():
    lum = g / max(.05, float(np.median(g[tela]))); lum = np.clip(lum, .25, 2.2) ** P.get('contraste', .8); t = P['ropa'](p, n, foto, lum, R, C, mz, un, sua)
    q = p + .02 * np.stack([R(p, 9, 2), R(p + 5, 9, 2), R(p + 9, 9, 2)], 1); arr = np.clip(1 - np.abs(R(q * [.7, .7, 1.8], 15, 2)) * 2.4, -1, 1); h += tela * arr * .0022
    tr = np.sin((p[:, 2] + .3 * p[:, 0]) * 4200) * .5 + np.sin((p[:, 0] + p[:, 1]) * 4200) * .5; h += tela * tr * .00007; t = t * (1 + .10 * tr[:, None] * .5); t = mz(t, t * .6, sua(.0, -.8, arr) * .5)
    # sudor y mugre de meses
    t = mz(t, t * C('#8a7a58') * 1.05, sua(-.1, .5, R(p + 13, 6, 4)) * .8); t = mz(t, un * C('#2a231a'), sua(.12, .55, R(p + 17, 9, 5)) * .7); t = mz(t, un * C('#211c15'), sua(.55, .05, p[:, 2] + .18 * med) * .75)
    de = roto + .55 * med + .22 * fl; al = np.where(tela, np.where(de < .86, 0, 1), al); t = mz(t, t * .35, np.exp(-((de - .92) / .10) ** 2)); h += tela * np.exp(-((de - .95) / .09) ** 2) * .0012
    for z0, am in P.get('bajos', []): e = p[:, 2] - z0 + am * fl; al = np.where(tela & (np.abs(p[:, 2] - z0) < .12) & (e < 0) & P['es_bajo'](p, z0), 0, al)
    ag = R(p + 41, 24, 3); al = np.where(tela & (ag > .66), 0, al); al = np.where(tela & (alfa < .4), 0, al)
    col[tela] = t[tela]; rug[tela] = (.88 + .08 * med)[tela]
# ---------------------------------------------------------------- pelo, botas, ojos y dientes
hb = P.get('pelo', '#2b241d'); ph = np.clip(g / .25, .3, 2.0)[:, None] * C(hb); ph = mz(ph, un * C('#141009'), sua(-.1, .4, med) * .6); col[pelo] = ph[pelo]; rug[pelo] = .55; al = np.where(pelo & ((alfa < .45) | (R(p + 51, 14, 3) > P.get('calva', .16))), 0, al)
bt = foto * .55; bt = mz(bt, un * C('#3a3226'), sua(-.2, .4, med) * .75); col[bota] = bt[bota]; rug[bota] = (.55 + .2 * med)[bota]
for e in ojos:   # ojo lechoso, con la niña apenas visible y venas
    k = ojo & (np.linalg.norm(p - e, axis=1) < .03); f = p - e.astype(F); r = np.hypot(f[:, 0], f[:, 2]) + (f[:, 1] > 0) * .05; b = mz(un * C('#a9a08a'), un * C('#7a2a22'), np.exp(-(np.abs(R(p, 160, 2)) / .06) ** 2) * sua(.003, .010, r) * .9); b = mz(b, un * C('#7d1f1a'), sua(.0085, .0125, r) * .7)
    b = mz(b, un * C(P.get('iris', '#8fa0a0')), 1 - sua(.0052, .0062, r)); b = mz(b, un * C('#3c4a4a'), np.exp(-((r - .0056) / .0006) ** 2) * .7); b = mz(b, un * C('#4c5658'), 1 - sua(.0014, .0026, r)); col[k] = b[k]; rug[k] = .06
d = mz(foto * C('#c9b27a'), foto * C('#5c3d1e'), sua(-.3, .4, R(p, 110, 3))); en = foto[:, 0] > foto[:, 1] * 1.35; d = mz(d, un * C('#4a1412'), en * .9); d = mz(d, un * C('#1f0806'), sua(.0, .5, R(p, 60, 3)) * .55); col[die] = d[die]; rug[die] = .22; col[len_] = (mz(un * C('#4a1a20'), un * C('#1f0a10'), med + .5))[len_]; rug[len_] = .2
if concha.any():
    band = np.sin(p[:, 2] * 60 + 2.5 * gordo + 3 * np.abs(p[:, 0])) * .5 + .5; k1 = np.ones(N, F); k1[concha] = celdas(p[concha], .006, 5)[0]; gr = np.clip(1 - k1 * 1.6, 0, 1); s = mz(un * C('#9a4a2c'), un * C('#c08a5e'), med + .35); s = mz(s, un * C('#3a120e'), band * .8 * (gordo + .7)); s = mz(s, un * C('#c99a70'), gr * .30); s = mz(s, un * C('#2f3a2a'), sua(.0, .5, R(p, 6, 4)) * .7); s = mz(s, un * C('#1a0d0a'), sua(.1, .5, fl) * .5)
    col[concha] = s[concha]; rug[concha] = (.30 + .22 * med + .1 * fino)[concha]; h += concha * (gr * .0007 + .0005 * med + .00015 * fino)
# ---------------------------------------------------------------- sangre y barro por encima de todo
bs = np.exp(-(bola(bo + np.array([0, .0, -.05], F), (.055, .09, .10))) ** 2) * 1.25 + np.exp(-(bola((0, -.12, 1.36), (.11, .12, .20))) ** 2) * .95 + np.exp(-((roto - .9) / .5) ** 2) * .7 + (np.abs(p[:, 0]) > .50) * .55
ch = sua(.46, .60, bs * (.62 + 1.1 * fl + .5 * med + .35 * fino)); sp = sua(.44, .50, R(p + 61, 55, 2)) * sua(.0, .4, gordo + .2); ch = np.maximum(ch, sp * .8) * (1 - ojo); seca = mz(un * C('#3b0705'), un * C('#170302'), med + .6); col = mz(col, seca, ch * .90); rug = rug + (.26 + .3 * sua(-.2, .4, fino) - rug) * ch; h += ch * .0002
ba = sua(.50, .02, p[:, 2] + .25 * med) * .8 * (1 - ojo); col = mz(col, un * C('#241d14'), ba); rug = rug + (.9 - rug) * ba
col *= ((.42 + .58 * ao) ** 1.0)[:, None]
if P.get('letra'): pass
# ---------------------------------------------------------------- a imagen
def lleno(x, k=1):
    im = np.zeros((T, T, k), F); im[yy, xx] = x.reshape(N, k); return im
masc = idm >= 0; _, (iy, ix) = distance_transform_edt(~masc, return_indices=True)
Hh = lleno(h)[..., 0][iy, ix]; Pm = M['pos'][iy, ix]
def der(e):
    dP = np.zeros_like(Pm); dh = np.zeros_like(Hh); sl = [slice(1, -1) if a == e else slice(None) for a in (0, 1)]; a = [slice(2, None) if z == e else slice(None) for z in (0, 1)]; b_ = [slice(None, -2) if z == e else slice(None) for z in (0, 1)]
    dP[tuple(sl)] = Pm[tuple(a)] - Pm[tuple(b_)]; dh[tuple(sl)] = Hh[tuple(a)] - Hh[tuple(b_)]; l = np.linalg.norm(dP, axis=2); med_ = np.median(l[masc]); mal = (l > med_ * 6) | (l < 1e-6); return np.where(mal, 0, dh / np.maximum(l, 1e-6))
sx, sy = der(1), der(0); k = 1.0; t0 = M['tan'][iy, ix] * 2 - 1; nx = t0[..., 0] - np.clip(sx * k, -1.2, 1.2); ny = t0[..., 1] - np.clip(sy * k, -1.2, 1.2); nz = np.maximum(t0[..., 2], .2); l = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
no = np.stack([nx / l, ny / l, nz / l], 2) * .5 + .5; cur = gaussian_filter(Hh, 2.5) - Hh; ci = lleno(np.clip(col, 0, 1), 3)[iy, ix] * (1 - np.clip(cur / .0009, -.35, .55))[..., None]
def g_(n_, x): Image.fromarray((np.clip(x[::-1], 0, 1) * 255 + .5).astype(np.uint8)).save(O + tipo + n_ + '.png')
g_('_c', np.concatenate([ci, lleno(al)[..., 0][iy, ix][..., None]], 2)); g_('_n', no); g_('_orm', np.stack([lleno(ao)[..., 0], lleno(np.clip(rug, .04, 1))[..., 0], lleno(met)[..., 0]], 2)[iy, ix]); print('PINTADO', tipo, N)
