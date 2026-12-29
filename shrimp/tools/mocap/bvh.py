"""Lee BVH y da, por fotograma, posiciones y rotaciones globales (ejes: +Y arriba, +Z hacia delante)."""
import numpy as np
def rot(ax, a):
    c, s = np.cos(a), np.sin(a); o, z = np.ones_like(a), np.zeros_like(a)
    M = {'X': [o, z, z, z, c, -s, z, s, c], 'Y': [c, z, s, z, o, z, -s, z, c], 'Z': [c, -s, z, s, c, z, z, z, o]}[ax]
    return np.stack(M, -1).reshape(a.shape + (3, 3))
class BVH:
    def __init__(s, ruta, fps=30, tramo=None):
        L = open(ruta, errors='ignore').read().split('\n'); s.n = []; s.p = []; s.off = []; s.ch = []; pila = []; i = 0
        while not L[i].strip().startswith('MOTION'):
            w = L[i].split()
            if not w: i += 1; continue
            if w[0] in ('ROOT', 'JOINT'): s.n.append(w[1].split(':')[-1]); s.p.append(pila[-1] if pila else -1); s.off.append(None); s.ch.append([]); act = len(s.n) - 1
            elif w[0] == 'End': s.n.append(s.n[act] + '_fin'); s.p.append(act); s.off.append(None); s.ch.append([]); act = len(s.n) - 1
            elif w[0] == '{': pila.append(act)
            elif w[0] == '}': pila.pop(); act = pila[-1] if pila else 0
            elif w[0] == 'OFFSET': s.off[act] = [float(x) for x in w[1:4]]
            elif w[0] == 'CHANNELS': s.ch[act] = w[2:]
            i += 1
        nf = int(L[i + 1].split()[-1]); dt = float(L[i + 2].split()[-1]); paso = max(1, round(1 / dt / fps)); s.fps = 1 / dt / paso
        f0, f1 = (0, nf) if tramo is None else (int(tramo[0] / dt), min(nf, int(tramo[1] / dt)))
        D = np.array([np.fromstring(L[i + 3 + k], sep=' ') for k in range(f0, f1, paso)]); s.off = np.array(s.off); N = len(D); s.N = N
        s.R = np.empty((N, len(s.n), 3, 3)); s.P = np.empty((N, len(s.n), 3)); c = 0
        for b in range(len(s.n)):
            l = np.tile(np.eye(3), (N, 1, 1)); t = np.tile(s.off[b], (N, 1))
            for h in s.ch[b]:
                v = D[:, c]; c += 1
                if h.endswith('position'): t[:, 'XYZ'.index(h[0])] = v
                else: l = l @ rot(h[0], np.radians(v))
            q = s.p[b]
            if q < 0: s.R[:, b] = l; s.P[:, b] = t
            else: s.R[:, b] = s.R[:, q] @ l; s.P[:, b] = s.P[:, q] + np.einsum('nij,nj->ni', s.R[:, q], t)
        s.reposo = np.zeros((len(s.n), 3))
        for b in range(len(s.n)): s.reposo[b] = (s.reposo[s.p[b]] + s.off[b]) if s.p[b] >= 0 else 0
    def i(s, n): return s.n.index(n)
