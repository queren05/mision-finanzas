"""Los infectados: cuerpo de marinero invadido por una gamba. python3 bichos.py <tipo> [paso_mm]  ->  ~/shrimp-arte/<tipo>_alta.npz"""
import sys, os, numpy as np
from escultor import *
OUT = os.path.expanduser('~/shrimp-arte/')

# esqueleto en reposo (brazos a 45°), izquierda del monstruo = +X
J = {'Hips': (0, .02, .98), 'Spine': (0, .02, 1.08), 'Spine1': (0, .03, 1.20), 'Spine2': (0, .04, 1.33), 'Neck': (0, .03, 1.50), 'Head': (0, .01, 1.57), 'HeadTop_End': (0, 0, 1.82),
     'Shoulder': (.05, .03, 1.45), 'Arm': (.19, .04, 1.44), 'ForeArm': (.388, .05, 1.242), 'Hand': (.565, .02, 1.065), 'HandMiddle1': (.625, .0, 1.0), 'HandMiddle2': (.665, -.01, .955),
     'UpLeg': (.095, .02, .94), 'Leg': (.118, .005, .52), 'Foot': (.128, .045, .10), 'ToeBase': (.133, -.09, .03), 'Toe_End': (.137, -.17, .03)}
def j(n, s=1):
    a = np.array(J[n], F); return a * np.array([s, 1, 1], F)
def mezcla(a, b, t): return a + (b - a) * t
def base(d, arriba=(0, 0, 1)):
    """matriz con el eje Z local a lo largo de d"""
    z = np.array(d, F); z /= np.linalg.norm(z); x = np.cross(np.array(arriba, F), z)
    if np.linalg.norm(x) < .05: x = np.cross(np.array([0, 1, 0], F), z)
    x /= np.linalg.norm(x); y = np.cross(z, x); return np.stack([x, y, z], 1).astype(F)

def pierna(E, s, ropa='tela', bota=True, g=1.0):
    u, l, f, t = j('UpLeg', s), j('Leg', s), j('Foot', s), j('ToeBase', s)
    E += [capsula(u + [0, 0, .03], l, .088 * g, .058 * g, ropa, .05), elipse(mezcla(u, l, .32) + [.01 * s, -.02, 0], (.078 * g, .085 * g, .17), ropa, .05),
          elipse(l + [0, -.018, 0], (.054 * g, .058 * g, .07), ropa, .03)]
    if bota:
        E += [capsula(mezcla(l, f, .22), f + [0, 0, .03], .069 * g, .058, 'bota', .012), elipse(mezcla(l, f, .3) + [0, .028, 0], (.058 * g, .062 * g, .12), 'bota', .04)]
        E += [capsula(mezcla(l, f, .2) + [0, 0, .004], mezcla(l, f, .2) + [0, 0, -.012], .079 * g, .079 * g, 'bota', .006)]                     # borde de la bota
        E += [capsula(f + [0, .012, -.03], t + [0, 0, .022], .058, .05, 'bota', .03, aplasta=(np.eye(3, dtype=F), (.95, 1, .9))), elipse(t + [0, -.045, .022], (.05, .075, .042), 'bota', .03)]
        E += [caja(mezcla(f, t, .5) + [0, -.015, -.052], (.053, .148, .014), .012, 'bota', .006), caja(f + [0, .035, -.082], (.047, .04, .022), .01, 'bota', .006)]
    else:
        E += [capsula(l, f, .055 * g, .032, 'concha', .02), capsula(f, t, .036, .03, 'concha', .02), capsula(t, t + np.array([.02 * s, -.09, -.02], F), .024, .008, 'concha', .01), capsula(t, t + np.array([-.02 * s, -.09, -.02], F), .022, .008, 'concha', .01)]

def brazo(E, s, g=1.0, manga=True, mano=True):
    a, fa, h = j('Arm', s), j('ForeArm', s), j('Hand', s); d = (fa - a) / np.linalg.norm(fa - a); M = base(fa - a)
    m = 'tela2' if manga else 'piel'
    E += [elipse(a + [.0, 0, .004], (.066 * g, .066 * g, .062 * g), m, .05), capsula(a, fa, .05 * g, .039 * g, m, .03), elipse(mezcla(a, fa, .5) + [.004 * s, -.018, .004], (.036 * g, .04 * g, .085), m, .03, M=M), elipse(mezcla(a, fa, .5) + [0, .022, -.004], (.034 * g, .036 * g, .09), m, .03, M=M)]
    M2 = base(h - fa)
    E += [capsula(fa, h, .038 * g, .025 * g, 'piel', .025), elipse(mezcla(fa, h, .28) + [0, -.008, .006], (.042 * g, .038 * g, .085), 'piel', .03, M=M2)]
    for t in (-1, 1): E += [capsula(mezcla(fa, h, .35) + M2 @ np.array([.012 * t, -.018, 0], F), h + M2 @ np.array([.008 * t, -.016, 0], F), .009, .005, 'piel', .012)]   # tendones
    if mano: E += mano_garra(s)

HX = {}   # huesos de más: nombre -> (cabeza, punta, padre)
def hx(n, a, b, padre, piezas=()):
    HX[n] = ([float(q) for q in a], [float(q) for q in b], padre)
    for q in piezas: q.hueso = n
    return list(piezas)
def lad(s): return 'Left' if s > 0 else 'Right'

def mano_garra(s):
    h = j('Hand', s); d = np.array([.62 * s, -.12, -.77], F); d /= np.linalg.norm(d); lado = np.array([0, -1, .1], F); lado -= d * (lado @ d); lado /= np.linalg.norm(lado); pal = np.cross(d, lado) * s
    P = [elipse(h + d * .045, (.018, .042, .05), 'piel', .02, M=np.stack([pal, lado, d], 1).astype(F)), elipse(h + d * .03 + lado * .024 - pal * .008, (.014, .018, .03), 'piel', .015, M=np.stack([pal, lado, d], 1).astype(F))]
    for i in range(4):
        o = (1.5 - i) * .0215; L = [.040, .046, .043, .034][i]; a = h + d * .078 + lado * o; cur = -pal * 1.0; ab = lado * (1.5 - i) * .06
        b = a + (d + ab) * L + cur * .006; c = b + (d * .85 + ab + cur * .5) * L * .8; e = c + (d * .55 + cur * .85) * L * .75; n = f'{lad(s)}Dedo{i}'
        P += [capsula(h + d * .03 + lado * o * .6, a, .0085, .0105, 'piel', .012), capsula(h + d * .035 + lado * o * .65 + pal * .010, a + pal * .006, .0032, .0036, 'piel', .006)]
        P += hx(n + 'a', a, b, lad(s) + 'Hand', [capsula(a, b, .0100, .0088, 'piel', .006), elipse(a + pal * .003, (.0112,) * 3, 'piel', .005)])
        P += hx(n + 'b', b, e, n + 'a', [elipse(b + pal * .001, (.0105,) * 3, 'piel', .005), capsula(b, c, .0085, .0075, 'piel', .005), elipse(c, (.0090,) * 3, 'piel', .004), capsula(c, e, .0074, .0045, 'piel', .004), capsula(c + (e - c) * .55 + pal * .004, e + (d * .3 + cur) * .020, .0050, .0008, 'garra', .0015)])
    a = h + d * .02 + lado * .03; b = a + (d * .7 + lado * .75) * .038; c = b + (d * .9 + lado * .3 + -pal * .2) * .036
    P += hx(lad(s) + 'Pulgara', a, b, lad(s) + 'Hand', [capsula(a, b, .013, .0105, 'piel', .015)]); P += hx(lad(s) + 'Pulgarb', b, c, lad(s) + 'Pulgara', [capsula(b, c, .0098, .006, 'piel', .005), capsula(c - d * .008, c + (d - pal * .5) * .026, .0055, .001, 'garra', .0015)])
    return P

def pinza(E, s, g=1.0, q0=1.35):
    """brazo comido por el caparazón, acabado en una pinza de gamba"""
    a, fa, h = j('Arm', s), j('ForeArm', s), j('Hand', s)
    E += [elipse(a, (.07, .07, .066), 'carne', .04), capsula(a, fa, .046, .036, 'carne', .02)]
    d = (fa - a) / np.linalg.norm(fa - a); M = base(d)
    for i, t in enumerate((.0, .3, .6)): E += [capsula(mezcla(a, fa, t), mezcla(a, fa, t + .33), (.058 - .004 * i) * g, (.070 - .005 * i) * g, 'concha', .004, aplasta=(M, (1, .92, 1)))]
    d2 = (h - fa) / np.linalg.norm(h - fa); M2 = base(d2)
    E += [elipse(fa, (.05 * g,) * 3, 'concha', .01), capsula(fa + d2 * .02, h - d2 * .02, .044 * g, .066 * g, 'concha', .005, aplasta=(M2, (1, .85, 1)))]
    for i, t in enumerate((.25, .45, .65, .85)):
        q = mezcla(fa, h, t) + M2 @ np.array([0, -.05 * g, 0], F); E += [capsula(q, q + (M2 @ np.array([0, -1, .5], F)) * .028 * g, .010 * g, .001, 'concha', .008)]
    # palma y los dos dedos
    g = g * q0
    d = np.array([.55 * s, -.25, -.8], F); d /= np.linalg.norm(d); lado = np.array([0, -1, 0], F); lado -= d * (lado @ d); lado /= np.linalg.norm(lado); M3 = np.stack([np.cross(lado, d), lado, d], 1).astype(F)
    c = h + d * .075 * g; E += [elipse(h, (.045 * g,) * 3, 'concha', .012), elipse(c, (.05 * g, .082 * g, .105 * g), 'concha', .012, M=M3)]
    f0 = c + d * .07 * g - lado * .042 * g; f1 = f0 + (d * 1 - lado * .18) * .10 * g; f2 = f1 + (d * .8 + lado * .5) * .085 * g
    m0 = c + d * .065 * g + lado * .05 * g; m1 = m0 + (d * .9 + lado * .55) * .085 * g; m2 = m1 + (d * 1 - lado * .35) * .085 * g
    apl = (M3, (.72, 1, 1))
    E += [capsula(f0, f1, .046 * g, .036 * g, 'concha', .015, aplasta=apl), capsula(f1, f2, .036 * g, .006 * g, 'concha', .01, aplasta=apl)]
    E += hx(lad(s) + 'Pinza', m0, m1, lad(s) + 'Hand', [elipse(m0, (.036 * g,) * 3, 'concha', .004), capsula(m0, m1, .034 * g, .029 * g, 'concha', .004, aplasta=apl), capsula(m1, m2, .029 * g, .005 * g, 'concha', .004, aplasta=apl)])
    for k in range(6):   # dientes de sierra
        t = k / 6; q = mezcla(f1, f2, t) + lado * (.032 - .024 * t) * g; E += [capsula(q, q + (lado + d * .3) * .013 * g, .0085 * g, .002, 'diente', .004)]
        q = mezcla(m0, m2, .25 + t * .65) - lado * (.026 - .014 * t) * g; w = capsula(q, q + (-lado + d * .3) * .013 * g, .0085 * g, .002, 'diente', .002); w.hueso = lad(s) + 'Pinza'; E += [w]

def torso(E, ropa=True, g=1.0):
    P = [elipse((0, .015, 1.0), (.165 * g, .115 * g, .12), 'tela', .06), elipse((0, .02, 1.14), (.145 * g, .10 * g, .14), 'tela2', .07), elipse((0, .03, 1.32), (.18 * g, .118 * g, .165), 'tela2', .07)]
    for s in (-1, 1):
        P += [elipse((.085 * s, -.055, 1.375), (.09, .045, .065), 'tela2', .04), elipse((.1 * s, .115, 1.36), (.085, .04, .12), 'tela2', .05), capsula((.03 * s, .045, 1.5), (.18 * s, .045, 1.465), .043, .05, 'tela2', .05), capsula((.09 * s, .02, .97), (.1 * s, .02, .88), .092 * g, .09 * g, 'tela', .05)]
    for s in (-1, 1): P += [elipse((.068 * s, .070, .955), (.075, .065, .085), 'tela', .05), capsula((.10 * s, .065, 1.20), (.145 * s, .055, 1.40), .045, .052, 'tela2', .05), elipse((.045 * s, .100, 1.20), (.040, .030, .16), 'tela2', .04)]
    E += P

def peto(E, g=1.0):
    """peto de pescador (hule grueso): pantalón con peto delante, tirantes y hebillas"""
    cuerpo = list(E.p)
    piernas = [q for q in cuerpo if q.mat == 'tela']; tor = [q for q in cuerpo if q.mat in ('tela', 'tela2') and q.hi[0] - q.lo[0] > .15]
    P = [capa(piernas, .013, [((0, 0, 1.08), (0, .12, 1)), ((0, 0, .30), (0, 0, -1))], 'hule', .0, .006)]
    P += [capa(tor, .016, [((0, 0, 1.335), (0, 0, 1)), ((0, .035, 0), (0, 1, -.0)), ((.128 * g, 0, 1.33), (1, 0, .42)), ((-.128 * g, 0, 1.33), (-1, 0, .42)), ((0, 0, .95), (0, 0, -1))], 'hule', .004)]
    P += [capa(tor, .021, [((0, 0, 1.337), (0, 0, 1)), ((0, 0, 1.312), (0, 0, -1)), ((0, .0, 0), (0, 1, 0)), ((.13 * g, 0, 1.33), (1, 0, .42)), ((-.13 * g, 0, 1.33), (-1, 0, .42))], 'hule', .002)]
    P += [capa(tor, .023, [((0, 0, 1.06), (0, 0, 1)), ((0, 0, 1.035), (0, 0, -1))], 'correa', .001)]
    for s in (-1, 1):
        planos = [((.108 * s, 0, 0), (1, 0, 0)), ((.080 * s, 0, 0), (-1, 0, 0))] if s > 0 else [((.108 * s, 0, 0), (-1, 0, 0)), ((.080 * s, 0, 0), (1, 0, 0))]
        P += [capa(tor, .022, planos + [((0, 0, 1.29), (0, 0, -1))], 'correa', .001)]
        P += [caja((.094 * s, -.128 * g, 1.318), (.021, .010, .017), .004, 'metal', .001)]
    P += [caja((.0, -.142 * g, 1.195), (.062, .012, .05), .01, 'hule', .003), caja((0, -.155 * g, 1.238), (.066, .006, .012), .004, 'hule', .001)]
    E += P

def lomo(E, n=5, g=1.0, y0=.14):
    """placas de gamba que le rompen la ropa por la espalda"""
    zs = np.linspace(1.50, 1.02, n + 1)
    for i in range(n):
        z = (zs[i] + zs[i + 1]) / 2; w = [.13, .165, .16, .14, .12, .1][i] * g; y = y0 + [-.035, -.005, .0, -.012, -.03, -.04][i]
        E += [capsula((0, y - .03, zs[i] + .012), (0, y - .005, zs[i + 1] - .012), .068 * g, .083 * g, 'concha', .006, aplasta=(np.eye(3, dtype=F), (w / .083 / g, 1, 1)))]
        for s in (-1, 1):
            E += [capsula((s * w * .72, y + .0, z), (s * (w + .02), y + .055, z - .035), .016, .002, 'concha', .014)]
        E += [capsula((0, y + .07, z), (0, y + .115, z - .045), .017, .002, 'concha', .02)]
    for s in (-1, 1):   # carne rota alrededor
        for i in range(7): E += [elipse((s * (.15 + .012 * np.sin(i * 2.1)) * g, y0 - .045 + .01 * np.cos(i * 3), 1.48 - i * .068), (.03, .035, .045), 'carne', .025)]

def rostro(P, r0, r1, r2, g=1.0, n=8):
    """cresta de sierra de la gamba"""
    r0, r1, r2 = (np.array(q, F) for q in (r0, r1, r2)); P += [capsula(r0 + [0, .10, .0], r0, .02 * g, .024 * g, 'concha', .03), capsula(r0, r1, .024 * g, .014 * g, 'concha', .02), capsula(r1, r2, .014 * g, .002, 'concha', .01)]
    for i in range(n): q = mezcla(r0 + np.array([0, .08, .01], F), r2, i / (n + .5)) + np.array([0, 0, .014 * g * (1 - i / (n + 2))], F); P += [capsula(q, q + np.array([0, -.022, .026 * (1 - i / 14)], F) * g, .0085 * g, .001, 'concha', .008)]
def ojo_tallo(s, a, b, r=.0215):
    a, b = np.array(a, F) * [s, 1, 1], np.array(b, F) * [s, 1, 1]; a, b = a.astype(F), b.astype(F); d = (b - a) / np.linalg.norm(b - a); m = mezcla(a, b, .55)
    return hx('Ojo' + 'LR'[s < 0], a, b, 'Head', [capsula(a, m, .017, .0125, 'concha', .010), capsula(m, b, .0125, .018, 'concha', .004), elipse(b, (r * .98,) * 3, 'concha', .003), elipse(b + d * r * .55, (r, r, r), 'ojo', .001)])
def patas_boca(s, L, z=1.625, y=-.092, g=1.0):
    P = []; a0 = np.array([.040 * s, y + .01, z], F)
    for i, (x, l) in enumerate(L):
        a = np.array([x * s, y + .02 * i, z], F); b = a + np.array([.014 * s, -.04, -.02 - .01 * i], F) * g; c2 = b + np.array([-.006 * s, -.012, -l * .6], F); d = c2 + np.array([-.012 * s, .016, -l * .45], F)
        P += [capsula(a, b, .0095 * g, .008 * g, 'concha', .005), elipse(b, (.009 * g,) * 3, 'concha', .003), capsula(b, c2, .0078 * g, .006 * g, 'concha', .003), capsula(c2, d, .0058 * g, .0012, 'concha', .002)]
        for k in range(3): q = mezcla(b, c2, .25 + .3 * k); P += [capsula(q, q + np.array([-.010 * s, -.004, -.006], F) * g, .0024 * g, .0006, 'concha', .002)]
    return hx('Pal' + 'LR'[s < 0], a0, a0 + [0, -.03, -.06], 'Head', P)
def cuello(E, m='piel'):
    P = [capsula((0, .035, 1.45), (0, .014, 1.60), .060, .052, m, .04), capsula((0, -.022, 1.49), (0, -.030, 1.555), .020, .022, m, .02)]
    for s in (-1, 1): P += [capsula((.018 * s, -.035, 1.462), (.058 * s, .012, 1.615), .0135, .014, m, .014), capsula((.02 * s, -.045, 1.448), (.15 * s, .0, 1.468), .013, .012, m, .015)]
    E += P
def cara(E, abierta=1.0, ojos=(-1, 1), nariz=True, roto=0):
    """cara de persona muerta: cuencas, pómulos, labios comidos y mandíbula que se abre"""
    P = [elipse((0, .014, 1.695), (.077, .096, .089), 'piel', .03), elipse((0, -.045, 1.630), (.060, .055, .066), 'piel', .03), capsula((-.040, -.089, 1.690), (.040, -.089, 1.690), .0125, .0125, 'piel', .018), elipse((0, -.066, 1.725), (.055, .035, .035), 'piel', .03)]
    for s in (-1, 1): P += [elipse((.047 * s, -.074, 1.645), (.023, .021, .0135), 'piel', .014), capsula((.050 * s, -.070, 1.643), (.074 * s, -.005, 1.655), .010, .009, 'piel', .014), elipse((.079 * s, .006, 1.655), (.0065, .017, .028), 'piel', .008), elipse((.078 * s, .000, 1.652), (.006, .009, .015), 'boca', .004, '-'), elipse((.066 * s, -.035, 1.625), (.010, .030, .022), 'piel', .010, '-')]
    for s in (-1, 1): P += [elipse((.031 * s, -.108, 1.666), (.0205, .024, .0150), 'boca', .009, '-', M=rot(0, 10 * s, 0))]
    if nariz: P += [capsula((0, -.096, 1.676), (0, -.122, 1.640), .0075, .0110, 'piel', .010), elipse((.010, -.118, 1.636), (.008, .010, .007), 'piel', .006), elipse((-.010, -.118, 1.636), (.008, .010, .007), 'piel', .006), elipse((.007, -.123, 1.629), (.004, .007, .004), 'boca', .003, '-'), elipse((-.007, -.123, 1.629), (.004, .007, .004), 'boca', .003, '-')]
    else: P += [elipse((0, -.108, 1.645), (.011, .020, .017), 'boca', .005, '-')]
    m = -.024 * abierta
    P += [elipse((0, -.080, 1.590 + m * .4), (.037, .046, .021 - m * .45), 'boca', .008, '-'), elipse((0, -.074, 1.608), (.033, .038, .0125), 'carne', .004)]
    E += P
    for s in ojos:
        E += [elipse((.031 * s, -.0920, 1.6665), (.0145,) * 3, 'muerto', .0005)]
        for up, r in ((1, .0034), (-1, .0030)):   # párpados en arco
            q = [np.array([(.031 + .0165 * np.cos(t)) * s, -.1015 - .0052 * np.sin(t), 1.6665 + up * (.0095 if up > 0 else .0085) * np.sin(t)], F) for t in np.linspace(.0, 3.1416, 6)]; E += [capsula(q[i], q[i + 1], r, r, 'piel', .0025) for i in range(5)]
    J = [capsula((-.056, -.004, 1.612 + m * .15), (-.031, -.074, 1.562 + m), .0150, .0135, 'piel', .010), capsula((.056, -.004, 1.612 + m * .15), (.031, -.074, 1.562 + m), .0150, .0135, 'piel', .010), capsula((-.024, -.086, 1.560 + m), (.024, -.086, 1.560 + m), .0145, .0145, 'piel', .012), elipse((0, -.055, 1.562 + m), (.034, .040, .011), 'carne', .008), elipse((0, -.070, 1.574 + m), (.014, .034, .0075), 'lengua', .003)]
    for k in range(10):
        a = (k - 4.5) / 4.5; x = .0315 * a; y = -.105 + .030 * a * a; al = .0145 + .003 * ((k * 7) % 3 == 0) + .004 * (k in (2, 7))
        if (k + roto) % 7 != 5: E += [capsula((x, y, 1.612), (x * .97, y + .001, 1.612 - al), .0042, .0026, 'diente', .0015)]
        if (k * 3 + roto) % 8 != 3: J += [capsula((x * .92, y + .010, 1.566 + m), (x * .92, y + .006, 1.566 + m + al * .85), .0040, .0024, 'diente', .0015)]
    E += hx('Jaw', (0, .0, 1.615), (0, -.09, 1.555 + m), 'Head', J)
    for s in (-1, 1): E += [capsula((.055 * s, -.045, 1.628), (.046 * s, -.056, 1.580 + m), .0055, .0050, 'carne', .008), capsula((.058 * s, -.028, 1.625), (.052 * s, -.036, 1.583 + m), .0050, .0045, 'carne', .008)]
def costra(E, c, r, n, sem):
    """borde de carne rota alrededor de una placa"""
    rg = np.random.default_rng(sem); c = np.array(c, F); r = np.array(r, F)
    for i in range(n): a = 6.283 * i / n; q = c + np.array([np.cos(a) * r[0], r[1] * rg.uniform(-.1, .1), np.sin(a) * r[2]], F); E += [elipse(q, (rg.uniform(.007, .014), .010, rg.uniform(.007, .014)), 'carne', .010)]

def cabeza(E, tipo='marinero', abierta=1.0):
    cuello(E, 'carne' if tipo in ('corredor', 'bruto') else 'piel')
    if tipo == 'pescador':     # gorro de agua atravesado por la cresta, barba y un ojo de gamba
        cara(E, abierta, (-1,), True, 2)
        P = [elipse((.062, .030, 1.660), (.034, .070, .060), 'concha', .006), elipse((.050, -.052, 1.690), (.030, .036, .030), 'concha', .010)]; costra(P, (.056, -.050, 1.660), (.030, .02, .040), 9, 3)
        P += ojo_tallo(1, (.044, -.070, 1.672), (.070, -.150, 1.690)); E += P
        E += [elipse((0, .020, 1.742), (.0935, .114, .066), 'hule', .004), elipse((0, .034, 1.722), (.140, .172, .0065), 'hule', .010, M=rot(-9, 0, 0)), capsula((-.10, .02, 1.727), (.10, .02, 1.727), .004, .004, 'correa', .004)]
        R = []; rostro(R, (.012, -.085, 1.768), (.016, -.180, 1.790), (.022, -.285, 1.845), .95); E += R
        B = [elipse((0, -.082, 1.543), (.048, .034, .040), 'pelo', .012), elipse((0, -.070, 1.500), (.036, .030, .055), 'pelo', .02), capsula((-.052, -.030, 1.590), (-.030, -.075, 1.550), .017, .018, 'pelo', .012), capsula((.052, -.030, 1.590), (.030, -.075, 1.550), .017, .018, 'pelo', .012)]
        for q in B: q.hueso = 'Jaw'
        E += B; E += [capsula((-.030, -.109, 1.617), (.030, -.109, 1.617), .0085, .0085, 'pelo', .005)]; E += patas_boca(1, ((.030, .070), (.046, .085)))
    if tipo == 'marinero':     # media cara de persona y la otra media ya es caparazón
        cara(E, abierta, (-1,), True, 0)
        E += [elipse((-.004, .022, 1.722), (.080, .096, .074), 'pelo', .006), elipse((-.030, -.062, 1.752), (.040, .030, .022), 'pelo', .012)]
        P = [elipse((.034, .012, 1.712), (.068, .112, .088), 'concha', .008), elipse((.046, -.050, 1.672), (.036, .050, .046), 'concha', .010), elipse((.05, .08, 1.63), (.055, .06, .08), 'concha', .008)]; costra(P, (.012, -.082, 1.690), (.018, .02, .055), 12, 5)
        rostro(P, (.030, -.075, 1.765), (.038, -.170, 1.785), (.050, -.265, 1.838)); P += ojo_tallo(1, (.052, -.075, 1.702), (.098, -.135, 1.735)); P += patas_boca(1, ((.024, .085), (.040, .10), (.056, .085))); P += patas_boca(-1, ((.030, .06),))
        for z0 in (1.75, 1.70, 1.66): P += [capsula((.085, .02, z0), (.118, .015, z0 + .018), .013, .002, 'concha', .012)]
        E += P
    if tipo == 'recluso':      # rapado; le revienta la nuca y le salen patas por la boca
        cara(E, abierta, (-1, 1), False, 4)
        P = [elipse((0, .070, 1.700), (.072, .072, .082), 'concha', .008), elipse((0, .098, 1.630), (.068, .055, .070), 'concha', .006), elipse((0, .100, 1.560), (.075, .050, .060), 'concha', .006)]; costra(P, (0, .030, 1.700), (.078, .03, .085), 18, 8)
        for i in range(6): q = np.array([0, .02 + .024 * i, 1.79 - .010 * i * i * .55], F); P += [capsula(q, q + [0, .022, .040 - .002 * i], .013, .001, 'concha', .012)]
        for s in (-1, 1): P += [capsula((.055 * s, .05, 1.755), (.085 * s, .065, 1.80), .012, .001, 'concha', .012)]; P += patas_boca(s, ((.012, .11), (.026, .13), (.040, .10)), 1.602, -.085, 1.1); P += ojo_tallo(s, (.030 * s * s, -.045, 1.752), (.045, -.075, 1.812), .014)
        E += P
    if tipo in ('corredor', 'bruto'):   # cabeza de gamba entera, con dientes de persona dentro
        g = 1.0; P = [capsula((0, .085, 1.625), (0, -.045, 1.690), .088, .072, 'concha', .010), capsula((0, -.045, 1.690), (0, -.120, 1.690), .066, .040, 'concha', .012), elipse((0, .115, 1.590), (.088, .062, .085), 'concha', .006), elipse((0, -.055, 1.625), (.050, .055, .040), 'carne', .012), elipse((0, -.090, 1.612), (.034, .045, .024), 'boca', .008, '-')]
        rostro(P, (0, -.095, 1.735), (0, -.205, 1.755), (0, -.345, 1.835), 1.1, 10)
        for s in (-1, 1):
            P += [elipse((.060 * s, .020, 1.655), (.036, .090, .062), 'concha', .007), capsula((.045 * s, -.10, 1.715), (.050 * s, -.17, 1.735), .013, .001, 'concha', .010), capsula((.090 * s, .02, 1.70), (.120 * s, -.045, 1.715), .015, .002, 'concha', .012), capsula((.02 * s, -.115, 1.68), (.045 * s, -.175, 1.66), .015, .007, 'concha', .01)]
            P += ojo_tallo(s, (.050, -.075, 1.712), (.108, -.140, 1.748), .025); P += patas_boca(s, ((.014, .10), (.028, .13), (.042, .14), (.056, .11)), 1.640, -.10, 1.15)
        E += P; Jq = [capsula((-.045, -.01, 1.605), (0, -.100, 1.580), .016, .012, 'concha', .008), capsula((.045, -.01, 1.605), (0, -.100, 1.580), .016, .012, 'concha', .008), elipse((0, -.05, 1.588), (.034, .045, .012), 'carne', .008)]
        for k in range(8):
            a = (k - 3.5) / 3.5; x = .026 * a; y = -.118 + .030 * a * a; E += [capsula((x, y, 1.626), (x, y + .001, 1.608), .0042, .0022, 'diente', .002)]; Jq += [capsula((x * .9, y + .008, 1.588), (x * .9, y + .006, 1.605), .0040, .0022, 'diente', .002)]
        E += hx('Jaw', (0, .0, 1.612), (0, -.10, 1.578), 'Head', Jq)

MATS = ['piel', 'carne', 'boca', 'concha', 'diente', 'ojo', 'muerto', 'tela', 'tela2', 'hule', 'correa', 'metal', 'bota', 'hueva', 'pelo', 'mono', 'garra', 'lengua']
def camiseta(E, s=-1):
    """manga remangada y rota en el brazo sano"""
    br = [q for q in E.p if q.mat == 'tela2' and q.lo[0] * s > .05 or (q.mat == 'tela2' and q.hi[0] * s < -.05 and 0)]
def tentaculos(E, n=9, sem=4, c=(0, .05, 1.2), r=.12):
    rng = np.random.default_rng(sem)
    for i in range(n):
        a = rng.uniform(0, 6.28); p = np.array(c, F) + [np.cos(a) * r, -abs(np.sin(a)) * r * .8, rng.uniform(-.15, .15)]; v = np.array([np.cos(a), -.5, -.3], F) * .05
        for k in range(4): q = p + v * (1 - k * .1); v = v + [0, 0, -.022]; E += [capsula(p, q, .012 - .0025 * k, .0095 - .0025 * k, 'carne', .004)]; p = q

def concha_cuerpo(E, g=1.0):
    """cuerpo entero de gamba: pecho de placas y abdomen de anillos"""
    P = [elipse((0, .02, 1.33), (.165 * g, .125 * g, .16), 'concha', .03), elipse((0, .02, 1.14), (.115 * g, .092 * g, .13), 'carne', .05), elipse((0, .015, .99), (.135 * g, .105 * g, .10), 'concha', .03)]
    for i, z in enumerate((1.225, 1.165, 1.105, 1.05)): P += [capsula((0, .012, z + .02), (0, .012, z - .022), (.098 - .004 * i) * g, (.110 - .004 * i) * g, 'concha', .004, aplasta=(np.eye(3, dtype=F), (1.12, .92, 1)))]
    for s in (-1, 1):
        P += [capsula((.015 * s, -.10 * g, 1.40), (.13 * s * g, -.055 * g, 1.43), .032, .024, 'concha', .006), capsula((.015 * s, -.115 * g, 1.345), (.14 * s * g, -.06 * g, 1.385), .032, .022, 'concha', .005), capsula((.015 * s, -.115 * g, 1.29), (.13 * s * g, -.065 * g, 1.335), .030, .020, 'concha', .005), capsula((.03 * s, .04, 1.5), (.18 * s, .045, 1.465), .043, .05, 'concha', .03), capsula((.09 * s, .02, .97), (.1 * s, .02, .88), .085 * g, .08 * g, 'carne', .04)]
        for i in range(4): P += [capsula((.05 * s, -.085, 1.23 - i * .055), (.075 * s, -.15, 1.17 - i * .055), .011, .002, 'concha', .006)]   # patitas del vientre
    E += P
def pierna_concha(E, s, g=1.0):
    u, l, f, t = j('UpLeg', s), j('Leg', s), j('Foot', s), j('ToeBase', s); M = base(u - l)
    E += [capsula(u, l, .07 * g, .042 * g, 'carne', .03), capsula(mezcla(u, l, .05), mezcla(u, l, .5), .080 * g, .074 * g, 'concha', .004, aplasta=(M, (1, 1.08, 1))), capsula(mezcla(u, l, .48), mezcla(u, l, .9), .062 * g, .060 * g, 'concha', .004, aplasta=(M, (1, 1.1, 1)))]
    E += [elipse(l + [0, -.03, 0], (.05 * g, .045 * g, .06), 'concha', .008), capsula(l + [0, -.05, .02], l + [0, -.10, .05], .016, .002, 'concha', .01), capsula(l, f, .046 * g, .03, 'carne', .02), capsula(mezcla(l, f, .1), mezcla(l, f, .75), .056 * g, .046 * g, 'concha', .004, aplasta=(M, (1, 1.15, 1)))]
    for t0 in (.25, .45, .65): q = mezcla(l, f, t0) + [0, .05, 0]; E += [capsula(q, q + [0, .035, -.02], .010, .001, 'concha', .008)]
    E += [capsula(f, t, .04, .036, 'concha', .015)]
    for dx, L in ((-.045, .085), (.0, .11), (.045, .085)): b = t + np.array([dx, -L * .55, .012], F); E += [capsula(t, b, .026, .018, 'concha', .01), capsula(b, b + np.array([dx * .3, -L * .5, -.028], F), .017, .002, 'concha', .004)]
    E += [capsula(f, f + [0, .06, -.06], .026, .008, 'concha', .015)]
def cola(E):
    p = np.array([0, .10, 1.03], F); v = np.array([0, .075, -.03], F)
    for i in range(6):
        q = p + v; r = .085 - .010 * i; w = capsula(p, q, r - .008, r + .004, 'concha', .004, aplasta=(np.eye(3, dtype=F), (1.15, 1, 1))); E += [w]; k = i // 2 + 1
        if i % 2 == 0: hx(f'Cola{k}', p, q, 'Hips' if k == 1 else f'Cola{k - 1}')
        w.hueso = f'Cola{k}'; p = q; v = v * .97 + [0, -.012, -.014]
    for a in (-32, -14, 0, 14, 32): d = rot(0, 0, 0) @ np.array([np.sin(np.radians(a)) * .15, .03, -.15], F); w = capsula(p, p + d, .022, .03, 'concha', .006, aplasta=(np.eye(3, dtype=F), (1.3, .35, 1))); w.hueso = 'Cola3'; E += [w]
def ropa_rota(E, g=1.0):
    pi = [q for q in E.p if q.mat in ('carne', 'concha') and q.hi[2] < 1.12 and q.lo[2] > .3 and max(abs(q.lo[0]), abs(q.hi[0])) < .27 * g and q.hi[1] < .2 * g]
    E += [capa(pi, .009, [((0, 0, 1.03), (0, 0, 1)), ((0, 0, .60), (0, 0, -1))], 'tela', .0, .035), capa(pi, .015, [((0, 0, 1.03), (0, 0, 1)), ((0, 0, .995), (0, 0, -1))], 'correa', .0)]
def huevas(E, c, r, n, sem=2, tam=(.016, .03)):
    """racimo de huevas sobre una barriga (elipse de centro c y radios r), por delante"""
    rng = np.random.default_rng(sem); c = np.array(c, F); r = np.array(r, F)
    for i in range(n):
        d = rng.normal(size=3); d /= np.linalg.norm(d); d[1] = -abs(d[1]); 
        if d[1] > -.25: continue
        q = c + d * r * 1.0; R0 = rng.uniform(*tam); E += [elipse(q, (R0,) * 3, 'hueva', .004)]

def ant(tipo):
    """antenas: tres huesos por lado, siguen el tubo que pone ligera.py"""
    Lg = .85 if tipo == 'bruto' else .70
    pt = lambda s, t: (s * (.045 + .30 * Lg * t + .05 * np.sin(t * 5)), -.10 - .55 * Lg * t + .5 * Lg * t * t, 1.755 + Lg * (.62 * t - .75 * t * t))
    for s in (-1, 1):
        for i in range(3): n = 'Ant' + 'LR'[s < 0]; hx(f'{n}{i + 1}', pt(s, i / 3), pt(s, (i + 1) / 3), 'Head' if i == 0 else f'{n}{i}')
def bajos(E, m='tela'):
    """la pernera se amontona encima de la bota"""
    for s in (-1, 1):
        l, f = j('Leg', s), j('Foot', s)
        for k, t in enumerate((.02, .10, .17)): c = mezcla(l, f, t); E += [capsula(c + [0, .004, .010], c + [0, .004, -.010], .074 + .004 * k, .080 + .002 * k, m, .016)]
def monta(tipo):
    E = Escultura(); HX.clear(); ant(tipo)
    if tipo in ('pescador', 'marinero', 'recluso'):
        torso(E); pierna(E, 1); pierna(E, -1); brazo(E, -1)
        if tipo == 'pescador': peto(E); pinza(E, 1, 1.28); lomo(E)
        else:
            brazo(E, 1); bajos(E); pi = [q for q in E.p if q.mat == 'tela' or q.mat == 'tela2']; tor = [q for q in pi if q.hi[0] - q.lo[0] > .15]
            if tipo == 'marinero':
                E += [capa(tor, .012, [((0, 0, 1.48), (0, 0, 1)), ((0, 0, .90), (0, 0, -1))], 'tela2', 0, .030), capa(tor, .017, [((0, 0, 1.055), (0, 0, 1)), ((0, 0, 1.02), (0, 0, -1))], 'correa', 0), caja((0, -.128, 1.037), (.022, .008, .016), .004, 'metal', .001)]
                lomo(E, 5, .8); tentaculos(E, 10, 4, (.05, 0, 1.22), .11)
            else:   # mono de preso: abierto en el pecho, con cinturilla y bolsillo
                for q in E.p:
                    if q.mat in ('tela', 'tela2'): q.mat = 'mono'
                E += [capa(tor, .010, [((0, 0, 1.485), (0, 0, 1)), ((0, 0, .95), (0, 0, -1)), ((0, -.10, 1.44), (0, -.55, 1))], 'mono', 0, .012), capa(tor, .015, [((0, 0, 1.075), (0, 0, 1)), ((0, 0, 1.045), (0, 0, -1))], 'mono', .004)]
                for i in range(6): E += [elipse((0, -.127 + .004 * abs(i - 2), 1.09 + i * .05), (.0065, .004, .0065), 'metal', .001)]
                for s in (-1, 1): E += [capsula((.030 * s, -.075, 1.440), (.095 * s, .030, 1.505), .013, .015, 'mono', .008)]
                a, fa = j('Arm', 1), j('ForeArm', 1)   # el hombro izquierdo reventado de concha
                E += [elipse(a + np.array([.012, .0, .030], F), (.078, .078, .062), 'concha', .006), elipse(a + np.array([.045, .0, -.012], F), (.062, .070, .055), 'concha', .005)]
                for k in range(4): q = a + np.array([.01 + .02 * k, .02 * (k % 2), .075 - .012 * k], F); E += [capsula(q, q + [.022, .012, .052], .016, .001, 'concha', .012)]
                costra(E, a + np.array([.03, 0, -.02], F), (.075, .05, .060), 12, 6); lomo(E, 5, .85); tentaculos(E, 7, 11, (-.06, .02, 1.12), .10)
        cabeza(E, tipo, {'pescador': 1.0, 'marinero': 1.35, 'recluso': 1.6}[tipo])
    if tipo == 'corredor':
        concha_cuerpo(E); pierna_concha(E, 1); pierna_concha(E, -1); pinza(E, 1, .95); pinza(E, -1, .95); lomo(E, 5, .95, .13); cola(E); ropa_rota(E); cabeza(E, tipo)
    if tipo == 'bruto':
        concha_cuerpo(E, 1.42); pierna_concha(E, 1, 1.7); pierna_concha(E, -1, 1.7); pinza(E, 1, 2.0, 1.3); pinza(E, -1, 1.45, 1.1); lomo(E, 6, 1.6, .19)
        for s in (-1, 1):
            a = j('Arm', s); E += [elipse(a + [.01 * s, .01, .035], (.125, .125, .10), 'concha', .008), capsula(a + [0, 0, .08], a + [.05 * s, .02, .21], .03, .002, 'concha', .02), capsula(a + [.06 * s, 0, .06], a + [.15 * s, .02, .16], .026, .002, 'concha', .02)]
        ropa_rota(E, 1.4); cabeza(E, tipo)
    return E

# ---------------------------------------------------------------- detalle y color por vértice
def NUM(v):
    """número de preso estampado en la espalda"""
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new('L', (400, 260), 0); d = ImageDraw.Draw(im); r = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/fuentes/BlackOpsOne.ttf'); d.text((200, 70), 'PENAL', 255, ImageFont.truetype(r, 84), 'mm'); d.text((200, 180), '0417', 255, ImageFont.truetype(r, 130), 'mm'); a = np.asarray(im, F) / 255
    x = np.clip(((v[:, 0] * -1) / .26 + .5) * 400, 0, 399).astype(int); y = np.clip((1.45 - v[:, 2]) / .17 * 260, 0, 259).astype(int); return a[y, 399 - x] * (np.abs(v[:, 0]) < .13) * (v[:, 2] < 1.45) * (v[:, 2] > 1.28)
def acaba(E, v, f, sem=3):
    n = normales(v, f); W = E.pesos_mat(v, MATS); R = Ruido(sem); w = lambda *m: sum(W[k] for k in m)
    cur, (A, g) = curvatura(v, f, n, 6)
    d = np.zeros(len(v), F)
    c1, c2 = celdas(v, .011, 5); p1, p2 = celdas(v, .0035, 6); g1, g2 = celdas(v, .03, 7)
    med = R(v, 14, 4); fino = R(v, 60, 3); gordo = R(v, 5, 3)
    # piel: poros, bultos, venas
    ven = np.exp(-(np.abs(R(v, 9, 2)) / .035) ** 2) * np.clip(gordo + .3, 0, 1)
    d += W['piel'] * (.0022 * med + .0009 * fino - .0006 * np.clip(.35 - p1, 0, 1) + .0022 * ven)
    d += w('carne', 'boca') * (.003 * R(v * [1, 1, .35], 40, 3) + .0025 * fino)
    # caparazón: granos, estrías de crecimiento y desconchones
    est = np.sin((v[:, 2] * 260 + 5 * med)) * .5 + .5
    grano = np.clip(1 - c1 * 1.7, 0, 1) ** 1.5
    d += W['concha'] * (.0013 * grano + .0005 * est + .0014 * med + .0005 * fino)
    # tela: arrugas marcadas en diagonal, más donde dobla
    dobla = np.exp(-((v[:, 2] - .52) / .1) ** 2) + np.exp(-((v[:, 2] - .92) / .1) ** 2) + np.exp(-((v[:, 2] - 1.12) / .12) ** 2) + .35
    q = v + .03 * np.stack([R(v, 6, 2), R(v + 5, 6, 2), R(v + 9, 6, 2)], 1)
    arr = 1 - np.abs(R(q * [.6, .6, 2.2] + np.abs(v[:, :1]) * [0, 0, 1.2], 13, 2)) * 2.2; arr = np.clip(arr, -1, 1)
    d += w('tela', 'tela2') * (.0062 * arr * dobla + .0006 * fino) + W['hule'] * (.0050 * arr * dobla + .0016 * med) + W['bota'] * (.0022 * arr * np.exp(-((v[:, 2] - .13) / .06) ** 2) + .0004 * fino)
    d += W['mono'] * (.0058 * arr * dobla + .0010 * med)
    peq = v * np.array([1, 1, .16], F) + .012 * np.stack([R(v, 18, 2), R(v + 4, 18, 2), R(v + 8, 18, 2)], 1) * [1, 1, 0]; mech = 1 - np.abs(R(peq, 75, 2)) * 3.2; d += W['pelo'] * (.0065 * np.clip(mech, -1, 1) + .004 * R(peq, 32, 2))
    v = v + n * d[:, None]; n = normales(v, f)
    cur, _ = curvatura(v, f, n, 5); cur = np.clip(cur / .0011, -1, 1); hue = np.clip(-cur, 0, 1); ari = np.clip(cur, 0, 1)
    # ------- color (lineal aprox. en sRGB 0-1), rugosidad, metal
    def C(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], F) / 255
    def mz(a, b, t): return a + (b - a) * np.clip(t, 0, 1)[:, None]
    N = len(v); un = np.ones((N, 3), F); col = np.zeros((N, 3), F); rug = np.zeros(N, F); met = np.zeros(N, F)
    def pon(m, c, r, k=0.0):
        nonlocal col, rug, met; col += W[m][:, None] * c; rug += W[m] * r; met += W[m] * k
    s = mz(un * C('#a39a80'), un * C('#7c8466'), med * .9 + .45); s = mz(s, un * C('#8d5a52'), gordo * 1.1 - .05); s = mz(s, un * C('#4d4a55'), ven * .75); s = mz(s, un * C('#3c2f28'), hue * .7); s = mz(s, un * C('#c9b999'), ari * .3)
    s = mz(s, un * C('#5e2018'), (R(v, 7, 4) * 2.4 - .75)); 
    cz = v[:, 2] > 1.53; oj = sum(np.exp(-(((v - np.array([.031 * k, -.10, 1.664], F)) / np.array([.024, .03, .018], F)) ** 2).sum(1)) for k in (-1, 1)); lab = np.exp(-(((v - np.array([0, -.10, 1.60], F)) / np.array([.034, .03, .018], F)) ** 2).sum(1))
    s = mz(s, un * C('#4a2a35'), oj * .75); s = mz(s, un * C('#4b1c1c'), lab * .7); man = np.clip(R(v, 34, 3) * 2.6 - .5, 0, 1); s = mz(s, un * C('#6b5a4a'), man * .55); cap = np.clip(1 - np.abs(R(v, 26, 2)) / .06, 0, 1) * np.clip(R(v, 6, 2) * 2 + .2, 0, 1); s = mz(s, un * C('#6e3440'), cap * .45); s = mz(s, un * C('#33281f'), np.clip(R(v * [1, 1, .4], 20, 4) * 2.4 - .35, 0, 1) * .6)
    pon('piel', s, .50 - .10 * hue + .16 * med + .1 * fino)
    s = mz(un * C('#7a1d18'), un * C('#3a0a0c'), med + .5); s = mz(s, un * C('#b04a3c'), ari * .8); pon('carne', s, .28 + .1 * fino); pon('boca', s * .35, .3)
    band = np.sin(v[:, 2] * 46 + 2.5 * gordo + 3 * np.abs(v[:, 0])) * .5 + .5
    s = mz(un * C('#8f3a22'), un * C('#a86a48'), med + .35); s = mz(s, un * C('#5e1a14'), band * .75 * (gordo + .75)); s = mz(s, un * C('#e0a878'), ari * .55); s = mz(s, un * C('#2a1510'), hue * .85); s = mz(s, un * C('#3f4a34'), R(v, 4, 4) * 2 - .55); s = mz(s, un * C('#d8b08c'), grano * .22); s = mz(s, un * C('#4c4a46'), gordo * 1.3 - .1); pon('concha', s, .34 + .18 * med + .2 * hue)
    pon('diente', mz(un * C('#c2b184'), un * C('#5b4526'), hue + fino * .5), .35); pon('ojo', un * C('#0a0506'), .08); pon('muerto', mz(un * C('#b9b7a2'), un * C('#6d1512'), hue + med), .12)
    s = mz(un * C('#2c3038'), un * C('#454a50'), med + .4); s = mz(s, un * C('#5d5a50'), ari * .6); s = mz(s, un * C('#16140f'), hue * .7); pon('tela', s, .88)
    raya = (np.sin(v[:, 2] * 150) > .1).astype(F) * .9; s = mz(un * C('#8e8a7c'), un * C('#2b3a55'), raya); s = mz(s, s * .55, med + .4); s = mz(s, un * C('#191512'), hue * .7); pon('tela2', s, .9)
    s = mz(un * C('#a67c1e'), un * C('#735414'), med + .4); s = mz(s, un * C('#e0bd57'), ari * .6); s = mz(s, un * C('#2e220d'), hue * .8); s = mz(s, un * C('#4a3a1c'), R(v * [1, 1, .4], 9, 4) * 2.6 + .05); pon('hule', s, .42 + .2 * med)
    pon('hueva', mz(mz(un * C('#ff9a2e'), un * C('#ffd27a'), ari), un * C('#8a2a0c'), hue * .9), .12); pon('correa', mz(un * C('#3a3024'), un * C('#15110c'), hue + med), .7); pon('metal', mz(un * C('#8d8a80'), un * C('#5a3218'), med + .5), .4, .9)
    s = mz(un * C('#1d2420'), un * C('#37423a'), ari * .8 + med * .3); s = mz(s, un * C('#4b4232'), np.clip(.16 - v[:, 2], 0, .16) * 5 + med * .4 - .2); pon('bota', s, .5 + .2 * med)
    s = mz(un * C('#a8481a'), un * C('#7d3312'), med + .4); s = mz(s, un * C('#d17c42'), ari * .6); s = mz(s, un * C('#2a130a'), hue * .8); s = mz(s, un * C('#4a2e1c'), R(v * [1, 1, .5], 8, 4) * 2.4 - .1)
    letra = NUM(v) * (n[:, 1] > .25); s = mz(s, un * C('#17130f'), letra * (.85 - .5 * np.clip(fino * 2 + .2, 0, 1))); pon('mono', s, .86)
    s = mz(un * C('#2b211a'), un * C('#6a5b49'), np.clip(mech, 0, 1) * .8); s = mz(s, un * C('#0d0907'), hue * .9); s = mz(s, un * C('#8d8474'), np.clip(R(v, 12, 2) * 2 - .3, 0, 1) * .6); pon('pelo', s, .62)
    pon('garra', mz(un * C('#3a2a1c'), un * C('#9a8460'), ari + fino), .30); pon('lengua', mz(un * C('#5d1f2a'), un * C('#2d0c14'), med + .5), .22)
    # iris blanquecino de los ojos muertos
    for sx in (-1, 1):
        e = np.linalg.norm((v - np.array([.031 * sx, -.1035, 1.6655], F)) * [1, .35, 1], axis=1); k = W['muerto']; col = mz(col, un * C('#7f8f8a'), k * (e < .0066)); col = mz(col, un * C('#0b0d0d'), k * (e < .0027)); col = mz(col, un * C('#232b2a'), k * ((e > .0058) & (e < .0072)) * .8)
    # sangre y mugre: de la boca y del lomo hacia abajo; barro de rodillas para abajo
    bo = np.exp(-(((v - np.array([0, -.12, 1.42], F)) / np.array([.12, .10, .24], F)) ** 2).sum(1)) * 1.5
    ch = np.clip((R(v * [1, 1, .16], 30, 3) * 3.4 + .12) * bo * 1.5 + np.clip(R(v, 8, 4) * 3.0 - .85, 0, 1), 0, 1) * (1 - W['ojo'] - W['muerto'])
    col = mz(col, un * C('#3d0806'), ch * .88); rug = rug + (.30 - rug) * ch * .8
    ba = np.clip((.55 - v[:, 2]) * 1.2 + R(v, 8, 4) - .1, 0, 1) * .8 * (1 - W['ojo'] - W['muerto']); col = mz(col, un * C('#2c251a'), ba); rug = rug + (.85 - rug) * ba
    return v, n, np.clip(col, 0, 1), np.clip(rug, .05, 1), np.clip(met, 0, 1)

if __name__ == '__main__':
    import json
    tipo = sys.argv[1]; paso = float(sys.argv[2]) / 1000 if len(sys.argv) > 2 else .003
    E = monta(tipo); v, f, _ = E.malla(paso); print('vértices', len(v), 'caras', len(f), flush=True); hb, HN = E.huesos_de(v)
    W = E.pesos_mat(v, MATS); mk = np.stack([W['concha'] + W['garra'] + W['diente'], W['piel'] + W['carne'] + W['boca'] + W['lengua'], W['tela'] + W['tela2'] + W['mono'] + W['correa']], 1)
    v, n, col, rug, met = acaba(E, v, f); np.savez(OUT + tipo + '_alta.npz', v=v, f=f, col=col, rug=rug, met=met, hb=hb, mk=mk); json.dump(dict(huesos=HX, nombres=HN), open(OUT + tipo + '_huesos.json', 'w')); print('listo', len(HX))
