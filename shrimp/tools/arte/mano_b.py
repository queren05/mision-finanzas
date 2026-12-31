"""La mano, paso 2: guante táctico fino sobre la mano real, más la manga de brazo.py -> ~/shrimp-arte/brazo_alta.npz   (~/shrimp-arte/v/bin/python mano_b.py)"""
import numpy as np, os, json
from scipy.sparse import coo_matrix
import brazo
from brazo import *
d = np.load(OUT + 'mano_base.npz'); v, f = d['v'].astype(np.float64), d['f']; H = huesos(); N = len(v)
i = np.concatenate([f[:, 0], f[:, 1], f[:, 2]]); j = np.concatenate([f[:, 1], f[:, 2], f[:, 0]]); Ad = coo_matrix((np.ones(len(i)), (i, j)), (N, N)).tocsr(); Ad = ((Ad + Ad.T) > 0).astype(float); g = np.asarray(Ad.sum(1)).ravel()
def alisa(x, n, w): 
    w = w if np.ndim(w) == 0 or x.ndim == 1 else w[:, None]; gg = g if x.ndim == 1 else g[:, None]
    for _ in range(n): x = x + w * ((Ad @ x) / gg - x)
    return x
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def seg(n_): a, b, l = H[n_]; ab = b - a; t = np.clip(((v - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(v - a - t[:, None] * ab, axis=1), t
SG = {k: seg(k) for k in H if k[-1] in '123'}; fin = np.zeros(N)
for k in ('indice3', 'medio3', 'anular3', 'menique3', 'pulgar3'): fin = np.maximum(fin, (SG[k][0] < .013) * SG[k][1])
v0 = v; v = alisa(v, 40, .12 + .5 * sm(.35, .8, fin))      # las uñas se pierden bajo la tela
n = normales(v, f); v = v + n * .0011; R = Ruido(4); y = v[:, 1]; n = normales(v, f)
SG = {k: seg(k) for k in H if k[-1] in '123'}; nom = list(SG); D = np.stack([SG[k][0] for k in nom], 1); cu = D.argmin(1); t = np.stack([SG[k][1] for k in nom], 1)[np.arange(N), cu]; ded = np.array([int(k[-1]) for k in nom])[cu]; pul = np.array(['pulgar' in k for k in nom])[cu]
dor = np.empty((N, 3))
for q, k in enumerate(nom): a, b, l = H[k]; w = np.cross(l, b - a); dor[cu == q] = w / np.linalg.norm(w)
dedo = sm(.078, .100, y) + pul * sm(.0, .5, np.where(ded > 1, 1, t)); dedo = np.clip(dedo, 0, 1); nd = dor * dedo[:, None] + np.array([0, 0, 1.]) * (1 - dedo[:, None]); arr = alisa((n * nd).sum(1), 6, .6)
# zonas: palma y yemas de cuero, dorso de punto, nudillos acolchados, correa
cuero = sm(.12, -.10, arr) * sm(-.012, .002, y); cuero = np.maximum(cuero, sm(.35, .75, (ded == 3) * t) * .0 + (ded == 3) * sm(.45, .62, t)); med = R(v, 30, 4); fino = R(v, 160, 3)
nudo = np.zeros(N)
for k in ('indice', 'medio', 'anular', 'menique'):
    a, b, l = H[k + '1']; ej = (b - a) / np.linalg.norm(b - a); p = v - (a - ej * .001); lx = p @ l; ly = p @ ej; r = DED[k][3]; nudo = np.maximum(nudo, sm(1.0, .72, np.sqrt((lx / (r * .86)) ** 2 + (ly / .0135) ** 2)) * sm(.15, .5, arr))
    for z in ('2',):
        a, b, l = H[k + z]; ej = (b - a) / np.linalg.norm(b - a); p = v - a; nudo = np.maximum(nudo, .75 * sm(1.0, .75, np.sqrt(((p @ l) / (r * .72)) ** 2 + ((p @ ej) / .0075) ** 2)) * sm(.2, .5, arr))
correa = sm(-.036, -.034, y) * sm(-.010, -.012, y)
borde = np.exp(-((alisa(cuero, 3, .5) - .5) / .16) ** 2) * (1 - correa) * sm(-.01, .004, y)
# relieve: pliegues en las articulaciones, tela que se recoge en la palma, costuras hundidas
plie = np.zeros(N)
for k in nom:
    if k[-1] == '1': continue
    a, b, l = H[k]; ej = (b - a) / np.linalg.norm(b - a); s = (v - a) @ ej; ce = np.exp(-(s / .0065) ** 2) * (np.linalg.norm(v - a, axis=1) < .018); plie = np.maximum(plie, ce * (np.sin(s * 2 * np.pi / .0032 + 1.5 * R(v, 60, 2)) * .5 + .5) * np.where(arr < .25, 1.0, .55))
q = v + .012 * np.stack([R(v, 18, 2), R(v + 5, 18, 2), R(v + 9, 18, 2)], 1); ar = np.clip(1 - np.abs(R(q * A(.8, 1.5, .8), 42, 2)) * 3.0, -1, 1); flojo = sm(.0, .03, y) * sm(.10, .07, y) * .8 + .25 + .6 * sm(.01, -.05, y)
h = -.00055 * plie + .00038 * ar * flojo * (1 - nudo) - .00045 * borde + .0010 * nudo + .0014 * correa + .00005 * fino
v = v + n * h[:, None]; v = alisa(v, 2, .4); n = normales(v, f); C = lambda h_: np.array([int(h_[k:k + 2], 16) for k in (1, 3, 5)]) / 255; un = np.ones((N, 3)); mz = lambda a, b, t_: a + (b - a) * np.clip(t_, 0, 1)[:, None]
hu = np.clip(plie * .8 + borde * .9 + np.clip(-ar, 0, 1) * .25, 0, 1); al = np.clip(ar, 0, 1) * .5
te = mz(un * C('#23272b'), un * C('#30363a'), med + .4); te = mz(te, un * C('#4a4f50'), al * .5); te = mz(te, un * C('#0c0d0e'), hu * .7)
cr = mz(un * C('#6b4f34'), un * C('#46311f'), med + .4); cr = mz(cr, un * C('#94765a'), al * .5); cr = mz(cr, un * C('#1d140d'), hu * .7)
du = mz(un * C('#15171a'), un * C('#1f2226'), med + .4); co = mz(un * C('#17181a'), un * C('#2c2d2f'), med + .5)
w = (nudo > .3) * sm(.3, .6, nudo); col = mz(te, cr, cuero); col = mz(col, du, w); col = mz(col, co, correa); rug = .86 + (.60 - .86) * cuero; rug = rug + (.52 - rug) * w + (.8 - rug) * correa * (1 - w)
# manga
E = Escultura(); [E.__iadd__(p) for p in monta().p if p.mat == 'manga' or p.mat == 'reflex' or (p.mat == 'correa' and p.lo[1] < -.055)]; vm, fm, _ = E.malla(.0012); vm, nm, cm, rm = acaba(E, vm, fm)
np.savez(OUT + 'brazo_alta.npz', v=np.concatenate([v, vm]), f=np.concatenate([f, fm + N]), col=np.clip(np.concatenate([col, cm]), 0, 1), rug=np.clip(np.concatenate([rug, rm]), .05, 1), met=np.zeros(N + len(vm))); print('listo', N, len(vm))
