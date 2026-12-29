"""Pasa movimientos grabados (BVH) al esqueleto de los infectados: adapta.py -> ~/shrimp-arte/mocap/clips.json
Cada clip: giro de cada hueso respecto a su reposo (en el mundo) y posición de la cadera."""
import numpy as np, os, json, sys
from bvh import BVH
A = os.path.expanduser('~/shrimp-arte/mocap/')
J = {'Hips': (0, .02, .98), 'Spine': (0, .02, 1.08), 'Spine1': (0, .03, 1.20), 'Spine2': (0, .04, 1.33), 'Neck': (0, .03, 1.50), 'Head': (0, .01, 1.57), 'HeadTop_End': (0, 0, 1.82),
     'Shoulder': (.05, .03, 1.45), 'Arm': (.19, .04, 1.44), 'ForeArm': (.388, .05, 1.242), 'Hand': (.565, .02, 1.065), 'HandMiddle1': (.625, .0, 1.0), 'HandMiddle2': (.665, -.01, .955),
     'UpLeg': (.095, .02, .94), 'Leg': (.118, .005, .52), 'Foot': (.128, .045, .10), 'ToeBase': (.133, -.09, .03), 'Toe_End': (.137, -.17, .03)}
H = ['Hips', 'Spine', 'Spine1', 'Spine2', 'Neck', 'Head']; PAD = {'Hips': None, 'Spine': 'Hips', 'Spine1': 'Spine', 'Spine2': 'Spine1', 'Neck': 'Spine2', 'Head': 'Neck'}; POS = {}; HIJO = {'Hips': 'Spine', 'Spine': 'Spine1', 'Spine1': 'Spine2', 'Spine2': 'Neck', 'Neck': 'Head', 'Head': 'HeadTop_End'}
g = lambda p, s=1: np.array([p[0] * s, p[2], -p[1]])
for k in ('Hips', 'Spine', 'Spine1', 'Spine2', 'Neck', 'Head', 'HeadTop_End'): POS[k] = g(J[k])
for s, L in ((1, 'Left'), (-1, 'Right')):
    c = [('Shoulder', 'Spine2'), ('Arm', 'Shoulder'), ('ForeArm', 'Arm'), ('Hand', 'ForeArm'), ('HandMiddle1', 'Hand'), ('HandMiddle2', 'HandMiddle1')], [('UpLeg', 'Hips'), ('Leg', 'UpLeg'), ('Foot', 'Leg'), ('ToeBase', 'Foot'), ('Toe_End', 'ToeBase')]
    for cad in c:
        for i, (n, p) in enumerate(cad):
            POS[L + n] = g(J[n], s); PAD[L + n] = p if p in ('Spine2', 'Hips') else L + p
            if i + 1 < len(cad): HIJO[L + n] = L + cad[i + 1][0]
            if n not in ('HandMiddle2', 'Toe_End'): H.append(L + n)
N = len(H); IX = {h: i for i, h in enumerate(H)}; P0 = np.array([POS[h] for h in H]); PP = [IX[PAD[h]] if PAD[h] else -1 for h in H]
CMU = {'Hips': 'Hips', 'Spine': 'LowerBack', 'Spine1': 'Spine', 'Spine2': 'Spine1', 'Neck': 'Neck1', 'Head': 'Head'}
STY = {'Hips': 'Hips', 'Spine': 'Chest', 'Spine1': 'Chest2', 'Spine2': 'Chest4', 'Neck': 'Neck', 'Head': 'Head'}
for L in ('Left', 'Right'):
    for a, b, c in (('Shoulder', 'Shoulder', 'Collar'), ('Arm', 'Arm', 'Shoulder'), ('ForeArm', 'ForeArm', 'Elbow'), ('Hand', 'Hand', 'Wrist'), ('UpLeg', 'UpLeg', 'Hip'), ('Leg', 'Leg', 'Knee'), ('Foot', 'Foot', 'Ankle'), ('ToeBase', 'ToeBase', 'Toe')): CMU[L + a] = L + b; STY[L + a] = L + c
    CMU[L + 'HandMiddle1'] = L + 'Hand'; STY[L + 'HandMiddle1'] = L + 'Wrist'
nor = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
def entre(a, b):
    a, b = nor(a), nor(b); v = np.cross(a, b); c = a @ b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c + 1e-9)
def ejeang(e, a):
    e = nor(np.array(e, float)); a = np.asarray(a, float); K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]]); return np.eye(3) + np.sin(a)[..., None, None] * K + (1 - np.cos(a))[..., None, None] * (K @ K)
def cuat(M):
    m = M.reshape(-1, 3, 3); q = np.empty((len(m), 4)); K = np.empty((len(m), 4, 4)); a = m
    K[:, 0, 0] = a[:, 0, 0] - a[:, 1, 1] - a[:, 2, 2]; K[:, 1, 1] = a[:, 1, 1] - a[:, 0, 0] - a[:, 2, 2]; K[:, 2, 2] = a[:, 2, 2] - a[:, 0, 0] - a[:, 1, 1]; K[:, 3, 3] = a[:, 0, 0] + a[:, 1, 1] + a[:, 2, 2]
    K[:, 0, 1] = K[:, 1, 0] = a[:, 1, 0] + a[:, 0, 1]; K[:, 0, 2] = K[:, 2, 0] = a[:, 2, 0] + a[:, 0, 2]; K[:, 1, 2] = K[:, 2, 1] = a[:, 2, 1] + a[:, 1, 2]
    K[:, 0, 3] = K[:, 3, 0] = a[:, 2, 1] - a[:, 1, 2]; K[:, 1, 3] = K[:, 3, 1] = a[:, 0, 2] - a[:, 2, 0]; K[:, 2, 3] = K[:, 3, 2] = a[:, 1, 0] - a[:, 0, 1]
    w, v = np.linalg.eigh(K); return v[:, :, 3].reshape(M.shape[:-2] + (4,))
def mat(q):
    q = nor(q); x, y, z, w = np.moveaxis(q, -1, 0); return np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1).reshape(q.shape[:-1] + (3, 3))
def mezcla(a, b, t):   # cuaterniones, t en [0,1]
    b = np.where((a * b).sum(-1, keepdims=True) < 0, -b, b); return nor(a + (b - a) * t)
class Clip:
    """D: giros (T,N,3,3) en el mundo; h: cadera (T,3)"""
    def __init__(s, D, h, fps=30): s.D = D; s.h = h; s.fps = fps
    def fk(s):
        T = len(s.D); P = np.empty((T, N, 3)); 
        for b in range(N): P[:, b] = s.h if PP[b] < 0 else P[:, PP[b]] + np.einsum('tij,j->ti', s.D[:, PP[b]], P0[b] - P0[PP[b]])
        return P
    def fk_uno(s, f):
        P = np.empty((N, 3))
        for b in range(N): P[b] = s.h[f] if PP[b] < 0 else P[PP[b]] + s.D[f, PP[b]] @ (P0[b] - P0[PP[b]])
        return P
    def punta(s, P, n, v): return P[:, IX[n]] + np.einsum('tij,j->ti', s.D[:, IX[n]], np.array(v, float))
    def corta(s, a, b): return Clip(s.D[int(a * s.fps):int(b * s.fps) + 1].copy(), s.h[int(a * s.fps):int(b * s.fps) + 1].copy(), s.fps)
    def gira(s, ang): M = ejeang((0, 1, 0), ang); s.D = M @ s.D; s.h = s.h @ M.T; return s
    def espejo(s):
        F = np.diag([-1., 1, 1]); o = [IX[('Right' + h[4:]) if h.startswith('Left') else ('Left' + h[5:]) if h.startswith('Right') else h] for h in H]; s.D = F @ s.D[:, o] @ F; s.h = s.h * [-1, 1, 1]; return s
    def suelo(s):
        P = s.fk(); y = np.minimum(P[:, IX['LeftToeBase'], 1], P[:, IX['RightToeBase'], 1]); y2 = np.minimum(P[:, IX['LeftFoot'], 1] - .07, P[:, IX['RightFoot'], 1] - .07); s.h[:, 1] -= np.percentile(np.minimum(y, y2), 12) - .03; return s
def carga(f, tramo=None):
    est = f.startswith('100'); B = BVH(A + f + '.bvh', 30, tramo); M = STY if est else CMU; pr = lambda n: B.reposo[B.i(n)]; T = B.N; D = np.empty((T, N, 3, 3))
    pierna = lambda q: np.linalg.norm(q[1] - q[0]) + np.linalg.norm(q[2] - q[1])
    e = pierna([POS['LeftUpLeg'], POS['LeftLeg'], POS['LeftFoot']]) / pierna([pr(M['LeftUpLeg']), pr(M['LeftLeg']), pr(M['LeftFoot'])]); C = {}
    for h in H:
        al = np.eye(3)
        if h.startswith(('Left', 'Right')):
            L = 'Left' if h[0] == 'L' else 'Right'; n = h[len(L):]
            if n == 'HandMiddle1': al = C[L + 'ForeArm']
            elif n == 'Hand': al = C[L + 'ForeArm']
            elif n == 'Shoulder': al = np.eye(3)
            elif n == 'ToeBase': al = C[L + 'Foot']
            else:
                a = POS[HIJO[h]] - POS[h]; b = pr(M[HIJO[h]]) - pr(M[h])
                al = entre(a, b)
        C[h] = al; D[:, IX[h]] = B.R[:, B.i(M[h])] @ al
    return Clip(D, B.P[:, B.i(M['Hips'])] * e, B.fps).suelo()
def rumbo(c):   # mira de media hacia +Z y anda hacia +Z
    d = c.h[-1] - c.h[0]; f = c.D[:, 0] @ np.array([0, 0, 1.]); m = f.mean(0); v = d if np.linalg.norm(d[[0, 2]]) > .8 else m; return c.gira(-np.arctan2(v[0], v[2]))
def bucle(c, mn, mx, desde=0, hasta=1e9):
    """busca el mejor tramo que se repite y lo cierra; devuelve el clip en el sitio y su velocidad"""
    P = c.fk(); Q = P - P[:, :1] * [1, 0, 1]; V = np.gradient(Q, axis=0) * c.fps * .15; X = np.concatenate([Q, V], 2).reshape(len(Q), -1); a0, a1 = int(desde * c.fps), min(len(X) - 1, int(hasta * c.fps)); best = (1e9,)
    for i in range(a0, a1 - int(mn * c.fps)):
        for k in range(i + int(mn * c.fps), min(a1, i + int(mx * c.fps)) + 1):
            e = np.linalg.norm(X[i] - X[k]); best = min(best, (e, i, k))
    e, i, k = best; n = k - i; c = Clip(c.D[i:k + 1].copy(), c.h[i:k + 1].copy(), c.fps); rumbo(c); d = (c.h[-1] - c.h[0]) * [1, 0, 1]; t = np.linspace(0, 1, n + 1); c.h -= d * t[:, None]; c.h[:, [0, 2]] -= c.h[:, [0, 2]].mean(0)
    q = cuat(c.D); q0, q1 = q[0], q[-1]   # reparte el salto del final entre los dos extremos
    for z in range(n + 1):
        w = t[z] - .5; ob = mezcla(q0, q1, .5); ida = mezcla(q1 if w > 0 else q0, ob, np.clip(abs(w) * 2, 0, 1) ** 3)
        R = mat(ida) @ np.swapaxes(mat(q1 if w > 0 else q0), -1, -2); c.D[z] = R @ c.D[z]
    dh = c.h[-1] - c.h[0]; w = (t - .5) * 2; c.h += np.where(w < 0, np.abs(w) ** 3 * .5, -np.abs(w) ** 3 * .5)[:, None] * dh
    v = np.linalg.norm(d) / (n / c.fps); print(f'   bucle {i / c.fps:.2f}-{k / c.fps:.2f} s, error {e:.2f}, {v:.2f} m/s'); return c, v
def patina(c, v):
    """cuánto resbala el pie apoyado (cm/s)"""
    P = c.fk(); r = []
    for L in ('Left', 'Right'):
        y = P[:, IX[L + 'ToeBase'], 1]; z = P[:, IX[L + 'ToeBase'], 2]; ap = y < y.min() + .035; ap = ap[:-1] & ap[1:]; r += list(np.abs(np.diff(z) * c.fps + v)[ap])
    return 100 * np.median(r)
