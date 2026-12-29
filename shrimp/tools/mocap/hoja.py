"""Hoja de contactos de un movimiento: hoja.py salida.jpg archivo[:t0-t1] ... (perfil arriba, frente abajo)"""
import sys, os, numpy as np
from PIL import Image, ImageDraw
from bvh import BVH
A = os.path.expanduser('~/shrimp-arte/mocap/'); filas = []; NC = 14
for a in sys.argv[2:]:
    n, _, t = a.partition(':'); tr = [float(x) for x in t.split('-')] if t else None; B = BVH(A + n + '.bvh', 30, tr); H = np.ptp(B.reposo[:, 1]); im = Image.new('RGB', (NC * 120, 250), (18, 20, 24)); d = ImageDraw.Draw(im)
    for c in range(NC):
        f = min(B.N - 1, int(c * (B.N - 1) / (NC - 1))); P = B.P[f]; o = P[0]; fw = B.R[f, 0] @ np.array([0, 0, 1.]); fw[1] = 0; fw /= np.linalg.norm(fw) + 1e-6; lado = np.cross([0, 1, 0], fw)
        for k, (eje, y0) in enumerate(((fw, 118), (lado, 243))):
            for b in range(1, len(P)):
                p, q = P[B.p[b]], P[b]; col = (90, 170, 255) if B.n[b][0] == 'L' else ((255, 120, 90) if B.n[b][0] == 'R' else (230, 230, 230))
                d.line([(c * 120 + 60 + (x - o) @ eje / H * 95, y0 - x[1] / H * 95) for x in (p, q)], fill=col, width=2)
        d.text((c * 120 + 3, 2), f'{(tr[0] if tr else 0) + f / B.fps:.1f}', fill=(255, 230, 0))
    d.text((40, 2), n.split('/')[-1], fill=(0, 255, 120)); filas.append(im)
o = Image.new('RGB', (NC * 120, 250 * len(filas)))
for i, f in enumerate(filas): o.paste(f, (0, 250 * i))
o.save(sys.argv[1], quality=88)
