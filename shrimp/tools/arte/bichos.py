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

def mano_garra(s):
    h = j('Hand', s); d = np.array([.62 * s, -.12, -.77], F); d /= np.linalg.norm(d); lado = np.array([0, -1, .1], F); lado -= d * (lado @ d); lado /= np.linalg.norm(lado); pal = np.cross(d, lado) * s
    P = [elipse(h + d * .045, (.018, .042, .05), 'piel', .02, M=np.stack([pal, lado, d], 1).astype(F))]
    for i in range(4):
        o = (1.5 - i) * .0205; L = [.040, .046, .043, .034][i]; a = h + d * .078 + lado * o; cur = -pal * 1.0
        b = a + d * L + cur * .006; c = b + (d * .85 + cur * .5) * L * .8; e = c + (d * .55 + cur * .85) * L * .75
        P += [capsula(h + d * .03 + lado * o * .6, a, .0085, .0105, 'piel', .012), capsula(a, b, .0100, .0088, 'piel', .006), elipse(b, (.0103,) * 3, 'piel', .005), capsula(b, c, .0085, .0075, 'piel', .005), elipse(c, (.0088,) * 3, 'piel', .004), capsula(c, e, .0072, .003, 'concha', .004), capsula(e, e + (d * .3 + cur) * .013, .0035, .001, 'concha', .002)]
    a = h + d * .02 + lado * .03; b = a + (d * .7 + lado * .75) * .038; c = b + (d * .9 + lado * .3 + -pal * .2) * .036
    P += [capsula(a, b, .013, .0105, 'piel', .015), capsula(b, c, .0098, .006, 'piel', .005), capsula(c, c + (d - pal * .5) * .02, .005, .001, 'concha', .003)]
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
    E += [elipse(m0, (.036 * g,) * 3, 'concha', .006), capsula(m0, m1, .034 * g, .029 * g, 'concha', .006, aplasta=apl), capsula(m1, m2, .029 * g, .005 * g, 'concha', .01, aplasta=apl)]
    for k in range(6):   # dientes de sierra
        t = k / 6; q = mezcla(f1, f2, t) + lado * (.032 - .024 * t) * g; E += [capsula(q, q + (lado + d * .3) * .013 * g, .0085 * g, .002, 'diente', .004)]
        q = mezcla(m0, m2, .25 + t * .65) - lado * (.026 - .014 * t) * g; E += [capsula(q, q + (-lado + d * .3) * .013 * g, .0085 * g, .002, 'diente', .004)]

def torso(E, ropa=True, g=1.0):
    P = [elipse((0, .015, 1.0), (.165 * g, .115 * g, .12), 'tela', .06), elipse((0, .02, 1.14), (.145 * g, .10 * g, .14), 'tela2', .07), elipse((0, .03, 1.32), (.18 * g, .118 * g, .165), 'tela2', .07)]
    for s in (-1, 1):
        P += [elipse((.085 * s, -.055, 1.375), (.09, .045, .065), 'tela2', .04), elipse((.1 * s, .115, 1.36), (.085, .04, .12), 'tela2', .05), capsula((.03 * s, .045, 1.5), (.18 * s, .045, 1.465), .043, .05, 'tela2', .05), capsula((.09 * s, .02, .97), (.1 * s, .02, .88), .092 * g, .09 * g, 'tela', .05)]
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

def cabeza(E, abierta=1.0):
    c = np.array([0, -.015, 1.655], F)
    P = [capsula((0, .035, 1.46), (0, .01, 1.60), .058, .052, 'piel', .04)]
    for s in (-1, 1): P += [capsula((.05 * s, .0, 1.475), (.035 * s, .0, 1.60), .015, .013, 'piel', .02)]
    # cara humana por debajo: pómulos, mandíbula caída, encías
    P += [elipse(c + [0, .01, .0], (.076, .092, .1), 'piel', .03), elipse(c + [0, -.055, -.03], (.050, .042, .05), 'piel', .03)]
    for s in (-1, 1): P += [elipse((.030 * s, -.112, 1.672), (.021, .024, .015), 'boca', .010, '-', M=rot(0, 14 * s, 0))]
    P += [elipse((0, -.112, 1.640), (.010, .022, .014), 'boca', .006, '-')]
    m = -.03 * abierta
    P += [capsula((-.052, .0, 1.60 + m * .3), (-.026, -.085, 1.555 + m), .02, .018, 'piel', .02), capsula((.052, .0, 1.60 + m * .3), (.026, -.085, 1.555 + m), .02, .018, 'piel', .02), capsula((-.026, -.085, 1.555 + m), (.026, -.085, 1.555 + m), .018, .018, 'piel', .015)]
    P += [elipse((0, -.075, 1.592 + m * .5), (.034, .05, .026 + .012 * abierta), 'boca', .008, '-')]
    for s in (-1, 1): P += [capsula((.056 * s, -.03, 1.635), (.045 * s, -.05, 1.575 + m), .009, .008, 'carne', .012), elipse((.055 * s, -.06, 1.66), (.022, .024, .017), 'piel', .02)]
    E += P
    E += [elipse((0, -.05, 1.588 + m * .5), (.03, .035, .016), 'carne', .004)]
    for s in (-1, 1): E += [elipse((.030 * s, -.088, 1.671), (.0135,) * 3, 'muerto', .001)]
    for k in range(9):
        a = (k - 4) / 4; x = .030 * a; y = -.108 + .026 * a * a
        E += [capsula((x, y, 1.617), (x * .96, y + .002, 1.600 - .004 * ((k * 7) % 3)), .0048, .0022, 'diente', .002), capsula((x * .9, y + .012, 1.568 + m), (x * .9, y + .008, 1.583 + m + .003 * ((k * 5) % 3)), .0046, .0020, 'diente', .002)]
    # caparazón: casco que se come el cráneo, con cresta de sierra (rostro) hacia delante
    E += [elipse((0, .02, 1.715), (.098, .135, .088), 'concha', .010, M=rot(-8, 0, 0)), elipse((0, .085, 1.655), (.092, .088, .1), 'concha', .008), elipse((0, .115, 1.57), (.08, .06, .075), 'concha', .006)]
    r0, r1, r2 = np.array([0, -.085, 1.765], F), np.array([0, -.19, 1.785], F), np.array([0, -.30, 1.835], F)
    E += [capsula(r0 + [0, .12, .0], r0, .02, .024, 'concha', .03), capsula(r0, r1, .024, .014, 'concha', .02), capsula(r1, r2, .014, .002, 'concha', .01)]
    for i in range(8):
        q = mezcla(r0 + np.array([0, .1, .01], F), r2, i / 8.5) + np.array([0, 0, .014 * (1 - i / 10)], F); E += [capsula(q, q + [0, -.022, .026 * (1 - i / 14)], .0085, .001, 'concha', .008)]
    for s in (-1, 1):
        E += [capsula((.062 * s, -.06, 1.725), (.086 * s, -.115, 1.745), .019, .014, 'concha', .015), capsula((.086 * s, -.115, 1.745), (.09 * s, -.124, 1.748), .021, .021, 'concha', .004), elipse((.093 * s, -.133, 1.750), (.0215, .0225, .0215), 'ojo', .002)]      # ojos con pedúnculo
        E += [capsula((.070 * s, .0, 1.775), (.050 * s, -.12, 1.800), .015, .003, 'concha', .014), capsula((.03 * s, -.07, 1.735), (.055 * s, -.12, 1.705), .017, .008, 'concha', .02), capsula((.092 * s, .03, 1.69), (.112 * s, -.05, 1.66), .017, .004, 'concha', .014)]   # espinas
        E += [elipse((.088 * s, .03, 1.655), (.02, .075, .05), 'concha', .006)]
        # patitas de la boca colgando
        for i, (x, L) in enumerate(((.022, .075), (.040, .095), (.056, .085))):
            a = np.array([x * s, -.092 + .02 * i, 1.625], F); b = a + np.array([.012 * s, -.04, -.02 - .01 * i], F); c2 = b + np.array([-.006 * s, -.012, -L * .6], F); d = c2 + np.array([-.012 * s, .016, -L * .45], F)
            E += [capsula(a, b, .0095, .008, 'concha', .006), capsula(b, c2, .0078, .006, 'concha', .003), capsula(c2, d, .0058, .0015, 'concha', .002)]

MATS = ['piel', 'carne', 'boca', 'concha', 'diente', 'ojo', 'muerto', 'tela', 'tela2', 'hule', 'correa', 'metal', 'bota', 'hueva']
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
    for i in range(6): q = p + v; r = .085 - .010 * i; E += [capsula(p, q, r - .008, r + .004, 'concha', .004, aplasta=(np.eye(3, dtype=F), (1.15, 1, 1)))]; p = q; v = v * .97 + [0, -.012, -.014]
    for a in (-32, -14, 0, 14, 32): d = rot(0, 0, 0) @ np.array([np.sin(np.radians(a)) * .15, .03, -.15], F); E += [capsula(p, p + d, .022, .03, 'concha', .006, aplasta=(np.eye(3, dtype=F), (1.3, .35, 1)))]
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

def monta(tipo):
    E = Escultura()
    if tipo in ('pescador', 'marinero'):
        torso(E); pierna(E, 1); pierna(E, -1); brazo(E, -1)
        if tipo == 'pescador': peto(E); pinza(E, 1, 1.28); lomo(E)
        else:
            brazo(E, 1); pi = [q for q in E.p if q.mat == 'tela' or q.mat == 'tela2']; tor = [q for q in pi if q.hi[0] - q.lo[0] > .15]
            E += [capa(tor, .010, [((0, 0, 1.48), (0, 0, 1)), ((0, 0, .93), (0, 0, -1))], 'tela2', 0, .02), capa(tor, .014, [((0, 0, 1.055), (0, 0, 1)), ((0, 0, 1.02), (0, 0, -1))], 'correa', 0)]
            lomo(E, 5, .8); tentaculos(E, 10, 4, (.05, 0, 1.22), .11)
        cabeza(E, 1.0 if tipo == 'pescador' else 1.5)
    if tipo == 'corredor':
        concha_cuerpo(E); pierna_concha(E, 1); pierna_concha(E, -1); pinza(E, 1, .95); pinza(E, -1, .95); lomo(E, 5, .95, .13); cola(E); ropa_rota(E); cabeza(E, 1.3)
    if tipo == 'bruto':
        concha_cuerpo(E, 1.42); pierna_concha(E, 1, 1.7); pierna_concha(E, -1, 1.7); pinza(E, 1, 2.0, 1.3); pinza(E, -1, 1.45, 1.1); lomo(E, 6, 1.6, .19)
        for s in (-1, 1):
            a = j('Arm', s); E += [elipse(a + [.01 * s, .01, .035], (.125, .125, .10), 'concha', .008), capsula(a + [0, 0, .08], a + [.05 * s, .02, .21], .03, .002, 'concha', .02), capsula(a + [.06 * s, 0, .06], a + [.15 * s, .02, .16], .026, .002, 'concha', .02)]
        ropa_rota(E, 1.4); cabeza(E, 1.6)
    if tipo == 'hinchado':
        torso(E, True, 1.15); pierna(E, 1, 'tela', True, 1.12); pierna(E, -1, 'tela', True, 1.12); brazo(E, -1, 1.15); brazo(E, 1, 1.15)
        E += [elipse((0, -.06, 1.13), (.255, .245, .245), 'piel', .06), elipse((0, .02, 1.33), (.21, .16, .16), 'piel', .06), elipse((.07, -.10, .98), (.17, .16, .13), 'piel', .05)]
        tor = [q for q in E.p if q.mat in ('piel', 'tela2') and q.hi[0] - q.lo[0] > .2]; E += [capa(tor, .008, [((0, 0, 1.40), (0, -.6, -1)), ((0, -.02, 0), (0, -1, 0))], 'tela2', 0, .04)]
        huevas(E, (0, -.06, 1.13), (.252, .242, .24), 330); huevas(E, (.12, -.02, 1.4), (.1, .1, .09), 60, 3, (.010, .018)); lomo(E, 4, 1.05, .16); tentaculos(E, 12, 7, (0, -.1, 1.05), .22); cabeza(E, 1.9)
    return E

# ---------------------------------------------------------------- detalle y color por vértice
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
    v = v + n * d[:, None]; n = normales(v, f)
    cur, _ = curvatura(v, f, n, 5); cur = np.clip(cur / .0011, -1, 1); hue = np.clip(-cur, 0, 1); ari = np.clip(cur, 0, 1)
    # ------- color (lineal aprox. en sRGB 0-1), rugosidad, metal
    def C(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], F) / 255
    def mz(a, b, t): return a + (b - a) * np.clip(t, 0, 1)[:, None]
    N = len(v); un = np.ones((N, 3), F); col = np.zeros((N, 3), F); rug = np.zeros(N, F); met = np.zeros(N, F)
    def pon(m, c, r, k=0.0):
        nonlocal col, rug, met; col += W[m][:, None] * c; rug += W[m] * r; met += W[m] * k
    s = mz(un * C('#a39a80'), un * C('#7c8466'), med * .9 + .45); s = mz(s, un * C('#8d5a52'), gordo * 1.1 - .05); s = mz(s, un * C('#4d4a55'), ven * .75); s = mz(s, un * C('#3c2f28'), hue * .7); s = mz(s, un * C('#c9b999'), ari * .3)
    s = mz(s, un * C('#5e2018'), (R(v, 7, 4) * 2.4 - .75)); pon('piel', s, .55 - .12 * hue + .1 * fino)
    s = mz(un * C('#7a1d18'), un * C('#3a0a0c'), med + .5); s = mz(s, un * C('#b04a3c'), ari * .8); pon('carne', s, .28 + .1 * fino); pon('boca', s * .35, .3)
    band = np.sin(v[:, 2] * 46 + 2.5 * gordo + 3 * np.abs(v[:, 0])) * .5 + .5
    s = mz(un * C('#8f3a22'), un * C('#a86a48'), med + .35); s = mz(s, un * C('#5e1a14'), band * .75 * (gordo + .75)); s = mz(s, un * C('#e0a878'), ari * .55); s = mz(s, un * C('#2a1510'), hue * .85); s = mz(s, un * C('#3f4a34'), R(v, 4, 4) * 2 - .55); s = mz(s, un * C('#d8b08c'), grano * .22); s = mz(s, un * C('#4c4a46'), gordo * 1.3 - .1); pon('concha', s, .34 + .18 * med + .2 * hue)
    pon('diente', mz(un * C('#c2b184'), un * C('#5b4526'), hue + fino * .5), .35); pon('ojo', un * C('#0a0506'), .08); pon('muerto', mz(un * C('#b9b7a2'), un * C('#6d1512'), hue + med), .12)
    s = mz(un * C('#2c3038'), un * C('#454a50'), med + .4); s = mz(s, un * C('#5d5a50'), ari * .6); s = mz(s, un * C('#16140f'), hue * .7); pon('tela', s, .88)
    raya = (np.sin(v[:, 2] * 150) > .1).astype(F) * .9; s = mz(un * C('#8e8a7c'), un * C('#2b3a55'), raya); s = mz(s, s * .55, med + .4); s = mz(s, un * C('#191512'), hue * .7); pon('tela2', s, .9)
    s = mz(un * C('#a67c1e'), un * C('#735414'), med + .4); s = mz(s, un * C('#e0bd57'), ari * .6); s = mz(s, un * C('#2e220d'), hue * .8); s = mz(s, un * C('#4a3a1c'), R(v * [1, 1, .4], 9, 4) * 2.6 + .05); pon('hule', s, .42 + .2 * med)
    pon('hueva', mz(mz(un * C('#ff9a2e'), un * C('#ffd27a'), ari), un * C('#8a2a0c'), hue * .9), .12); pon('correa', mz(un * C('#3a3024'), un * C('#15110c'), hue + med), .7); pon('metal', mz(un * C('#8d8a80'), un * C('#5a3218'), med + .5), .4, .9)
    s = mz(un * C('#1d2420'), un * C('#37423a'), ari * .8 + med * .3); s = mz(s, un * C('#4b4232'), np.clip(.16 - v[:, 2], 0, .16) * 5 + med * .4 - .2); pon('bota', s, .5 + .2 * med)
    # sangre y mugre: de la boca y del lomo hacia abajo; barro de rodillas para abajo
    bo = np.exp(-(((v - np.array([0, -.12, 1.42], F)) / np.array([.12, .10, .24], F)) ** 2).sum(1)) * 1.5
    ch = np.clip((R(v * [1, 1, .22], 26, 3) * 1.6 + .35) * bo * 1.6 + np.clip(R(v, 8, 4) * 3.0 - .75, 0, 1), 0, 1) * (1 - W['ojo'])
    col = mz(col, un * C('#3d0806'), ch * .88); rug = rug + (.30 - rug) * ch * .8
    ba = np.clip((.55 - v[:, 2]) * 1.2 + R(v, 8, 4) - .1, 0, 1) * .8 * (1 - W['ojo']); col = mz(col, un * C('#2c251a'), ba); rug = rug + (.85 - rug) * ba
    return v, n, np.clip(col, 0, 1), np.clip(rug, .05, 1), np.clip(met, 0, 1)

if __name__ == '__main__':
    tipo = sys.argv[1]; paso = float(sys.argv[2]) / 1000 if len(sys.argv) > 2 else .004
    E = monta(tipo); v, f, _ = E.malla(paso); print('vértices', len(v), 'caras', len(f), flush=True)
    v, n, col, rug, met = acaba(E, v, f); np.savez(OUT + tipo + '_alta.npz', v=v, f=f, col=col, rug=rug, met=met); print('listo')
