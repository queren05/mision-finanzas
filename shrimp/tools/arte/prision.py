"""Mapa «Penal del Percebe»: blender -b --python prision.py -> ~/shrimp-arte/prision.blend + prision_luces.json. Ejes de Godot; norte = -z.
patio (sur) · galería de celdas (centro) · comedor (oeste) · calderas (noroeste) · enfermería (noreste) · pasillo y duchas (este)"""
import sys, os, json, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; from piezas import *; import utileria as U; from utileria import *; import revisa
bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); U.usa(O); R = O.rng; A = os.path.expanduser('~/shrimp-arte/'); O.halo = []; O.bocas = []; ON = U.FU + 'BlackOpsOne.ttf'
VERP, CREM, OX, SUC = H('#5d7a69'), H('#cbc3aa'), H('#7d7a74'), (.62, .60, .55); FRIA, CAL, VERD, ROJA = (.70, .88, 1), (1, .72, .42), (.82, 1, .80), (1, .10, .06)
ZOC = ('hormigon', 1.45, tuple(k * 1.25 for k in VERP))
_caja = O.caja
def caja(c, t, mat, tinte=(1, 1, 1), *a, **k):   # la pintura de contenedor (con relieve) solo en piezas finas; lo ancho va liso
    d = sorted(t)
    if mat == 'pintura' and d[1] > .28: mat = 'hormigon' if d[2] > 1.4 and a == () and tinte == VERP else 'plastico'
    if mat == 'papel' and d[1] > .34: mat = 'plastico'
    if mat == 'oxido' and d[1] > .35 and min(tinte) > .52: mat = 'plastico'; tinte = tuple(q * .82 for q in tinte)
    return _caja(c, t, mat, tinte, *a, **k)
O.caja = caja
def fluor(x, y, z, g=0, on=True, w=210, c=FRIA, alc=9, e=1.3, cae=0):
    """pantalla de dos tubos; cae: cuánto cuelga del techo"""
    a = math.radians(g); d = V((math.cos(a), 0, -math.sin(a))); O.caja((x, y, z), (1.34, .07, .26), 'pintura', (.75, .76, .72), (0, g, 0), .012, col=False)
    for s in (-.06, .06): O.caja((x + s * math.sin(a), y - .035, z + s * math.cos(a)), (1.22, .035, .035), ('luz_fria' if c != CAL else 'luz_calida') if on else 'plastico', (1, 1, 1) if on else (.55, .55, .52), (0, g, 0), col=False)
    if cae: [O.tubo([tuple(V((x, y + .06, z)) + d * s), tuple(V((x, y + cae, z)) + d * s)], .008, 'oxido', GRIS, 4) for s in (-.5, .5)]
    if on: O.luz((x, y - .10, z), c, w, 'AREA', dirc=(0, -1, 0), area=(1.2, .24) if g % 180 == 0 else (.24, 1.2), godot=(alc, e)); O.halo.append(((x, y - .08, z), c, .5))
def roja(x, y, z, g=0, w=26):
    a = math.radians(g); d = V((math.sin(a), 0, math.cos(a))); p = V((x, y, z)); O.caja(tuple(p + d * .04), (.26, .16, .08), 'pintura', NEGRO, (0, g, 0), .015, col=False); O.caja(tuple(p + d * .09 + V((0, .02, 0))), (.20, .11, .05), 'led_rojo', (1, 1, 1), (0, g, 0), .015, col=False); O.luz(tuple(p + d * .3), ROJA, w, 'POINT', .08, (4, .5)); O.halo.append((tuple(p + d * .16 + V((0, .07, 0))), ROJA, .35))
def tuberia(pts, r=.09, t=OX, mat='oxido', bridas=True):
    O.tubo(pts, r, mat, t, 10)
    if bridas:
        for a, b in zip(pts, pts[1:]):
            a, b = V(a), V(b); L = (b - a).length
            for k in range(1, int(L // 2.4) + 1): p = a.lerp(b, k * 2.4 / L); q = (b - a).normalized() * .03; O.tubo([p - q, p + q], r * 1.35, mat, t, 10)
def papeles(x0, z0, x1, z1, n, y=0):
    for i in range(n): O.caja((R.uniform(x0, x1), y + .001, R.uniform(z0, z1)), (R.uniform(.1, .24), .005, R.uniform(.14, .3)), 'papel', (.78, .77, .72), (R.uniform(-3, 3), R.uniform(0, 360), R.uniform(-3, 3)), col=False)
def cascotes(x, z, n=12, r=.7, y=0, mat='hormigon'):
    for i in range(n): a = R.uniform(0, 6.28); q = r * R.random() ** .6; s = R.uniform(.05, .20); O.caja((x + math.cos(a) * q, y - .01, z + math.sin(a) * q), (s, s * .7, s * .8), mat, SUC, (R.uniform(-20, 20), R.uniform(0, 360), R.uniform(-20, 20)), .01, col=False)
def silla(x, z, g=0, tumb=False):
    M = Matrix.Translation(V((x, .03 if tumb else 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y') @ (Matrix.Rotation(math.radians(90), 4, 'X') @ Matrix.Translation(V((0, -.22, -.21))) if tumb else Matrix()); P = lambda a, b, c: tuple(M @ V((a, b, c)))
    for s in (-.19, .19): O.tubo([P(s, 0, .19), P(s, .44, .18), P(s, .44, -.17), P(s, 0, -.21)], .012, 'oxido', GRIS, 6); O.tubo([P(s, .44, -.17), P(s, .86, -.24)], .012, 'oxido', GRIS, 6)
    for (c, t) in (((0, .455, 0), (.40, .02, .40)), ((0, .70, -.215), (.40, .22, .02))): q = [P(c[0] + i * t[0] / 2, c[1] + j * t[1] / 2, c[2] + k * t[2] / 2) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]; O.caras(q, U.CAJ, 'madera', MAD)
# ================================================================ Cp · patio
O.zona = 'Cp'; HM = 6.6; O.choca((-2, -.5, -4), (62, .5, 78))
O.piso(-18, 2, 18, 28, 0, 'asfalto', (1.1, 1.1, 1.12), paso=1.5)
for i in range(6):    # parches y grietas
    x, z = R.uniform(-14, 14), R.uniform(5, 24); O.caja((x, -.02, z), (R.uniform(1, 2.6), .024, R.uniform(.8, 1.8)), 'asfalto', (.6, .6, .62), (0, R.uniform(-8, 8), 0), col=False)
MU = (.86, .87, .85)
O.muro((-18.4, 2), (-18.4, 28.8), HM, .8, 'hormigon', (), MU); O.muro((18.4, 2), (18.4, 28.8), HM, .8, 'hormigon', (), MU)
O.muro((-18.8, 28.4), (18.8, 28.4), HM, .8, 'hormigon', ((0, 2.44, 0, 2.66),), MU)
for s in (-1, 1):
    for i in range(7): O.caja((s * 17.92, 0, 4 + i * 3.8), (.24, HM - .3, .5), 'hormigon', MU, bisel=.03, col=False)
    O.caja((s * 18.4, HM, 15.4), (1.0, .18, 26.8), 'hormigon', (.7, .7, .7), bisel=.02, col=False)
for i in range(10): x = -16.2 + i * 3.6; O.caja((x, 0, 27.92), (.5, HM - .3, .24), 'hormigon', MU, bisel=.03, col=False) if abs(x) > 2.2 else None
O.caja((0, HM, 28.4), (37.6, .18, 1.0), 'hormigon', (.7, .7, .7), bisel=.02, col=False)
def espino(a, b, y):
    a, b = V((a[0], y, a[1])), V((b[0], y, b[1])); L = (b - a).length; d = (b - a) / L; la = V((d.z, 0, -d.x)); n = int(L / .16); pts = [a + d * (i * .16) + la * math.cos(i * .9) * .28 + V((0, math.sin(i * .9) * .28 + .30, 0)) for i in range(n)]; O.tubo(pts, .010, 'oxido', GRIS, 3, False)
    for k in range(int(L / 3) + 1): p = a + d * min(k * 3, L); O.tubo([p - V((0, .1, 0)), p + V((0, .62, 0))], .022, 'oxido', GRIS, 5)
espino((-18.4, 3), (-18.4, 28), HM + .18); espino((18.4, 3), (18.4, 28), HM + .18); espino((-18, 28.4), (18, 28.4), HM + .18)
# puerta principal: marco, faro rojo y rótulo; detrás, el camino al embarcadero
for s in (-1, 1): O.caja((s * 1.42, 0, 27.9), (.34, 3.1, .4), 'pintura', AMAR, bisel=.03, col=False); O.caja((s * 3.4, 0, 27.96), (1.5, 2.9, .10), 'pintura', VERP, bisel=.03, col=False)
O.caja((0, 2.72, 27.9), (3.2, .42, .4), 'pintura', NEGRO, bisel=.03, col=False); O.texto('SALIDA', (0, 2.93, 27.69), .24, 'plastico', BLANCO, 180, .01, ON); roja(0, 3.3, 28.0, 180, 40)
O.piso(-1.3, 28.0, 1.3, 34, 0, 'hormigon', SUC, paso=1.5); [O.muro((s * 1.5, 28.8), (s * 1.5, 34), 3, .4, 'hormigon', (), MU) for s in (-1, 1)]; O.muro((-1.5, 34), (1.5, 34), 3, .3, 'hormigon', (), (.4, .4, .4)); O.caja((0, 3.0, 31.4), (3.4, .2, 5.6), 'hormigon', (.5, .5, .5), col=False); O.luz((0, 2.6, 32), (1, .8, .5), 60, 'POINT', .1)
# fachada del edificio
FA = 9.4; hu = [(-13, 2.44, 0, 2.66), (0, 2.44, 0, 2.66), (11.4, 2.44, 0, 2.66)]
O.muro((-18.8, 2), (18.8, 2), FA, .4, 'ladrillo', hu, (.80, .78, .75), zocalo=('hormigon', 1.2, (.78, .78, .76)))
O.caja((0, FA, 2.1), (38, .5, .9), 'hormigon', MU, bisel=.04, col=False); O.caja((0, 4.55, 2.28), (37.4, .22, .18), 'hormigon', MU, bisel=.02, col=False)
for x, _, _, _ in hu:
    for s in (-1, 1): O.caja((x + s * 1.40, 0, 2.30), (.36, 2.9, .24), 'hormigon', MU, bisel=.03, col=False)
    O.caja((x, 2.66, 2.34), (3.3, .42, .34), 'hormigon', MU, bisel=.03, col=False); aplique(x, 3.35, 2.20, 0, w=170)
for x, t in ((-13, 'COMEDOR'), (0, 'GALERIA'), (11.4, 'ENFERMERIA')): O.texto(t, (x, 2.87, 2.518), .23, 'plastico', NEGRO, 0, .008, ON)
O.texto('PENAL DEL PERCEBE', (0, 7.9, 2.215), .95, 'plastico', H('#2b2f31'), 0, .05, ON)
for i in range(13):
    x = -16.8 + i * 2.8
    if abs(x) < 1: continue
    O.caja((x, 5.2, 2.18), (1.15, 1.5, .08), 'cristal' if i % 4 else 'ventana', col=False); [O.caja((x + d, 5.15, 2.25), (.08, 1.6, .10), 'hormigon', MU, col=False) for d in (-.6, .6)]; [O.caja((x, y, 2.25), (1.28, .09, .12), 'hormigon', MU, col=False) for y in (5.1, 6.7)]; [O.cil((x - .42 + k * .21, 5.19, 2.26), .013, 1.52, 'oxido', OX, 6) for k in range(5)]
tuberia([(-17.2, FA, 2.36), (-17.2, .3, 2.36)], .06); tuberia([(6.2, FA, 2.36), (6.2, .3, 2.36)], .06); tuberia([(16.9, FA, 2.36), (16.9, .3, 2.36)], .06)
# torres de vigilancia
def torre(x, z, g):
    O.caja((x, 0, z), (2.3, 8.2, 2.3), 'hormigon', MU, bisel=.05); O.caja((x, 8.2, z), (3.4, .25, 3.4), 'hormigon', MU, bisel=.04, col=False)
    for sx in (-1, 1):
        for sz in (-1, 1): O.caja((x + sx * 1.35, 8.45, z + sz * 1.35), (.14, 2.1, .14), 'pintura', VERP, col=False)
    for dx, dz, t in ((0, 1.4, (2.7, .95, .08)), (0, -1.4, (2.7, .95, .08)), (1.4, 0, (.08, .95, 2.7)), (-1.4, 0, (.08, .95, 2.7))): O.caja((x + dx, 8.45, z + dz), t, 'pintura', VERP, bisel=.01, col=False)
    O.torno((x, 10.55, z), [(0, 0), (2.5, 0), (2.5, .12), (.2, 1.0), (0, 1.0)], 'chapa', H('#5a6468'), 4, Matrix.Rotation(math.pi / 4, 4, 'Y')); a = math.radians(g); d = V((math.sin(a), 0, math.cos(a))); c = V((x, 9.55, z)) + d * 1.75
    O.tubo([tuple(V((x, 9.35, z)) + d * 1.36), tuple(c + V((0, -.2, 0)) - d * .1)], .05, 'oxido', GRIS, 7); O.torno(tuple(c), [(0, -.24), (.24, -.22), (.32, .12), (.28, .12), (.27, .06)], 'pintura', NEGRO, 18, Matrix.Rotation(a, 4, 'Y') @ Matrix.Rotation(math.radians(118), 4, 'X')); O.torno(tuple(c), [(0, .05), (.27, .06)][::-1], 'luz_calida', (1, 1, 1), 18, Matrix.Rotation(a, 4, 'Y') @ Matrix.Rotation(math.radians(118), 4, 'X'))
    O.luz(tuple(c + d * .4), (1, .74, .45), 4600, 'SPOT', .4, (24, 2.4), tuple(d * .85 + V((0, -.75, 0))), 100); O.halo.append((tuple(c + d * .35), (1, .74, .45), 1.0))
torre(-18.6, 28.2, 140); torre(18.6, 28.2, -140)
torre_luz(16.2, 5.2, -70, 9.0, (.72, .86, 1), 2300, 'luz_fria')
O.choca((16.2, 0, 5.2), (.5, 6, .5))
# pista, canasta y mesas de hormigón
def raya(x0, z0, x1, z1): O.caja(((x0 + x1) / 2, -.02, (z0 + z1) / 2), (abs(x1 - x0) + .07, .025, abs(z1 - z0) + .07), 'raya', BLANCO, col=False)
for q in ((-16, 8, -4, 8), (-16, 23, -4, 23), (-16, 8, -16, 23), (-4, 8, -4, 23), (-16, 15.5, -4, 15.5), (-12, 8, -12, 12.6), (-8, 8, -8, 12.6), (-12, 12.6, -8, 12.6)): raya(*q)
O.cil((-10, 0, 7.3), .09, 3.5, 'pintura', GRIS, 12); O.choca((-10, 0, 7.3), (.24, 3.5, .24)); O.tubo([(-10, 3.35, 7.3), (-10, 3.5, 8.3)], .06, 'pintura', GRIS, 8); O.caja((-10, 2.95, 8.34), (1.8, 1.1, .05), 'pintura', BLANCO, bisel=.01, col=False); O.caja((-10, 3.10, 8.37), (.62, .46, .02), 'pintura', ROJO, col=False); O.caja((-10, 3.14, 8.375), (.52, .37, .02), 'pintura', BLANCO, col=False); O.tubo([(-10 + math.cos(a) * .23, 3.08, 8.64 + math.sin(a) * .23) for a in [2 * math.pi * i / 16 for i in range(16)]], .012, 'pintura', NARANJA, 5, cerrado=True); O.caja((-10, 3.05, 8.40), (.14, .08, .08), 'pintura', NARANJA, col=False)
def mesa_h(x, z, g=0):
    a = math.radians(g); P = lambda dx, dz: (x + dx * math.cos(a) + dz * math.sin(a), z - dx * math.sin(a) + dz * math.cos(a)); O.caja((x, .70, z), (1.9, .10, .85), 'hormigon', MU, (0, g, 0), .02, col=False)
    for d in (-.6, .6): q = P(d, 0); O.caja((q[0], 0, q[1]), (.16, .70, .55), 'hormigon', MU, (0, g, 0), .02, col=False)
    for s in (-1, 1):
        q = P(0, s * .82); O.caja((q[0], .38, q[1]), (1.8, .09, .32), 'hormigon', MU, (0, g, 0), .02, col=False); O.choca((q[0], 0, q[1]), (1.8, .47, .32), (0, g, 0))
        for d in (-.55, .55): w = P(d, s * .82); O.caja((w[0], 0, w[1]), (.14, .38, .24), 'hormigon', MU, (0, g, 0), .015, col=False)
    O.choca((x, 0, z), (1.9, .8, .85), (0, g, 0))
mesa_h(7.5, 9.0, 4); mesa_h(12.2, 10.6, -12); mesa_h(8.6, 14.2, 78)
# garita con la radio
gx, gz = 13.4, 21.4
O.caja((gx, 0, gz), (3.0, .16, 2.6), 'hormigon', MU, bisel=.02, col=False); O.caja((gx, .16, gz), (2.8, .92, 2.4), 'pintura', VERP, bisel=.02, col=False); [O.caja((gx + sx * 1.34, 1.08, gz + sz * 1.14), (.12, 1.3, .12), 'pintura', VERP, col=False) for sx in (-1, 1) for sz in (-1, 1)]
O.caja((gx + .02, 1.08, gz), (2.5, 1.28, 2.1), 'cristal', col=False); O.caja((gx, 2.36, gz), (3.3, .16, 2.9), 'chapa', H('#5a6468'), bisel=.02, col=False); O.choca((gx, 0, gz), (2.9, 3, 2.5)); O.caja((gx - 1.62, .92, gz), (.50, .06, 1.6), 'madera', MAD, bisel=.01, col=False); [O.caja((gx - 1.50, .66, gz + s), (.20, .26, .05), 'oxido', GRIS, col=False) for s in (-.6, .6)]; O.choca((gx - 1.6, 0, gz), (.5, .98, 1.6))
O.caja((gx - 1.64, .98, gz + .15), (.28, .26, .52), 'pintura', H('#3e4a3a'), bisel=.02, col=False); O.caja((gx - 1.785, 1.10, gz + .25), (.012, .09, .20), 'led', col=False); [O.torno((gx - 1.785, 1.05, gz - .02 + k * .09), [(.018, 0), (.016, .03), (0, .03)], 'plastico', NEGRO, 10, Matrix.Rotation(math.pi / 2, 4, 'Z')) for k in range(3)]; O.tubo([(gx - 1.60, 1.24, gz + .36), (gx - 1.60, 2.1, gz + .42)], .006, 'oxido', GRIS, 5); O.tubo([(gx - 1.70, 1.02, gz - .2), (gx - 1.72, 1.0, gz - .35), (gx - 1.66, 1.0, gz - .42)], .014, 'goma', (1, 1, 1), 6)
O.tubo([(gx + 1.1, 2.5, gz + 1), (gx + 1.1, 6.4, gz + 1)], .03, 'oxido', GRIS, 6); O.luz((gx - 1.9, 1.9, gz), (1, .74, .45), 45, 'POINT', .1, (5, .8)); O.caja((gx - 1.56, 2.27, gz), (.12, .09, .5), 'luz_calida', col=False)
# furgón de presos empotrado
def furgon(x, z, g, t=H('#26415c')):
    M = Matrix.Translation(V((x, 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y'); P = lambda a, b, c: tuple(M @ V((a, b, c)))
    def cj(c, s, mat='pintura', ti=t, gi=0, b=.03): O.caja(P(*c), s, mat, ti, (gi, g, 0), b, col=False)
    cj((0, .45, -.9), (2.1, 2.05, 4.1), b=.10); cj((0, .45, 1.75), (2.0, 1.05, 1.3), b=.10); cj((0, 1.45, 1.42), (1.86, .80, .75), 'cristal', b=.06); cj((0, 2.2, 1.30), (1.9, .12, .7), b=.05); cj((0, .50, 2.55), (1.9, .62, .5), b=.10); cj((0, .34, 2.80), (2.05, .24, .16), 'pintura', NEGRO); cj((0, .34, -2.98), (2.05, .22, .14), 'pintura', NEGRO); cj((0, .30, -.1), (1.5, .22, 5.2), 'pintura', NEGRO)
    for s in (-1, 1):
        cj((s * 1.055, 1.2, -.9), (.02, .22, 4.0), 'pintura', BLANCO, b=0); cj((s * .72, .72, 2.79), (.30, .20, .06), 'luz_calida' if s < 0 else 'cristal', b=.01); cj((s * .92, 1.0, -2.96), (.12, .34, .04), 'led_rojo', b=.01); cj((s * .5, .55, -2.965), (.92, 1.8, .03), ti=tuple(k * 1.15 for k in t)); cj((s * .5, 1.55, -2.985), (.5, .36, .03), 'cristal', b=0)
        for zz in (1.75, -1.75): O.torno(P(s * .92, .40, zz), [(0, -.12), (.22, -.12), (.25, -.08), (.36, -.12), (.40, -.07), (.40, .07), (.36, .12), (.25, .08), (.2, .05), (0, .05)], 'goma', (1.3, 1.3, 1.3), 20, Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Rotation(-s * math.pi / 2, 4, 'Z'))
        for k in range(3): cj((s * 1.055, 1.62, -2.1 + k * 1.1), (.03, .36, .62), 'cristal', b=0); [O.tubo([P(s * 1.085, 1.6, -2.36 + k * 1.1 + i * .13), P(s * 1.085, 2.0, -2.36 + k * 1.1 + i * .13)], .010, 'oxido', GRIS, 5) for i in range(5)]
        O.texto('PRISIONES', P(s * 1.068, 1.31, -.9), .17, 'plastico', t, g + s * 90, .004, ON)
    cj((0, 2.5, -.2), (1.1, .12, .24), 'pintura', NEGRO); cj((-.3, 2.62, -.2), (.42, .12, .2), 'cristal'); cj((.3, 2.62, -.2), (.42, .12, .2), 'led_rojo'); O.choca(P(0, 0, -.1), (2.1, 2.6, 5.9), (0, g, 0)); return P
P = furgon(-13.4, 24.6, 68); q = P(-.75, .85, 3.5); O.luz(q, (1, .85, .6), 60, 'SPOT', .1, (6, 1.0), tuple((V(P(-.75, .5, 6)) - V(q)).normalized()), 80); O.halo.append((P(-.72, .85, 2.95), (1, .85, .6), .5))
for x, z, t in ((-16.6, 4.2, AZUL), (-15.9, 3.7, ROJO), (4.4, 26.6, AZUL), (5.2, 26.9, H('#4d6b3a'))): bidon(x, z, t)
for x, z, g in ((3.6, 6.2, 15), (4.2, 19.6, 90), (-2.2, 21.5, 100)): jersey(x, z, g)
mesa_h(-5.8, 5.6, 6); mesa_h(-13.6, 18.6, 85)
def cubo(x, z, g, t=H('#3c5a48')):
    a = math.radians(g); O.caja((x, .14, z), (1.35, .95, .85), 'plastico', t, (0, g, 0), .05, col=False); O.caja((x, 1.09, z), (1.42, .10, .95), 'plastico', tuple(k * .7 for k in t), (R.uniform(-3, 3), g, 0), .03, col=False); O.choca((x, 0, z), (1.4, 1.2, .9), (0, g, 0))
    for sx in (-.55, .55):
        for sz in (-.32, .32): O.torno((x + sx * math.cos(a) + sz * math.sin(a), .08, z - sx * math.sin(a) + sz * math.cos(a)), [(0, -.03), (.08, -.03), (.08, .03), (0, .03)], 'goma', (1, 1, 1), 10, Matrix.Rotation(a, 4, 'Y') @ Matrix.Rotation(math.pi / 2, 4, 'Z'))
        O.tubo([(x + sx * math.cos(a), .14, z - sx * math.sin(a)), (x + sx * math.cos(a), .0, z - sx * math.sin(a))], .03, 'oxido', GRIS, 5)
cubo(17.1, 9.4, 92); cubo(17.0, 11.2, 86, H('#7a5a34')); cubo(-6.6, 3.0, 4)
# banco de pesas
for bx, bz, bg in ((4.6, 12.6, 0), (3.2, 15.8, 20)):
    ba = math.radians(bg); W = lambda dx, y, dz: (bx + dx * math.cos(ba) + dz * math.sin(ba), y, bz - dx * math.sin(ba) + dz * math.cos(ba)); O.caja(W(0, .42, 0), (.32, .08, 1.3), 'goma', (1.4, 1.4, 1.4), (0, bg, 0), .02, col=False); [O.tubo([W(0, 0, s), W(0, .43, s)], .035, 'oxido', GRIS, 7) for s in (-.5, .5)]; [O.tubo([W(s * .45, 0, -.6), W(s * .45, 1.0, -.6)], .03, 'oxido', GRIS, 7) for s in (-1, 1)]; O.tubo([W(-.85, 1.02, -.6), W(.85, 1.02, -.6)], .016, 'oxido', H('#a9adae'), 7); O.tubo([W(-.45, .03, -.6), W(.45, .03, -.6)], .03, 'oxido', GRIS, 6)
    for s in (-1, 1): O.tubo([W(s * .66, 1.02, -.6), W(s * .74, 1.02, -.6)], .22, 'goma', (1.2, 1.2, 1.2), 18)
    O.choca((bx, 0, bz), (.9, 1.1, 1.4), (0, bg, 0))
cajon(15.8, 25.9, 1.0, 12); cajon(16.6, 24.7, .8, -9); neumatico((-3.2, .12, 26.7)) ; silla(6.2, 11.2, 40, True)
papeles(-17, 3, 17, 27, 40); boquete(10.5, 6.0, zona='patio'); boquete(-7.0, 18.8, zona='patio'); boquete(6.2, 23.6, zona='patio'); boquete(-15.2, 9.8, zona='patio')
# ================================================================ Cg · galería de celdas
O.zona = 'Cg'; R.seed(41); AL = 8.4; Z0, Z1 = 1.8, -37.8
O.piso(-9, Z1, 9, Z0, 0, 'suelo', (.95, .97, .95), paso=1.5)
O.piso(-1.2, 1.79, 1.2, 2.21, .002, 'suelo', (.9, .9, .9), paso=1, col=False)
hue = {-1: [(-8.65, 2.44, 0, 2.66), (-30.25, 2.44, 0, 2.66)], 1: [(-30.25, 2.44, 0, 2.66)]}
for s in (-1, 1): O.muro((s * 9.2, Z1 - .2), (s * 9.2, Z0), AL, .4, 'yeso', hue[s], CREM)
O.muro((-9.4, Z1 - .2), (9.4, Z1 - .2), AL, .4, 'yeso', (), CREM, zocalo=ZOC); O.muro((-9, 1.72), (9, 1.72), AL, .16, 'yeso', ((0, 2.44, 0, 2.66),), CREM, zocalo=ZOC)
def barrotes(x, y, z0, z1, h=2.32, paso=.145):
    n = round((z1 - z0) / paso)
    for i in range(1, n): O.cil((x, y, z0 + i * (z1 - z0) / n), .0125, h, 'oxido', H('#8d918e'), 6)
    for q in (y + .02, y + 1.05, y + h - .05): O.caja((x, q, (z0 + z1) / 2), (.05, .05, z1 - z0), 'pintura', VERP, col=False)
    for q in (z0 + .03, z1 - .03): O.caja((x, y, q), (.06, h, .06), 'pintura', VERP, col=False)
def litera(s, y, zc, deshecha):
    x = s * 7.95; z = zc - .82
    for a in (-.96, .96):
        for b in (-.38, .38): O.caja((x + a, y, z + b), (.045, 1.65, .045), 'pintura', VERP, col=False)
    for h in (.42, 1.30): O.caja((x, y + h, z), (1.96, .05, .80), 'pintura', VERP, bisel=.01, col=False); O.caja((x, y + h + .05, z), (1.88, .12, .74), 'tela' if 0 else 'papel', R.choice([(.62, .60, .52), (.50, .55, .58), (.66, .62, .5)]), (R.uniform(-1, 1), R.uniform(-3, 3) if deshecha else 0, 0), .04, col=False)
    O.caja((x + s * .74, y + .59, z), (.36, .09, .52), 'papel', (.72, .70, .64), (0, 0, R.uniform(-4, 4)), .035, col=False); O.choca((x, y, z), (2.0, 1.5, .84))
def celda(s, y, zc, abierta, num):
    for k in ((zc + 1.35,) if zc > -1 else ()) + (zc - 1.35,): O.caja((s * 7.3, y, k), (3.42, 3.1, .16), 'yeso', CREM, col=False, mundo=True); O.caja((s * 7.3, y, k), (3.40, 1.45, .18), 'pintura', VERP, col=False, mundo=True); O.choca((s * 7.3, y, k), (3.42, 3.1, .16))
    O.caja((s * 5.62, y + 2.32, zc), (.18, .78, 2.54), 'hormigon', MU, col=False, mundo=True); O.texto(str(num), (s * 5.525, y + 2.72, zc), .24, 'plastico', NEGRO, -90 * s, .006, ON)
    O.caja((s * 8.97, y, zc), (.05, 1.45, 2.5), 'pintura', VERP, col=False, mundo=True)
    if abierta: barrotes(s * 5.62, y, zc - 1.27, zc - .12); barrotes(s * 5.72, y, zc - 1.22, zc - .02); O.choca((s * 5.65, y, zc - .67), (.16, 2.3, 1.24))
    else: barrotes(s * 5.62, y, zc - 1.27, zc + 1.27); O.caja((s * 5.60, y + .95, zc + .2), (.10, .24, .20), 'pintura', NEGRO, bisel=.01, col=False); O.choca((s * 5.62, y, zc), (.12, 2.32, 2.54))
    litera(s, y, zc, R.random() < .5)
    # retrete y lavabo de acero
    c = (s * 8.62, y, zc + .92); O.torno(c, [(.13, 0), (.12, .10), (.17, .32), (.21, .40), (.16, .41), (.12, .28), (0, .26)], 'oxido', H('#a9adae'), 14); O.caja((s * 8.88, y, zc + .92), (.14, .95, .40), 'oxido', H('#a9adae'), bisel=.02, col=False); O.caja((s * 8.72, y + .86, zc + .92), (.34, .12, .40), 'oxido', H('#a9adae'), bisel=.03, col=False); O.choca((s * 8.7, y, zc + .92), (.5, .9, .44))
    if R.random() < .7: [O.caja((s * 8.93, y + 1.55 + R.uniform(0, .5), zc - .9 + i * .42), (.012, .32, .24), 'papel', R.choice([BLANCO, CREMA_ := H('#c9bd9c'), H('#7a90a0'), H('#a86a50')]), (R.uniform(-5, 5), 0, 0), col=False) for i in range(R.randint(1, 4))]
def columna(x, z, h=3.04):
    for a in (-.085, .085): O.caja((x + a, 0, z), (.020, h, .20), 'pintura', VERP, bisel=.004, col=False)
    O.caja((x, 0, z), (.16, h, .016), 'pintura', VERP, col=False); O.caja((x, 0, z), (.34, .022, .34), 'oxido', OX, bisel=.005, col=False); O.caja((x, h - .02, z), (.34, .022, .34), 'pintura', VERP, bisel=.005, col=False)
    for a in (-.13, .13):
        for b in (-.13, .13): O.cil((x + a, .02, z + b), .016, .022, 'oxido', GRIS, 6)
    for b in (-1, 1): O.caras([(x - .008, h - .02, z + b * .10), (x + .008, h - .02, z + b * .10), (x + .008, h - .30, z + b * .10), (x - .008, h - .30, z + b * .10), (x - .008, h - .02, z + b * .30), (x + .008, h - .02, z + b * .30)], [(0, 3, 4), (1, 5, 2), (3, 2, 5, 4), (0, 4, 5, 1)] if b > 0 else [(0, 4, 3), (1, 2, 5), (3, 4, 5, 2), (0, 1, 5, 4)], 'pintura', VERP)
    O.choca((x, 0, z), (.2, 3.1, .2))
AB = {(-1, 1), (1, 3), (-1, 6), (1, 8), (1, 12), (-1, 12)}; k = 1
for s in (-1, 1):
    for i in range(14):
        zc = -.55 - 2.7 * i; paso = (s, i) in ((-1, 3), (-1, 11), (1, 11))
        for y in (0, 3.3):
            if y == 0 and paso:
                for q in (zc + 1.35, zc - 1.35): O.caja((s * 7.3, 0, q), (3.42, 3.1, .16), 'yeso', CREM, col=False, mundo=True); O.caja((s * 7.3, 0, q), (3.40, 1.45, .19), 'pintura', VERP, col=False, mundo=True); O.choca((s * 7.3, 0, q), (3.42, 3.1, .16))
                O.caja((s * 5.62, 2.62, zc), (.20, .48, 2.54), 'pintura', NEGRO, col=False); O.texto({(-1, 3): 'COMEDOR', (-1, 11): 'CALDERAS', (1, 11): 'ENFERMERIA'}[s, i], (s * 5.51, 2.86, zc), .25, 'plastico', AMAR, -90 * s, .006, ON); fluor(s * 7.4, 2.98, zc, 0, True, 70, VERD, 5, .8); O.piso(*sorted((s * 8.9, s * 9.45))[:1], zc - 1.2, sorted((s * 8.9, s * 9.45))[1], zc + 1.2, .002, 'suelo', (.9, .9, .9), paso=1, col=False); continue
            ab = y == 0 and (s, i) in AB; celda(s, y, zc, ab, 100 + k if y == 0 else 200 + k); 
            if ab: O.bocas.append((s * 6.9, 0, zc + .35, 'galeria', 1))
        k += 1
    O.caja((s * 6.5, 3.1, (Z0 + Z1) / 2), (5.0, .2, Z0 - Z1), 'hormigon', SUC, col=False, mundo=True); O.choca((s * 6.5, 3.1, (Z0 + Z1) / 2), (5.0, .2, Z0 - Z1)); [O.caja((s * 4.03 + a, 3.03 + b, (Z0 + Z1) / 2), (w_, h_, Z0 - Z1), 'pintura', AMAR, col=False) for a, b, w_, h_ in ((0, 0, .018, .31), (0, 0, .13, .018), (0, .295, .13, .018))]; [O.caja((s * 4.0, 3.05, .6 - q * 1.35), (.05, .27, .014), 'pintura', AMAR, col=False) for q in range(29)]
    O.caja((s * 7.3, 6.4, (Z0 + Z1) / 2), (3.42, .2, Z0 - Z1), 'hormigon', SUC, col=False, mundo=True); O.caja((s * 5.62, 6.4, (Z0 + Z1) / 2), (.18, AL - 6.4, Z0 - Z1), 'yeso', CREM, col=False, mundo=True)
    for i in range(8): z = .7 - i * 5.4; columna(s * 4.15, z)
def baranda(p, q, y, col=True, pend=None):
    p, q = V((p[0], y if pend is None else pend[0], p[1])), V((q[0], y if pend is None else pend[1], q[1])); L = (q - p).length; n = max(1, round(L / 1.35))
    for h in (.35, .70, 1.05): O.tubo([p + V((0, h, 0)), q + V((0, h, 0))], .020, 'pintura', AMAR if h > 1 else VERP, 6)
    for i in range(n + 1): a = p.lerp(q, i / n); O.tubo([a - V((0, .05, 0)), a + V((0, 1.05, 0))], .022, 'pintura', VERP, 6)
    c = (p + q) / 2
    if pend is None and col: O.choca((c.x, y, c.z), (abs(q.x - p.x) + .06, 1.1, abs(q.z - p.z) + .06))
PZ1, PZ2 = (-10.2, -11.8), (-25.2, -26.8)
for s in (-1, 1): baranda((s * 4.05, .9), (s * 4.05, PZ1[0]), 3.3); baranda((s * 4.05, PZ1[1]), (s * 4.05, PZ2[0]), 3.3); baranda((s * 4.05, PZ2[1]), (s * 4.05, -37.7), 3.3)
for a, b in (PZ1, PZ2): O.caja((0, 3.2, (a + b) / 2), (8.0, .1, 1.6), 'oxido', OX, col=False, mundo=True); O.choca((0, 3.1, (a + b) / 2), (8.0, .2, 1.6)); [O.caja((0, 3.02, q), (8.0, .24, .10), 'pintura', AMAR, col=False) for q in (a - .05, b + .05)]
baranda((-4, -11.75), (4, -11.75), 3.3); baranda((-4, -10.25), (2.0, -10.25), 3.3); baranda((4, -25.25), (-4, -25.25), 3.3); baranda((4, -26.75), (-2.0, -26.75), 3.3)
def escalera(x0, x1, za, zb):
    n = 18; xm = (x0 + x1) / 2; s = 1 if zb > za else -1; L = abs(zb - za)
    for i in range(n): O.caja((xm, 3.3 * (i + 1) / n - .045, za + (zb - za) * (i + .5) / n), (x1 - x0, .045, L / n + .05), 'oxido', OX, col=False)
    for x in (x0, x1): p, q = V((x, -.02, za)), V((x, 3.14, zb)); M = (p + q) / 2; O.caja((x, M.y - .14, M.z), (.05, .28, math.hypot(L, 3.16)), 'pintura', AMAR, (s * -math.degrees(math.atan2(3.16, L)), 0, 0), col=False)
    a = math.degrees(math.atan2(3.3, L)); O.choca((xm, 1.65 - .22, (za + zb) / 2), (x1 - x0, .2, math.hypot(L, 3.3)), (-s * a, 0, 0))
    xi = x0 if abs(x0) < abs(x1) else x1; baranda((xi, za), (xi, zb), 0, False, (0.08, 3.3)); a0 = -s * a; O.choca((xi, 1.65 + .05, (za + zb) / 2), (.06, 1.0, math.hypot(L, 3.3)), (a0, 0, 0))
escalera(2.0, 3.9, -5.0, -10.2); escalera(-3.9, -2.0, -32.0, -26.8)
# techo con lucernario
for s in (-1, 1): O.piso(*(sorted((s * 1.8, s * 9.4))[0], Z1 - .4, sorted((s * 1.8, s * 9.4))[1], Z0), AL, 'hormigon', (.6, .62, .62), paso=3, techo=True, col=False); O.caja((s * 1.85, AL - .02, (Z0 + Z1) / 2), (.12, .75, Z0 - Z1), 'pintura', VERP, col=False)
for i in range(15): z = Z0 - .3 - i * 2.78; O.caja((0, AL + .55, z), (3.7, .12, .10), 'pintura', VERP, col=False)
O.caja((0, AL + .55, (Z0 + Z1) / 2), (.08, .12, Z0 - Z1), 'pintura', VERP, col=False); [O.piso(-1.9, a_, 1.9, b_, AL + .68, 'cristal', paso=4, techo=True, col=False) for a_, b_ in ((Z1, -16.6), (-11.1, Z0))]
for i in range(5): O.luz((0, AL + .4, -3 - i * 7.8), (.50, .68, 1), 150, 'AREA', dirc=(0, -1, 0), area=(3.0, 5.2), godot=(11, 1.0) if i % 2 == 0 else None)
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pabellon.py')).read())
for s, i in ((-1, 1), (1, 3), (-1, 6), (1, 8), (1, 12), (-1, 12)): pass
for s, i in ((-1, 0), (1, 5), (-1, 9)): fluor(s * 7.4, 2.98, -.55 - 2.7 * i, 0, True, 24, CAL, 4, .5)
for z in (-5, -15, -20.5, -33): [fluor(s * 4.8, 2.95 + .06, z, 90, (z + s) % 2 != 0 and z == -33, 60, CAL, 5, .8) for s in (-1, 1)]
roja(0, 3.0, 1.63, 180); roja(0, 3.0, Z1 + .02, 0); O.texto('GALERIA A', (0, 4.6, Z1 + .012), .9, 'plastico', H('#3a4440'), 0, .02, ON); O.texto('SILENCIO', (0, 3.75, 1.632), .5, 'plastico', H('#3a4440'), 180, .01, ON)
# mesa de guardia y desorden
O.caja((0, 0, -19), (2.2, .78, .8), 'madera', tuple(k * .7 for k in MAD), (0, 8, 0), .02); O.caja((0, .78, -19), (2.3, .05, .9), 'madera', MAD, (0, 8, 0), .01, col=False); O.torno((.6, .83, -19.1), [(.08, 0), (.08, .02), (.012, .03), (.012, .30), (.09, .32), (.05, .42), (0, .42)], 'laton', (1, 1, 1), 14); [O.caja((-.5 + R.uniform(-.3, .3), .83 + i * .006, -19 + R.uniform(-.2, .2)), (.21, .006, .3), 'papel', (.8, .8, .75), (0, R.uniform(0, 90), 0), col=False) for i in range(7)]; silla(.9, -17.9, 170, True); silla(-1.9, -16.6, 60)
papeles(-4, -37, 4, 1, 60); cascotes(-2.6, -14, 14); cascotes(2.8, -30.5, 18, 1.0); [colchon(x, 0, z, g, c) for x, z, g, c in ((-2.4, -5.2, 24, (.62, .60, .52)), (2.6, -22.4, -50, (.52, .56, .58)))]; boquete(.6, -34.6, mat='suelo', zona='galeria'); boquete(-1.4, -9.0, mat='suelo', zona='galeria')
R.seed(42)
# ================================================================ Cc · comedor y cocina
O.zona = 'Cc'; X0, X1, za, zb, AC = -31, -9.4, -16, 1.8, 4.3
O.piso(X0, za, X1, zb, 0, 'azulejo', (.62, .66, .60), paso=1.6); O.muro((X0 - .2, za - .2), (X0 - .2, zb + .2), AC, .4, 'yeso', (), CREM, zocalo=('azulejo', 1.7, (.86, .9, .86))); O.muro((X0, za - .2), (X1, za - .2), AC + .8, .4, 'yeso', ((-20, 2.44, 0, 2.66),), CREM, zocalo=ZOC); O.muro((X0, 1.72), (X1, 1.72), AC, .16, 'yeso', ((-13, 2.44, 0, 2.66),), CREM, zocalo=ZOC); O.muro((X1 - .06, za), (X1 - .06, zb), AC, .12, 'yeso', ((-8.65, 2.44, 0, 2.66),), CREM, zocalo=ZOC); O.muro((-31, 2), (-18.8, 2), AC, .4, 'ladrillo', (), (.8, .78, .75))
O.piso(-14.2, 1.6, -11.8, 2.21, .002, 'suelo', (.9, .9, .9), paso=1, col=False); O.piso(X0, za, X1, zb, AC, 'hormigon', (.7, .72, .7), paso=3, techo=True, col=False)
for z in (-11.5, -7, -2.5): O.caja(((X0 + X1) / 2, AC - .42, z), (X1 - X0, .42, .32), 'hormigon', (.75, .76, .74), col=False, mundo=True)
for x in (-24.6, -16.4):
    for z in (-11.5, -2.5): O.caja((x, 0, z), (.46, AC - .4, .46), 'yeso', CREM, bisel=.03); O.caja((x, 0, z), (.49, 1.45, .49), 'pintura', VERP, bisel=.03, col=False)
def mesa_c(x, z, g=0, volc=False):
    """mesa larga con seis banquetas soldadas"""
    M = Matrix.Translation(V((x, .42 if volc else 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y') @ (Matrix.Rotation(math.radians(90), 4, 'X') if volc else Matrix()) @ (Matrix.Translation(V((0, -.40, 0))) if volc else Matrix()); P = lambda a, b, c: tuple(M @ V((a, b, c)))
    def cj(c, t, mat, ti): q = [P(c[0] + i * t[0] / 2, c[1] + j * t[1] / 2, c[2] + k * t[2] / 2) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]; O.caras(q, U.CAJ, mat, ti)
    cj((0, .75, 0), (2.4, .045, .76), 'plastico', H('#9a9f9e')); cj((0, .725, 0), (2.3, .05, .1), 'pintura', NEGRO)
    for a in (-.75, .75):
        O.tubo([P(a, .02, 0), P(a, .73, 0)], .04, 'pintura', NEGRO, 8); cj((a, .015, 0), (.10, .03, .8), 'pintura', NEGRO); O.tubo([P(a, .22, -.72), P(a, .22, .72)], .025, 'pintura', NEGRO, 7)
    for a in (-.75, 0, .75):
        for s in (-1, 1):
            if a == 0: O.tubo([P(-.75, .22, s * .70), P(.75, .22, s * .70)], .022, 'pintura', NEGRO, 6)
            O.tubo([P(a, .21, s * .71), P(a, .44, s * .71)], .022, 'pintura', NEGRO, 7); O.tubo([P(a, .435, s * .71), P(a, .465, s * .71)], [.165, .160], 'pintura', NARANJA, 14)
    if volc: O.choca((x, 0, z), (2.4, .95, 1.0), (0, g, 0))
    else: O.choca((x, 0, z), (2.4, .8, .8), (0, g, 0)); [O.choca(P(0, 0, s * .71), (1.8, .46, .32), (0, g, 0)) for s in (-1, 1)]
    if not volc:
        for i in range(R.randint(1, 4)): q = P(R.uniform(-1, 1), .773, R.uniform(-.2, .2)); O.caja(q, (.42, .018, .30), 'oxido', H('#b3b7b6'), (0, g + R.uniform(-20, 20), 0), .006, col=False); O.torno((q[0] + .1, q[1] + .018, q[2]), [(.035, 0), (.04, .09), (.036, .09), (.032, .01), (0, .01)], 'plastico', R.choice([ROJO, AZUL, BLANCO]), 10)
for x, z, g, v in ((-14.2, -5.2, 0, 0), (-20.4, -4.6, 0, 0), (-20.5, -9.4, 4, 0), (-13.8, -12.8, 0, 0), (-20.8, -13.4, -7, 0), (-20.2, -.6, 0, 0), (-15.4, -9.0, 32, 1)): mesa_c(x, z, g, v)
# barra, campana y cocina
O.caja((-26.2, 0, -6.6), (.75, .92, 9.6), 'azulejo', (.88, .92, .88), bisel=0); O.caja((-26.2, .92, -6.6), (.95, .05, 9.8), 'oxido', H('#b3b7b6'), bisel=.01, col=False); O.caja((-26.0, 1.32, -6.6), (.45, .03, 9.4), 'cristal', col=False); [O.tubo([(-26.0, .95, -11.2 + i * 2.3), (-26.0, 1.95, -11.2 + i * 2.3)], .016, 'oxido', GRIS, 6) for i in range(5)]; O.caja((-26.1, 1.95, -6.6), (.6, .10, 9.6), 'oxido', H('#b3b7b6'), bisel=.01, col=False)
for i in range(6): O.caja((-26.25, .955, -10.6 + i * 1.6), (.5, .025, .9), 'oxido', H('#8c8f8e'), bisel=.006, col=False)
for i, z in enumerate((-13.0, -11.2, -9.4)): O.caja((-30.3, 0, z), (1.2, .90, 1.6), 'oxido', H('#a4a8a7'), bisel=.02); [O.torno((-30.3 + a, .90, z + b), [(.17, 0), (.17, .03), (.12, .03), (.10, .01), (0, .01)], 'pintura', NEGRO, 14) for a in (-.28, .28) for b in (-.4, .4)]; O.caja((-29.69, .15, z), (.03, .55, 1.3), 'pintura', NEGRO, bisel=.02, col=False); O.tubo([(-29.64, .72, z - .5), (-29.64, .72, z + .5)], .014, 'oxido', GRIS, 6)
O.caja((-30.3, 2.2, -11.2), (1.4, .35, 5.6), 'oxido', H('#a4a8a7'), bisel=.02, col=False); O.caja((-30.5, 2.55, -11.2), (.8, AC - 2.55, 4.6), 'oxido', H('#a4a8a7'), bisel=.02, col=False); O.torno((-30.0, .93, -10.8), [(.24, 0), (.25, .32), (.27, .33), (.24, .33), (.22, .04), (0, .03)], 'oxido', H('#b3b7b6'), 18)
O.caja((-30.45, 0, -5.4), (.9, 2.1, 2.2), 'oxido', H('#b3b7b6'), bisel=.03); [O.caja((-29.98, .1, -5.4 + s * .54), (.04, 1.9, 1.02), 'oxido', H('#c0c4c3'), bisel=.01, col=False) for s in (-1, 1)]; [O.tubo([(-29.94, .9, -5.4 + s * .1), (-29.94, 1.4, -5.4 + s * .1)], .014, 'oxido', GRIS, 6) for s in (-1, 1)]
O.caja((-30.5, 0, -1.2), (.8, .9, 3.6), 'oxido', H('#a4a8a7'), bisel=.02); [O.caja((-30.9, h, -1.2), (.34, .04, 3.4), 'oxido', GRIS, col=False) for h in (1.5, 1.95)]; [O.torno((-30.88, 1.54 + (i % 2) * .45, -2.6 + i * .33), [(.13, 0), (.14, .16), (.12, .16), (0, .02)], 'oxido', H('#b3b7b6'), 12) for i in range(9)]; O.caja((-28.2, 0, -7.4), (.85, .9, 2.0), 'madera', MAD, bisel=.02)
for x, z, on in ((-13.5, -5.2, 1), (-20.5, -5.2, 1), (-13.5, -13.6, 0), (-20.5, -13.6, 1), (-28.4, -9, 1), (-28.4, -2.5, 0), (-13.5, -.4, 0), (-20.5, -9.2, 0)): fluor(x, AC - .10, z, 0, bool(on), 210, VERD, 8.5, 1.25)
O.texto('COMEDOR', (-20.2, 3.3, 1.63), .6, 'plastico', H('#3a4440'), 180, .01, ON); roja(X1 - .13, 3.0, -8.65, -90); papeles(-25, -15, -10, 1, 34); silla(-11.2, -10.8, 30); silla(-24.0, .4, 200, True); boquete(-17.2, -6.9, mat='azulejo', zona='comedor'); boquete(-28.2, -4.4, mat='azulejo', zona='comedor'); boquete(-11.2, -14.6, mat='azulejo', zona='comedor')
# ================================================================ Cb · calderas
O.zona = 'Cb'; za, zb, AB_ = -34, -16.4, 5.1
O.piso(X0, za, X1, zb, 0, 'hormigon', (.70, .70, .68), paso=1.6); O.muro((X0 - .2, za - .2), (X0 - .2, zb), AB_, .4, 'ladrillo', (), (.72, .66, .60)); O.muro((X0, za - .2), (X1, za - .2), AB_, .4, 'ladrillo', (), (.72, .66, .60)); O.muro((X1 - .06, za), (X1 - .06, zb), AB_, .12, 'ladrillo', ((-30.25, 2.44, 0, 2.66),), (.72, .66, .60)); O.muro((X0, zb - .06), (X1, zb - .06), AB_, .12, 'ladrillo', ((-20, 2.44, 0, 2.66),), (.72, .66, .60)); O.piso(X0, za, X1, zb, AB_, 'hormigon', (.5, .5, .5), paso=3, techo=True, col=False)
O.piso(-21.2, -16.6, -18.8, -15.9, .002, 'hormigon', SUC, paso=1, col=False)
def caldera(x, z):
    O.caja((x, 0, z), (2.6, .35, 4.2), 'hormigon', MU, bisel=.03, col=False); O.choca((x, 0, z), (2.6, 3.2, 4.2)); M = Matrix.Rotation(math.pi / 2, 4, 'X'); O.torno((x, 1.70, z), [(0, -2.0), (1.0, -2.0), (1.25, -1.8), (1.30, -1.75), (1.30, 1.75), (1.25, 1.8), (1.0, 2.0), (0, 2.0)], 'oxido', H('#8a5a48'), 28, M)
    for d in (-1.2, 0, 1.2): O.torno((x, 1.70, z), [(1.30, d - .06), (1.34, d - .05), (1.34, d + .05), (1.30, d + .06)], 'oxido', H('#5c4a42'), 28, M)
    zf = z + 2.0; O.torno((x, 1.25, zf), [(.46, -.02), (.46, .10), (.36, .14), (.34, .10), (0, .10)], 'pintura', NEGRO, 20, M); O.torno((x, 1.25, zf + .105), [(.26, 0), (0, .012)], 'fuego', (1, 1, 1), 18, M); [O.caja((x - .24 + k * .12, 1.02, zf + .12), (.022, .46, .02), 'pintura', NEGRO, col=False) for k in range(5)]
    for k in (-.55, .1, .6): O.torno((x + k, 2.25, zf - .02), [(.10, 0), (.10, .07), (.085, .08), (0, .07)], 'laton', (1, 1, 1), 16, M); O.torno((x + k, 2.25, zf + .055), [(.078, 0), (0, .004)], 'papel', BLANCO, 14, M)
    O.torno((x + .85, 1.2, zf - .05), [(.16, .12), (.18, .14), (.16, .16), (.14, .14), (.16, .12)], 'pintura', ROJO, 16, M); O.tubo([(x + .85, 1.2, zf - .2), (x + .85, 1.2, zf + .10)], .03, 'oxido', GRIS, 8); O.tubo([(x + .69, 1.2, zf + .09), (x + 1.01, 1.2, zf + .09)], .012, 'pintura', ROJO, 5)
    O.luz((x, 1.25, zf + .45), (1, .38, .08), 150, 'POINT', .2, (7, 1.3)); O.halo.append(((x, 1.25, zf + .2), (1, .4, .1), .7)); tuberia([(x, 2.95, z - .6), (x, AB_ + .02, z - .6)], .28, H('#6d6660'))
caldera(-28.2, -30.4); caldera(-24.2, -30.4)
for y, x in ((4.2, -29.5), (4.45, -28.9), (4.0, -26.2)): tuberia([(x, y, za + .1), (x, y, -20.6), (X1 - .2, y, -20.6)], .10 if y != 4.0 else .14, H('#8a6a50') if y > 4.3 else OX)
tuberia([(-29.5, 4.2, -26), (-29.5, .1, -26)], .08); tuberia([(-13, 4.0, -20.6), (-13, .1, -20.6)], .10); O.torno((-13, 1.35, -20.42), [(.20, .0), (.22, .02), (.20, .04), (.18, .02), (.20, 0)], 'pintura', ROJO, 18, Matrix.Rotation(math.pi / 2, 4, 'X')); O.tubo([(-13, 1.35, -20.6), (-13, 1.35, -20.38)], .025, 'oxido', GRIS, 6); O.tubo([(-13.2, 1.35, -20.40), (-12.8, 1.35, -20.40)], .012, 'pintura', ROJO, 5)
for i in range(5): O.caja((-22 + i * 2.8, 4.3, -20.6), (.06, AB_ - 4.25, .06), 'oxido', GRIS, col=False)
# generador
gx, gz = -15.6, -31.6; O.caja((gx, 0, gz), (3.6, .22, 1.7), 'hormigon', MU, bisel=.03, col=False); O.choca((gx, 0, gz), (3.4, 1.8, 1.6)); O.caja((gx - .55, .22, gz), (2.0, 1.25, 1.2), 'pintura', AMAR, bisel=.06, col=False); O.caja((gx + 1.05, .22, gz), (1.1, 1.0, 1.0), 'pintura', H('#4c5a52'), bisel=.05, col=False); O.torno((gx + .5, .85, gz), [(.40, -.12), (.46, -.1), (.46, .1), (.40, .12)], 'oxido', GRIS, 20, Matrix.Rotation(math.pi / 2, 4, 'Z'))
for i in range(9): O.caja((gx - 1.35 + i * .2, .42, gz + .605), (.09, .75, .03), 'pintura', NEGRO, col=False)
O.caja((gx + 1.1, 1.22, gz + .18), (.8, .75, .45), 'pintura', H('#5b6660'), bisel=.03, col=False); [O.torno((gx + .9 + k * .22, 1.74, gz + .40), [(.075, 0), (.075, .02), (0, .02)], 'papel', BLANCO, 14, Matrix.Rotation(math.pi / 2, 4, 'X')) for k in range(3)]; O.caja((gx + 1.36, 1.35, gz + .43), (.06, .22, .10), 'pintura', ROJO, (-25, 0, 0), .01, col=False); O.caja((gx + .85, 1.4, gz + .41), (.05, .05, .02), 'led_rojo', col=False); tuberia([(gx - 1.0, 1.4, gz), (gx - 1.0, AB_ + .02, gz)], .09, H('#6d6660')); O.texto('GENERADOR', (gx - .5, 1.28, gz + .612), .17, 'plastico', NEGRO, 0, .006, ON)
O.torno((-11.2, 0, -23.6), [(.95, 0), (.95, .12), (.88, .14), (.88, 2.5), (.7, 2.75), (0, 2.85)], 'pintura', H('#6f7f88'), 24); O.choca((-11.2, 0, -23.6), (1.6, 2.8, 1.6)); O.caja((-18.4, 0, -25.4), (2.6, .82, .9), 'madera', tuple(k * .75 for k in MAD), bisel=.02); O.caja((-18.4, .82, -25.4), (2.8, .07, 1.0), 'madera', MAD, bisel=.01, col=False); O.caja((-19.3, .89, -25.3), (.5, .22, .26), 'pintura', ROJO, (0, 12, 0), .02, col=False); O.caja((-17.6, .89, -25.5), (.22, .2, .3), 'oxido', GRIS, bisel=.02, col=False)
for x, z, t in ((-30.2, -18.0, ROJO), (-29.5, -17.4, AZUL), (-30.3, -19.0, H('#4d6b3a')), (-10.4, -17.4, AZUL)): bidon(x, z, t)
cajon(-26.4, -17.6, 1.1, 5); cajon(-25.2, -17.4, .9, -8); cajon(-26.3, -17.6, .7, 14, 1.1); cascotes(-22.2, -22.6, 16, .9, mat='ladrillo'); papeles(-28, -28, -11, -17, 14)
for x, z, on, c in ((-15.6, -28.4, 1, CAL), (-20.2, -20.8 + 1.6, 1, CAL), (-27.4, -23.6, 1, CAL), (-20.6, -27.6, 1, CAL)): O.tubo([(x, AB_ + .02, z), (x, 3.82, z)], .012, 'goma', (1, 1, 1), 4); O.torno((x, 3.5, z), [(.34, 0), (.33, .03), (.16, .18), (.07, .24), (.06, .34), (0, .35)], 'pintura', VERP, 18); O.torno((x, 3.50, z), [(0, 0), (.10, .02), (.2, .09)], 'luz_calida' if on else 'cristal', (1, 1, 1), 12); [O.luz((x, 3.36, z), CAL, 720, 'SPOT', .15, (10, 1.7), (0, -1, 0), 150), O.halo.append(((x, 3.42, z), CAL, .55))] if on else None
roja(X1 - .13, 3.0, -30.25, -90); roja(-20, 3.0, zb - .13, 180); boquete(-22.0, -24.8, mat='hormigon', zona='calderas'); boquete(-12.6, -27.2, mat='hormigon', zona='calderas'); boquete(-29.0, -22.4, mat='hormigon', zona='calderas')
# ================================================================ Ce · enfermería y pasillo
O.zona = 'Ce'; E0, E1, za, zb, AE = 9.4, 27, -38, -20, 3.5; AZ = ('azulejo', 1.9, (.92, .98, .96)); BL = (.90, .92, .90)
O.piso(E0, za, E1, zb, 0, 'azulejo', (.86, .90, .88), paso=1.6); O.piso(9.4, zb, 13.4, 1.8, 0, 'suelo', (.95, 1, .97), paso=1.6)
O.muro((E1 + .2, za - .2), (E1 + .2, zb + .2), AE, .4, 'yeso', (), BL, zocalo=AZ); O.muro((E0, za - .2), (E1, za - .2), AE, .4, 'yeso', (), BL, zocalo=AZ); O.muro((13.4, zb + .1), (E1, zb + .1), AE, .2, 'yeso', (), BL, zocalo=AZ); O.muro((E0 + .06, za), (E0 + .06, 1.8), AE, .12, 'yeso', ((-30.25, 2.44, 0, 2.66),), BL, zocalo=('azulejo', 1.9, (.86, .94, .90))); O.muro((13.5, zb), (13.5, 1.8), AE, .2, 'yeso', ((-7.4, 2.6, 0, 2.6), (-16.2, 2.6, 0, 2.6)), BL, zocalo=ZOC); O.muro((9.4, 1.72), (13.4, 1.72), AE, .16, 'yeso', ((11.4, 2.44, 0, 2.66),), BL, zocalo=ZOC)
O.piso(10.2, 1.6, 12.6, 2.21, .002, 'suelo', (.9, .9, .9), paso=1, col=False); O.piso(E0, za, E1, zb, AE, 'hormigon', (.92, .95, .94), paso=3, techo=True, col=False); O.piso(9.4, zb, 13.6, 1.8, AE, 'hormigon', (.88, .9, .88), paso=3, techo=True, col=False)
def cama(x, z, g, sab=(.70, .74, .74), rev=False):
    a = math.radians(g); P = lambda dx, y, dz: (x + dx * math.cos(a) + dz * math.sin(a), y, z - dx * math.sin(a) + dz * math.cos(a))
    for sx in (-.42, .42):
        for sz in (-.95, .95): O.tubo([P(sx, .06, sz), P(sx, .62 if sz > 0 else .62, sz)], .018, 'pintura', BLANCO, 7); O.torno(P(sx, .06, sz), [(0, -.02), (.055, -.02), (.055, .02), (0, .02)], 'goma', (1, 1, 1), 10, Matrix.Rotation(math.pi / 2, 4, 'Z'))
        O.tubo([P(sx, .60, -.95), P(sx, .60, .95)], .02, 'pintura', BLANCO, 7); O.tubo([P(sx, .62, -.5), P(sx, .92, -.45), P(sx, .92, .35), P(sx, .62, .4)], .012, 'oxido', GRIS, 6)
    for sz, h in ((-.97, 1.05), (.97, .85)): O.tubo([P(-.42, .55, sz), P(-.42, h, sz), P(.42, h, sz), P(.42, .55, sz)], .018, 'pintura', BLANCO, 7); O.caja(P(0, .66, sz), (.80, h - .72, .02), 'pintura', BLANCO, (0, g, 0), col=False)
    O.caja(P(0, .60, 0), (.84, .14, 1.88), 'papel', sab, (0, g, 0), .045, col=False); O.caja(P(0, .73, -.68), (.56, .10, .36), 'papel', (.82, .84, .82), (4, g, 0), .04, col=False); O.caja(P(.03, .735, .30), (.90, .035, 1.15), 'papel', tuple(k * .8 for k in sab) if not rev else (.36, .10, .08), (0, g + R.uniform(-4, 4), 0), .015, col=False); O.choca((x, 0, z), (.95, .95, 2.0), (0, g, 0))
def biombo(x, z, g):
    a = math.radians(g); n = 26; d = V((math.cos(a), 0, -math.sin(a))); la = V((math.sin(a), 0, math.cos(a))); vs = [tuple(V((x, y, z)) + d * (-1.0 + 2.0 * i / n) + la * math.sin(i * 1.5) * .05) for y in (.35, 1.95) for i in range(n + 1)]; O.caras(vs, [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], 'plastico', (.60, .74, .70), None, True); O.caras([tuple(V(v) - la * .008) for v in vs], [(i + 1, i, n + 1 + i, n + 2 + i) for i in range(n)], 'plastico', (.60, .74, .70), None, True)
    O.tubo([tuple(V((x, 1.97, z)) - d * 1.05), tuple(V((x, 1.97, z)) + d * 1.05)], .014, 'oxido', GRIS, 6)
    for s in (-1.05, 1.05): p = V((x, 0, z)) + d * s; O.tubo([tuple(p + V((0, .02, 0))), tuple(p + V((0, 1.98, 0)))], .014, 'oxido', GRIS, 6); O.tubo([tuple(p + la * .25 + V((0, .02, 0))), tuple(p - la * .25 + V((0, .02, 0)))], .014, 'oxido', GRIS, 6)
    O.choca((x, 0, z), (2.1, 1.9, .10), (0, g, 0))
def armario(x, z, g, w=1.6, h=2.05):
    a = math.radians(g); d = V((math.sin(a), 0, math.cos(a))); O.caja((x, 0, z), (w, h, .42), 'pintura', (.80, .84, .82), (0, g, 0), .02); la = V((d.z, 0, -d.x))
    for s in (-1, 1): p = V((x, 0, z)) + la * s * w / 4 + d * .215; O.caja((p.x, .95, p.z), (w / 2 - .06, h - 1.05, .02), 'cristal', (1, 1, 1), (0, g, 0), col=False); O.caja((p.x, .08, p.z), (w / 2 - .05, .80, .02), 'pintura', (.86, .9, .88), (0, g, 0), .008, col=False); q = p + d * .02 - la * s * (w / 4 - .07); O.caja((q.x, 1.3, q.z), (.02, .14, .025), 'oxido', GRIS, (0, g, 0), col=False)
for i in range(4): cama(16.0 + i * 2.7, -21.4, 180, (.68, .73, .74), i == 2); biombo(17.35 + i * 2.7, -21.5, 90) if i < 3 else None
for i in range(3): cama(12.4 + i * 2.7, -36.4, 0, (.70, .72, .66), i == 1)
# tabique con ventana, mostrador y camillas en medio
O.muro((17.4, -34), (17.4, -26.6), AE, .16, 'yeso', ((-30.3, 2.6, 1.05, 2.45),), BL, zocalo=('azulejo', 1.05, (.92, .98, .96))); O.caja((17.4, 1.02, -30.3), (.30, .05, 2.7), 'madera', MAD, bisel=.01, col=False); [O.caja((17.4, 1.05, -31.6 + i * .65), (.05, 1.4, .05), 'pintura', VERP, col=False) for i in range(5)]
O.caja((13.6, 0, -27.6), (.7, 1.08, 3.0), 'plastico', (.72, .78, .74), bisel=.03); O.caja((13.6, 1.08, -27.6), (.85, .05, 3.2), 'madera', MAD, bisel=.01, col=False); [O.caja((13.6 + R.uniform(-.2, .2), 1.13 + i * .012, -28.4 + R.uniform(-.1, .1)), (.22, .012, .3), 'papel', (.8, .8, .74), (0, R.uniform(0, 60), 0), col=False) for i in range(9)]; O.caja((13.6, 1.13, -27.0), (.34, .30, .30), 'plastico', (.55, .54, .48), (0, 70, 0), .03, col=False)
cama(21.9, -26.9, 82, (.68, .73, .74), True); biombo(23.4, -31.6, 74); silla(15.0, -31.2, 200, True); cama(15.2, -32.6, 10)
# quirófano: mesa y lámpara; nevera del suero
qx, qz = 20.6, -30.2; O.caja((qx, 0, qz), (.7, .1, 1.0), 'oxido', GRIS, bisel=.02, col=False); O.cil((qx, .1, qz), .13, .68, 'oxido', H('#a9adae'), 14); O.caja((qx, .78, qz), (.72, .12, 2.1), 'goma', (1.6, 1.7, 1.7), bisel=.04, col=False); O.choca((qx, 0, qz), (.75, .92, 2.1)); O.tubo([(qx, AE + .02, qz), (qx, 2.75, qz), (qx + .35, 2.55, qz)], .03, 'pintura', BLANCO, 8); O.torno((qx + .0, 2.42, qz), [(.44, 0), (.42, .06), (.2, .16), (0, .18)], 'pintura', BLANCO, 24); [O.torno((qx + math.cos(a) * .26, 2.415, qz + math.sin(a) * .26), [(0, 0), (.09, .01)], 'luz_fria', (1, 1, 1), 12) for a in [k * 1.0472 for k in range(6)]]; O.luz((qx, 2.32, qz), (.86, .95, 1), 420, 'SPOT', .25, (7, 1.7), (0, -1, 0), 140); O.halo.append(((qx, 2.38, qz), (.86, .95, 1), .7))
O.caja((qx - 1.4, 0, qz + .2), (.5, .82, .8), 'oxido', H('#b3b7b6'), bisel=.02); [O.caja((qx - 1.4 + R.uniform(-.15, .15), .82, qz + .2 + R.uniform(-.3, .3)), (.02, .012, .16), 'oxido', GRIS, (0, R.uniform(0, 90), 0), col=False) for i in range(7)]
O.caja((26.4, 0, -30.2), (1.0, .95, 2.2), 'pintura', (.86, .9, .88), bisel=.03); O.caja((26.55, .95, -30.2), (.7, 1.15, 1.5), 'oxido', H('#c0c4c3'), bisel=.03, col=False); O.caja((26.19, 1.02, -30.2), (.03, 1.0, 1.36), 'pintura', NEGRO, bisel=.01, col=False); O.texto('SUERO', (26.19, 2.16, -30.2), .20, 'plastico', H('#2c6f62'), -90, .01, ON); O.luz((25.7, 1.6, -30.2), (.35, 1, .75), 40, 'POINT', .1, (4, .9)); O.caja((26.18, 1.96, -30.2), (.04, .03, 1.3), 'led', col=False)
armario(14.9, -37.74 + .0, 0) if 0 else None; armario(20.4, -37.75, 0); armario(22.4, -37.75, 0); armario(26.75, -24.6, -90); armario(26.75, -35.4, -90); O.caja((11.0, 0, -22.6), (.8, .78, 1.7), 'madera', MAD, bisel=.02); silla(12.0, -22.4, -90); [O.caja((11.0, .78 + i * .03, -22.9), (.24, .03, .32), 'papel', (.8, .78, .7), (0, R.uniform(-20, 20), 0), col=False) for i in range(6)]
for x, z in ((15.4, -24.9), (24.2, -27.4)): O.tubo([(x, .04, z), (x, 1.95, z)], .013, 'oxido', GRIS, 7); O.tubo([(x - .14, 1.95, z), (x + .14, 1.95, z)], .010, 'oxido', GRIS, 5); O.torno((x + .12, 1.60, z), [(0, 0), (.045, .02), (.05, .2), (.02, .26), (.008, .35), (0, .35)], 'plastico', (.7, .85, .8), 10); [O.tubo([(x, .06, z), (x + math.cos(a) * .26, .02, z + math.sin(a) * .26)], .012, 'oxido', GRIS, 5) for a in [k * 1.2566 for k in range(5)]]
for x, z, on in ((12.6, -24, 1), (18.4, -24.4, 1), (24.0, -24.4, 0), (13.2, -33.6, 1), (24.4, -34, 1), (18.6, -34.6, 0)): fluor(x, AE - .07, z, 0, bool(on), 170, (.80, .96, 1), 8, 1.2)
for z, on in ((-2.2, 1), (-8.2, 0), (-13.4, 1), (-18.4, 0)): fluor(11.4, AE - .07, z, 90, bool(on), 130, VERD, 7, 1.1)
tuberia([(13.2, 3.2, zb), (13.2, 3.2, 1.6)], .06, H('#8a6a50')); tuberia([(9.75, 3.25, zb), (9.75, 3.25, 1.6)], .08); O.texto('ENFERMERIA', (E0 + .125, 2.95, -30.25), .30, 'plastico', H('#a8382c'), 90, .008, ON) ; O.caja((11.6, 0, -4.8), (.6, .9, 1.9), 'papel', (.62, .66, .66), (0, 14, 0), .05) if 0 else cama(12.55, -11.6, 6); papeles(10, -37, 26, -21, 26); papeles(9.8, -19, 13, 1, 16); silla(10.2, -5.6, 80, True); boquete(16.6, -28.6, mat='azulejo', zona='enfermeria'); boquete(23.6, -33.2, mat='azulejo', zona='enfermeria'); boquete(11.4, -8.4, mat='suelo', zona='enfermeria')
# ================================================================ Cd · duchas
O.zona = 'Cd'; D0, D1, za, zb = 13.6, 25, -19.6, -4; AZD = (.74, .86, .82)
O.piso(D0, za, D1, zb, 0, 'azulejo', (.60, .68, .64), paso=1.4)
O.piso(13.38, -8.7, 13.62, -6.1, .002, 'azulejo', (.6, .68, .64), paso=1, col=False); O.piso(13.38, -17.5, 13.62, -14.9, .002, 'azulejo', (.6, .68, .64), paso=1, col=False)
for a, b, h in (((D1 + .1, za), (D1 + .1, zb), ()), ((D0, zb + .1), (D1 + .2, zb + .1), ()), ((D0, za - .1), (D1 + .2, za - .1), ()), ((D0 + .03, za), (D0 + .03, zb), ((-7.4, 2.6, 0, 2.6), (-16.2, 2.6, 0, 2.6)))): O.muro(a, b, 3.3, .2 if a[0] != D0 + .03 else .06, 'azulejo', h, AZD)
O.piso(D0, za, D1, zb, 3.3, 'hormigon', (.6, .64, .62), paso=3, techo=True, col=False)
for x in (17.4, 21.2):
    O.caja((x, 0, -11.8), (.16, 2.1, 8.4), 'azulejo', AZD, col=False, mundo=True); O.choca((x, 0, -11.8), (.16, 2.1, 8.4)); O.caja((x, 2.1, -11.8), (.20, .06, 8.5), 'hormigon', MU, col=False)
    for s in (-1, 1): tuberia([(x + s * .14, 2.0, -15.8), (x + s * .14, 2.0, -7.8)], .025, H('#a9adae'), bridas=False); [(O.tubo([(x + s * .14, 2.0, z), (x + s * .30, 2.10, z), (x + s * .42, 2.04, z)], .014, 'oxido', H('#a9adae'), 6), O.torno((x + s * .43, 1.98, z), [(.07, 0), (.06, .03), (.015, .06), (0, .06)], 'oxido', H('#a9adae'), 12), O.torno((x + s * .10, 1.1, z), [(.03, 0), (.028, .05), (0, .05)], 'laton', (1, 1, 1), 10, Matrix.Rotation(-s * math.pi / 2, 4, 'Z'))) for z in (-15, -13.2, -11.4, -9.6, -8.2)]
for z in (-15.5, -11.8, -8.0): O.caja((19.3, .001, z), (.4, .012, .4), 'oxido', OX, col=False)
O.caja((24.6, 0, -11.8), (.42, .46, 6.0), 'madera', MAD, bisel=.02); [O.caja((24.86, 1.6, -14.2 + i * .8), (.10, .05, .05), 'oxido', GRIS, col=False) for i in range(7)]; [O.caja((24.80, 1.05, -14.2 + i * 1.6), (.06, .55, .34), 'papel', (.66, .68, .62), (0, 0, 0), .02, col=False) for i in range(4)]
fluor(15.4, 3.23, -11.8, 90, True, 90, VERD, 7, 1.0); fluor(19.3, 3.23, -8.0, 0, False); fluor(23.0, 3.23, -14.6, 90, True, 110, (.6, 1, .85), 7, 1.0); roja(D0 + .06, 2.8, -16.2, 90); boquete(19.3, -17.9, mat='azulejo', zona='enfermeria'); boquete(23.0, -6.2, mat='azulejo', zona='enfermeria')
# ================================================================ guardar
P = lambda id, n, pr, x, z, g, zs, **k: dict(id=id, nombre=n, precio=pr, p=[x, 0, z], g=g, ancho=2.44, zonas=zs, **k)
EX = dict(nombre='Penal del Percebe', zonas=['Cp', 'Cg', 'Cc', 'Cb', 'Ce', 'Cd'], suelos=['Cp', 'Cg', 'Ce'], secas=['Cg', 'Cc', 'Cb', 'Ce', 'Cd'], costa=True, agua=False, techos=[[-31.4, -38.4, 27.4, -16.6], [-31.4, -11.1, 27.4, 2.2], [-31.4, -16.6, -1.85, -11.1], [1.85, -16.6, 27.4, -11.1]], inicio=[1.0, 24.5, 6], limites=[-31, -38, 27, 33.8], alto=5.4, zonas0=['patio'],
    sondas=[[[0, 4, 15], [38, 12, 27], False], [[0, 4.2, -18], [18.4, 9.2, 40], True], [[-20.2, 2.1, -7.1], [21.8, 4.4, 18], True], [[-20.2, 2.5, -25.2], [21.8, 5.2, 17.8], True], [[18.2, 1.7, -29], [17.8, 3.6, 18.2], True], [[11.4, 1.7, -9], [4.2, 3.6, 22], True]],
    charcos=[[-.3, -14.2, 3.1, 1], [-2.9, -7.6, 1.5, 0], [2.5, -26.0, 1.9, 0], [-1.2, -31.5, 1.7, 0], [1.6, -5.0, 1.2, 0], [-3.2, -20.2, 1.4, 0]], humo=[[[0, 4.2, -18], [18.4, 8.6, 40], .009]],
    municion=[[-2.6, 26.6, 0], [-3.3, -21.4, 90], [-22.6, -15.3, 0], [-24.0, -26.4, 90], [25.9, -27.6, -90]],
    armas=[['subfusil', 4.6, 1.42, 2.24, 0], ['sg4', -10.4 + .9, 1.42, -4.2, -90], ['escopeta', -9.55, 1.42, -13.4, -90], ['precision', 0, 1.42, -37.76, 0], ['ametralladora', -20.6, 1.42, -33.96, 0], ['asalto', -18.0, 1.42, 13.2, 90], ['tambor', 9.52, 1.42, -14.8, 90]],
    puertas=[P('galeria', 'Abrir la galería', 750, 0, 2.62, 0, ['galeria']), P('comedor', 'Abrir el comedor', 750, -13, 2.62, 0, ['comedor']), P('paso', 'Abrir el paso', 750, -9.64, -8.65, 90, ['comedor', 'galeria']), P('calderas', 'Abrir las calderas', 1000, -20, -15.66, 0, ['calderas', 'comedor']), P('tuneles', 'Abrir las calderas', 1000, -9.64, -30.25, 90, ['calderas', 'galeria']), P('enfermeria', 'Abrir la enfermería', 0, 9.72, -30.25, 90, ['enfermeria', 'galeria'], luz=True), P('pasillo', 'Abrir el pasillo', 0, 11.4, 2.62, 0, ['enfermeria'], luz=True), P('salida', '', -1, 0, 27.55, 0, [])],
    generador=[-14.5, 0, -30.3], suero=[26.05, .97, -30.2], radio=[11.3, 0, 21.5], salida=[0, 0, 29.6],
    tomas=[[[-15, 1.6, 21], [-12.4, 1.8, 20.4], [6, 5, 2]], [[-1.6, 1.5, -.4], [-1.2, 1.7, -3.4], [.6, 3.0, -36]], [[13.2, 1.5, -26.4], [14.6, 1.6, -27.2], [25, 1.2, -31]]])
revisa.flotantes(O); ob = O.objetos(); O.choques(O.col, 'col_solido')
import claves; claves.pon(O.luces, 'prision'); EX['humo'] = EX.get('humo', []) + claves.HUMO['prision']; json.dump(dict(luces=O.luces, halos=O.halo, bocas=O.bocas, col=O.col, **EX), open(A + 'prision_luces.json', 'w')); por = {}
for (z, m), o in ob.items(): por[z] = por.get(z, 0) + sum(len(p.vertices) - 2 for p in o.data.polygons)
print('TRIANGULOS', sum(por.values()), por, 'luces', len(O.luces), 'vivas', sum(1 for l in O.luces if l['godot']), 'halos', len(O.halo)); print('MATERIALES', sorted({m for _, m in ob})); bpy.ops.wm.save_as_mainfile(filepath=A + 'prision.blend')
