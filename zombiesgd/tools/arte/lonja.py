"""Mapa «La Lonja»: blender -b --python lonja.py  ->  ~/shrimp-arte/lonja.blend (geometría y luces, sin hornear)"""
import sys, os, math, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; from piezas import *
bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); R = O.rng; A = os.path.expanduser('~/shrimp-arte/')
FU = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/fonts/')
def H(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
AZUL, VERDE, ROJO, AMAR, BLANCO, NEGRO, GRIS, NARANJA = H('#2f5f86'), H('#47705c'), H('#a8382c'), H('#d9a832'), H('#dfe0da'), H('#26282a'), H('#85888a'), H('#d9702a')
MAD = H('#c0a07a')
# ================================================================ utilería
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
def pez(c, L, g=0, tumb=0, cola=True, t=None):
    """atún / merluza: cuerpo de torno ovalado con aletas"""
    t = t or R.choice([H('#8fa0ad'), H('#7b8c99'), H('#a4aeb2')]); M = Matrix.Translation(V(c)) @ Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Rotation(math.radians(tumb), 4, 'X')
    vs = []; fs = []; pr = [(0, .0), (.045, .03), (.085, .10), (.115, .22), (.125, .36), (.115, .52), (.08, .70), (.04, .86), (.014, .95)]; n = 8
    for r, h in pr:
        for k in range(n): a = 2 * math.pi * k / n; vs.append((math.cos(a) * r * L * .62, math.sin(a) * r * L, (h - .5) * L))
    fs = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(pr) - 1) for k in range(n)]; 
    for lomo in (True, False): O.caras(vs, [f for i, f in enumerate(fs) if ((i % n) < n / 2) == lomo], 'pescado', tuple(k * .62 for k in t) if lomo else tuple(min(1, k * .55 + .5) for k in t), M, True)
    def aleta(q): O.caras([(e, a * L, b * L) for e in (-.003, .003) for a, b in q], [tuple(range(len(q)))[::-1], tuple(range(len(q), 2 * len(q)))], 'pescado', tuple(k * .6 for k in t), M)
    aleta([(0, .43), (.16, .56), (.02, .50), (-.16, .56)]); aleta([(.10, -.16), (.20, -.02), (.10, .02)]); aleta([(-.10, .0), (-.19, .10), (-.09, .12)])
def caja_pez(x, z, y=0, g=0, lleno=True, t=None, L=.8):
    t = t or R.choice([H('#d8dcd8'), H('#3f78a8'), H('#c9d0cf'), H('#d9702a')]); a = math.radians(g); c, s = math.cos(a), math.sin(a); P = lambda dx, dz: (x + dx * c + dz * s, z - dx * s + dz * c); W = L * .6; h = .2
    O.caja((x, y, z), (L, .02, W), 'plastico', t, (0, g, 0))
    for dx, dz, lx, lz in ((0, W / 2, L, .025), (0, -W / 2, L, .025), (L / 2, 0, .025, W), (-L / 2, 0, .025, W)): q = P(dx, dz); O.caja((q[0], y, q[1]), (lx, h, lz), 'plastico', t, (0, g, 0)); O.caja((q[0], y + h - .03, q[1]), (lx + .03, .03, lz + .03), 'plastico', t, (0, g, 0))
    if lleno:
        O.caja((x, y + .02, z), (L - .04, h * .62, W - .04), 'hielo', (1, 1, 1), (0, g, 0))
        for i in range(4): q = P(R.uniform(-.06, .06), -W * .33 + i * W * .22); pez((q[0], y + h * .85, q[1]), L * R.uniform(.72, .88), g + 90 + R.uniform(-9, 9), R.uniform(-10, 10))
def pila_cajas(x, z, n, g=0, y=0, lleno=True):
    t = R.choice([H('#d8dcd8'), H('#3f78a8'), H('#d9702a')])
    for i in range(n): caja_pez(x + R.uniform(-.015, .015), z + R.uniform(-.015, .015), y + i * .205, g + R.uniform(-3, 3), lleno and i == n - 1, t)
    O.choca((x, y, z), (.84, .21 * n, .52), (0, g, 0))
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
def montón_red(x, z, rx, rz, h, t=H('#3f6b52'), y=0):
    vs = []; fs = []; nx, nz = 14, 12
    for k in range(nz + 1):
        for i in range(nx + 1):
            u, w = i / nx * 2 - 1, k / nz * 2 - 1; d = max(0, 1 - (u * u + w * w)); q = h * d ** .6 * (.75 + .5 * noise.noise(V((x + u * 2.1, z + w * 2.1, 1)))) + .05 * noise.noise(V((u * 6, w * 6, x))) * (d > 0); vs.append((x + u * rx, y + max(0, q) + .005, z + w * rz))
    w = nx + 1; fs = [(k * w + i, (k + 1) * w + i, (k + 1) * w + i + 1, k * w + i + 1) for k in range(nz) for i in range(nx)]; O.caras(vs, fs, 'malla', t, None, True, esc=.5)
    O.choca((x, y, z), (rx * 1.2, h * .6, rz * 1.2))
    for _ in range(5): a = R.uniform(0, 6.28); boya((x + math.cos(a) * rx * .6, y + h * .45, z + math.sin(a) * rz * .6), .09, R.choice([NARANJA, BLANCO, AMAR]))
def red_colgada(p0, p1, cae, t=H('#54705c')):
    vs = []; n = 12; m = 5; a, b = V(p0), V(p1)
    for k in range(m + 1):
        for i in range(n + 1): u = i / n; q = a.lerp(b, u); f = abs(math.sin(u * math.pi * 3)); vs.append((q.x + .12 * math.sin(i * 1.7 + k) * k / m, q.y - k / m * cae * (.7 + .3 * f) - .15 * f, q.z + .12 * math.cos(i * 1.3 + k) * k / m))
    fs = [(k * (n + 1) + i, k * (n + 1) + i + 1, (k + 1) * (n + 1) + i + 1, (k + 1) * (n + 1) + i) for k in range(m) for i in range(n)]
    L = (b - a).length; uv = [[((f % (n + 1)) / n * L * 1.1, (f // (n + 1)) / m * cae * 1.1) for f in q] for q in fs]; O.caras(vs, fs, 'red', t, None, True, uv)
def neumatico(c, giro=0): pts = [(c[0] + math.cos(a) * .28 * math.cos(giro), c[1] + math.sin(a) * .28, c[2] + math.cos(a) * .28 * math.sin(giro)) for a in [2 * math.pi * i / 14 for i in range(14)]]; O.tubo(pts, .11, 'goma', (1, 1, 1), 7, cerrado=True)
def norai(x, z): O.torno((x, 0, z), [(.26, 0), (.26, .05), (.15, .08), (.13, .3), (.24, .4), (.25, .47), (.16, .53), (0, .54)], 'oxido', H('#6b6560'), 14); O.choca((x, 0, z), (.4, .5, .4))
def farola(x, z, h=5.6, g=0, enc=True, color=(1, .72, .42), w=800):
    O.torno((x, 0, z), [(.2, 0), (.2, .12), (.13, .2), (.11, .9), (.07, 1.0), (.055, h - .5)], 'pintura', NEGRO, 10); a = math.radians(g); d = V((math.sin(a), 0, math.cos(a)))
    pts = [V((x, h - .5, z)) + V((0, .5 * math.sin(t), 0)) + d * (.9 * (1 - math.cos(t))) for t in [i * math.pi / 2 / 5 for i in range(6)]] ; O.tubo(pts, .04, 'pintura', NEGRO, 7); q = V((x, h, z)) + d * 1.15
    O.torno((q.x, q.y - .12, q.z), [(.30, 0), (.27, .06), (.12, .18), (.05, .22), (0, .22)], 'pintura', NEGRO, 12); O.torno((q.x, q.y - .16, q.z), [(0, 0), (.16, .02), (.22, .06)], 'luz_calida' if enc else 'cristal', (1, 1, 1), 12); O.choca((x, 0, z), (.3, 3, .3))
    if enc: O.luz((q.x, q.y - .35, q.z), color, w, 'SPOT', .18, (13, 2.2), (0, -1, 0), 150)
def aplique(x, y, z, g, color=(1, .74, .45), w=130):
    a = math.radians(g); d = V((math.sin(a), 0, math.cos(a))); p = V((x, y, z)); O.tubo([p, p + d * .25 + V((0, .1, 0)), p + d * .5 + V((0, .02, 0))], .02, 'pintura', NEGRO, 6); q = p + d * .5
    O.torno((q.x, q.y - .16, q.z), [(.22, 0), (.18, .06), (.05, .16), (0, .17)], 'pintura', VERDE, 12); O.torno((q.x, q.y - .17, q.z), [(0, 0), (.09, .01), (.12, .05)], 'luz_calida', (1, 1, 1), 10); O.luz((q.x, q.y - .26, q.z), color, w, 'SPOT', .1, (8, 1.5), (0, -1, 0), 155)
def campana(x, y, z, techo, enc=True, w=330, color=(1, .82, .58)):
    O.tubo([(x, techo, z), (x, y + .3, z)], .012, 'goma', (1, 1, 1), 4); O.torno((x, y, z), [(.34, 0), (.33, .03), (.22, .14), (.09, .2), (.07, .32), (0, .33)], 'pintura', VERDE, 14); O.torno((x, y - .02, z), [(0, 0), (.12, .02), (.2, .08)], 'luz_calida' if enc else 'cristal', (1, 1, 1), 12)
    if enc: O.luz((x, y - .14, z), color, w, 'SPOT', .16, (11, 2.0), (0, -1, 0), 140)
def fluor(x, y, z, L=1.2, g=0, color=(.75, .92, 1), w=60, mat='luz_fria'):
    O.caja((x, y, z), (L + .1, .06, .16) if g == 0 else (.16, .06, L + .1), 'pintura', BLANCO, col=False)
    for d in (-.04, .04): O.tubo([(x - L / 2, y - .02, z + d), (x + L / 2, y - .02, z + d)] if g == 0 else [(x + d, y - .02, z - L / 2), (x + d, y - .02, z + L / 2)], .018, mat, (1, 1, 1), 6)
    O.luz((x, y - .08, z), color, w, 'AREA', godot=(8, 1.3), dirc=(0, -1, 0), area=(L, .15) if g == 0 else (.15, L))
def viga(p0, p1, a=.2, t=VERDE, mat='pintura'):
    """perfil en H entre dos puntos"""
    a0, b0 = V(p0), V(p1); d = b0 - a0; L = d.length; z = d.normalized(); up = V((0, 1, 0)) if abs(z.y) < .9 else V((1, 0, 0)); x = up.cross(z).normalized(); y = z.cross(x); M = Matrix((x, y, z)).transposed().to_4x4(); M.translation = (a0 + b0) / 2
    for c, s in (((0, a / 2, 0), (a, .02, L)), ((0, -a / 2, 0), (a, .02, L)), ((0, 0, 0), (.015, a, L))):
        q = [(c[0] + i * s[0] / 2, c[1] + j * s[1] / 2, c[2] + k * s[2] / 2) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]; O.caras(q, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], mat, t, M)
def persiana(x0, x1, z, h, t, abierta=0.0, puerta=None):
    if puerta: O.puerta = puerta
    n = int((h - abierta) / .11)
    for i in range(n): O.caja(((x0 + x1) / 2, abierta + i * .11, z), (x1 - x0, .1, .05), 'persiana', t, (14, 0, 0), col=False, mundo=True)
    O.caja(((x0 + x1) / 2, abierta, z), (x1 - x0, .08, .09), 'oxido', GRIS, col=False); O.puerta = None
    if not puerta: O.choca(((x0 + x1) / 2, 0, z), (x1 - x0, h, .15))
def charco(x, z, r): pass

# ================================================================ A · MUELLE
O.zona = 'A'
O.piso(-24, 8, 24, 21.3, 0, 'muelle', paso=1.5); 
for i in range(32): O.caja((-23.25 + i * 1.5, -.35, 21.65), (1.485, .41, .72), 'hormigon', (.8, .8, .78), bisel=.03, col=False, mundo=False)   # borde de sillares
O.choca((0, -.5, 21.65), (48, .56, .72)); O.caja((0, -3, 21.8), (48, 2.7, .4), 'hormigon', (.4, .45, .4), col=False, mundo=True)
for i in range(9): neumatico((-20 + i * 5, -.75, 22.12))
for x in (-20, -13, -6, 1, 8, 15, 21): norai(x, 20.7)
for z in (11.2, 13.2): O.caja((0, -.02, z), (48, .045, .07), 'oxido', H('#7a7672'), col=False)          # raíles de la grúa
# fachada de la lonja (z = 7.75)
hu = [(-21, 2, 0, 2.5), (-12, 4, 0, 3.4), (0, 4, 0, 3.4), (12, 4, 0, 3.4)] 
O.muro((-30, 7.75), (24.25, 7.75), 7.4, .5, 'ladrillo', hu, (.92, .86, .84), zocalo=('hormigon', .9, (.62, .62, .6)))
for x in (-18.25, -15, -9, -3, 3, 9, 15, 24): O.caja((x, 0, 8.12), (.62, 7.4, .3), 'ladrillo', (.8, .74, .72), bisel=.02, col=True, mundo=True)
O.caja((-3, 7.2, 8.05), (54.5, .28, .8), 'hormigon', (.7, .7, .68), bisel=.04, col=False); O.caja((-3, 7.48, 8.0), (54.5, .7, .4), 'ladrillo', (.8, .74, .72), col=False, mundo=True); O.caja((-3, 8.18, 8.0), (54.5, .12, .55), 'hormigon', (.7, .7, .68), bisel=.03, col=False)
O.caja((-3, 4.1, 8.03), (54.5, .16, .12), 'hormigon', (.7, .7, .68), bisel=.02, col=False)
for x in (-16.6, -12, -6, 0, 6, 12, 19.5):   # ventanales altos en arco
    w = 2.2 if x not in (-16.6, 19.5) else 1.6; O.caja((x, 4.75, 8.0), (w, 1.7, .04), 'ventana' if x in (-6, 0, 12) else 'cristal', (1, 1, 1), col=False)
    for i in range(5): O.caja((x - w / 2 + i * w / 4, 4.75, 8.04), (.05, 1.7, .06), 'pintura', NEGRO, col=False)
    for yy in (4.75, 5.3, 5.85, 6.42): O.caja((x, yy, 8.04), (w, .05, .06), 'pintura', NEGRO, col=False)
    O.caja((x, 4.62, 8.12), (w + .3, .12, .3), 'hormigon', (.7, .7, .68), bisel=.02, col=False); O.caja((x, 6.45, 8.06), (w + .3, .24, .16), 'hormigon', (.7, .7, .68), bisel=.03, col=False)
persiana(-14, -10, 7.75, 3.4, AZUL); persiana(10, 14, 7.75, 3.4, AZUL); persiana(-2, 2, 7.75, 3.4, AZUL, 0, 'puerta0')
for x in (-12, 0, 12):
    for sx in (-1, 1): O.caja((x + sx * 2.1, 0, 8.05), (.22, 3.5, .16), 'pintura', NEGRO, bisel=.015, col=False)
    O.caja((x, 3.4, 8.12), (4.4, .36, .3), 'pintura', NEGRO, bisel=.02, col=False); aplique(x - 1.3, 4.0, 8.1, 0); aplique(x + 1.3, 4.0, 8.1, 0) if x != -12 else None
    O.texto(str({-12: 1, 0: 2, 12: 3}[x]), (x, 2.4, 8.0) if x else (2.9, 2.4, 8.03), .8, 'plastico', BLANCO, 0, .01, FU + 'BlackOpsOne.ttf')
O.texto('LONJA DE PUNTA ROJA', (0, 9.1, 8.0), .95, 'neon_rojo', (1, 1, 1), 0, .12, FU + 'BlackOpsOne.ttf')
for i in range(13): O.caja((-7.8 + i * 1.3, 8.3, 7.85), (.05, 1.3, .05), 'oxido', GRIS, col=False)
for y in (8.75, 9.4): O.caja((0, y, 7.84), (16.2, .05, .05), 'oxido', GRIS, col=False)
O.luz((-4, 9.1, 9.0), (1, .16, .10), 95, 'AREA', dirc=(0, -.55, 1), area=(7, 1), godot=(12, .7)); O.luz((4, 9.1, 9.0), (1, .16, .10), 95, 'AREA', dirc=(0, -.55, 1), area=(7, 1))
O.puerta = 'puerta1'; O.caja((-21, 0, 7.75), (2, 2.5, .08), 'madera', H('#7d9a8a'), col=False); [O.caja((-21, y, 7.82), (1.9, .14, .06), 'madera', H('#5d7568'), col=False) for y in (.3, 1.2, 2.1)]; O.puerta = None
O.caja((-21, 2.5, 8.0), (2.5, .3, .25), 'hormigon', (.7, .7, .68), bisel=.03, col=False); aplique(-21, 3.5, 8.05, 0, w=110)
# cierre oeste: contenedores apilados; este: caseta y silo de hielo
def contenedor(x, y, z, t, g=90, L=6.06):
    n = 30; lar = L / n
    O.caja((x, y, z), (2.4, 2.55, L - .02) if g == 90 else (L - .02, 2.55, 2.4), 'pintura', tuple(k * .8 for k in t), col=True)
    for i in range(n):
        d = -L / 2 + (i + .5) * lar
        for s in (-1, 1): O.caja((x + s * 1.2, y + .12, z + d) if g == 90 else (x + d, y + .12, z + s * 1.2), (.05, 2.3, lar * .5) if g == 90 else (lar * .5, 2.3, .05), 'pintura', t, col=False)
    for a in (-1, 1):
        for s in (-1, 1): O.caja((x + s * 1.19, y, z + a * (L / 2 - .07)) if g == 90 else (x + a * (L / 2 - .07), y, z + s * 1.19), (.14, 2.6, .14), 'pintura', t, bisel=.01, col=False)
        for yy in (0, 2.46): O.caja((x, y + yy, z + a * (L / 2 - .07)) if g == 90 else (x + a * (L / 2 - .07), y + yy, z), (2.4, .14, .14) if g == 90 else (.14, .14, 2.4), 'pintura', t, bisel=.01, col=False)
        for s in (-.8, -.3, .3, .8): O.tubo([(x + s, y + .1, z + a * L / 2 + a * .03), (x + s, y + 2.45, z + a * L / 2 + a * .03)] if g == 90 else [(x + a * L / 2 + a * .03, y + .1, z + s), (x + a * L / 2 + a * .03, y + 2.45, z + s)], .02, 'oxido', GRIS, 6)
contenedor(-25.3, 0, 11.4, ROJO); contenedor(-25.3, 0, 17.8, AZUL); contenedor(-25.3, 2.62, 11.9, VERDE); contenedor(-25.2, 2.62, 18.3, H('#8a5a2a')); contenedor(-25.3, 5.24, 15.0, BLANCO)
O.muro((24.25, 7.5), (24.25, 22), 4.2, .5, 'hormigon', (), (.7, .72, .7)); 
for i in range(6): O.tubo([(24.25, 4.2, 8.5 + i * 2.6), (24.25, 5.0, 8.5 + i * 2.6), (23.95, 5.4, 8.5 + i * 2.6)], .03, 'oxido', GRIS, 6)
for h, dx in ((4.45, 0), (4.7, 0), (4.95, 0), (5.2, -.12), (5.38, -.28)): O.tubo([(24.25 + dx, h, 8), (24.25 + dx, h, 22)], .008, 'oxido', GRIS, 4)
# silo de hielo elevado
for sx in (-1, 1):
    for sz in (-1, 1): viga((20.6 + sx * 1.5, 0, 11.6 + sz * 1.5), (20.6 + sx * 1.5, 4, 11.6 + sz * 1.5), .18, GRIS); O.choca((20.6 + sx * 1.5, 0, 11.6 + sz * 1.5), (.2, 3, .2))
for s in (-1, 1): viga((19.1, .3, 11.6 + s * 1.5), (22.1, 3.9, 11.6 + s * 1.5), .08, GRIS); viga((20.6 + s * 1.5, .3, 10.1), (20.6 + s * 1.5, 3.9, 13.1), .08, GRIS)
O.torno((20.6, 3.9, 11.6), [(.35, -1.1), (.4, -1.0), (1.9, .25), (1.95, .35), (1.95, 4.2), (2.0, 4.25), (1.9, 4.4), (.3, 5.3), (0, 5.35)], 'pintura', H('#b9c4c8'), 22); O.texto('HIELO', (20.6, 6.4, 13.56), .9, 'plastico', H('#2f6fa8'), 0, .02, FU + 'BlackOpsOne.ttf')
O.caja((20.6, 0, 11.6), (1.5, .9, 1.2), 'hielo', (1, 1, 1), bisel=.3, col=True)
# grúa del muelle
def grua(x, z):
    for sx in (-1, 1):
        for sz in (-1, 1): viga((x + sx * 1.6, .2, z + sz * 1), (x + sx * 1.0, 5.2, z + sz * .8), .22, AMAR); O.choca((x + sx * 1.55, 0, z + sz * 1), (.3, 3, .3)); O.torno((x + sx * 1.6, .16, z + sz * 1 - .06), [(0, 0), (.17, 0), (.17, .12), (0, .12)], 'oxido', GRIS, 12, Matrix.Rotation(math.pi / 2, 4, 'X'))
    for sz in (-1, 1): viga((x - 1.6, 1.3, z + sz), (x + 1.6, 1.3, z + sz), .14, AMAR) if 0 else None
    O.caja((x, 5.2, z), (2.6, .22, 2.2), 'pintura', AMAR, bisel=.03, col=False); O.caja((x - .3, 5.4, z - .2), (1.5, 1.9, 1.4), 'pintura', AMAR, bisel=.05, col=False); O.caja((x - .3, 6.1, z + .52), (1.2, .85, .04), 'cristal', (1, 1, 1), col=False)
    p0, p1 = V((x + .4, 6.0, z + .7)), V((x + 4.0, 12.0, z + 10)); d = (p1 - p0); la = d.cross(V((0, 1, 0))).normalized() * .35; up = la.cross(d).normalized() * .35
    for q in (la + up, la - up, -la + up, -la - up): O.tubo([p0 + q, p1 + q * .4], .035, 'pintura', AMAR, 6)
    for i in range(12):
        a, b = i / 12, (i + 1) / 12; f = lambda t, q: p0.lerp(p1, t) + q * (1 - .6 * t)
        for q, r in ((la + up, la - up), (la - up, -la - up), (-la - up, -la + up), (-la + up, la + up)): O.tubo([f(a, q), f(b, r)], .016, 'pintura', AMAR, 4, False)
    O.tubo([p1, (p1.x, 4.2, p1.z)], .032, 'goma', (1, 1, 1), 4); O.tubo([(p1.x, 4.2, p1.z), (p1.x, 3.9, p1.z), (p1.x + .12, 3.7, p1.z), (p1.x, 3.55, p1.z), (p1.x - .12, 3.68, p1.z)], .035, 'oxido', GRIS, 7); O.tubo([(x - .3, 7.3, z), p1], .028, 'goma', (1, 1, 1), 4)
grua(13, 12.2)
for x, g in ((-17, 180), (-5.5, 180), (6.5, 180), (17.5, 180)): farola(x, 19.4, 5.6, g, x != 6.5)
# trastos del muelle
for x, z, n, g in ((-8, 9.2, 5, 4), (-7.1, 9.25, 4, -3), (-8, 9.85, 3, 0), (4.6, 9.2, 6, 90), (5.25, 9.3, 4, 88), (-16.2, 16.4, 3, 30), (9.2, 17.4, 5, 10), (10.1, 17.5, 3, 5), (9.3, 18.0, 2, 0)): pila_cajas(x, z, n, g)
pale(-3.6, 17.6, 0, 12, True); [caja_pez(-3.9 + i * .82 - (.1 * (k % 2)), 17.35 + j * .5, .14 + k * .205, 12, k == 1) for i in range(1) for j in range(2) for k in range(2)]
montón_red(-11, 16.9, 1.7, 1.2, .8); montón_red(2.6, 16.6, 1.3, 1.1, .6, H('#2e5d78')); cuerda((-14.2, 0, 20.1)); cuerda((-.6, 0, 19.8), .36, 6); cuerda((16.6, 0, 20.2))
for x, z, t in ((-17.6, 9.3, AZUL), (-17.0, 9.7, ROJO), (-17.7, 10.0, AZUL), (7.8, 9.4, H('#4d6b3a')), (22.8, 15.5, AZUL), (23.2, 16.2, ROJO)): bidon(x, z, t)
bidon(14.8, 17.1, ROJO, True); cajon(16.4, 9.4, 1.0, 5); cajon(17.5, 9.5, .85, -8); cajon(16.8, 9.45, .7, 20, 1.0); cajon(-22.6, 20.2, .9, 10); cajon(22.5, 19.8, 1.0, 0)
for i in range(7): boya((-12.6 + R.uniform(-.5, .5), 0, 18.6 + R.uniform(-.3, .3)), R.uniform(.14, .24), R.choice([NARANJA, NARANJA, BLANCO]))
for i in range(16): pez((R.uniform(-9, 11), .05, R.uniform(10, 19)), R.uniform(.25, .45), R.uniform(0, 360))
# carretilla
O.caja((-1.6, .28, 13.6), (1.1, .05, 1.9), 'pintura', ROJO, (0, 24, 0), .01, col=False); O.choca((-1.6, 0, 13.6), (1.1, .35, 1.9), (0, 24, 0)); [caja_pez(-1.5 - .3 * i, 13.3 + .55 * i, .33, 24 + 4 * i) for i in range(2)]
O.tubo([(-2.4, .3, 14.6), (-2.75, 1.05, 15.0), (-2.0, 1.05, 15.3), (-1.55, .3, 14.95)], .022, 'pintura', ROJO, 6)
for dx, dz in ((-.75, .4), (.1, .78), (-.1, -.75), (.75, -.4)): O.torno((-1.6 + dx * .9, .13, 13.6 + dz * 1.0), [(0, -.04), (.13, -.04), (.13, .04), (0, .04)], 'goma', (1, 1, 1), 10, Matrix.Rotation(math.radians(24), 4, 'Y') @ Matrix.Rotation(math.pi / 2, 4, 'Z'))
# ---- el pesquero «Santa Gamba»
def pesquero(cx, cz, y0):
    L, B = 19, 5.6; n = 26; anillos = []
    def casco(u):
        t = abs(u); sh = 2.3 + 1.5 * max(0, u) ** 2 + .5 * max(0, -u) ** 2
        w = B / 2 * (1 - max(0, (u - .25) / .75) ** 2.3) * (1 - .22 * max(0, (-u - .5) / .5) ** 2); q = B / 2 * .55 * (1 - max(0, (u - .05) / .95) ** 1.5) * (1 - .4 * max(0, -u - .3))
        return [(-w * 1.02, sh), (-w, sh * .72), (-w * .93, .9), (-q, 0), (0, -.7), (q, 0), (w * .93, .9), (w, sh * .72), (w * 1.02, sh)]
    P = []; m = 9
    for i in range(n + 1):
        u = -1 + 2 * i / n; P.append([(cx + u * L / 2 + .9 * max(0, u) ** 3 * h / 3, y0 + h, cz + w) for w, h in casco(u)])
    def franja(k0, k1, mat, t):
        vs = [p for a in P for p in a]; fs = [(i * m + k, i * m + k + 1, (i + 1) * m + k + 1, (i + 1) * m + k) for i in range(n) for k in range(k0, k1)]; O.caras(vs, fs, mat, t, None, True, mundo=True)
    franja(0, 2, 'pintura', H('#2b5f7d')); franja(6, 8, 'pintura', H('#2b5f7d')); franja(2, 6, 'pintura', H('#7c2f24')); O.caras([p for p in P[0]], [tuple(range(m))], 'pintura', H('#2b5f7d'), mundo=True)
    for s in (0, 8): O.tubo([a[s] for a in P], .07, 'pintura', BLANCO, 6); O.tubo([(a[s + (1 if s == 0 else -1)][0], a[s + (1 if s == 0 else -1)][1], a[s + (1 if s == 0 else -1)][2]) for a in P], .05, 'madera', MAD, 5)
    cub = [(a[0][0], a[0][1] - .75, a[0][2]) for a in P] + [(a[8][0], a[8][1] - .75, a[8][2]) for a in P]; O.caras(cub, [(i, i + n + 1, i + n + 2, i + 1) for i in range(n)], 'tablas', (.9, .85, .8), None, False, mundo=True)
    yc = y0 + 1.75; x = cx - 3.4   # puente
    O.caja((x, yc, cz), (4.4, 2.3, 3.4), 'pintura', BLANCO, bisel=.08, col=False); O.caja((x + .2, yc + 2.3, cz), (3.2, 2.0, 2.9), 'pintura', BLANCO, bisel=.08, col=False); O.caja((x + .2, yc + 4.3, cz), (3.7, .12, 3.3), 'pintura', H('#a8382c'), bisel=.04, col=False)
    for dz in (-.95, 0, .95): O.caja((x + 1.83, yc + 3.1, cz + dz), (.04, .8, .78), 'ventana', (1, 1, 1), col=False)
    for dx in (-.9, .1, 1.1):
        for s in (-1, 1): O.caja((x + dx, yc + 3.1, cz + s * 1.46), (.8, .8, .04), 'ventana' if s < 0 else 'cristal', (1, 1, 1), col=False)
    for dx in (-1.4, 0, 1.4): O.torno((x + dx, yc + 1.4, cz - 1.72), [(0, 0), (.2, 0), (.2, .03), (.24, .03), (.24, -.02)], 'ventana', (1, 1, 1), 14, Matrix.Rotation(-math.pi / 2, 4, 'X'))
    O.torno((x - 1.2, yc + 4.4, cz), [(.4, 0), (.4, 1.6), (.46, 1.62), (.46, 1.8), (.36, 1.8)], 'pintura', H('#a8382c'), 14)
    O.tubo([(x + .6, yc + 4.4, cz), (x + .6, yc + 8.4, cz)], [.09, .05], 'pintura', BLANCO, 8); O.tubo([(x + .6, yc + 7.2, cz - .9), (x + .6, yc + 7.2, cz + .9)], .03, 'pintura', BLANCO, 5)
    for s in (-1, 1): O.tubo([(cx + 7.6, y0 + 3.4, cz), (x + .6, yc + 8.2, cz + .1 * s)], .01, 'goma', (1, 1, 1), 4)
    X = cx - 8.2   # arco de popa y maquinilla
    for s in (-1, 1): viga((X, y0 + 1.7, cz + s * 1.9), (X, y0 + 6.4, cz + s * 1.5), .2, AMAR)
    viga((X, y0 + 6.3, cz - 1.7), (X, y0 + 6.3, cz + 1.7), .22, AMAR); O.torno((cx + 3.2, y0 + 2.4, cz - .8), [(0, 0), (.55, 0), (.55, .08), (.25, .1), (.25, 1.4), (.55, 1.42), (.55, 1.5), (0, 1.5)], 'oxido', GRIS, 14, Matrix.Rotation(math.pi / 2, 4, 'X')); red_colgada((X, y0 + 6.2, cz - 1.5), (X, y0 + 6.2, cz + 1.5), 3.4, NARANJA)
    O.tubo([(cx + 5, y0 + 2.0, cz), (cx + 5, y0 + 6.5, cz)], .1, 'pintura', AMAR, 8); O.tubo([(cx + 5, y0 + 2.6, cz), (cx + .6, y0 + 6.2, cz)], .07, 'pintura', AMAR, 7)
    O.texto('SANTA GAMBA', (cx + 5.6, y0 + 2.55, cz - B / 2 * .93), .42, 'plastico', BLANCO, 180 - 9, .04, FU + 'BlackOpsOne.ttf')
    O.luz((x + .8, yc + 3.4, cz), (1, .75, .45), 80, 'POINT', .3); O.torno((x + 1.7, yc + 4.45, cz), [(0, 0), (.13, 0), (.16, .2), (0, .24)], 'luz_calida', (1, 1, 1), 10); O.luz((x + 2.3, yc + 4.6, cz - .6), (1, .85, .65), 420, 'SPOT', .1, dirc=(.7, -.45, -.8), ang=80)
    for a, b in (((cx + 8.7, y0 + 3.6, cz - .8), (15, .42, 20.7)), ((cx - 8.6, y0 + 2.8, cz - 2.0), (-13, .42, 20.7)), ((cx - 2, y0 + 2.4, cz - 2.8), (-6, .42, 20.7))):
        a, b = V(a), V(b); O.tubo([a.lerp(b, i / 8) - V((0, .7 * math.sin(math.pi * i / 8), 0)) for i in range(9)], .035, 'cuerda', H('#c0a878'), 6)
    O.choca((cx, y0, cz), (L, 5, B))
    for dx in (-6, 0, 6): O.luz((cx + dx, 5.2, 20.2), (.62, .78, 1), 260, 'SPOT', .4, dirc=(0, -.75, 1), ang=100)
pesquero(1.5, 25.6, -1.6)
O.zona = 'F'
# pantalán lejano, costa y faro (siluetas entre la niebla)
for i in range(16): O.caja((-60 + i * 8 + R.uniform(-2, 2), -2, 74 + R.uniform(-6, 6)), (R.uniform(5, 9), R.uniform(5, 13), 6), 'hormigon', (.3, .32, .36), col=False)
O.torno((40, -2, 62), [(2.4, 0), (2.0, 6), (1.6, 15), (2.1, 15.2), (2.1, 15.6), (1.1, 15.7)], 'pintura', BLANCO, 16); O.torno((40, 13.6, 62), [(1.0, 0), (1.0, 1.6)], 'luz_calida', (1, 1, 1), 12); O.torno((40, 15.2, 62), [(1.3, 0), (0, 1.1)], 'pintura', ROJO, 12)

# ================================================================ B · NAVE DE SUBASTAS
O.zona = 'B'; AL = 7.0
O.piso(-18, -18, 14, 7.5, 0, 'suelo', (1.15, 1.15, 1.12), paso=1.6)
O.muro((-18.25, -18.5), (-18.25, 7.5), AL + .4, .5, 'yeso', [(4, 2, 0, 2.5)], (.95, .97, .92), zocalo=('azulejo', 2.4, (.82, .9, .86)))
O.muro((14.25, -18.5), (14.25, 7.5), AL + .4, .5, 'yeso', [(-6, 2.4, 0, 2.6)], (.95, .97, .92), zocalo=('azulejo', 2.4, (.82, .9, .86)))
O.muro((-18, -18.25), (14, -18.25), AL + .4, .5, 'yeso', [(4, 3.6, 0, 3.0)], (.95, .97, .92), zocalo=('azulejo', 2.4, (.82, .9, .86)))
for x0, x1 in ((-18, -2), (2, 14)): O.caja(((x0 + x1) / 2, 0, 7.47), (x1 - x0, 2.4, .1), 'azulejo', (.82, .9, .86), col=False, mundo=True)
O.caja((-2, 2.4, 7.46), (32, 5, .06), 'yeso', (.95, .97, .92), col=False, mundo=True) if 0 else [O.caja(((a + b) / 2, h0, 7.46), (b - a, h1 - h0, .06), 'yeso', (.95, .97, .92), col=False, mundo=True) for a, b, h0, h1 in ((-18, -2, 2.4, AL + .4), (2, 14, 2.4, AL + .4), (-2, 2, 3.4, AL + .4))]
for x0, x1, z in ((-18, -2, 7.40), (2, 14, 7.40), (-18, 2.2, -17.96), (5.8, 14, -17.96)): O.caja(((x0 + x1) / 2, 2.4, z), (x1 - x0, .07, .09), 'azulejo', H('#2f6f7a'), bisel=.02, col=False)
for x, zs in ((-17.96, ((-18, 3), (5, 7.5))), (13.96, ((-18, -7.2), (-4.8, 7.5)))):
    for a, b in zs: O.caja((x, 2.4, (a + b) / 2), (.09, .07, b - a), 'azulejo', H('#2f6f7a'), bisel=.02, col=False)
ZS = (-15, -9.6, -4.2, 1.2, 6.2)
for z in ZS:   # pilares y cerchas
    for x in (-7.6, 3.6): viga((x, 0, z), (x, AL, z), .28, VERDE); O.caja((x, 0, z), (.46, .35, .46), 'hormigon', (.8, .8, .75), bisel=.03, col=False); O.choca((x, 0, z), (.34, AL, .34))
    P = [(-18, AL), (-12.8, AL + 1.0), (-7.6, AL + 1.7), (-2, AL + 2.4), (3.6, AL + 1.6), (8.8, AL + .8), (14, AL)]; viga((-18, AL, z), (14, AL, z), .18, VERDE)
    for a, b in zip(P, P[1:]): viga((a[0], a[1] + .05, z), (b[0], b[1] + .05, z), .16, VERDE); viga((b[0], AL, z), (b[0], b[1], z), .08, VERDE) if b[0] < 14 else None; viga((a[0], a[1], z), (b[0], AL, z), .07, VERDE) if a[0] < -2 else viga((a[0], AL, z), (b[0], b[1], z), .07, VERDE)
def tej(x0, y0, x1, y1, z0, z1, mat, t): O.caras([(x0, y0, z0), (x1, y1, z0), (x1, y1, z1), (x0, y0, z1)], [(0, 1, 2, 3)], mat, t, None, False, None, True)
TX = [(-18.3, AL + .1), (-12, AL + 1.27), (-9.6, AL + 1.62), (-2, AL + 2.6), (5.2, AL + 1.55), (7.6, AL + 1.2), (14.3, AL + .1)]
for i, (a, b) in enumerate(zip(TX, TX[1:])):
    if i in (1, 4):   # lucernarios: cristal a trozos
        for k in range(10):
            z0 = -18.4 + k * 2.64
            if k % 2 == 0: tej(a[0], a[1], b[0], b[1], z0, z0 + 2.64, 'chapa', (.62, .66, .66))
            else:
                for q in range(4): zz = z0 + q * .66; viga((a[0], a[1] + .04, zz), (b[0], b[1] + .04, zz), .05, NEGRO)
    else: tej(a[0], a[1], b[0], b[1], -18.4, 8, 'chapa', (.62, .66, .66))
O.choca((-2, AL + 2.7, -5), (34, .2, 27))
for z, sg, m in ((-18.0, 1, 'yeso'), (7.44, -1, 'yeso'), (-18.5, -1, 'ladrillo')):
    q = [(x, y, z) for x, y in TX]; f = tuple(range(len(q)))[::-1]; O.caras(q, [f if sg > 0 else f[::-1]], m, (.95, .97, .92) if m == 'yeso' else (.85, .8, .78), None, False, None, True)
for x in (-12.8, -2.0, 8.8): O.luz((x, 4.4, -5), (.62, .78, 1), 220, 'AREA', dirc=(0, 1, 0), area=(3, 20))
for x, z in ((-13, -12.3), (-13, -1.5), (-2, -12.3), (-2, -6.9), (-2, -1.5), (-2, 4), (9, -12.3), (9, -1.5), (9, 4), (-13, 4)): campana(x, 4.7, z, AL + .8, (x, z) not in ((-2, -12.3), (9, 4), (-13, -1.5)), w=900)
for x0, z0, x1, z1 in ((-6.6, -14.5, 2.6, -14.35), (-6.6, 1.85, 2.6, 2.0), (-6.6, -14.5, -6.45, 2), (2.45, -14.5, 2.6, 2)): O.caras([(x0, .006, z0), (x0, .006, z1), (x1, .006, z1), (x1, .006, z0)], [(0, 1, 2, 3)], 'plastico', H('#c9a33a'), mundo=True)
for x in (-9.2, 5.0): O.caja((x, -.02, -5), (.28, .03, 24), 'oxido', H('#55524e'), col=False)     # canaletas de desagüe
# grada de compradores
for i in range(4): O.caja((-17.4 + i * .85 - .0, 0, -9), (.85, .42 * (4 - i), 9.6), 'madera', H('#9c7f5c'), bisel=.02, mundo=True); O.caja((-17.3 + i * .85, .42 * (4 - i), -9), (.36, .06, 9.5), 'madera', H('#5f7d86'), bisel=.015, col=False)
for i in range(6): O.tubo([(-14.0, 0, -13.6 + i * 1.84), (-14.0, 1.0, -13.6 + i * 1.84)], .025, 'pintura', AMAR, 6)
for y in (.55, 1.0): O.tubo([(-14.0, y, -13.7), (-14.0, y, -4.3)], .025, 'pintura', AMAR, 6)
O.choca((-14.0, 0, -9), (.1, 1.0, 9.4), blanda=True)
# panel de subasta y mesa del subastador
O.caja((-2, 3.1, -17.6), (5.6, 2.3, .28), 'pintura', NEGRO, bisel=.03, col=False); [O.tubo([(-2 + s * 2.4, 5.4, -17.6), (-2 + s * 2.4, 7.0, -17.6)], .03, 'oxido', GRIS, 5) for s in (-1, 1)]
O.texto('SUBASTA DEL DIA', (-2, 5.0, -17.44), .24, 'led', (1, 1, 1), 0, .01, FU + 'BlackOpsOne.ttf')
for i, l in enumerate(('GAMBA ROJA     0,66', 'MERLUZA       13,10', 'HUMANO         0,00')): O.texto(l, (-2, 4.5 - i * .42, -17.44), .26, 'led_rojo' if i == 2 else 'led', (1, 1, 1), 0, .01, FU + 'Oswald.ttf')
O.luz((-2, 4.2, -17.0), (1, .55, .15), 60, 'AREA', dirc=(0, -.2, 1), area=(5, 1.8), godot=(7, .8))
O.caja((-2, 0, -15.9), (3.0, .3, 1.8), 'madera', H('#8a6a48'), bisel=.02); O.caja((-2, .3, -15.4), (2.2, 1.0, .5), 'madera', H('#8a6a48'), bisel=.03); O.caja((-2, 1.3, -15.4), (2.4, .06, .7), 'madera', H('#6b4f33'), bisel=.02, col=False); O.torno((-1.4, 1.36, -15.4), [(.14, 0), (.13, .06), (.1, .14), (.02, .18), (0, .22)], 'laton', (1, 1, 1), 12)
# filas de pescado en el suelo, con pasillos
for fx in (-5.4, -3.4, -.4, 1.6):
    for k in range(9):
        z = -12.8 + k * 1.02
        if R.random() < .84: n = R.choice((1, 1, 1, 2, 3)); pila_cajas(fx, z, n, 90 + R.uniform(-5, 5))
# cinta transportadora
O.caja((9.2, .62, -13.2), (1.0, .14, 6.6), 'pintura', AZUL, bisel=.02, col=False); O.caja((9.2, .76, -13.2), (.84, .02, 6.5), 'goma', (1, 1, 1), col=False); O.choca((9.2, 0, -13.2), (1.0, .8, 6.6))
for i in range(5):
    for s in (-1, 1): O.caja((9.2 + s * .42, 0, -16.2 + i * 1.5), (.07, .64, .07), 'pintura', GRIS, col=False)
for i in range(3): caja_pez(9.2, -15.4 + i * 1.7 + R.uniform(-.2, .2), .78, 90 + R.uniform(-4, 4))
pez((9.2, .84, -11.2), .8, 20)
# báscula, carros, palés
O.caja((11.8, 0, 1.2), (1.2, .12, 1.2), 'pintura', GRIS, bisel=.02, col=False); O.choca((11.8, 0, 1.2), (1.2, .12, 1.2)); O.tubo([(12.3, .1, 1.2), (12.3, 1.35, 1.2)], .035, 'pintura', GRIS, 6); O.caja((12.28, 1.3, 1.2), (.1, .3, .42), 'pintura', NEGRO, (0, 0, 12), .02, col=False); pez((11.7, .3, 1.2), 1.75, 35, 0, t=H('#6f7478')); O.choca((11.8, 0, 1.2), (.9, .5, .9))
pale(11.6, -16.4, 0, 3, True); [pila_cajas(11.3 + (i % 2) * .62 - .02, -16.6 + (i // 2) * .5, 5 - i, 90, .14, False) for i in range(3)]
pale(-10.8, 5.6, 0, -6, True); cajon(-10.8, 5.6, .95, -6, .14); pale(7.0, 5.8, 0, 90, True); [pila_cajas(6.7 + i * .6, 5.8, 4 - i, 90, .14) for i in range(2)]
for x, z, t in ((-16.9, 6.6, AZUL), (-16.2, 6.7, AZUL), (13.2, 6.7, ROJO), (13.1, -2.9, AZUL)): bidon(x, z, t)
for i in range(26): pez((R.uniform(-8, 8), .045, R.uniform(-13, 5)), R.uniform(.2, .42), R.uniform(0, 360))
for x in (-12, -4, 4, 11): O.tubo([(x, 3.0, 7.35), (x, 6.6, 7.35)], .05, 'pintura', GRIS, 6)
O.tubo([(-17.9, 3.3, -17.8), (-17.9, 3.3, 7.2)], .06, 'pintura', ROJO, 7); O.tubo([(13.9, 3.5, -17.8), (13.9, 3.5, 7.2)], .05, 'pintura', GRIS, 7); O.tubo([(13.85, 3.8, -17.8), (13.85, 3.8, 7.2)], .035, 'oxido', GRIS, 6)

# ================================================================ C · CÁMARA FRIGORÍFICA
O.zona = 'C'; W = H('#dfe8ea')
O.piso(14.5, -18, 26, 0, 0, 'suelo', (1.35, 1.42, 1.48), paso=1.6); O.piso(14.5, -18, 26, 0, 3.5, 'panel', W, paso=2, techo=True)
O.muro((26.25, -18.5), (26.25, .5), 3.6, .5, 'panel', (), W); O.muro((14.5, .25), (26.5, .25), 3.6, .5, 'panel', (), W); O.muro((14.5, -18.25), (26.5, -18.25), 3.6, .5, 'panel', [(20.5, 2, 0, 2.5)], W)
for a, b in ((-18, -7.2), (-4.8, 0)): O.caja((14.56, 0, (a + b) / 2), (.12, 3.5, b - a), 'panel', W, col=False, mundo=True)
O.caja((14.56, 2.6, -6), (.12, .9, 2.4), 'panel', W, col=False)
for x in (17.2, 20.4, 23.6): viga((x, 3.3, -17.8), (x, 3.3, -.2), .14, GRIS)
for x in (17.2, 23.6):
    for k in range(11):
        z = -16.6 + k * 1.45
        if abs(z + 6) < 1.4 and x < 18: continue
        if R.random() < .85: O.tubo([(x, 3.25, z), (x, 2.75, z), (x + .06, 2.66, z), (x, 2.6, z)], .012, 'oxido', GRIS, 5); L = R.uniform(1.5, 2.0); pez((x, 2.68 - L / 2, z), L, R.uniform(0, 360), -90, t=H('#6f7478')); O.choca((x, .8, z), (.35, 1.8, .35))
for z in (-15, -3.2): O.caja((25.4, 2.5, z), (1.1, .8, 2.2), 'pintura', GRIS, bisel=.04, col=False); O.torno((24.84, 2.9, z), [(0, 0), (.33, 0), (.36, .05)], 'goma', (1, 1, 1), 16, Matrix.Rotation(math.pi / 2, 4, 'Z'))
for x, z, g in ((20.4, -14.5, 0), (20.4, -9.3, 0), (20.4, -4, 0)): fluor(x, 3.42, z, 1.5, 90, (.62, .86, 1), 230)
for k in range(4): pila_cajas(25.5, -12 + k * 1.0, (5, 6, 4, 5)[k], 90)
pila_cajas(15.3, -16.8, 6, 0); pila_cajas(15.3, -1.2, 5, 0); pila_cajas(16.2, -1.2, 3, 0); cajon(25.3, -1.2, .9, 4)
for x, z, r in ((20.4, -17.2, .5), (24.9, -8.0, .7), (15.2, -9.5, .55)): O.torno((x, 0, z), [(r, 0), (r * .8, .18), (r * .45, .34), (0, .42)], 'hielo', (1, 1, 1), 11)
O.puerta = 'puerta2'; O.caja((14.25, 0, -6), (.16, 2.6, 2.4), 'panel', W, bisel=.03, col=False); O.caja((14.14, .2, -6), (.06, 2.2, 2.0), 'pintura', GRIS, bisel=.02, col=False); O.tubo([(14.06, 1.1, -6.9), (14.0, 1.1, -6.9), (14.0, 1.1, -6.3), (14.06, 1.1, -6.3)], .025, 'oxido', GRIS, 6); O.puerta = None

# ================================================================ D · ALMACÉN DE REDES
O.zona = 'D'; h = 4.4
O.piso(-30, -18, -18.5, 7.5, 0, 'tablas', (.95, .9, .85), paso=1.6)
O.muro((-30.25, -18.5), (-30.25, 8), h + .3, .5, 'tablas', (), (.85, .8, .75)); O.muro((-30.5, -18.25), (-18.5, -18.25), h + .3, .5, 'tablas', (), (.85, .8, .75)); O.caja((-18.55, 0, -7.75), (.1, h, 21.4), 'tablas', (.85, .8, .75), col=False, mundo=True); O.caja((-18.55, 2.5, 4), (.1, h - 2.5, 2), 'tablas', (.85, .8, .75), col=False, mundo=True); O.caja((-18.55, 0, 6.25), (.1, h, 2.5), 'tablas', (.85, .8, .75), col=False, mundo=True)
O.piso(-30, -18, -18.5, 7.5, h, 'tablas', (.6, .55, .5), paso=2.5, techo=True)
for z in (-15, -10.5, -6, -1.5, 3): 
    O.caja((-24.25, h - .38, z), (11.5, .3, .22), 'madera', H('#9a7a55'), bisel=.02, col=False)
    for x in (-29.8, -18.8): O.caja((x, 0, z), (.24, h, .24), 'madera', H('#9a7a55'), bisel=.02, col=False)
    for s, x in ((1, -29.8), (-1, -18.8)): viga((x, h - 1.2, z), (x + s * .9, h - .3, z), .12, H('#9a7a55'), 'madera')
for x, z in ((-24.2, -13), (-24.2, -4), (-24.2, 5)): O.caja((x, 0, z), (.26, h, .26), 'madera', H('#9a7a55'), bisel=.02)
for p, q, c, t in (((-29.5, 4.0, -10.5), (-24.4, 4.0, -10.5), 1.9, H('#54705c')), ((-24, 4.0, -6), (-19, 4.0, -6), 1.4, H('#3f6a80')), ((-29.5, 4.0, 3), (-24.4, 4.0, 3), 1.6, H('#6b5a3c')), ((-29.7, 4, -15), (-29.7, 4, -7), 2.6, H('#54705c'))): red_colgada(p, q, c, t)
montón_red(-28.4, 5.2, 1.2, 1.6, .9, H('#6b5a3c')); montón_red(-20.6, -15.6, 1.6, 1.5, .8); montón_red(-27.8, -5, 1.0, 1.4, .55, H('#2e5d78'))
O.caja((-29.3, .84, -1.6), (.9, .07, 3.4), 'madera', H('#8a6a48'), bisel=.01, col=False); O.choca((-29.3, 0, -1.6), (.9, .9, 3.4)); [O.caja((-29.3 + sx * .35, 0, -1.6 + sz * 1.55), (.09, .84, .09), 'madera', H('#8a6a48'), col=False) for sx in (-1, 1) for sz in (-1, 1)]
O.caja((-29.2, .91, -2.4), (.5, .22, .35), 'pintura', ROJO, bisel=.02, col=False); O.torno((-29.3, .91, -1.0), [(.12, 0), (.12, .2), (.1, .22), (0, .22)], 'pintura', AMAR, 12); O.caja((-29.25, .91, -1.7), (.3, .06, .06), 'oxido', GRIS, (0, 40, 0), col=False)
for y in (.3, 1.1, 1.9): O.caja((-19.1, y, -10.5), (.6, .05, 3.6), 'madera', H('#9a7a55'), bisel=.01, col=False); [boya((-19.1 + R.uniform(-.08, .08), y + .05, -12 + i * .42), R.uniform(.11, .17), R.choice([NARANJA, BLANCO, AMAR, ROJO])) for i in range(8) if R.random() < .8]
for z in (-12.3, -10.5, -8.7): O.caja((-19.1, 0, z), (.6, 2.3, .06), 'madera', H('#9a7a55'), col=False)
O.choca((-19.1, 0, -10.5), (.6, 2.3, 3.6)); 
for x, z in ((-25.5, -15.8), (-24.6, -16.4)): cajon(x, z, .95, R.uniform(-10, 10))
cajon(-25.2, -16.1, .7, 24, .95); bidon(-19.4, 1.6, AZUL); bidon(-19.4, .9, H('#4d6b3a')); [cuerda((-27.5 + i * .9, 0, -14.6 + .3 * i), .3, 4 + i) for i in range(3)]; [O.tubo([(-29.95, 2.9, -.3 - i * .5), (-29.6, 2.95, -.3 - i * .5)], .015, 'oxido', GRIS, 4) for i in range(6)]; [cuerda((-20.2, 0, -2.2), .34, 6)]
for z in (-13, -4, 4.2): O.tubo([(-26, h, z), (-26, 3.0, z)], .008, 'goma', (1, 1, 1), 4); O.torno((-26, 2.84, z), [(0, 0), (.05, .02), (.06, .07), (.03, .14), (.03, .2)], 'luz_calida', (1, 1, 1), 10); O.luz((-26, 2.72, z), (1, .70, .40), 260, 'POINT', .07, (9, 1.7))
O.puerta = 'puerta3'; O.caja((-18.25, 0, 4), (.08, 2.5, 2), 'madera', H('#7d9a8a'), col=False); [O.caja((-18.18, y, 4), (.05, .14, 1.9), 'madera', H('#5d7568'), col=False) for y in (.3, 1.2, 2.1)]; O.puerta = None

O.caras([(-30.6, 4.75, 7.6), (-18.2, 6.6, 7.6), (-18.2, 6.6, -18.6), (-30.6, 4.75, -18.6)], [(0, 1, 2, 3)], 'chapa', (.6, .62, .62), None, False, None, True)
# ================================================================ E · CALLEJÓN DEL BAR
O.zona = 'E'
O.piso(-18, -32, 26, -18.5, 0, 'asfalto', (1.1, 1.1, 1.1), paso=1.6)
O.caja((-2, 0, -18.52), (32, 7.4, .06), 'ladrillo', (.85, .8, .78), col=False, mundo=True) if 0 else [O.caja(((a + b) / 2, y0, -18.53), (b - a, y1 - y0, .08), 'ladrillo', (.85, .8, .78), col=False, mundo=True) for a, b, y0, y1 in ((-30.5, 2.2, 0, 7.4), (5.8, 19.5, 0, 7.4), (2.2, 5.8, 3, 7.4), (21.5, 26.5, 0, 7.4), (19.5, 21.5, 2.5, 7.4))]
O.muro((-18.25, -32.5), (-18.25, -18.5), 5.5, .5, 'ladrillo', (), (.8, .76, .74)); O.muro((26.25, -32.5), (26.25, -18.5), 5.5, .5, 'ladrillo', (), (.8, .76, .74)); O.muro((-18.5, -32.25), (26.5, -32.25), 7.6, .5, 'ladrillo', (), (.72, .7, .7), zocalo=('hormigon', .7, (.55, .55, .55)))
# bar «EL LANGOSTINO»
bx = 4
O.caja((bx, 0, -31.7), (11, 3.6, .6), 'madera', H('#31564f'), bisel=.03); O.caja((bx, 3.6, -31.5), (11.4, .8, 1.0), 'madera', H('#24423d'), bisel=.04, col=False)
for i in range(-2, 3):
    if i == 0: O.caja((bx, 0, -31.38), (1.3, 2.5, .08), 'madera', H('#7a2b20'), bisel=.02, col=False); O.caja((bx, 1.3, -31.33), (.8, .9, .04), 'ventana', (1, 1, 1), col=False); continue
    O.caja((bx + i * 2.15, 1.0, -31.38), (1.8, 1.7, .05), 'ventana', (1, 1, 1), col=False); [O.caja((bx + i * 2.15 + s * .9, .95, -31.34), (.08, 1.8, .1), 'madera', H('#7a2b20'), col=False) for s in (-1, 0, 1)]; O.caja((bx + i * 2.15, .88, -31.3), (1.9, .1, .2), 'madera', H('#7a2b20'), bisel=.02, col=False)
O.texto('EL LANGOSTINO', (bx, 4.02, -30.96), .5, 'neon_rosa', (1, 1, 1), 0, .05, FU + 'BlackOpsOne.ttf')
# gamba de neón
def neon(pts, mat, r=.035): O.tubo(pts, r, mat, (1, 1, 1), 6)
gx, gy, gz = bx, 6.0, -31.85; arc = [(gx + math.cos(a) * 1.05, gy + math.sin(a) * .9, gz) for a in [math.radians(200 - i * 14) for i in range(20)]]; neon(arc, 'neon_rosa', .045); neon([(gx + math.cos(a) * .55, gy + math.sin(a) * .45, gz) for a in [math.radians(190 - i * 15) for i in range(17)]], 'neon_rosa')
for i in range(3, 17, 2): a = math.radians(200 - i * 14); neon([(gx + math.cos(a) * 1.05, gy + math.sin(a) * .9, gz), (gx + math.cos(a) * .58, gy + math.sin(a) * .48, gz)], 'neon_rosa', .025)
neon([(gx - 1.0, gy - .3, gz), (gx - 1.5, gy + .5, gz), (gx - 2.3, gy + .7, gz)], 'neon_azul'); neon([(gx - 1.0, gy - .3, gz), (gx - 1.6, gy + .15, gz), (gx - 2.4, gy + .1, gz)], 'neon_azul'); neon([(gx + .75, gy - .75, gz), (gx + .2, gy - 1.0, gz), (gx + .35, gy - .75, gz), (gx + .1, gy - .6, gz)], 'neon_rosa')
for i in range(5): neon([(gx - .7 + i * .3, gy + .3 - (i - 2) ** 2 * .05, gz), (gx - .75 + i * .3, gy - .15, gz)], 'neon_azul', .02) if 0 else None
O.luz((bx, 5.4, -31.0), (1, .22, .42), 210, 'AREA', dirc=(0, -.5, 1), area=(5, 2), godot=(13, 1.7)); O.luz((bx, 1.8, -31.0), (1, .62, .28), 260, 'AREA', dirc=(0, -.15, 1), area=(9, 1.5), godot=(9, 1.4))
# furgoneta de reparto
def furgo(x, z, g):
    M = Matrix.Translation(V((x, 0, z))) @ Matrix.Rotation(math.radians(g), 4, 'Y'); pf = [(-2.4, .45), (-2.45, 1.1), (-2.35, 2.35), (-2.2, 2.5), (.9, 2.5), (1.25, 2.4), (1.75, 1.45), (2.35, 1.2), (2.5, 1.0), (2.5, .45)]; n = len(pf); w = .95
    vs = [(a, b, -w * (1 - .06 * (b > 1.5))) for a, b in pf] + [(a, b, w * (1 - .06 * (b > 1.5))) for a, b in pf]; O.caras(vs, [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))[::-1]], 'pintura', H('#c9ccc4'), M)
    def pl(a, b, c, d, z0, mat, t): O.caras([(p[0], p[1], z0) for p in (a, b, c, d)], [(0, 1, 2, 3) if z0 > 0 else (3, 2, 1, 0)], mat, t, M)
    for s in (-1, 1): pl((.75, 1.4), (1.62, 1.4), (1.2, 2.25), (.75, 2.25), s * .905, 'cristal', (1, 1, 1)); pl((-2.3, .95), (.6, .95), (.6, 1.12), (-2.3, 1.12), s * .955, 'plastico', ROJO)
    O.caras([(1.29, 2.33, -.78), (1.76, 1.5, -.82), (1.76, 1.5, .82), (1.29, 2.33, .78)], [(3, 2, 1, 0)], 'cristal', (1, 1, 1), M)
    for s in (-1, 1): O.caras([(2.51, .85, s * .7 - .16), (2.51, 1.05, s * .7 - .16), (2.51, 1.05, s * .7 + .16), (2.51, .85, s * .7 + .16)], [(3, 2, 1, 0)], 'cristal', (1, 1, 1), M)
    for a in (-1.6, 1.6):
        for s in (-1, 1): q = M @ V((a, .35, s * .86)); O.torno(tuple(q), [(0, -.11), (.34, -.11), (.35, 0), (.34, .11), (.2, .12), (.18, .07), (0, .07)], 'goma', (1, 1, 1), 16, Matrix.Rotation(math.radians(g), 4, 'Y') @ Matrix.Rotation(s * math.pi / 2, 4, 'X'))
    O.caras([(2.45, .4, -.9), (2.6, .4, -.9), (2.6, .62, -.9), (2.45, .62, -.9), (2.45, .4, .9), (2.6, .4, .9), (2.6, .62, .9), (2.45, .62, .9)], [(0, 3, 2, 1), (4, 5, 6, 7), (1, 2, 6, 5), (2, 3, 7, 6), (0, 1, 5, 4)], 'goma', (1, 1, 1), M); O.choca((x, 0, z), (4.9, 2.4, 1.9), (0, g, 0))
furgo(-9, -28.5, 16)
def contenedor_basura(x, z, g, t=VERDE): O.caja((x, .15, z), (1.6, 1.0, .95), 'pintura', t, (0, g, 0), .05); O.caja((x, 1.15, z), (1.7, .1, 1.05), 'plastico', NEGRO, (-6, g, 0), .03, col=False); [O.torno((x + s * .6, .0, z), [(0, 0), (.08, .02), (.08, .14), (0, .15)], 'goma', (1, 1, 1), 8) for s in (-1, 1)]
contenedor_basura(-4.4, -19.4, 0); contenedor_basura(-2.6, -19.35, 3, AZUL); contenedor_basura(12.4, -31.2, 2)
farola(12, -21, 5.2, 180, True, (1, .74, .44), 380); farola(-14, -20, 5.2, 180, True, (1, .74, .44), 380); aplique(4, 3.6, -18.6, 180, w=120); aplique(20.5, 3.1, -18.6, 180, (.7, .88, 1), 110)
for x, z, g in ((19.5, -31.1, 4), (20.6, -31.2, -6), (22.8, -30.9, 10)): cajon(x, z, 1.0, g)
cajon(20.0, -31.15, .8, 18, 1.0); pale(-16.6, -30.5, 0, 90, True); pale(-16.6, -30.5, .14, 86); pale(-16.55, -30.45, .28, 92); bidon(-13, -31.2, ROJO); bidon(9.8, -31.3, AZUL); [pila_cajas(9 + i * .9, -19.3, 3 + i, 0, 0, False) for i in range(2)]
bidon(16.5, -26.5, H('#6b4a3a')); O.luz((16.5, 1.2, -26.5), (1, .42, .12), 170, 'POINT', .2)      # bidón con fuego
def aire(x, y, z, g=0):
    s = 1 if g == 0 else -1; O.caja((x, y, z), (.9, .7, .36), 'plastico', H('#c9c8bd'), bisel=.03, col=False); O.torno((x - .12, y + .35, z + s * .19), [(0, 0), (.25, 0), (.27, .03)], 'goma', (1, 1, 1), 14, Matrix.Rotation(s * math.pi / 2, 4, 'X')); [O.caja((x + d, y - .06, z - s * .02), (.05, .05, .5), 'oxido', GRIS, col=False) for d in (-.3, .3)]; O.tubo([(x + .5, y + .2, z), (x + .62, y + .1, z - s * .1), (x + .62, y - 1.6, z - s * .1)], .02, 'plastico', BLANCO, 5)
def bajante(x, z, h, m='oxido'):
    O.tubo([(x, .15, z), (x, h, z)], .055, m, GRIS, 7); [O.caja((x, k, z), (.17, .05, .15), 'oxido', GRIS, col=False) for k in (.8, 2.6, 4.4) if k < h]
def cartel(x, y, z, w, h, g, t): O.caja((x, y, z), (w, h, .012), 'papel', t, (0, g, R.uniform(-2, 2)), col=False)
for x, y, z, g in ((-13.5, 3.2, -18.75, 180), (-11.9, 3.2, -18.75, 180), (9.0, 4.3, -18.75, 180), (13.0, 3.4, -31.8, 0), (-6.2, 4.6, -31.8, 0), (17.5, 4.8, -31.8, 0)): aire(x, y, z, g)
for x, z, h in ((-17.6, -31.85, 7.4), (-1.9, -18.72, 7.2), (14.8, -18.72, 7.2), (22.6, -31.85, 7.4), (-8.9, -31.85, 7.4)): bajante(x, z, h)
for x, h in ((-17.95, 7.2), (-5.6, 7.1), (5.9, 7.1), (18.0, 7.1)): bajante(x, 8.35 if x in (-17.95,) else 8.12, h)
for i in range(15): cartel(-12 + i * .52 + (i > 8) * 9, 1.05 + R.uniform(-.1, .35), -18.585, .44, .62, 180, R.choice([AMAR, ROJO, BLANCO, H('#5a8aa8'), H('#d8c9a0')]))
for i in range(6): cartel(-9.8 - i * .5, 1.15 + R.uniform(-.1, .2), -31.98, .44, .62, 0, R.choice([AMAR, ROJO, BLANCO, H('#5a8aa8')]))
O.tubo([(-18, 6.1, -31.9), (26, 6.1, -31.9)], .03, 'goma', (1, 1, 1), 5); O.tubo([(-18, 5.6, -18.7), (2, 5.7, -18.7), (6, 5.7, -18.7), (26, 5.6, -18.7)], .03, 'goma', (1, 1, 1), 5)
O.caja((-14.6, 3.2, -31.4), (3.4, .06, 1.1), 'oxido', H('#6b5a50'), bisel=.01, col=False); [O.tubo([(-16.25 + i * .33, 3.25, -30.87), (-16.25 + i * .33, 4.2, -30.87)], .014, 'oxido', H('#6b5a50'), 4) for i in range(11)]; O.tubo([(-16.3, 4.2, -30.87), (-12.9, 4.2, -30.87)], .022, 'oxido', H('#6b5a50'), 5); [O.tubo([(-13.2 + d, 1.9, -30.95), (-13.2 + d, 3.2, -30.95)], .018, 'oxido', H('#6b5a50'), 4) for d in (0, .45)]; [O.tubo([(-13.2, 2.0 + i * .28, -30.95), (-12.75, 2.0 + i * .28, -30.95)], .013, 'oxido', H('#6b5a50'), 4) for i in range(5)]; O.caja((-14.6, 3.26, -31.92), (1.0, 2.1, .06), 'pintura', H('#4d5a56'), bisel=.01, col=False)
# terraza del bar
for x, z in ((-1.4, -29.2), (8.4, -29.0)): O.torno((x, 0, z), [(.26, 0), (.26, .03), (.04, .06), (.04, .72), (.4, .73), (.4, .76), (0, .76)], 'pintura', GRIS, 14); O.choca((x, 0, z), (.7, .76, .7)); [O.torno((x + math.cos(a) * .75, 0, z + math.sin(a) * .75), [(.17, 0), (.15, .42), (.18, .44), (.18, .47), (0, .47)], 'plastico', ROJO, 10) for a in (.4, 2.4, 4.4)]
# guirnalda de bombillas
for a, b in (((-6, 5.0, -18.7), (-1.5, 4.4, -31.9)), ((9.5, 4.4, -31.9), (14.5, 5.0, -18.7))):
    a, b = V(a), V(b); pts = [a.lerp(b, i / 12) - V((0, .9 * math.sin(math.pi * i / 12), 0)) for i in range(13)]; O.tubo(pts, .008, 'goma', (1, 1, 1), 4)
    for i, p in enumerate(pts[1:-1]): O.torno((p.x, p.y - .14, p.z), [(0, 0), (.04, .03), (.035, .08), (.012, .12)], 'luz_calida', (1, 1, 1), 7); (i % 3 == 1) and O.luz((p.x, p.y - .2, p.z), (1, .7, .4), 28, 'POINT', .05, (5, .5))
persiana(2.2, 5.8, -18.25, 3.0, ROJO, 0, 'puerta4'); O.puerta = 'puerta5'; O.caja((20.5, 0, -18.25), (2, 2.5, .1), 'pintura', GRIS, bisel=.02, col=False); O.caja((20.5, .2, -18.32), (1.7, 2.1, .06), 'pintura', W, bisel=.02, col=False); O.puerta = None

# ================================================================ guardar
O.zona = 'P'   # umbrales: el suelo también debajo de los muros
for x, z, w, d in ((0, 7.75, 4, .52), (-21, 7.75, 2, .52), (14.25, -6, .52, 2.4), (-18.25, 4, .52, 2), (4, -18.25, 3.6, .52), (20.5, -18.25, 2, .52)): O.caja((x, -.3, z), (w, .306, d), 'hormigon', (.6, .6, .6), col=True, mundo=True); O.choca((x, -.5, z), (w + .6 if w > 1 else 1.4, .5, d + .6 if d > 1 else 1.4))
ob = O.objetos(); O.choques(O.col, 'col_solido'); O.choques(O.blanda, 'col_blando'); json.dump(O.luces, open(A + 'lonja_luces.json', 'w'))
tot = 0
for k, o in ob.items(): n = sum(len(p.vertices) - 2 for p in o.data.polygons); tot += n
por = {}
for (z, m), o in ob.items(): por[z] = por.get(z, 0) + sum(len(p.vertices) - 2 for p in o.data.polygons)
print('TRIÁNGULOS', tot, por, 'luces', len(O.luces)); print('MATERIALES', sorted({m for _, m in ob})); bpy.ops.wm.save_as_mainfile(filepath=A + 'lonja.blend')
