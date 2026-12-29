"""Utilería del puerto (todo modelado aquí). Se usa con: from utileria import *; usa(O)"""
import math, os
from piezas import *
def H(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
AZUL, VERDE, ROJO, AMAR, BLANCO, NEGRO, GRIS, NARANJA = H('#2f5f86'), H('#47705c'), H('#a8382c'), H('#d9a832'), H('#dfe0da'), H('#26282a'), H('#85888a'), H('#d9702a')
MAD = H('#c0a07a'); O = None; R = None
FU = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/fuentes/')
def usa(o):
    global O, R; O = o; R = o.rng
def bidon(x, z, t=AZUL, tumbado=False, y=0):
    p = [(0, .02), (.27, 0), (.29, .02), (.29, .28), (.305, .30), (.29, .32), (.29, .58), (.305, .60), (.29, .62), (.29, .86), (.30, .885), (.27, .885), (.265, .865), (0, .865)]
    if tumbado: a = R.uniform(0, 360); O.torno((x, y + .3, z), [(r, h - .44) for r, h in p], 'pintura', t, 14, Matrix.Rotation(math.radians(a), 4, 'Y') @ Matrix.Rotation(math.pi / 2, 4, 'X')); O.choca((x, y, z), (.6, .6, .6))
    else: O.torno((x, y, z), p, 'pintura', t, 14); O.choca((x, y, z), (.5, .88, .5))
def pale(x, z, y=0, g=0, col=False):
    M = lambda dx, dy, dz: (x + dx * math.cos(math.radians(g)) + dz * math.sin(math.radians(g)), y + dy, z - dx * math.sin(math.radians(g)) + dz * math.cos(math.radians(g)))
    for i in range(6): O.caja(M(0, .115, -.42 + i * .168), (1.2, .022, .12), 'madera', MAD, (0, g, 0))
    for dx in (-.54, 0, .54): O.caja(M(dx, .022, 0), (.1, .092, .96), 'madera', MAD, (0, g, 0)); 
    for dz in (-.42, 0, .42): O.caja(M(0, 0, dz), (1.2, .022, .1), 'madera', MAD, (0, g, 0))
    if col: O.choca((x, y, z), (1.2, .14, 1), (0, g, 0))
def cajon(x, z, s=.9, g=0, y=0, h=None, t=MAD):
    h = h or s; a = math.radians(g); O.caja((x, y, z), (s * .94, h * .97, s * .94), 'madera', tuple(k * .7 for k in t), (0, g, 0), col=False)
    for sx in (-1, 1):
        for sz in (-1, 1): dx, dz = sx * s * .455, sz * s * .455; O.caja((x + dx * math.cos(a) + dz * math.sin(a), y, z - dx * math.sin(a) + dz * math.cos(a)), (.09, h, .09), 'madera', t, (0, g, 0), .008, col=False)
    for yy in (0, h - .09):
        for k in range(4): b = a + k * math.pi / 2; O.caja((x + math.sin(b) * s * .475, y + yy, z + math.cos(b) * s * .475), (s * .84, .09, .05), 'madera', t, (0, g + k * 90, 0), .006, col=False)
    O.choca((x, y, z), (s, h, s), (0, g, 0))
def cuerda(c, r=.32, n=5, t=H('#b59a6a')):
    pts = []
    for i in range(n * 14): a = i / 14 * 2 * math.pi; k = i / (n * 14); pts.append((c[0] + math.cos(a) * r * (1 - .1 * (k > .5)), c[1] + .03 + .038 * (i // 14) + R.uniform(-.004, .004), c[2] + math.sin(a) * r * (1 - .1 * (k > .5))))
    O.tubo(pts, .022, 'cuerda', t, 5)
def boya(c, r=.25, t=NARANJA): O.torno(c, [(0, 0)] + [(math.sin(a) * r, r - math.cos(a) * r) for a in [math.pi * i / 8 for i in range(1, 8)]] + [(r * .22, 2 * r), (r * .22, 2.25 * r), (0, 2.25 * r)], 'plastico', t, 12)
def neumatico(c, giro=0): pts = [(c[0] + math.cos(a) * .28 * math.cos(giro), c[1] + math.sin(a) * .28, c[2] + math.cos(a) * .28 * math.sin(giro)) for a in [2 * math.pi * i / 14 for i in range(14)]]; O.tubo(pts, .11, 'goma', (1, 1, 1), 7, cerrado=True)
def norai(x, z): O.torno((x, 0, z), [(.26, 0), (.26, .05), (.15, .08), (.13, .3), (.24, .4), (.25, .47), (.16, .53), (0, .54)], 'oxido', H('#6b6560'), 14); O.choca((x, 0, z), (.4, .5, .4))
def viga(p0, p1, a=.2, t=VERDE, mat='pintura'):
    """perfil en H entre dos puntos"""
    a0, b0 = V(p0), V(p1); d = b0 - a0; L = d.length; z = d.normalized(); up = V((0, 1, 0)) if abs(z.y) < .9 else V((1, 0, 0)); x = up.cross(z).normalized(); y = z.cross(x); M = Matrix((x, y, z)).transposed().to_4x4(); M.translation = (a0 + b0) / 2
    for c, s in (((0, a / 2, 0), (a, .02, L)), ((0, -a / 2, 0), (a, .02, L)), ((0, 0, 0), (.015, a, L))):
        q = [(c[0] + i * s[0] / 2, c[1] + j * s[1] / 2, c[2] + k * s[2] / 2) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]; O.caras(q, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], mat, t, M)
CAJ = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
def contenedor(x, y, z, t, g=0, L=12.19, abierto=False, marca=None, choca=True, detalle=True):
    """contenedor con chapa plegada de verdad (g=0: largo en x). abierto: se puede cruzar por dentro"""
    W, Hh = 2.44, 2.59; M = Matrix.Translation(V((x, y, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y'); osc = tuple(k * .8 for k in t); P = lambda a, b, c: tuple(M @ V((a, b, c)))
    def cj(c, s, mat='pintura', ti=t, bis=.012): O.caja(P(*c), s, mat, ti, (0, g, 0), bis, col=False)
    paso = .278; n = int((L - .3) / paso); u0 = -n * paso / 2; pr = []
    for i in range(n): a = u0 + i * paso; pr += [(a, 0), (a + .072, 0), (a + .14, .036), (a + .21, .036)]
    pr += [(u0 + n * paso, 0)]
    for s in (-1, 1):   # costados plegados
        vs = [(a, h, s * (W / 2 - .045 + d * 1.0 - .0)) for h in (.15, Hh - .11) for a, d in pr]; m = len(pr); fs = [((i, i + 1, m + i + 1, m + i) if s > 0 else (i + 1, i, m + i, m + i + 1)) for i in range(m - 1)]; O.caras(vs, fs, 'pintura', t, M, False)
        if abierto: O.caras([(a, h, q - s * .012) for a, h, q in vs], [f[::-1] for f in fs], 'pintura', tuple(k * .7 for k in t), M, False)
        for h, k in ((0, .16), (Hh - .12, .12)): cj((0, h, s * (W / 2 - .04)), (L, k, .08), ti=osc)
    cj((0, Hh - .03, 0), (L - .1, .03, W - .06), ti=osc, bis=0)
    if abierto: cj((0, .02, 0), (L - .06, .13, W - .1), 'tablas', (.8, .75, .7), 0); O.caras([(a, Hh - .07, c) for a in (-L / 2, L / 2) for c in (-1.18, 1.18)], [(0, 2, 3, 1)], 'pintura', osc, M)
    for a in (-1, 1):
        for s in (-1, 1):
            cj((a * (L / 2 - .08), 0, s * (W / 2 - .08)), (.17, Hh, .17), ti=osc)
            for h in (0, Hh - .118): cj((a * (L / 2 - .086), h, s * (W / 2 - .079)), (.186, .12, .17), 'oxido', GRIS, .01)
        cj((a * (L / 2 - .06), Hh - .16, 0), (.13, .16, W - .1), ti=osc); cj((a * (L / 2 - .06), 0, 0), (.13, .15, W - .1), ti=osc)
    if not abierto:   # fondo plegado y puertas con sus cierres
        for i in range(8): cj((-L / 2 + .05, .15, -1.02 + i * .29), (.05, 2.3, .16), bis=.01)
        cj((-L / 2 + .09, .15, 0), (.03, 2.3, W - .2), ti=osc, bis=0)
        for s in (-1, 1):
            cj((L / 2 - .07, .16, s * .565), (.06, 2.27, 1.10)); [cj((L / 2 - .045, h, s * .565), (.03, .50, .98), ti=osc) for h in (.25, .98, 1.72)] if detalle else None
            for d in (.26, .78):
                q = s * d; O.tubo([P(L / 2 + .012, .1, q), P(L / 2 + .012, 2.5, q)], .017, 'oxido', GRIS, 6)
                if detalle: [cj((L / 2 + .005, h, q), (.05, .05, .09), 'oxido', GRIS, 0) for h in (.35, 1.2, 2.2)]; O.tubo([P(L / 2 + .035, 1.05, q), P(L / 2 + .045, 1.02, q + s * .22)], .012, 'oxido', GRIS, 5)
    else:   # puertas abiertas de par en par contra el costado
        for s in (-1, 1):
            for a in (-1, 1): cj((a * (L / 2 + .02 - .60), .16, s * (W / 2 + .045)), (1.10, 2.27, .05)); [O.tubo([P(a * (L / 2 - .60 + d), .1, s * (W / 2 + .09)), P(a * (L / 2 - .60 + d), 2.5, s * (W / 2 + .09))], .017, 'oxido', GRIS, 5) for d in (-.3, .22)]
    if marca:
        for s, gg in ((1, 0), (-1, 180)): O.texto(marca, P(-L * .06 * s, Hh * .56, s * (W / 2 + .004)), .92 if L > 8 else .60, 'plastico', BLANCO if sum(t) < 1.6 else NEGRO, g + gg, .004, FU + 'BlackOpsOne.ttf')
    if detalle and not abierto:   # matrícula
        O.texto('PRLU %d %d' % (R.randint(200000, 899999), R.randint(0, 9)), P(L / 2 - 1.3, Hh - .42, W / 2 + .004), .12, 'plastico', BLANCO if sum(t) < 1.6 else NEGRO, g, .003, FU + 'BlackOpsOne.ttf')
    if not choca: return
    if abierto:
        for s in (-1, 1): O.choca(P(0, 0, s * (W / 2 - .03)), (L, Hh, .16), (0, g, 0))
        O.choca(P(0, Hh - .08, 0), (L, .1, W), (0, g, 0)); O.choca(P(0, 0, 0), (L, .15, W), (0, g, 0))
        for a in (-1, 1): O.choca(P(a * (L / 2 + .24), -.075, 0), (.7, .08, W - .3), (0, g, -a * 17)); cj((a * (L / 2 + .26), .0, 0), (.56, .03, 1.9), 'oxido', GRIS)
    else: O.choca((x, y, z), (L, Hh, W), (0, g, 0))
def cil_h(p0, p1, r, mat, t, n=12): O.tubo([p0, p1], r, mat, t, n)
def torre_luz(x, z, g, h=12.5, color=(1, .70, .38), w=5200, mat='luz_calida', viva=True):
    """poste con plataforma y seis proyectores"""
    a = math.radians(g); d = V((math.sin(a), 0, math.cos(a))); la = V((d.z, 0, -d.x)); O.caja((x, 0, z), (1.0, .75, 1.0), 'hormigon', (.8, .8, .78), (0, g, 0), .04); O.torno((x, .75, z), [(.24, 0), (.24, .03), (.17, .05), (.155, 3), (.10, h - .75)], 'oxido', H('#a9adae'), 12); O.caja(tuple(V((x, .95, z)) + d * .17), (.24, .5, .06), 'pintura', GRIS, (0, g, 0), .01, col=False)
    O.caja((x, h - .5, z), (2.6, .07, .9), 'oxido', GRIS, (0, g, 0), .01, col=False)
    for q in (h - .05, h + .45): O.tubo([tuple(V((x, q, z)) + la * 1.3 - d * .45), tuple(V((x, q, z)) + la * 1.3 + d * .45), tuple(V((x, q, z)) - la * 1.3 + d * .45), tuple(V((x, q, z)) - la * 1.3 - d * .45)], .018, 'oxido', GRIS, 5)
    for f in range(2):
        for i in (-1, 0, 1):
            c = V((x, h - .3 + f * .55, z)) + la * i * .8 + d * .55; O.caja(tuple(c), (.52, .40, .20), 'pintura', NEGRO, (24, g, 0), .03, col=False); O.caja(tuple(c + d * .10 + V((0, .0, 0))), (.44, .32, .03), mat, (1, 1, 1), (24, g, 0), col=False); O.tubo([tuple(c + V((0, .2, 0)) - d * .55), tuple(c + V((0, .2, 0)))], .03, 'oxido', GRIS, 6)
    for i in (-1, 0, 1): b = V((x, h - .52, z)) + la * i * .8; O.tubo([tuple(b), tuple(b + V((0, 1.0, 0)))], .03, 'oxido', GRIS, 6)
    q = V((x, h + .1, z)) + d * .8; O.luz(tuple(q), color, w, 'SPOT', .5, (24, 2.4) if viva else None, tuple(d * .62 + V((0, -1, 0))), 138)
    O.halo = getattr(O, 'halo', []); O.halo.append((tuple(q), color, 1.0))
def aplique(x, y, z, g, color=(1, .74, .45), w=130, mat='luz_calida'):
    """tortuga de pared con rejilla y visera"""
    a = math.radians(g); d = V((math.sin(a), 0, math.cos(a))); p = V((x, y, z)); O.caja(tuple(p + d * .05), (.34, .30, .10), 'pintura', NEGRO, (0, g, 0), .03, col=False); O.caja(tuple(p + d * .12 + V((0, .03, 0))), (.24, .20, .10), mat, (1, 1, 1), (0, g, 0), .04, col=False); O.caja(tuple(p + d * .16 + V((0, .27, 0))), (.38, .03, .30), 'pintura', NEGRO, (14, g, 0), .01, col=False)
    for i in (-.07, 0, .07): O.caja(tuple(p + d * .175 + V((d.z * i, .02, -d.x * i))), (.012, .22, .012), 'oxido', GRIS, (0, g, 0), col=False)
    O.luz(tuple(p + d * .34 + V((0, .05, 0))), color, w, 'SPOT', .1, (8, 1.5), tuple(d * .55 + V((0, -1, 0))), 160); O.halo = getattr(O, 'halo', []); O.halo.append((tuple(p + d * .25 + V((0, .12, 0))), color, .35))
def jersey(x, z, g=0, L=3.0):
    M = Matrix.Translation(V((x, 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y'); pr = [(-.30, 0), (-.30, .08), (-.16, .33), (-.08, .92), (.08, .92), (.16, .33), (.30, .08), (.30, 0)]; n = len(pr); vs = [(s * L / 2, h, w) for s in (-1, 1) for w, h in pr]
    O.caras(vs, [(i + 1, i, n + i, n + i + 1) for i in range(n - 1)], 'hormigon', (.92, .92, .9), M); O.caras(vs, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]], 'hormigon', (.92, .92, .9), M)
    for s in (-1, 1): O.caras([(a, h, s * (.166 - (h - .33) * .136 + .003)) for a in (-L / 2 + .12, L / 2 - .12) for h in (.52, .72)], [(0, 2, 3, 1) if s > 0 else (1, 3, 2, 0)], 'pintura', NARANJA, M)
    O.choca((x, 0, z), (L, .92, .42), (0, g, 0))
def cono(x, z, tumb=False, g=0):
    M = Matrix.Rotation(math.radians(g), 4, 'Y') @ (Matrix.Rotation(math.radians(82), 4, 'X') if tumb else Matrix()); y = .17 if tumb else 0
    O.torno((x, y, z), [(.15, .03), (.105, .22)], 'plastico', NARANJA, 12, M); O.torno((x, y, z), [(.105, .22), (.075, .36)], 'plastico', BLANCO, 12, M); O.torno((x, y, z), [(.075, .36), (.03, .58), (0, .585)], 'plastico', NARANJA, 12, M); O.torno((x, y, z), [(.24, 0), (.24, .03), (.15, .03)], 'goma', (1, 1, 1), 4, M)
def bobina(x, z, g=0, r=.75, w=.8):
    """carrete de cable, de pie"""
    M = Matrix.Translation(V((x, r, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Rotation(math.pi / 2, 4, 'Z')
    for s in (-1, 1): O.torno((0, 0, 0), [(0, s * w / 2 - .035), (r, s * w / 2 - .035), (r, s * w / 2 + .035), (0, s * w / 2 + .035)], 'madera', MAD, 24, M)
    for i in range(int((w - .1) / .075)): h = -w / 2 + .085 + i * .075; O.torno((0, 0, 0), [(r * .66, h - .037), (r * .7, h - .02), (r * .71, h), (r * .7, h + .02), (r * .66, h + .037)], 'goma', (1.6, 1.6, 1.7), 20, M)
    O.choca((x, 0, z), (w, r * 1.85, r * 1.75), (0, g, 0))
def boquete(x, z, r=.50, y=0, mat='asfalto', zona=None):
    """hueco discreto: tierra removida que asoma, cuatro losas partidas y cascotes. Por aquí salen"""
    n = 22; an = [2 * math.pi * i / n for i in range(n)]; irr = [1 + .30 * noise.noise(V((math.cos(a) * 1.9 + x, math.sin(a) * 1.9 + z, 3))) for a in an]
    pr = [(x + math.cos(a) * r * f * q, y + h, z + math.sin(a) * r * f * q) for f, h in ((1.35, .003), (1.0, .040), (.62, .034), (.02, .012)) for a, q in zip(an, irr)]
    O.caras(pr, [((k + 1) * n + i, k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n)[::-1] for k in range(3) for i in range(n)], 'tierra', (.40, .35, .30), None, True, mundo=True)
    for i in range(7): a = 2 * math.pi * i / 7 + R.uniform(-.3, .3); q = r * R.uniform(1.0, 1.25); s = R.uniform(.18, .34); O.caja((x + math.cos(a) * q, y - .035, z + math.sin(a) * q), (s, .07, s * R.uniform(.6, .9)), mat, (.95, .95, .95), (R.uniform(5, 16), 90 - math.degrees(a) + R.uniform(-25, 25), R.uniform(-6, 6)), .01, col=False)
    for i in range(14): a = R.uniform(0, 6.28); q = r * R.uniform(.3, 2.0); s = R.uniform(.03, .08); O.caja((x + math.cos(a) * q, y - .004, z + math.sin(a) * q), (s, s * .7, s * R.uniform(.6, 1)), mat if i % 3 else 'tierra', (.9, .88, .85) if i % 3 else (.5, .42, .36), (R.uniform(-20, 20), R.uniform(0, 360), R.uniform(-20, 20)), .006, col=False)
    O.bocas = getattr(O, 'bocas', []); O.bocas.append((x, y, z, zona) if zona else (x, y, z))
def cable(a, b, cae, r=.02, n=12, mat='goma', t=(1, 1, 1)): a, b = V(a), V(b); O.tubo([a.lerp(b, i / n) - V((0, cae * math.sin(math.pi * i / n), 0)) for i in range(n + 1)], r, mat, t, 5)
def valla(x0, z0, x1, z1, h=2.6, puerta=None):
    """malla metálica con postes y alambre de espino"""
    a, b = V((x0, 0, z0)), V((x1, 0, z1)); L = (b - a).length; d = (b - a) / L; n = max(1, round(L / 2.5)); la = V((d.z, 0, -d.x))
    for i in range(n + 1): p = a.lerp(b, i / n); O.tubo([p, p + V((0, h, 0)), p + V((0, h + .35, 0)) + la * .3], .032, 'oxido', GRIS, 7)
    for q in (.12, h): O.tubo([a + V((0, q, 0)), b + V((0, q, 0))], .02, 'oxido', GRIS, 5)
    vs = [tuple(a + V((0, .12, 0))), tuple(b + V((0, .12, 0))), tuple(b + V((0, h, 0))), tuple(a + V((0, h, 0)))]; e = 1.6; O.caras(vs, [(0, 1, 2, 3)], 'red', (.75, .78, .8), None, False, [[(0, 0), (L * e, 0), (L * e, (h - .12) * e), (0, (h - .12) * e)]])
    for k in range(3): O.tubo([a + V((0, h + .12 + k * .11, 0)) + la * (.1 + k * .09), b + V((0, h + .12 + k * .11, 0)) + la * (.1 + k * .09)], .006, 'oxido', GRIS, 3)
    c = (a + b) / 2; O.choca((c.x, 0, c.z), (abs(b.x - a.x) + .12, 6, abs(b.z - a.z) + .12))
def carretilla(x, z, g, t=AMAR):
    """carretilla elevadora"""
    M = Matrix.Translation(V((x, 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y'); P = lambda a, b, c: tuple(M @ V((a, b, c)))
    def cj(c, s, mat='pintura', ti=t, gi=(0, 0), bis=.03): O.caja(P(*c), s, mat, ti, (gi[0], g, gi[1]), bis, col=False)
    cj((0, .22, -.25), (1.05, .42, 1.75), bis=.05); cj((0, .28, -1.12), (1.08, .82, .42), 'pintura', NEGRO, bis=.09); cj((0, .64, -.72), (.92, .42, .72), bis=.07); cj((0, 1.06, -.66), (.52, .10, .48), 'goma', (1.5, 1.5, 1.5), bis=.04); cj((0, 1.10, -.93), (.50, .50, .10), 'goma', (1.5, 1.5, 1.5), (-10, 0), .04); cj((0, .64, .50), (.95, .40, .26), bis=.05); cj((0, .22, .68), (.72, .34, .24), 'pintura', NEGRO, bis=.02); [O.tubo([P(s * .30, .80, .60), P(s * .30, 1.0, .80)], .03, 'oxido', GRIS, 7) for s in (-1, 1)]
    for s in (-1, 1):
        O.tubo([P(s * .46, .95, .56), P(s * .46, 2.08, .12), P(s * .46, 2.12, -.85), P(s * .46, 1.0, -1.12)], .034, 'pintura', NEGRO, 7); cj((s * .30, .06, .84), (.09, 2.15, .13), 'oxido', H('#6b6c6e'), bis=.008); cj((s * .22, .05, 1.45), (.12, .045, 1.15), 'oxido', H('#9a9c9e'), bis=.01); cj((s * .22, .05, .94), (.12, .52, .05), 'oxido', H('#9a9c9e'), bis=.01)
        for zz, r in ((.45, .33), (-.95, .26)): O.torno(P(s * .50, r, zz), [(0, -.12), (r * .5, -.12), (r * .55, -.09), (r * .92, -.11), (r, -.07), (r, .07), (r * .92, .11), (r * .55, .09), (r * .5, .06), (0, .06)], 'goma', (1.3, 1.3, 1.3), 18, Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Rotation(-s * math.pi / 2, 4, 'Z')); O.torno(P(s * .50, r, zz), [(0, .10), (r * .45, .10), (r * .5, .05)], 'pintura', BLANCO, 12, Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Rotation(-s * math.pi / 2, 4, 'Z'))
    for i in range(5): O.tubo([P(-.46, 2.12, -.8 + i * .22), P(.46, 2.12, -.8 + i * .22)], .015, 'pintura', NEGRO, 5)
    for h in (.35, 1.2, 2.12): cj((0, h, .86), (.66, .08, .07), 'oxido', H('#6b6c6e'), bis=.005)
    O.tubo([P(0, .98, .42), P(0, 1.28, .18)], .025, 'pintura', NEGRO, 6); pts = [P(math.cos(a) * .17, 1.30 + math.sin(a) * .07, .16 + math.sin(a) * .15) for a in [2 * math.pi * i / 14 for i in range(14)]]; O.tubo(pts, .015, 'goma', (1, 1, 1), 5, cerrado=True); [O.tubo([pts[k], P(0, 1.285, .165)], .010, 'pintura', NEGRO, 5) for k in (0, 5, 9)]
    O.tubo([P(0, 2.12, -.8), P(0, 2.12, -.58)], .035, 'pintura', NEGRO, 6); O.torno(P(0, 2.12, -.7), [(.06, 0), (.06, .10), (0, .13)], 'led', (1, 1, 1), 10); O.choca(P(0, 0, -.25), (1.1, 2.1, 2.1), (0, g, 0)); O.choca(P(0, 0, 1.4), (.6, .15, 1.1), (0, g, 0))
