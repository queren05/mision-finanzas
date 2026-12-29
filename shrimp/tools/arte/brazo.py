"""Brazo derecho con guante táctico y manga de chubasquero (el izquierdo es su espejo). python3 brazo.py [paso_mm] -> ~/shrimp-arte/brazo_alta.npz
Muñeca en el origen, dedos hacia +Y, palma hacia -Z, pulgar hacia -X."""
import sys, os, json, numpy as np
from escultor import *
OUT = os.path.expanduser('~/shrimp-arte/'); A = lambda *x: np.array(x, F)
DED = {'indice': (A(-.031, .094, .004), (.044, .027, .024), 5, .0112), 'medio': (A(-.0095, .099, .006), (.048, .031, .025), 1, .0114), 'anular': (A(.0125, .095, .004), (.045, .029, .024), -3, .0109), 'menique': (A(.0325, .085, -.001), (.036, .022, .021), -8, .0099)}
CURVA = (14, 20, 14)
def huesos():
    H = {}
    for n, (p, L, ab, r) in DED.items():
        ax = np.radians(ab); lado = A(np.cos(ax), np.sin(ax), 0); q = p.copy(); ang = 4
        for i in range(3):
            ang += CURVA[i]; a = np.radians(ang); d = A(-np.sin(ax) * np.cos(a), np.cos(ax) * np.cos(a), -np.sin(a)); H[f'{n}{i + 1}'] = (q.copy(), q + d * L[i], lado); q = q + d * L[i]
    p = A(-.028, .020, -.010); ds = (A(-.62, .70, -.36), A(-.36, .88, -.30), A(-.18, .95, -.26)); L = (.044, .033, .028); eje = A(.42, .30, -.86); eje /= np.linalg.norm(eje)
    for i in range(3): d = ds[i] / np.linalg.norm(ds[i]); H[f'pulgar{i + 1}'] = (p.copy(), p + d * L[i], eje); p = p + d * L[i]
    H['mano'] = (A(0, 0, 0), A(0, .09, 0), A(1, 0, 0)); H['antebrazo'] = (A(0, -.27, 0), A(0, 0, 0), A(1, 0, 0)); H['brazo'] = (A(0, -.55, 0), A(0, -.27, 0), A(1, 0, 0)); return H
MATS = ['cuero', 'tejido', 'duro', 'manga', 'correa', 'reflex']
def monta():
    E = Escultura(); H = huesos(); I = np.eye(3, dtype=F)
    E += [capsula((0, -.055, 0), (0, .02, 0), .0285, .030, 'tejido', .02, aplasta=(I, (1.08, 1, .86))), caja((0, .052, .0), (.041, .046, .0135), .0125, 'tejido', .018), elipse((-.026, .035, -.012), (.022, .036, .017), 'cuero', .014), elipse((.028, .032, -.010), (.017, .038, .015), 'cuero', .014), elipse((0, .078, -.010), (.040, .016, .010), 'cuero', .010)]
    for n, (p, L, ab, r) in DED.items():
        for i in range(3):
            a, b, l = H[f'{n}{i + 1}']; r0 = r * (1.06, .97, .92)[i]; r1 = r * (.97, .92, .80)[i]; d = (b - a) / np.linalg.norm(b - a); arr = np.cross(l, d)
            E += [capsula(a, b, r0, r1, 'tejido', .006 if i else .012), capsula(a - arr * .0022 + d * .004, b - arr * .0022 - d * .003, r0 * .93, r1 * .93, 'cuero', .003), elipse(a, (r0 * 1.05,) * 3, 'tejido', .006)]
            if i == 2: E += [elipse(b, (r1 * 1.03, r1 * 1.25, r1 * .98), 'cuero', .004)]
            if i < 2:   # protecciones sobre los dedos
                m = (a + b) / 2 + arr * r0 * .78; M = np.stack([l, d, arr], 1).astype(F); E += [caja(m, (r0 * .70, L[i] * .33, .0034), .0030, 'duro', .0012, M=M)]
        k = p + A(0, -.004, .0105); E += [elipse(k, (.0128, .0155, .0080), 'duro', .002)]
    E += [caja((0, .078, .0148), (.040, .0095, .0045), .0044, 'duro', .004)]
    for i in range(3):
        a, b, l = H[f'pulgar{i + 1}']; r0 = (.0165, .0128, .0118)[i]; r1 = (.0130, .0116, .0098)[i]; E += [capsula(a, b, r0, r1, 'cuero' if i == 0 else 'tejido', .010)]
        if i: d = (b - a) / np.linalg.norm(b - a); arr = np.cross(l, d); E += [capsula(a - arr * .002, b - arr * .002, r0 * .92, r1 * .95, 'cuero', .003)]
        if i == 2: E += [elipse(b, (r1 * 1.05,) * 3, 'cuero', .004)]
    E += [capsula((-.024, .030, .004), H['pulgar2'][0], .013, .010, 'tejido', .014)]
    # correa de la muñeca y manga
    E += [capsula((0, -.030, 0), (0, -.010, 0), .0318, .0318, 'correa', .0012, aplasta=(I, (1.08, 1, .88))), caja((.006, -.020, .0285), (.017, .0125, .0030), .0028, 'duro', .0015)]
    Mg = (I, (1.06, 1, .93)); E += [capsula((0, -.052, 0), (0, -.062, 0), .0415, .0435, 'manga', .003, aplasta=Mg), capsula((0, -.060, 0), (0, -.27, -.004), .0400, .0500, 'manga', .010, aplasta=Mg), capsula((0, -.27, -.004), (0, -.55, -.01), .0510, .060, 'manga', .03, aplasta=Mg)]
    E += [capsula((0, -.050, 0), (0, -.071, 0), .0425, .0435, 'manga', .0015, aplasta=Mg), capsula((0, -.118, 0), (0, -.140, 0), .0442, .0450, 'reflex', .0008, aplasta=Mg), caja((.0, -.058, .0395), (.022, .0105, .0032), .003, 'correa', .0012)]
    return E
def acaba(E, v, f):
    n = normales(v, f); _, (Ad, gd) = curvatura(v, f, n, 1)   # reparte los triángulos finísimos de la rejilla (dejaban motas)
    for _ in range(4): v = .4 * v + .6 * (Ad @ v) / gd[:, None]
    v = v.astype(F); n = normales(v, f); W = E.pesos_mat(v, MATS, .0007); R = Ruido(4); y = v[:, 1]; med = R(v, 30, 4); fino = R(v, 160, 3); gordo = R(v, 11, 3)
    # arrugas: la manga en espiral y apelotonada cerca del puño; el guante en los pliegues
    q = v + .02 * np.stack([R(v, 11, 2), R(v + 5, 11, 2), R(v + 9, 11, 2)], 1); ar = 1 - np.abs(R(q * A(.55, 1.8, .55) + np.abs(v[:, :1]) * A(0, 1.0, 0), 20, 2)) * 2.5; ar = np.clip(ar, -1, 1); cerca = np.exp(-((y + .085) / .035) ** 2) + .55 + .9 * np.exp(-((y + .27) / .05) ** 2)
    d = W['manga'] * (.0046 * ar * cerca + .0010 * med + .00012 * fino); c1, _ = celdas(v, .0016, 5); c2, _ = celdas(v, .0042, 6)
    ar2 = np.clip(1 - np.abs(R(v * A(.6, 1.7, .6), 48, 2)) * 2.6, -1, 1); d += W['tejido'] * (.0011 * ar2 + .00022 * np.sin(v[:, 0] * 3600) * np.sin(v[:, 1] * 3600)) + W['cuero'] * (.0009 * ar2 - .00035 * np.clip(.5 - c2, 0, 1) + .0002 * fino) + W['duro'] * (.0002 * fino) + W['correa'] * (.0003 * np.sin(v[:, 0] * 2600 + v[:, 1] * 900)) + W['reflex'] * (.00016 * np.sin(v[:, 0] * 2200) * np.sin(y * 2200) + .0012 * ar)
    v = v + n * d[:, None]; n = normales(v, f); cur, (Ad, gd) = curvatura(v, f, n, 5)
    for _ in range(3): cur = np.clip(cur, *np.percentile(cur, (4, 96))); cur = (Ad @ cur) / gd
    s = np.percentile(np.abs(cur), 92); cur = np.clip(cur / s, -1, 1); hue = np.clip(-cur, 0, 1); ari = np.clip(cur, 0, 1); N = len(v); un = np.ones((N, 3), F)
    C = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], F) / 255; mz = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[:, None]; col = np.zeros((N, 3), F); rug = np.zeros(N, F)
    ba = ((np.abs(y + .129) < .0115) & (W['manga'] + W['reflex'] > .5)).astype(F); W['reflex'] = ba; W['manga'] = W['manga'] * (1 - ba) + (1 - ba) * (1 - sum(W[k] for k in MATS if k != 'reflex'))
    def pon(m, c, r): nonlocal col, rug; col += W[m][:, None] * c; rug += W[m] * r
    s = mz(un * C('#6b4f34'), un * C('#46311f'), med + .4); s = mz(s, un * C('#94765a'), ari * .7); s = mz(s, un * C('#1d140d'), hue * .8); pon('cuero', s, .58 + .15 * fino)
    s = mz(un * C('#23272b'), un * C('#30363a'), med + .4); s = mz(s, un * C('#4a4f50'), ari * .45); s = mz(s, un * C('#0c0d0e'), hue * .8); pon('tejido', s, .86)
    s = mz(un * C('#15171a'), un * C('#1f2226'), med + .4); s = mz(s, un * C('#6e6c67'), ari * ari * .75); pon('duro', s, .40 + .15 * med)
    s = mz(un * C('#2d3a34'), un * C('#1f2a27'), gordo + .45); s = mz(s, un * C('#4d5b50'), ari * .55); s = mz(s, un * C('#0d110f'), hue * .8); s = mz(s, un * C('#2a2116'), R(v, 14, 4) * 2.2 - .45); pon('manga', s, .46 + .16 * med + .1 * hue)
    pon('correa', mz(un * C('#17181a'), un * C('#2c2d2f'), ari), .8); s = mz(un * C('#b9541a'), un * C('#8c3c12'), med + .4); s = mz(s, un * C('#c9cbbf'), (np.abs(y + .129) < .0042).astype(F)); s = mz(s, un * C('#2a1a10'), hue * .8 + np.clip(R(v, 14, 4) * 2 - .35, 0, 1)); pon('reflex', s, .5)
    sg = np.clip(R(v + 3, 13, 4) * 3 - 1.15, 0, 1) * (y > -.2); col = mz(col, un * C('#360806'), sg * .8); rug += (.35 - rug) * sg * .7
    return v, n, np.clip(col, 0, 1), np.clip(rug, .05, 1)
if __name__ == '__main__':
    paso = float(sys.argv[1]) / 1000 if len(sys.argv) > 1 else .0011
    E = monta(); v, f, _ = E.malla(paso); print('vértices', len(v), 'caras', len(f), flush=True); v, n, col, rug = acaba(E, v, f); np.savez(OUT + 'brazo_alta.npz', v=v, f=f, col=col, rug=rug, met=np.zeros(len(v), F))
    json.dump({k: [x.tolist() for x in h] for k, h in huesos().items()}, open(OUT + 'brazo_huesos.json', 'w')); print('listo')
