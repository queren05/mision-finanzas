"""Convierte un paso de persona en un paso de infectado: piernas grabadas a su velocidad, y encima la postura.
Tronco vencido desde la cadera, cabeza alzada hacia la presa, un hombro caído, brazos que llegan tarde."""
from adapta import *
G = np.radians; X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
def fase(c):
    """0..2π a lo largo del ciclo; 0 = pie izquierdo más adelantado"""
    P = c.fk(); d = P[:-1, IX['LeftFoot'], 2] - P[:-1, IX['RightFoot'], 2]; F = np.fft.rfft(d - d.mean()); k = 1 + int(np.argmax(np.abs(F[1:5]))); T = len(d); return 2 * np.pi * k * np.arange(T + 1) / T + np.angle(F[k])
def piernas(c, pies, T0):
    """dobla cadera y rodilla para que los tobillos vayan a 'pies'; conserva el giro del pie"""
    for n, L in enumerate(('Left', 'Right')):
        a, b, e = IX[L + 'UpLeg'], IX[L + 'Leg'], IX[L + 'Foot']; P = c.fk(); l1 = np.linalg.norm(P0[b] - P0[a]); l2 = np.linalg.norm(P0[e] - P0[b]); o = P[:, a]; ob = pies[n]; d = ob - o; r = np.linalg.norm(d, axis=1); rr = np.clip(r, .2, (l1 + l2) * .995); u = d / r[:, None]
        k = P[:, b] - o; k = k - u * (k * u).sum(1)[:, None] + np.array([0, 0, .06]); k = k - u * (k * u).sum(1)[:, None]; k = nor(k); co = np.clip((l1 ** 2 + rr ** 2 - l2 ** 2) / (2 * l1 * rr), -1, 1); rod = o + (u * co[:, None] + k * np.sqrt(1 - co ** 2)[:, None]) * l1; tob = o + u * rr[:, None]
        for f in range(len(o)): c.D[f, a] = entre(P[f, b] - o[f], rod[f] - o[f]) @ c.D[f, a]; c.D[f, b] = entre(P[f, e] - P[f, b], tob[f] - rod[f]) @ c.D[f, b]
def brazo(c, L, dirs, giro=0.0):
    """dirs: dirección (T,3) del brazo, antebrazo y mano, en el mundo"""
    sg = 1 if L == 'Left' else -1; prev = None
    for h, hijo, d in zip(('Arm', 'ForeArm', 'Hand'), ('ForeArm', 'Hand', 'HandMiddle1'), dirs):
        v = nor(P0[IX[L + hijo]] - P0[IX[L + h]] if hijo != 'HandMiddle1' else POS[L + 'HandMiddle1'] - POS[L + 'Hand'])
        for f in range(len(d)):
            if prev is None: B = entre(v, np.array([sg * .25, -.95, .1])); w = B @ v; R = entre(w, d[f]) @ B
            else: B = c.D[f, IX[L + prev]]; R = entre(B @ v, d[f]) @ B
            c.D[f, IX[L + h]] = R
        prev = h
    c.D[:, IX[L + 'HandMiddle1']] = c.D[:, IX[L + 'Hand']]
def esf(az, el): return np.stack([np.sin(G(az)) * np.cos(G(el)), np.sin(G(el)), np.cos(G(az)) * np.cos(G(el))], -1)   # az: hacia su izquierda; el: hacia arriba
def zombi(c, v, zanc=1.0, baja=.05, cade=8, tron=26, cab=-4, caido='Left', hombro=9, tuerce=9, vaiven=1.5, tiron=5, busca=(), cuelga=1.0, ladea=10, abre=0, corre=False):
    """zanc: alarga la zancada (y la velocidad) · baja: rodillas más dobladas · tron: grados que vence el tronco · cab: hacia dónde mira la cabeza · busca: brazos que se estiran hacia ti"""
    c = Clip(c.D.copy(), c.h.copy(), c.fps); T = len(c.D); fi = fase(c); P = c.fk(); pies = [P[:, IX[L + 'Foot']].copy() for L in ('Left', 'Right')]; med = c.h[:, 2].mean(); s = 1 if caido == 'Left' else -1
    for n, p in enumerate(pies): p[:, 2] = med + (p[:, 2] - med) * zanc; p[:, 0] += (1 - 2 * n) * abre
    c.h[:, 0] *= vaiven; c.h[:, 1] = c.h[:, 1].mean() + (c.h[:, 1] - c.h[:, 1].mean()) * 1.15 - baja
    # el cuerpo da un tirón en cada paso, más fuerte en el de la pierna mala
    paso_ = .5 + .5 * np.cos(2 * fi + .7); malo = .5 + .5 * np.cos(fi + (0 if s > 0 else np.pi) + .5); em = tiron * (paso_ * .45 + malo * .75); gi = np.sin(fi)
    yaw = -tuerce * gi; rol = s * hombro + 3.5 * np.cos(fi + .4)
    def R(p, y, r): return ejeang(Y, G(np.broadcast_to(y, T))) @ ejeang(Z, G(np.broadcast_to(-r, T))) @ ejeang(X, G(np.broadcast_to(p, T)))
    c.D[:, 0] = R(cade + em * .25, -yaw * .75 , rol * .25)
    for h, k in (('Spine', .45), ('Spine1', .75), ('Spine2', 1.0)): c.D[:, IX[h]] = R(cade + (tron - cade) * k + em * k, -yaw * .75 * (1 - k) + yaw * k, rol * (.3 + .7 * k))
    late = lambda a: np.roll(a[:-1], int(round(T * .06))) if 0 else a
    for h, k in (('Neck', .55), ('Head', 1.0)): c.D[:, IX[h]] = R(tron * (1 - k) + cab * k + em * .35 + 3 * np.sin(fi * 1 + 1.9), yaw * (1 - k) + 5 * np.sin(fi - .8) * k, -s * ladea * k + rol * (1 - k) * .5)
    for L, q in (('Left', 1), ('Right', -1)):
        c.D[:, IX[L + 'Shoulder']] = c.D[:, IX['Spine2']] @ ejeang(Z, G(-q * (6 if (L == caido) else -3))) @ ejeang(Y, G(-q * 12)); f0 = fi + (np.pi if q > 0 else 0)   # el brazo va con la pierna contraria
        if L in busca:   # estirado, pesado, con la mano caída
            am = 7 if not corre else 13; a = esf(q * (14 + 7 * np.sin(f0 * 1 + .3)), -16 + am * np.sin(f0 + .2) + em); b = esf(q * (-9 + 9 * np.sin(f0 - .5)), 4 + am * 1.5 * np.sin(f0 - .6) - 4); m = esf(q * (-4 + 8 * np.sin(f0 - 1.2)), -28 + 16 * np.sin(f0 - 1.3))
        else:            # muerto: cuelga de un hombro vencido hacia delante y se balancea tarde
            am = (13 if not corre else 30) * cuelga; el = -72 + (6 if corre else 0); ad = 4 + am * np.sin(f0 + .15); an = 10 + am * 1.35 * np.sin(f0 - .55) + (34 if corre else 14)
            d_ = lambda ap, lat: nor(np.stack([q * np.sin(G(lat)) * np.ones(T), -np.cos(G(ap)), np.sin(G(ap))], -1)); a = d_(ad, 13 + 3 * np.sin(f0)); b = d_(an, 4 - 5 * np.sin(f0 - .6)); m = d_(an + 10 + am * .8 * np.sin(f0 - 1.2), -2)
        brazo(c, L, (a, b, m))
    piernas(c, pies, T); c.D[-1] = c.D[0]; c.h[-1] = c.h[0]; return c.suelo_bucle() if hasattr(c, 'suelo_bucle') else c, v * zanc
