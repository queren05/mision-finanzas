"""Infectados, paso 0: el caparazón que les revienta la piel. ~/shrimp-arte/v/bin/python persona_0.py <tipo> -> persona/<tipo>_concha.npz"""
import sys, os, json, numpy as np
from escultor import *
from bichos import lomo, costra, pinza, HX, MATS
from persona_tipos import TIPOS
t = sys.argv[1]; P = TIPOS[t]; O = os.path.expanduser('~/shrimp-arte/persona/'); os.makedirs(O, exist_ok=True); F = np.float32; todo = []
def placa_h(E, c, r, d, n=3, k=1.0):
    """hombrera de placas montadas unas sobre otras, con púas en el borde; d: hacia dónde caen"""
    c = np.array(c, F); d = np.array(d, F); d /= np.linalg.norm(d)
    for i in range(n):
        q = c + d * i * r * .55; e = r * (1 - .13 * i); E += [elipse(q, (e, e * .95, e * .72), 'concha', .004)]
        for a in np.linspace(-1.2, 1.2, 4): s = np.array([np.sign(c[0]) * .55 * np.cos(a), np.sin(a), .25], F); b = q + s * e * .85; E += [capsula(b, b + (s + d * .8) * .030 * k, .0085 * k, .001, 'concha', .008)]
for hueso, f in P.get('concha', []):
    HX.clear(); E = Escultura(); f(E, placa_h, lomo, costra); v, c, _ = E.malla(.0032); W = E.pesos_mat(v, MATS); n = normales(v, c); R = Ruido(5); c1, _ = celdas(v, .010, 5)
    v = v + n * (W['concha'] * (.0012 * np.clip(1 - c1 * 1.7, 0, 1) ** 1.5 + .0016 * R(v, 14, 4)) + W['carne'] * .004 * R(v, 40, 3))[:, None]
    hb, HN = E.huesos_de(v) if HX else (np.full(len(v), -1), []); todo.append((hueso, v, c, W['carne'], hb, np.array(HN if len(HN) else ['']), json.dumps(HX))); print(hueso, len(v), len(c))
np.savez(O + t + '_concha.npz', n=len(todo), **{f'{k}{i}': x for i, q in enumerate(todo) for k, x in zip(('h', 'v', 'f', 'c', 'b', 'N', 'X'), q)})
