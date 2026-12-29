"""Busca objetos que flotan: separa la obra en trozos sueltos, une los que se tocan y dice cuáles no llegan al suelo."""
import numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
def flotantes(O, tol=.03, ignora=('red',)):
    P = []; suelo = []
    for (z, m), b in O.g.items():
        n = len(b['v']); pa = list(range(n))
        def f(a):
            while pa[a] != a: pa[a] = pa[pa[a]]; a = pa[a]
            return a
        for c in b['f']:
            for k in c[1:]: pa[f(k)] = f(c[0])
        # vértices repetidos en el mismo sitio también unen
        g = {}
        for i, v in enumerate(b['v']):
            k = (round(v.x, 3), round(v.y, 3), round(v.z, 3)); g.setdefault(k, i); pa[f(i)] = f(g[k])
        t = {}
        for c in b['f']: t.setdefault(f(c[0]), []).append(c)
        for fs in t.values():
            ix = sorted({k for c in fs for k in c}); q = {k: i for i, k in enumerate(ix)}; vs = [b['v'][k] for k in ix]; a = np.array([tuple(v) for v in vs]); P.append((z, m, vs, [[q[k] for k in c] for c in fs], a.min(0), a.max(0)))
    N = len(P); lo = np.array([p[4] for p in P]) - tol; hi = np.array([p[5] for p in P]) + tol; pa = list(range(N)); T = [None] * N
    def f(a):
        while pa[a] != a: pa[a] = pa[pa[a]]; a = pa[a]
        return a
    def arbol(i):
        if T[i] is None: T[i] = BVHTree.FromPolygons(P[i][2], P[i][3])
        return T[i]
    Q = {}
    def muestras(i):
        if i not in Q:
            vs = P[i][2]; q = list(vs[:160])
            for c in P[i][3][:120]:
                for a, b in zip(c, c[1:]):
                    L = (vs[b] - vs[a]).length
                    if L > .3: q += [vs[a].lerp(vs[b], k / 9) for k in range(1, 9)]
            Q[i] = q
        return Q[i]
    def tocan(i, j):
        A, B = arbol(i), arbol(j)
        if A.overlap(B): return True
        for X, Y in ((i, j), (j, i)):
            for v in muestras(X):
                if T[Y].find_nearest(v, tol)[0] is not None: return True
        # una caja metida dentro de otra
        return all(lo[j] <= P[i][4]) and all(hi[j] >= P[i][5]) and len(P[j][3]) >= 4 or all(lo[i] <= P[j][4]) and all(hi[i] >= P[j][5]) and len(P[i][3]) >= 4
    ord_ = np.argsort(lo[:, 0])
    for a in range(N):
        i = ord_[a]; k = ord_[a + 1:]; k = k[:np.searchsorted(lo[k, 0], hi[i, 0])]; k = k[(lo[k, 1] <= hi[i, 1]) & (hi[k, 1] >= lo[i, 1]) & (lo[k, 2] <= hi[i, 2]) & (hi[k, 2] >= lo[i, 2])]
        for j in k:
            if f(i) != f(j) and tocan(i, j): pa[f(i)] = f(j)
    tam = {}; 
    for i in range(N): tam.setdefault(f(i), []).append(i)
    may = max(tam.values(), key=len); n = 0; print('TROZOS', N, 'grupos', len(tam))
    for g in tam.values():
        y = min(P[i][4][1] for i in g)
        if g is may or y < .03 or all(P[i][1] in ignora for i in g): continue
        a = np.min([P[i][4] for i in g], 0); b = np.max([P[i][5] for i in g], 0); n += 1
        print('FLOTA', P[g[0]][0], sorted({P[i][1] for i in g}), 'centro', ((a + b) / 2).round(2), 'tamaño', (b - a).round(2), 'trozos', len(g))
    print('FLOTANTES', n)
