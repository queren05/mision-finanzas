# Vestido del pabellón de celdas. Lo ejecuta prision.py dentro de la zona Cg (usa sus mismas funciones). Lámparas principales: clave=(alcance, bruma)
LUNA, SODIO, BOMB, HOSP = (.56, .74, 1), (1, .66, .34), (1, .76, .48), (.74, 1, .84); ACERO = H('#8a8f8d')
def pano(fn, nu, nv, mat, tinte, gordo=.004, franja=None):
    """tela de dos caras; fn(u, v) -> punto; franja(i, j) -> otro tinte"""
    P = [[V(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]; Nn = [[None] * (nv + 1) for _ in range(nu + 1)]
    for i in range(nu + 1):
        for j in range(nv + 1): a = P[min(i + 1, nu)][j] - P[max(i - 1, 0)][j]; b = P[i][min(j + 1, nv)] - P[i][max(j - 1, 0)]; Nn[i][j] = a.cross(b).normalized()
    for lado in (1, -1):
        vs = [tuple(P[i][j] + Nn[i][j] * gordo * .5 * lado) for i in range(nu + 1) for j in range(nv + 1)]; g = {}
        for i in range(nu):
            for j in range(nv): k = i * (nv + 1) + j; f = (k, k + nv + 1, k + nv + 2, k + 1); g.setdefault(franja(i, j) if franja else tinte, []).append(((i, j), f if lado > 0 else f[::-1]))
        an = (P[nu][0] - P[0][0]).length / .8; al = sum((P[0][j + 1] - P[0][j]).length for j in range(nv)) / .8
        for t, q in g.items(): O.caras(vs, [f for _, f in q], mat, t, None, True, [[((k // (nv + 1)) / nu * an, (k % (nv + 1)) / nv * al) for k in f] for _, f in q])
def sabana(s, z, w, d1, d2, t):
    """sábana colgada de la barandilla de arriba"""
    x0 = s * 4.05; f0 = R.uniform(0, 6); ks = R.uniform(7, 11)
    def fn(u, v):
        L = d1 + d2; q = v * L; zz = z + (u - .5) * w * (1 - .10 * abs(v * 2 - 1)); cae = abs(q - d1); on = min(1, cae / .35); o = on * (.035 * math.sin(u * ks + f0) + .018 * math.sin(u * ks * 2.3 + f0 * 2 + v * 3)); lado = -1 if q < d1 else 1; x = x0 - s * lado * (.028 * min(1, cae / .03) + .012 + max(0, o + .03) * on); pico = .07 * math.sin(u * 3.1 + f0) * (cae / max(d1, d2)); return (x, 4.378 - cae - pico * (cae > .05), zz)
    pano(fn, 26, 30, 'tela', t)
def colchon(x, y, z, g, t, rx=0):
    M = Matrix.Translation(V((x, y, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'Z'); f0 = R.uniform(0, 6); L, A_, G_ = 1.86, .76, .13; osc = tuple(k * v_ for k, v_ in zip(t, (.80, .85, .92)))
    def P(a, b, c): bx = 1 - .045 * abs(c); hun = .030 * math.exp(-((a - .25) / .4) ** 2 - (b / .28) ** 2) + .010 * math.sin(a * 9 + f0) * math.cos(b * 8); bot = .010 * (abs(math.sin(a * 10.2)) * abs(math.sin(b * 12.4))); al = .028 * math.sin(a * 2.1 + f0) * max(0, abs(a) - .4); return tuple(M @ V((a * bx, .012 + (c + 1) / 2 * G_ - (hun - bot) * (c > 0) + al * (1 if a > 0 else .3), b * bx)))
    nu, nv = 32, 14; ar = lambda c: [P((i / nu - .5) * L, (j / nv - .5) * A_, c) for i in range(nu + 1) for j in range(nv + 1)]; W = nv + 1
    for c in (1, -1):
        vs = ar(c)
        for k in (0, 1): q = [(i * W + j, i * W + j + 1, (i + 1) * W + j + 1, (i + 1) * W + j) for i in range(nu) for j in range(nv) if (j % 3 == 1) == bool(k)]; O.caras(vs, q if c > 0 else [f[::-1] for f in q], 'tela', osc if k else t, None, True, [[(a // W / nu * 2.3, a % W / nv * .95) for a in f] for f in (q if c > 0 else [f[::-1] for f in q])])
    borde = [(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] + [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)]; n = len(borde); vs = []; pr = ((-1, 0), (-.8, .012), (0, .020), (.8, .012), (1, 0))
    for c, o in pr:
        for i, j in borde: a, b = (i / nu - .5) * L, (j / nv - .5) * A_; vs.append(P(a + o * (1 if i == nu else -1 if i == 0 else 0), b + o * (1 if j == nv else -1 if j == 0 else 0), c))
    q = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(pr) - 1) for i in range(n)]; O.caras(vs, [f[::-1] for f in q], 'tela', tuple(k * .86 for k in t), None, True, [[((a % n) * .07, a // n * .04) for a in f[::-1]] for f in q])
def campana(x, y, z, on=True, w=900, c=SODIO, r=.27, incl=0):
    M = Matrix.Rotation(math.radians(incl), 4, 'Z'); pf = [(r, 0), (r * 1.02, .012), (r * .96, .05), (r * .72, .135), (r * .36, .19), (.055, .215), (.05, .30), (.03, .31), (0, .312)]
    O.torno((x, y, z), pf, 'pintura', H('#39493f'), 28, M); O.torno((x, y, z), [(q * .955, h - .006) for q, h in pf[5:0:-1]] + [(r, 0)], 'plastico', (.86, .85, .78), 28, M @ Matrix.Diagonal((1, 1, 1, 1)))
    O.torno((x, y, z), [(0, .035), (.030, .045), (.042, .075), (.036, .11), (.020, .15), (.018, .19)], 'luz_calida' if on else 'plastico', (1, 1, 1) if on else (.5, .48, .42), 14, M); cable((x, y + .30, z), (x + .02, AL + .02, z), 0, .011, 3); O.cil((x, AL - .03, z), .06, .04, 'pintura', NEGRO, 10)
    if on: O.luz((x, y + .015, z), c, w, 'SPOT', .035, (11, 1.0), (0, -1, 0), 142, clave=(13, 1.0)); O.halo.append(((x, y, z), c, .5))
def farol(s, y, zc, w, c, d=(1, -.40, .06), ang=104, alc=15, br=1.0):
    """lámpara de rejilla al fondo de la celda: saca los barrotes al suelo de la galería"""
    x = s * 8.80; O.caja((x + s * .10, y + 2.36, zc), (.10, .20, .30), 'pintura', H('#39493f'), bisel=.012, col=False); O.torno((x + s * .06, y + 2.46, zc), [(.085, 0), (.080, .05), (.055, .085), (0, .10)], 'luz_calida' if c[2] < .6 else 'luz_fria', (1, 1, 1), 16, Matrix.Rotation(math.radians(90 * s), 4, 'Z'))
    for a in (-.05, 0, .05): O.tubo([(x + s * .06, y + 2.46 - .10, zc + a), (x - s * .06, y + 2.46 - .07, zc + a), (x - s * .06, y + 2.46 + .07, zc + a), (x + s * .06, y + 2.46 + .10, zc + a)], .005, 'oxido', GRIS, 5)
    O.luz((x - s * .12, y + 2.46, zc), c, w, 'SPOT', .02, (6, .8), (-s * d[0], d[1], d[2]), ang, clave=(alc, br)); O.halo.append(((x - s * .08, y + 2.46, zc), c, .4))
def mancha(x, z, r, t, y=.0025, est=1.0, g=0):
    n = 40; a_ = math.radians(g); p = [(x, y, z)]
    for q in (.7, 1.0):
        for i in range(n): a = 2 * math.pi * i / n; k = r * q * (1 + .34 * noise.noise(V((math.cos(a) * 1.7 + x, math.sin(a) * 1.7 + z, 1))) + .16 * noise.noise(V((math.cos(a) * 5 + x, math.sin(a) * 5, 4)))); u, w = math.cos(a) * k * est, math.sin(a) * k; p.append((x + u * math.cos(a_) - w * math.sin(a_), y if q < 1 else .0008, z + u * math.sin(a_) + w * math.cos(a_)))
    O.caras(p, [(0, 1 + (i + 1) % n, 1 + i) for i in range(n)] + [(1 + i, 1 + (i + 1) % n, 1 + n + (i + 1) % n, 1 + n + i) for i in range(n)], 'plastico', t, None, True, mundo=True)
def piedra(x, y, z, s, mat='hormigon', t=SUC):
    """cascote irregular con caras partidas"""
    n, sem = 9, R.uniform(0, 99); M = Matrix.Rotation(R.uniform(0, 6.28), 4, 'Y') @ Matrix.Rotation(R.uniform(-.4, .4), 4, 'X'); vs = []; al, an = R.uniform(.45, .75), R.uniform(.7, 1)
    for k, (h, r) in enumerate(((-.5, .55), (-.32, .95), (.12, 1.0), (.42, .72), (.5, .30))):
        for i in range(n): a = 2 * math.pi * i / n + k * .35; q = r * (1 + .55 * noise.noise(V((math.cos(a) * 1.3, h * 2, math.sin(a) * 1.3 + sem)))); vs.append(tuple(V((x, y + s * al * .40, z)) + M @ V((math.cos(a) * q * s * .6, h * s * al * (1 + .3 * noise.noise(V((a, sem, 1)))), math.sin(a) * q * s * .6 * an))))
    fs = [f for k in range(4) for i in range(n) for f in ((k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n), (k * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n))] + [tuple(4 * n + n - 1 - i for i in range(n))]
    O.caras(vs, fs, mat, t)
def cascotes(x, z, n=12, r=.7, y=0, mat='hormigon'):
    for i in range(n * 3): a = R.uniform(0, 6.28); q = r * R.random() ** .7 * (1 if i < n else 1.5); piedra(x + math.cos(a) * q, y, z + math.sin(a) * q, R.uniform(.09, .26) if i < n else R.uniform(.02, .07), mat if i % 4 else 'ladrillo', SUC if i % 4 else (.8, .62, .55))
# --- luz
campana(0, 5.15, -3.6, True, 820); campana(0, 5.15, -18.6, False, incl=9); campana(0, 5.15, -31.0, True, 760)
O.luz((3.6, 19.5, -10.2), LUNA, 26000, 'SPOT', .10, (13, 1.5), (-3.9, -19.5, -3.9), 21, clave=(30, 9.0))
farol(-1, 0, -5.95, 900, BOMB, (1, -.42, .10)); farol(-1, 0, -11.35, 1100, BOMB, (1, -.40, .22)); farol(1, 0, -24.85, 900, HOSP, (1, -.40, .16)); farol(1, 3.3, -11.35, 700, BOMB, (1, -.10, -.12), 96)
# --- lucernario roto encima del charco
for i in range(9): x, z = R.uniform(-1.6, .9), R.uniform(-16.2, -11.6); a = R.uniform(0, 6.28); s = R.uniform(.05, .17); q = [(x + math.cos(a + k) * s * R.uniform(.5, 1), .006 + R.uniform(0, .012), z + math.sin(a + k) * s * R.uniform(.5, 1)) for k in (0, 2, 4.2)]; O.caras(q, [(0, 2, 1), (0, 1, 2)], 'cristal')
O.tubo([(-1.86, AL + .10, -13.2), (-1.5, AL - .5, -13.35), (-.95, AL - 1.25, -13.3)], .035, 'pintura', VERP, 5); cascotes(-1.1, -14.7, 26, 1.3); cascotes(1.4, -13.0, 10, .6)
# --- instalaciones bajo la galería alta: viguetas, tubos, bandeja de cables
for s in (-1, 1):
    for i in range(28): O.caja((s * 4.85, 2.95, .75 - i * 1.38), (1.50, .15, .07), 'pintura', VERP, bisel=.004, col=False)
    for x, r, t in ((4.50, .062, OX), (4.68, .040, ACERO), (4.80, .028, H('#a0604a'))):
        L = [(s * x, 2.95 - r - .02, 1.6), (s * x, 2.95 - r - .02, -37.7)]; O.tubo(L, r, 'oxido', t, 12)
        for k in range(11): z = .1 - k * 3.2 - x; O.tubo([(s * x, 2.95 - r - .02, z), (s * x, 2.95 - r - .02, z - .05)], r * 1.32, 'oxido', t, 12)
    for k in (-7.35, -23.55): O.tubo([(s * 4.50, 2.86, k), (s * 4.50, .12, k), (s * 4.50, .06, k - .06), (s * 5.45, .06, k - .06)], .055, 'oxido', OX, 12); O.torno((s * 4.50 - s * .055, 1.15, k), [(.0, .10), (.075, .10), (.085, .09), (.085, .075), (.02, .07), (.02, .0)], 'pintura', H('#8c2f22'), 14, Matrix.Rotation(math.radians(90 * s), 4, 'Z')); O.choca((s * 4.5, 0, k), (.16, 2.8, .16))
    for i in range(27): O.caja((s * 5.60, 6.44, .4 - i * 1.4), (.14, .10, .10), 'pintura', NEGRO, bisel=.01, col=False)
    O.tubo([(s * 5.46, 6.55, 1.6), (s * 5.46, 6.55, -37.7)], .03, 'oxido', OX, 8); O.tubo([(s * 5.46, 6.68, 1.6), (s * 5.46, 6.68, -37.7)], .045, 'oxido', ACERO, 10)
# --- sábanas, cables caídos y cadenas
for s, z, w, a, b, t in ((-1, -7.3, 1.6, 1.55, .7, (.80, .78, .72)), (1, -4.4, 1.4, 1.2, .8, (.74, .70, .60)), (-1, -13.6, 1.5, 1.9, .5, (.70, .73, .74)), (1, -13.4, 1.7, 1.75, .6, (.62, .68, .70)), (-1, -17.2, 1.3, .9, .8, (.78, .74, .62)), (-1, -19.0, 1.6, 1.9, .5, (.80, .79, .75)), (1, -20.6, 1.3, 1.1, .7, (.60, .56, .48)), (1, -30.2, 1.6, 1.6, .7, (.78, .76, .70)), (-1, -34.2, 1.4, 1.2, .8, (.58, .64, .66))): sabana(s, z, w, a, b, t)
for x, z, y, dx in ((-1.84, -15.8, 4.4, .5), (1.75, -11.4, 5.2, -.3), (-1.8, -9.0, 5.9, .2), (1.8, -23.4, 4.9, -.6), (-1.84, -28.6, 5.6, .4)): O.tubo([(x + dx * (k / 10) ** 2 + .05 * math.sin(k * .9), AL + .05 - (AL - y) * k / 10, z + .06 * math.cos(k * .7)) for k in range(11)], .013, 'goma', (1, 1, 1), 6)
cable((-4.0, 7.9, -16.5), (4.0, 7.7, -20.2), 1.3, .016, 18); cable((-4.05, 8.1, -8), (4.05, 7.9, -6.6), .8, .014, 16)
# --- canal de desagüe con rejilla por el centro
O.caja((0, -.012, -18), (.30, .014, 38.8), 'plastico', (.05, .05, .05), col=False)
for a in (-.15, .15): O.caja((a, -.01, -18), (.022, .017, 38.8), 'oxido', GRIS, col=False)
for i in range(430): O.caja((0, -.006, 1.2 - i * .09), (.28, .012, .032), 'oxido', GRIS, col=False)
# --- trastos: litera volcada, taquilla, carro de la colada, cubos
def litera_rota(x, z, g):
    M = Matrix.Translation(V((x, 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Translation(V((0, .42, 0))) @ Matrix.Rotation(math.radians(84), 4, 'X') @ Matrix.Translation(V((0, -.42, 0))); P = lambda *q: tuple(M @ V(q)); t = VERP
    for a in (-.96, .96):
        for b in (-.40, .40): O.tubo([P(a, -.02, b), P(a, 1.1, b)], .022, 'pintura', t, 8)
        for h in (.35, .80, 1.08): O.tubo([P(a, h, -.40), P(a, h, .40)], .016, 'pintura', t, 8)
    for b in (-.40, .40): O.tubo([P(-.96, .40, b), P(.96, .40, b)], .022, 'pintura', t, 8)
    for i in range(13): a = -.88 + i * .147; O.tubo([P(a, .40, -.40), P(a, .385 - .02 * (i % 3), 0), P(a, .40, .40)], .005, 'oxido', GRIS, 4)
    for i in range(5): b = -.32 + i * .16; O.tubo([P(-.96, .395, b), P(0, .37, b), P(.96, .395, b)], .005, 'oxido', GRIS, 4)
    O.choca((x, 0, z), (2.0, .9, 1.0), (0, g, 0))
litera_rota(2.55, -14.9, 28); colchon(1.0, .0, -17.0, 74, (.66, .62, .50))
def taquilla(x, z, g, y=0):
    M = Matrix.Rotation(math.radians(g), 4, 'Y'); P = lambda a, b, c: tuple(V((x, y, z)) + M @ V((a, b, c))); t = H('#6d7f86')
    O.caja(P(0, 0, 0), (1.80, .42, .40), 'pintura', t, (0, g, 0), .008, col=False)
    for a in (-.44, .44): O.caja(P(a, .42, 0), (.84, .012, .37), 'pintura', tuple(k * 1.08 for k in t), (0, g, 0), .004, col=False); O.caja(P(a + .30, .432, .1), (.10, .02, .03), 'oxido', GRIS, (0, g, 0), .004, col=False)
    for a in (-.75, -.70, -.65, .13, .18, .23):  O.caja(P(a, .4322, 0), (.014, .004, .20), 'plastico', (.04, .04, .04), (0, g, 0), col=False)
    O.choca((x, 0, z), (1.8, .43, .42), (0, g, 0))
taquilla(-2.75, -12.7, 68); taquilla(3.1, -34.6, 15)
def carro(x, z, g):
    M = Matrix.Translation(V((x, 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y'); P = lambda *q: tuple(M @ V(q)); K = [(-.45, -.30), (.45, -.30), (.45, .30), (-.45, .30)]
    for h, e in ((.20, .92), (.92, 1.0)): O.tubo([P(a * e, h, b * e) for a, b in K], .016, 'oxido', GRIS, 8, cerrado=True)
    for a, b in K: O.tubo([P(a * .92, .10, b * .92), P(a, .92, b)], .014, 'oxido', GRIS, 8); O.tubo([P(a * .92 - .02, .055, b * .92), P(a * .92 + .02, .055, b * .92)], .055, 'goma', (1, 1, 1), 12)
    for (a, b), (c, d) in zip(K, K[1:] + K[:1]): pano(lambda u, v: P((a + (c - a) * u) * (.93 + .05 * v), .22 + .68 * v, (b + (d - b) * u) * (.93 + .05 * v) + .012 * math.sin(u * 9 + v * 4) * math.sin(math.pi * u)), 10, 6, 'tela', (.50, .54, .50))
    pano(lambda u, v: P((u - .5) * .82, .70 + .13 * math.sin(u * 5 + 1) * math.sin(v * 4) + .05 * math.sin(u * 13 + v * 8), (v - .5) * .54), 22, 16, 'tela', (.80, .78, .73)); O.choca((x, 0, z), (.95, .95, .65), (0, g, 0))
carro(-3.05, -21.9, 80); carro(3.2, -3.2, 68)
for x, z, v_ in ((-.9, -11.9, 0), (1.9, -19.9, 0), (-3.3, -30.3, 0)): O.torno((x, 0, z), [(0, .006), (.105, .006), (.110, 0), (.145, .26), (.152, .262), (.152, .27), (.140, .27), (.108, .03), (0, .03)], 'oxido', H('#9aa09c'), 20); O.tubo([(x + .148 * math.cos(a), .26 - .13 * abs(math.sin(a)) , z + .148 * math.sin(a) + .03) for a in [math.pi * k / 10 for k in range(11)]], .004, 'oxido', GRIS, 5)
# --- lo que pasó aquí: sangre seca, pintadas
SG = (.36, .085, .055)   # seca y parda: más oscura parece un agujero
mancha(-.4, -6.6, .55, SG, est=1.5, g=30); mancha(-2.3, -5.3, .30, SG, est=1.2); mancha(2.7, -21.9, .42, SG); mancha(1.1, -27.2, .50, SG, est=2.2, g=70)
for i in range(16): k = i / 15; mancha(-.6 - 4.0 * k + R.uniform(-.1, .1), -7.0 + 3.1 * k, .13 * (1 - .4 * k), SG, est=2.4, g=-38)
for i in range(26): a = R.uniform(0, 6.28); d = R.uniform(.5, 1.7); mancha(-.4 + math.cos(a) * d, -6.6 + math.sin(a) * d, R.uniform(.015, .055), SG)
PINT = (.40, .045, .03)
O.texto('NO BEBAIS EL AGUA', (-5.522, 7.35, -7.0), .62, 'plastico', PINT, 90, .003, U.FU + 'PermanentMarker.ttf' if os.path.exists(U.FU + 'PermanentMarker.ttf') else ON)
O.texto('YA NO SON ELLOS', (5.522, 7.35, -21.0), .62, 'plastico', PINT, -90, .003, U.FU + 'PermanentMarker.ttf' if os.path.exists(U.FU + 'PermanentMarker.ttf') else ON)
papeles(-3.6, -20, 3.6, -8, 26)
