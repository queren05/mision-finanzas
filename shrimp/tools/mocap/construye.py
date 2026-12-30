"""Repertorio de los infectados -> ~/shrimp-arte/mocap/clips.json (lo lee importa_anims.gd)"""
from adapta import *
OUT = {}; AR = [h for h in H if any(k in h for k in ('Shoulder', 'Arm', 'Hand'))]; TR = ['Spine', 'Spine1', 'Spine2', 'Neck', 'Head']
def mete(n, c, bucle_=False, vel=0.0, **k): OUT[n] = dict(fps=c.fps, bucle=bucle_, vel=float(vel), q=np.round(cuat(c.D), 4).tolist(), h=np.round(c.h, 4).tolist(), **k); print(f'{n:14s} {len(c.D) / c.fps:.2f} s  vel {vel:.2f}', k)
def cambia(c, n, bucle_=True):   # remuestrea a n fotogramas
    T = len(c.D); x = np.linspace(0, T - 1, n); i = np.minimum(x.astype(int), T - 2); w = (x - i)[:, None]; q = cuat(c.D); return Clip(mat(mezcla(q[i], q[i + 1], w[..., None])), c.h[i] * (1 - w) + c.h[i + 1] * w, c.fps)
def capa(b, t, huesos, peso=1.0):
    t = cambia(t, len(b.D)); q = cuat(b.D); q2 = cuat(t.D); I = [IX[h] for h in huesos]; q[:, I] = mezcla(q[:, I], q2[:, I], peso); return Clip(mat(q), b.h.copy(), b.fps)
def inclina(c, hs, eje, gr):
    for h in hs: c.D[:, IX[h]] = ejeang(eje, np.radians(gr)) @ c.D[:, IX[h]]
    return c
def manos(c, tip={'Left': .33, 'Right': .13}, desde=0):
    """que la pinza y la mano no atraviesen el suelo: se levanta el brazo lo justo"""
    G = np.zeros((2, len(c.D)))
    for n, L in enumerate(('Left', 'Right')):
        for f in range(desde, len(c.D)):
            for g_ in range(0, 100, 4):
                e = np.cross(c.D[f, IX[L + 'ForeArm']] @ nor(POS[L + 'Hand'] - POS[L + 'ForeArm']), [0, 1, 0]); G[n, f] = g_
                if g_ == 0: ejes = e
                P = c.fk_uno(f); d = nor(POS[L + 'HandMiddle1'] - POS[L + 'Hand']); m = c.D[f, IX[L + 'Hand']] @ d
                R_ = ejeang(ejes, np.radians(g_)); an = P[IX[L + 'Arm']]; w = P[IX[L + 'Hand']]; ta = an + R_ @ (w + m * tip[L] - an); co = an + R_ @ (P[IX[L + 'ForeArm']] - an)
                if min(ta[1], co[1] - .02) > .03: break
        K = np.hanning(9); K /= K.sum(); G[n] = np.convolve(np.pad(np.maximum.reduce([np.roll(G[n], k) for k in (-2, -1, 0, 1, 2)]), 4, 'edge'), K, 'valid')
        for f in range(desde, len(c.D)):
            if G[n, f] < .5: continue
            e = np.cross(c.D[f, IX[L + 'ForeArm']] @ nor(POS[L + 'Hand'] - POS[L + 'ForeArm']), [0, 1, 0]); R_ = ejeang(e, np.radians(G[n, f]))
            for h in ('Arm', 'ForeArm', 'Hand', 'HandMiddle1'): c.D[f, IX[L + h]] = R_ @ c.D[f, IX[L + h]]
    return c
S = '100style/'
def paso(f, mn, mx, a, b): return bucle(carga(f, (a, b)), mn, mx)
# ---- andar
z, vz = paso(S + 'Zombie_FW', .9, 1.7, 14, 24); mete('anda_brazos', z, True, vz)
c, v = paso(S + 'DragLeftLeg_FW', 1.0, 1.8, 14, 24); mete('anda_pierna', capa(inclina(c, TR, (1, 0, 0), 9), z, AR, .55), True, v)
c, v = paso(S + 'Drunk_FW', .9, 2.6, 14, 26); mete('anda_borracho', inclina(c, TR, (1, 0, 0), 12), True, v)
c, v = paso(S + 'DragRightLeg_FW', 1.0, 1.8, 14, 24); c = inclina(c, TR, (1, 0, 0), 14); c = inclina(c, ['Neck', 'Head'], (0, 0, 1), 16); mete('anda_torcido', c, True, v)
c, v = bucle(carga('cmu/120_22'), 1, 3, 2, 9.5); mete('anda_encogido', inclina(c, TR, (1, 0, 0), 8), True, v)
c, v = bucle(carga('cmu/104_41'), 1.2, 3.5, 2.5, 11.5); mete('anda_rigido', c, True, v)
c, v = paso(S + 'Dinosaur_FW', .7, 1.4, 14, 22); mete('anda_acecho', c, True, v)
# ---- correr
c, v = paso(S + 'Zombie_FR', .5, 1.1, 12, 20); mete('corre_brazos', c, True, v)
c, v = paso(S + 'WildArms_FR', .5, 1.4, 12, 22); mete('corre_loco', c, True, v)
c, v = paso(S + 'BentForward_FR', .5, 1.1, 12, 20); mete('corre_doblado', c, True, v)
c, v = paso(S + 'Rushed_FR', .5, 1.1, 8, 24); mete('corre_deprisa', c, True, v)
# ---- quieto
c, _ = bucle(carga(S + 'Zombie_ID', (4, 20)), 2.5, 6); mete('quieto_1', capa(c, c, AR), True)
c, _ = bucle(carga(S + 'Drunk_ID', (4, 20)), 2.5, 6); mete('quieto_2', inclina(c, TR, (1, 0, 0), 12), True)
# ---- zarpazos: de los brazos al viento, buscando la mano que cae
w = carga(S + 'WildArms_FW', (10, 60)); P = w.fk(); cab = P[:, IX['Head'], 1]; can = []
for L in ('Left', 'Right'):
    m = w.punta(P, L + 'Hand', (0, 0, 0)); y = m[:, 1] - cab; vy = np.gradient(m[:, 1]) * w.fps
    for t in range(20, len(y) - 24):
        if y[t] > .12 and y[t] == y[t - 6:t + 7].max():
            k = t + int(np.argmin(vy[t:t + 14])); f = w.D[k, 0] @ np.array([0, 0, 1.]); d = (m[k] - P[k, 0]) @ f; can.append((-vy[k] + d * 3, L, t, k))
can.sort(reverse=True); usados = []; n = 0
for s, L, t, k in can:
    if any(abs(k - u) < 45 for u in usados) or n >= 4: continue
    usados.append(k); a, b = max(0, t - 9), min(len(w.D), k + 9); c = Clip(w.D[a:b].copy(), w.h[a:b].copy(), w.fps); rumbo(c); c.h[:, [0, 2]] -= c.h[:, [0, 2]] * 1.0
    inclina(c, TR, (1, 0, 0), 10); n += 1; c = c.espejo() if n in (1, 3) else c; mete(f'ataca_{n}', c, golpe=round((k - a) / w.fps, 2))
# ---- levantarse del suelo
b1 = carga('cmu/140_01'); b2 = carga('cmu/139_16'); b3 = carga('cmu/140_03'); b4 = carga('cmu/140_08')
def fin(c):   # acaba mirando hacia +Z y con los pies en el origen
    f = c.D[-1, 0] @ np.array([0, 0, 1.]); c.gira(-np.arctan2(f[0], f[2])); P = c.fk(); o = (P[-1, IX['LeftFoot']] + P[-1, IX['RightFoot']]) / 2; c.h -= o * [1, 0, 1]; return c
def sube(c):   # nada por debajo del suelo
    P = c.fk(); g = np.where(np.arange(N) < 6, .11, .055); m = (P - g[None, :, None] * [0, 1, 0])[:, :, 1].min(1); f = np.maximum(0, -m); K = np.ones(9) / 9; c.h[:, 1] += np.convolve(np.pad(f, 4, 'edge'), K, 'valid'); return manos(c)
L1 = sube(fin(b1.corta(1.0, 4.9))); mete('levanta_1', L1); L2 = sube(fin(b2.corta(1.2, 4.3))); mete('levanta_2', L2); mete('levanta_3', sube(fin(b3.corta(1.0, 6.3))))
# ---- salir de un agujero: trepa con los brazos (escalera) y luego se arrastra y se levanta
def une(a, b, n):   # b empieza donde acaba a, con n fotogramas de mezcla
    q0 = cuat(a.D); q1 = cuat(b.D); t = np.linspace(0, 1, n); s = (t * t * (3 - 2 * t)); m = mezcla(q0[-n:], q1[:n], s[:, None, None]); h = a.h[-n:] * (1 - s[:, None]) + b.h[:n] * s[:, None]
    return Clip(np.concatenate([a.D[:-n], mat(m), b.D[n:]]), np.concatenate([a.h[:-n], h, b.h[n:]]), a.fps)
def brazos_arriba(T, lado):
    """pose inventada: sale una mano, luego la otra, y empuja"""
    c = Clip(np.tile(np.eye(3), (T, N, 1, 1)), np.zeros((T, 3))); t = np.linspace(0, 1, T); ss = lambda a, b: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1)); R = lambda e, g: ejeang(e, np.radians(g))
    cab = -18 + 30 * ss(.5, .8) + 6 * np.sin(t * 19); c.D[:, IX['Hips']] = R((1, 0, 0), 4 + 22 * ss(.55, 1)); tr = 6 + 40 * ss(.5, 1); gi = 9 * np.sin(t * 11)
    for i, h in enumerate(('Spine', 'Spine1', 'Spine2')): c.D[:, IX[h]] = R((0, 1, 0), gi * (i + 1) / 3) @ R((1, 0, 0), tr * (i + 1) / 3 + 4)
    for h in ('Neck', 'Head'): c.D[:, IX[h]] = R((0, 0, 1), 9 * np.sin(t * 23)) @ R((1, 0, 0), tr * .5 + cab)
    for L, s, t0 in (('Left', 1, .0 if lado > 0 else .22), ('Right', -1, .22 if lado > 0 else .0)):
        al = ss(t0, t0 + .22); ap = ss(t0 + .3, t0 + .5); em = ss(.62, .98)
        # reposo a 45° hacia abajo y fuera -> arriba (175°) -> apoyado delante -> empujando a los lados
        a = -s * 0 + 0 * t; elev = 125 * al - 62 * ap - 45 * em; ade = 20 * al + 58 * ap - 12 * em; do = 25 + 20 * (1 - al) + 55 * ap - 25 * em
        c.D[:, IX[L + 'Shoulder']] = R((0, 0, 1), s * 18 * al) @ c.D[:, IX['Spine2']]
        B = R((0, 1, 0), -s * ade) @ R((0, 0, 1), s * elev); c.D[:, IX[L + 'Arm']] = B
        c.D[:, IX[L + 'ForeArm']] = R((1, 0, 0), -do * (1 - .5 * al * (1 - ap))) @ B; m = R((1, 0, 0), 35 * ap + 12 * np.sin(t * 40) * al * (1 - ap)) @ c.D[:, IX[L + 'ForeArm']]; c.D[:, IX[L + 'Hand']] = m; c.D[:, IX[L + 'HandMiddle1']] = R((1, 0, 0), 30 * ap) @ m
    y = -1.62 + .10 * al * 0; y = -1.55 + .42 * ss(0, .3) + .45 * ss(.45, .72) + .28 * ss(.75, 1); c.h[:] = np.stack([.03 * np.sin(t * 9), y + .98 - .0 * t, -.25 - .30 * (1 - ss(.6, 1))], 1)
    for L, s in (('Left', 1), ('Right', -1)):
        k = 22 * np.sin(t * 13 + s); c.D[:, IX[L + 'UpLeg']] = R((1, 0, 0), -14 + k); c.D[:, IX[L + 'Leg']] = R((1, 0, 0), 24 + k * .5); c.D[:, IX[L + 'Foot']] = R((1, 0, 0), 40); c.D[:, IX[L + 'ToeBase']] = c.D[:, IX[L + 'Foot']]
    return c
for i, (Lv, lado) in enumerate(((L1, 1), (L2, -1))):
    e = brazos_arriba(78, lado); l = Clip(Lv.D.copy(), Lv.h.copy(), Lv.fps); mete(f'sale_{i + 1}', une(e, l, 16), rompe=.25)
# ---- caer: levantarse al revés, cada vez más deprisa
def cae(c, T):
    c = Clip(c.D[::-1].copy(), c.h[::-1].copy(), c.fps); n = int(T * c.fps); x = (np.linspace(0, 1, n) ** 1.45) * (len(c.D) - 1); i = np.minimum(x.astype(int), len(c.D) - 2); w = (x - i)[:, None]; q = cuat(c.D)
    c = Clip(mat(mezcla(q[i], q[i + 1], w[..., None])), c.h[i] * (1 - w) + c.h[i + 1] * w, c.fps); f = c.D[0, 0] @ np.array([0, 0, 1.]); c.gira(-np.arctan2(f[0], f[2])); c.h -= c.h[0] * [1, 0, 1]; return c
mete('muere_1', sube(cae(b1.corta(1.0, 4.6), 1.25))); mete('muere_2', sube(cae(b3.corta(1.0, 5.9), 1.4))); mete('muere_3', manos(cae(b4.corta(1.0, 5.6), 1.35).espejo())); c = carga('cmu/90_18').corta(.45, 1.9); c.h -= c.h[0] * [1, 0, 1]; f = c.D[0, 0] @ np.array([0, 0, 1.]); c.gira(-np.arctan2(f[0], f[2])); mete('muere_4', sube(c))
c = cae(b2.corta(1.2, 4.0), 1.1); mete('muere_5', sube(c))
c = carga('cmu/105_59'); print('tropiezo', len(c.D) / 30); a = c.corta(.3, len(c.D) / 30 - .1); 
# ---- gateo, cojeras, tropiezos, gritos y más golpes
def otro(n, f):
    try: f()
    except Exception as e: print('SIN', n, repr(e)[:160])
def g1():
    c, v = bucle(carga('cmu/133_01'), .8, 2.4, 4.8, 7.9); mete('gatea', sube(c), True, v)
def g2():
    c, v = paso(S + 'LimpRight_FW', .9, 1.8, 14, 24); mete('anda_cojo', capa(inclina(c, TR, (1, 0, 0), 12), z, ['LeftArm', 'LeftForeArm', 'LeftHand', 'LeftHandMiddle1'], .7), True, v)
def g3():
    c, v = bucle(carga('cmu/77_33'), 1.0, 3.0, 6, 22); mete('anda_agachado', inclina(c, ['Neck', 'Head'], (1, 0, 0), -14), True, v)
otro('gatea', g1); otro('cojo', g2); otro('agachado', g3)
st = carga('cmu/104_13')
for i, (a, b) in enumerate(((.55, 1.65), (2.55, 3.6), (3.35, 4.45))):
    def t_(a=a, b=b, i=i): c = st.corta(a, b); d = c.h[-1] - c.h[0]; c.gira(-np.arctan2(d[0], d[2])); c.h -= c.h[0] * [1, 0, 1]; v = np.linalg.norm(c.h[-1, [0, 2]]) / (b - a); c.h[:, 2] -= np.linspace(0, 1, len(c.h)) * c.h[-1, 2]; c.h[:, 0] *= .3; mete(f'tropieza_{i + 1}', c, False, v)
    otro('tropieza', t_)
def gr(f, a, b, n, fl):
    c = carga(S + f, (a, b)); rumbo(c); c.h -= c.h.mean(0) * [1, 0, 1]; T = len(c.D); t = np.linspace(0, 1, T); e = np.clip(t / .22, 0, 1) * np.clip((1 - t) / .25, 0, 1); e = e * e * (3 - 2 * e)
    for h, k in (('Spine', .5), ('Spine1', .8), ('Spine2', 1), ('Neck', 1.5), ('Head', 2.0)): c.D[:, IX[h]] = ejeang((1, 0, 0), np.radians(fl * k * e + 8 * (1 - e))) @ c.D[:, IX[h]]
    mete(n, c)
otro('grita1', lambda: gr('WildArms_ID', 6, 7.9, 'grita_1', -16)); otro('grita2', lambda: gr('Angry_ID', 6, 7.7, 'grita_2', -14))
def golpe_(f, a, b, n, incl, esp=False):
    c = carga(f, (a, b)); rumbo(c); c.h[:, [0, 2]] -= c.h[:1, [0, 2]]; c.h[:, [0, 2]] *= .35; c = inclina(c, TR, (1, 0, 0), incl); c = c.espejo() if esp else c; P = c.fk(); fz = [(P[:, IX[L + 'Hand'], 2] - P[:, 0, 2]) for L in ('Left', 'Right')]; L = int(max(fz[1]) > max(fz[0])); mete(n, c, golpe=round((int(np.argmax(fz[L][11:])) + 11) / c.fps, 2))
for k, a in enumerate(((S + 'Punch_FW', 14.0, 15.3, 'ataca_5', 10), (S + 'Swat_FW', 14.0, 15.3, 'ataca_6', 12), ('cmu/02_05', 6.1, 7.5, 'ataca_7', 12), ('cmu/02_05', 11.9, 13.6, 'ataca_8', 8))): otro(a[3], lambda a=a, k=k: golpe_(*a, esp=k % 2 == 1))
# muertes nuevas: de bruces y rodillas
def m6(): c = carga('cmu/113_08').corta(1.2, 4.2); mete('muere_6', sube(cae(Clip(c.D[::-1].copy(), c.h[::-1].copy(), c.fps), 1.5)))
otro('muere_6', m6)
json.dump(dict(huesos=H, clips=OUT), open(A + 'clips.json', 'w')); print(os.path.getsize(A + 'clips.json') // 1024, 'KB')
