"""Escultor: figuras por distancia (SDF) en una rejilla -> malla de alta resolución con color por vértice.
Ejes de Blender: X derecha de la pantalla, -Y delante, Z arriba, metros."""
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

F = np.float32

# ---------------------------------------------------------------- ruido
class Ruido:
    def __init__(s, semilla=1, n=64):
        s.n = n; s.g = np.random.default_rng(semilla).random((n, n, n)).astype(F) * 2 - 1
    def __call__(s, p, f, oct=1, gan=0.5):
        out = np.zeros(len(p), F); a = 1.0; t = 0
        for o in range(oct):
            q = (p * f + 17.3 * o) % s.n
            out += a * map_coordinates(s.g, q.T, order=1, mode='grid-wrap'); t += a; a *= gan; f *= 2.03
        return out / t
def celdas(p, tam, semilla=2):
    """distancia a la semilla más cercana y diferencia con la segunda (grietas entre celdas), en unidades de tam"""
    rng = np.random.default_rng(semilla); lo = p.min(0) - tam; hi = p.max(0) + tam
    n = max(8, int(np.prod((hi - lo) / tam) * 1.0)); n = min(n, 900000)
    pts = rng.random((n, 3)) * (hi - lo) + lo
    tam_real = (np.prod(hi - lo) / n) ** (1 / 3)
    d, _ = cKDTree(pts).query(p, k=2, workers=-1)
    return (d[:, 0] / tam_real).astype(F), ((d[:, 1] - d[:, 0]) / tam_real).astype(F)

# ---------------------------------------------------------------- piezas
def _seg(p, a, b):
    ab = b - a; h = np.clip(((p - a) @ ab) / max(1e-9, ab @ ab), 0, 1); return np.linalg.norm(p - a - h[:, None] * ab, axis=1), h
def rot(rx=0, ry=0, rz=0):
    rx, ry, rz = np.radians([rx, ry, rz]); cx, sx, cy, sy, cz, sz = np.cos(rx), np.sin(rx), np.cos(ry), np.sin(ry), np.cos(rz), np.sin(rz)
    return (np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])).astype(F)

class Pieza:
    def __init__(s, f, lo, hi, mat, k, op='+', hueso=None): s.f, s.lo, s.hi, s.mat, s.k, s.op, s.hueso = f, np.array(lo, F), np.array(hi, F), mat, k, op, hueso

def capsula(a, b, r1, r2, mat, k=0.02, op='+', aplasta=None, h=None):
    """cápsula de dos radios; aplasta=(matriz, escala xyz) la hace ovalada"""
    a = np.array(a, F); b = np.array(b, F); R = max(r1, r2)
    if aplasta is None:
        def f(p): d, t = _seg(p, a, b); return d - (r1 + (r2 - r1) * t)
        e = R
    else:
        M, s = aplasta; s = np.array(s, F); m = float(s.min()); c = (a + b) / 2
        A = ((a - c) @ M) / s; B = ((b - c) @ M) / s
        def f(p): d, t = _seg(((p - c) @ M) / s, A, B); return (d - (r1 + (r2 - r1) * t)) * m
        e = R * float(s.max())
    return Pieza(f, np.minimum(a, b) - e, np.maximum(a, b) + e, mat, k, op, h)
def elipse(c, r, mat, k=0.02, op='+', M=None, h=None):
    c = np.array(c, F); r = np.array(r, F); M = np.eye(3, dtype=F) if M is None else M; R = float(r.max())
    def f(p):
        q = (p - c) @ M; k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / (r * r), axis=1) + 1e-6
        return k0 * (k0 - 1.0) / k1
    return Pieza(f, c - R, c + R, mat, k, op, h)
def caja(c, s, red, mat, k=0.01, op='+', M=None, h=None):
    c = np.array(c, F); s = np.array(s, F); M = np.eye(3, dtype=F) if M is None else M; R = float(np.linalg.norm(s))
    def f(p):
        q = np.abs((p - c) @ M) - (s - red); return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - red
    return Pieza(f, c - R, c + R, mat, k, op, h)
def placa(c, r, grosor, corte, mat, k=0.004, M=None, h=None):
    """placa de caparazón: cáscara de elipsoide cortada por un plano (en ejes locales: se queda y > corte)"""
    c = np.array(c, F); r = np.array(r, F); M = np.eye(3, dtype=F) if M is None else M; R = float(r.max()) + grosor
    def f(p):
        q = (p - c) @ M; k0 = np.linalg.norm(q / r, axis=1); k1 = np.linalg.norm(q / (r * r), axis=1) + 1e-6
        d = np.abs(k0 * (k0 - 1.0) / k1) - grosor
        e = corte - q[:, 1]
        return np.maximum(d, e)
    return Pieza(f, c - R, c + R, mat, k, '+', h)

def capa(piezas, grosor, planos, mat, k=0.0, roto=0.0, semilla=9):
    """ropa: lo que envuelve a esas piezas, inflado, recortado por planos (punto, normal hacia fuera) con el borde roto"""
    lo = np.min([q.lo for q in piezas], 0) - grosor; hi = np.max([q.hi for q in piezas], 0) + grosor; R = Ruido(semilla)
    pl = [(np.array(a, F), np.array(n, F) / np.linalg.norm(n)) for a, n in planos]
    def f(p):
        d = np.full(len(p), 9.0, F)
        for q in piezas: d = smin(d, q.f(p), q.k)
        d = d - grosor - .0; j = roto * (R(p, 22, 2) + .8 * R(p, 60, 1)) if roto else 0
        for a, n in pl: d = np.maximum(d, (p - a) @ n + j)
        return d
    return Pieza(f, lo, hi, mat, k)

def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * 0.25

class Escultura:
    def __init__(s): s.p = []
    def __iadd__(s, x): s.p += x if isinstance(x, list) else [x]; return s
    def malla(s, paso, log=True):
        lo = np.min([q.lo for q in s.p if q.op == '+'], 0) - 0.04; hi = np.max([q.hi for q in s.p if q.op == '+'], 0) + 0.04
        n = np.ceil((hi - lo) / paso).astype(int) + 1; D = np.full(n, 1.0, F)
        if log: print('rejilla', n, 'piezas', len(s.p), flush=True)
        ax = [lo[i] + np.arange(n[i], dtype=F) * paso for i in range(3)]
        for q in s.p:
            m = max(q.k, 0.0) + paso * 3
            i0 = np.clip(np.floor((q.lo - m - lo) / paso).astype(int), 0, n); i1 = np.clip(np.ceil((q.hi + m - lo) / paso).astype(int) + 1, 0, n)
            if (i1 <= i0).any(): continue
            sl = tuple(slice(a, b) for a, b in zip(i0, i1)); g = np.stack(np.meshgrid(*[ax[i][sl[i]] for i in range(3)], indexing='ij'), -1); sh = g.shape[:3]
            d = q.f(g.reshape(-1, 3).astype(F)).reshape(sh).astype(F)
            if q.op == '+': D[sl] = smin(D[sl], d, q.k)
            else: D[sl] = -smin(-D[sl], d, q.k)   # quitar
        v, f, nn, _ = marching_cubes(D, 0.0, spacing=(paso,) * 3)
        v = v.astype(F) + lo; return v, f[:, ::-1].astype(np.int32), D
    def pesos_mat(s, v, mats, suave=0.0014):
        """cuánto es de cada material cada vértice (según la pieza más cercana)"""
        W = {m: np.full(len(v), 9.0, F) for m in mats}
        for q in s.p:
            if q.op != '+':
                i = np.where(((v > q.lo - .01) & (v < q.hi + .01)).all(1))[0]
                if len(i) and q.mat in W: z = i[np.abs(q.f(v[i])) < .0016]; W[q.mat][z] = -.2
                continue
            e = q.k + 0.05; i = np.where(((v > q.lo - e) & (v < q.hi + e)).all(1))[0]
            if len(i): W[q.mat][i] = np.minimum(W[q.mat][i], q.f(v[i]))
        A = np.stack([W[m] for m in mats], 1); A = np.exp(-(A - A.min(1, keepdims=True)) / suave); A /= A.sum(1, keepdims=True)
        return {m: A[:, i] for i, m in enumerate(mats)}

def _huesos_de(s, v):
    """a qué hueso de más pertenece cada vértice (-1: ninguno)"""
    N = sorted({q.hueso for q in s.p if q.hueso}); d = np.full(len(v), 9.0, F); h = np.full(len(v), -1, np.int32)
    for q in s.p:
        if q.op != '+': continue
        i = np.where(((v > q.lo - .03) & (v < q.hi + .03)).all(1))[0]
        if len(i): e = q.f(v[i]); m = e < d[i]; d[i[m]] = e[m]; h[i[m]] = N.index(q.hueso) if q.hueso else -1
    return h, N
Escultura.huesos_de = _huesos_de
def normales(v, f):
    n = np.zeros_like(v); a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; t = np.cross(b - a, c - a)
    for i in range(3): np.add.at(n, f[:, i], t)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
def curvatura(v, f, n, vueltas=4):
    """convexo > 0 (aristas), cóncavo < 0 (huecos): para gastar bordes y ensuciar huecos"""
    from scipy.sparse import coo_matrix
    N = len(v); i = np.concatenate([f[:, 0], f[:, 1], f[:, 2]]); j = np.concatenate([f[:, 1], f[:, 2], f[:, 0]])
    A = coo_matrix((np.ones(len(i), F), (i, j)), (N, N)).tocsr(); A = A + A.T; g = np.asarray(A.sum(1)).ravel()
    m = v.copy()
    for _ in range(vueltas): m = (A @ m) / g[:, None]
    return ((v - m) * n).sum(1), (A, g)
