"""Máquinas de la partida: bebidas, caja misteriosa, forja y potenciadores. El origen está en la pared, a ras de suelo; el frente mira a +z"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, math; from piezas import *; import utileria as U; from utileria import *
AQ = os.path.dirname(os.path.abspath(__file__)); ON = U.FU + 'BlackOpsOne.ttf'; OS_ = U.FU + 'Oswald.ttf'; OX = H('#6f706c'); CR = (.80, .82, .84); PI = math.pi
QUE = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
RX = Matrix.Rotation(PI / 2, 4, 'X'); RZ = Matrix.Rotation(PI / 2, 4, 'Z')
def nuevo():
    global O, R
    bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); U.usa(O); O.zona = 'M'; R = O.rng
def saca(n):
    import bmesh
    for o in O.objetos().values(): b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.triangulate(b, faces=[q for q in b.faces if len(q.verts) > 4]); b.to_mesh(o.data); b.free()
    bpy.ops.export_scene.gltf(filepath=os.path.join(AQ, '../../assets/mapa', n + '.glb'), export_format='GLB', export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_tangents=True)
    print('PIEZA', n, sum(len(m.polygons) for m in bpy.data.meshes), flush=True)
def losa(pts, z0, z1, mat, tinte, bis=.012, esc=None):
    """silueta (x,y) antihoraria estirada en z, con el canto matado"""
    n = len(pts); c = V((sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n)); P = [V(p) for p in pts]; Q = []
    for i in range(n): a = (P[i] - P[i - 1]).normalized(); b = (P[(i + 1) % n] - P[i]).normalized(); m = V((-(a.y + b.y), a.x + b.x)); m = m.normalized() if m.length > 1e-6 else V((-a.y, a.x)); Q.append(P[i] + m * bis)
    vs = [(p.x, p.y, z0) for p in P] + [(p.x, p.y, z1 - bis) for p in P] + [(q.x, q.y, z1) for q in Q]
    fs = [tuple(range(n))[::-1]] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i) for i in range(n)] + [tuple(range(2 * n, 3 * n))]
    O.caras(vs, fs, mat, tinte, None, False, None, False, esc)
def arco(w, h, r, n=7):
    """rectángulo con las esquinas de arriba redondas, desde y=0"""
    p = [(-w / 2, 0), (w / 2, 0)]
    for k in range(n + 1): a = k / n * PI / 2; p.append((w / 2 - r + r * math.cos(a), h - r + r * math.sin(a)))
    for k in range(n + 1): a = PI / 2 + k / n * PI / 2; p.append((-w / 2 + r + r * math.cos(a), h - r + r * math.sin(a)))
    return p
def corre(pts, dy=0, dx=0): return [(x + dx, y + dy) for x, y in pts]
def tornillo(x, y, z, r=.009): O.torno((x, y, z), [(0, .005), (r, .003), (r * 1.1, 0)], 'oxido', CR, 8, RX)
def botella(x, y, z, t, e=1.0):
    O.torno((x, y, z), [(0, 0), (.030 * e, .002), (.032 * e, .012), (.032 * e, .115 * e), (.026 * e, .145 * e), (.012 * e, .172 * e), (.012 * e, .205 * e), (.0, .205 * e)], 'plastico', t, 12)
    O.torno((x, y, z), [(.0328 * e, .040 * e), (.0330 * e, .042 * e), (.0330 * e, .096 * e), (.0328 * e, .098 * e)], 'papel', BLANCO, 12); O.torno((x, y + .200 * e, z), [(.0145 * e, 0), (.0145 * e, .014 * e), (0, .015 * e)], 'laton', (1, 1, 1), 10)

def bebida(id, a, b, col, osc, dib):
    nuevo(); T = tuple(k * .92 for k in col); W, HH, D = .98, 1.98, .66
    # patas y zócalo
    for x in (-.40, .40):
        for z in (.10, .56): O.cil((x, 0, z), .030, .08, 'oxido', OX, 10)
    O.caja((0, .06, .345), (.94, .10, .60), 'pintura', NEGRO, bisel=.01)
    # mueble: cuerpo de esquinas redondas y marco cromado
    losa(corre(arco(W, HH - .14, .20), .14), .03, .60, 'pintura', T, .02); losa(corre(arco(W - .06, HH - .22, .17), .18), .60, .632, 'pintura', tuple(k * .80 for k in col), .010); losa(corre(arco(W - .14, .74, .03), .755), .628, .637, 'pintura', osc, .006)
    ma = corre(arco(W - .03, HH - .18, .185, 9), .16); O.tubo([(x, y, .628) for x, y in ma], .014, 'oxido', CR, 8, cerrado=True)
    for x in (-W / 2 - .002, W / 2 + .002):
        for k in range(5): O.caja((x, .55 + k * .055, .32), (.008, .018, .34), 'pintura', NEGRO)
    # corona: rótulo encendido
    losa(corre(arco(.80, .36, .15), 1.50), .625, .655, 'glow', tuple(k * .42 for k in col), .012)
    O.tubo([(x, y, .655) for x, y in corre(arco(.82, .38, .16, 9), 1.49)], .011, 'oxido', CR, 8, cerrado=True)
    O.texto(a, (0, 1.735, .663), .115, 'glow', (1, .97, .88), 0, .02, ON); O.texto(b, (0, 1.605, .663), .115, 'glow', (1, .97, .88), 0, .02, ON)
    # hueco con botellas y su luz
    O.caja((-.10, .80, .600), (.60, .62, .05), 'pintura', (.03, .03, .035)); 
    for y in (.80, 1.42): O.caja((-.10, y - .012, .650), (.66, .030, .06), 'oxido', CR, bisel=.006)
    for x in (-.42, .22): O.caja((x, .80, .650), (.030, .62, .06), 'oxido', CR, bisel=.006)
    for k, y in enumerate((.815, 1.115)):
        O.caja((-.10, y - .010, .655), (.60, .012, .075), 'oxido', OX)
        for i in range(6):
            if R.random() < .14: continue
            botella(-.335 + i * .094, y + .002, .655 + R.uniform(-.006, .008), T, 1.12)
    O.caja((-.10, 1.395, .660), (.56, .014, .03), 'glow', (1, .93, .80)); O.caja((-.10, 1.098, .672), (.56, .008, .012), 'glow', (1, .93, .80))
    for x in (-.30, -.10, .10): O.cil((x, .815, .700), .0045, .59, 'oxido', CR, 6)
    # columna de la derecha: monedas, botones y dibujo
    O.caja((.355, .80, .630), (.185, .62, .030), 'pintura', NEGRO, bisel=.012)
    for k in range(4): O.caja((.355, 1.30 - k * .062, .655), (.120, .038, .018), 'plastico', BLANCO if k else (.8, .14, .1), bisel=.006); O.torno((.355 + .075, 1.319 - k * .062, .652), [(0, .010), (.006, .008), (.007, 0)], 'glow', col, 8, RX)
    O.torno((.355, .990, .660), [(.036, 0), (.036, .010), (.028, .014), (0, .012)], 'laton', (1, 1, 1), 18, RX); O.caja((.355, .972, .672), (.005, .036, .006), 'pintura', (0, 0, 0)); O.caja((.355, .840, .655), (.080, .060, .014), 'oxido', CR, bisel=.004); O.tubo([(.405, 1.05, .66), (.425, 1.05, .70), (.425, 1.02, .71)], .007, 'oxido', CR, 6)
    # cajón de recogida
    O.caja((0, .36, .628), (.70, .24, .020), 'pintura', (.02, .02, .022)); 
    for y in (.345, .600): O.caja((0, y, .650), (.76, .024, .06), 'oxido', CR, bisel=.006)
    for x in (-.37, .37): O.caja((x, .345, .650), (.024, .28, .06), 'oxido', CR, bisel=.006)
    O.caja((0, .47, .655), (.68, .115, .012), 'plastico', (.10, .10, .11), (-14, 0, 0), .004); O.texto('EMPUJA', (0, .53, .667), .040, 'pintura', BLANCO, 0, .004, OS_)
    dib()
    for x in (-.43, .43):
        for y in (.22, .70): tornillo(x, y, .634)
    # manguera y bombona a un lado
    O.tubo([(-.50, .30, .20), (-.56, .30, .20), (-.58, .22, .22), (-.58, .05, .30), (-.60, .02, .40)], .014, 'goma', NEGRO, 7)
    O.tubo([(.30, 1.97, .20), (.30, 2.10, .20), (.24, 2.16, .16), (.10, 2.16, .06), (.10, 2.16, .0)], .018, 'oxido', OX, 8)
    saca('bebida_' + id)
def gamba(cx, cy, z, e, col, mat='glow'):
    """gamba de perfil hecha de anillos: el sello de la casa"""
    for k in range(7): a = math.radians(200 - k * 34); r = .085 * e; w = (.040 - k * .0036) * e; x, y = cx + math.cos(a) * r, cy + math.sin(a) * r; O.torno((x, y, z), [(0, .010), (w * .8, .008), (w, 0)], mat, col, 12, RX)
    a = math.radians(200 - 7 * 34); x, y = cx + math.cos(a) * .085 * e, cy + math.sin(a) * .085 * e
    for g in (-28, 0, 28): O.caja((x + .012 * e * math.sin(math.radians(g)), y - .012 * e, z), (.012 * e, .050 * e, .008), mat, col, (0, 0, g + 150))
    for g in (18, 40): b = math.radians(200 + g); p = (cx + math.cos(a) * 0 + math.cos(math.radians(200)) * .085 * e, cy + math.sin(math.radians(200)) * .085 * e, z + .006); O.tubo([p, (p[0] - .05 * e, p[1] + .03 * e * g / 18, z + .008), (p[0] - .11 * e, p[1] + .02 * e * g / 18 - .02 * e, z + .010)], .0035 * e, mat, col, 5)
BEB = { 'blindado': ('CALDO', 'BLINDADO', H('#b3201a'), H('#e6dccb')), 'rapida': ('TINTA', 'RAPIDA', H('#1f8a4c'), H('#dfe6d6')), 'doble': ('DOBLE', 'PINZA', H('#d18a12'), H('#3a2a20')), 'segunda': ('SEGUNDA', 'OLA', H('#1f6fb5'), H('#dce6ea')), 'ligera': ('PATA', 'LIGERA', H('#d2561a'), H('#e9e2c8')) }
for id, q in BEB.items():
    if QUE and id not in QUE: continue
    bebida(id, q[0], q[1], q[2], q[3], lambda q=q: gamba(.40, .27, .645, .62, q[2], 'pintura'))

if not QUE or 'caja' in QUE:
    MA = tuple(k * .55 for k in MAD); nuevo(); L, P, A = 1.34, .60, .46   # ---- caja misteriosa: arcón de lonja
    for i in range(3):
        for z in (.05, .05 + P): O.caja((R.uniform(-.004, .004), .05 + i * .137, z), (L, .130, .030), 'madera', MA, bisel=.005)
        for x in (-L / 2 + .015, L / 2 - .015): O.caja((x, .05 + i * .137, .05 + P / 2), (.030, .130, P - .03), 'madera', MA, bisel=.005)
    O.caja((0, .05, .05 + P / 2), (L - .04, .02, P), 'madera', tuple(k * .5 for k in MA)); 
    for x in (-.55, 0, .55): O.caja((x, 0, .05 + P / 2), (.10, .05, P + .04), 'madera', tuple(k * .7 for k in MA), bisel=.004)
    for x in (-.62, -.22, .22, .62):
        O.caja((x, .05, .05 + P + .018), (.052, A - .05, .010), 'oxido', OX, bisel=.003); [tornillo(x, y, .05 + P + .024) for y in (.10, .24, .40)]
    for x in (-L / 2, L / 2):
        O.caja((x, .22, .05 + P / 2), (.016, .06, .22), 'oxido', OX, bisel=.003); s = 1 if x > 0 else -1; O.tubo([(x + s * .008, .26, .05 + P / 2 - .08), (x + s * .05, .20, .05 + P / 2 - .06), (x + s * .055, .19, .05 + P / 2), (x + s * .05, .20, .05 + P / 2 + .06), (x + s * .008, .26, .05 + P / 2 + .08)], .012, 'cuerda', H('#b59a6a'), 7)
    for x in (-.42, .42): O.texto('?', (x, .255, .05 + P + .020), .25, 'glow', (.30, .85, 1.0), 0, .012, ON)
    gamba(0, .255, .05 + P + .018, 1.25, (.30, .85, 1.0))
    O.caja((0, .10, .05 + P / 2), (L - .08, .012, P - .06), 'glow', (.12, .55, .80)); saca('caja')
    nuevo()   # tapa: el eje de la bisagra es el origen
    for i in range(5): a = math.radians(18 - i * 9 + 0); y = .035 + .055 * math.cos((i - 2) / 2.6 * PI / 2); O.caja((0, y - .03, .062 + i * .125), (L + .03, .030, .128), 'madera', MA, ((i - 2) * 9, 0, 0), .005)
    for s in (-1, 1): losa([(0, 0), (P + .02, 0), (P + .02, .02), (P * .75, .065), (P * .5, .08), (P * .25, .065), (0, .02)], -.015, .015, 'madera', MA, .003) if False else O.caja((s * (L / 2), 0, P / 2 + .005), (.028, .062, P), 'madera', MA, bisel=.004)
    for x in (-.62, -.22, .22, .62): O.tubo([(x + d, .0 + yy, zz) for d in (0,) for yy, zz in ((.03, -.004), (.085, .13), (.105, .31), (.085, .50), (.02, P + .032))], .010, 'oxido', OX, 4)
    O.caja((0, -.05, P + .034), (.12, .10, .016), 'laton', (1, 1, 1), bisel=.004); O.texto('?', (0, .112, .31), .24, 'glow', (.30, .85, 1.0), 0, .012, ON) if False else None
    saca('caja_tapa')

if not QUE or 'forja' in QUE:
    nuevo(); FE = H('#3d4346')   # ---- la Forja: horno de fragua con prensa y manómetros
    O.caja((0, 0, .46), (1.50, .10, .86), 'pintura', NEGRO, bisel=.012); losa(corre(arco(1.40, 1.02, .10), .10), .06, .84, 'pintura', FE, .02)
    for x in (-.64, .64): O.caja((x, .10, .852), (.07, .98, .024), 'pintura', AMAR, bisel=.005); [tornillo(x, .16 + k * .17, .864, .012) for k in range(6)]
    # boca del horno
    losa(corre(arco(.74, .42, .17), .40), .835, .875, 'oxido', OX, .010); losa(corre(arco(.62, .34, .15), .43), .87, .880, 'glow', (1, .34, .07), .004)
    for x in (-.20, -.10, 0, .10, .20): O.cil((x, .42, .892), .010, .355, 'oxido', H('#2a2422'), 8)
    O.caja((0, .36, .93), (.86, .035, .17), 'oxido', OX, bisel=.008)
    # yunque de arriba, columnas y maza
    O.caja((0, 1.11, .48), (1.24, .07, .66), 'oxido', OX, bisel=.012); O.caja((0, 1.18, .50), (.72, .055, .34), 'laton', (.8, .8, .8), bisel=.010)
    for x in (-.50, .50): O.cil((x, 1.18, .42), .050, .78, 'oxido', CR, 16); O.torno((x, 1.18, .42), [(.085, 0), (.085, .05), (.060, .07)], 'oxido', OX, 16); O.torno((x, 1.90, .42), [(.085, 0), (.085, .05), (.0, .07)], 'oxido', OX, 16)
    O.caja((0, 1.80, .42), (1.22, .14, .30), 'pintura', FE, bisel=.02); O.cil((0, 1.60, .42), .075, .22, 'oxido', CR, 18); O.caja((0, 1.52, .42), (.52, .09, .26), 'oxido', OX, bisel=.012)
    losa(corre(arco(1.02, .26, .10), 1.93), .40, .46, 'glow', (.42, .13, .02), .010); O.tubo([(x, y, .46) for x, y in corre(arco(1.04, .28, .11, 9), 1.92)], .012, 'oxido', CR, 8, cerrado=True); O.texto('LA FORJA', (0, 2.05, .468), .15, 'glow', (1, .95, .82), 0, .02, ON)
    for x, g in ((-.42, 40), (.42, -60)):
        O.torno((x, .985, .84), [(.075, 0), (.075, .035), (.062, .040), (0, .034)], 'plastico', BLANCO, 20, RX); O.torno((x, .985, .84), [(.080, 0), (.080, .040), (.070, .048), (.062, .040)], 'laton', (1, 1, 1), 20, RX); O.caja((x, .985, .878), (.007, .055, .004), 'plastico', (.75, .1, .06), (0, 0, g))
    O.tubo([(.70, .80, .30), (.80, .80, .30), (.82, .90, .28), (.82, 2.05, .20), (.82, 2.45, .10), (.82, 2.50, .0)], .045, 'oxido', OX, 10); O.tubo([(-.70, .60, .30), (-.80, .58, .32), (-.86, .30, .38), (-.84, .03, .50)], .026, 'goma', NEGRO, 8)
    gamba(-.0, .20, .848, 1.0, AMAR, 'pintura'); saca('forja')

def poder(id, f):
    if QUE and id not in QUE: return
    nuevo(); f(); saca('poder_' + id)
OR = (1.0, .74, .22)
def p_muni():
    O.caja((0, -.13, 0), (.34, .20, .20), 'glow', (.32, .24, .07), bisel=.012)
    for y in (-.135, .045): O.caja((0, y, 0), (.36, .026, .22), 'glow', OR, bisel=.006)
    for x in (-.115, -.04, .035, .11): O.torno((x, .06, .0), [(.026, 0), (.026, .075), (.019, .095), (.010, .125), (0, .135)], 'glow', OR, 12)
    O.texto('MAX', (0, -.03, .102), .10, 'glow', (1, .93, .7), 0, .012, ON); O.texto('MAX', (0, -.03, -.102), .10, 'glow', (1, .93, .7), 180, .012, ON)
def p_letal():
    O.torno((0, -.02, -.01), [(0, -.06), (.075, -.055), (.120, -.01), (.140, .05), (.130, .105), (.090, .150), (.040, .170), (0, .173)], 'glow', OR, 22)
    O.caja((0, -.135, .035), (.135, .085, .13), 'glow', tuple(k * .85 for k in OR), bisel=.022)
    for x in (-.052, .052): O.torno((x, .028, .098), [(.036, 0), (.030, .022), (0, .030)], 'pintura', (0, 0, 0), 14, RX)
    O.caja((0, -.045, .118), (.024, .034, .014), 'pintura', (0, 0, 0), bisel=.004)
    for x in (-.042, -.014, .014, .042): O.caja((x, -.118, .100), (.004, .055, .006), 'pintura', (0, 0, 0))
def p_doble():
    for g in (0, 180): O.texto('2X', (0, 0, .03 if g == 0 else -.03), .30, 'glow', OR, g, .06, ON)
    O.torno((0, 0, 0), [(.235, -.02), (.255, -.02), (.255, .02), (.235, .02), (.235, -.02)], 'glow', tuple(k * .8 for k in OR), 36, RX)
def p_bomba():
    O.torno((0, -.20, 0), [(0, 0), (.055, .02), (.095, .08), (.105, .15), (.095, .23), (.060, .31), (.045, .35)], 'glow', OR, 20)
    for k in range(4): O.caja((math.sin(k * PI / 2) * .065, .12, math.cos(k * PI / 2) * .065), (.010, .12, .10), 'glow', tuple(c * .8 for c in OR), (0, k * 90, 0))
    O.torno((0, .205, 0), [(.105, 0), (.112, 0), (.112, .045), (.105, .045), (.105, 0)], 'glow', OR, 20); O.torno((0, -.06, 0), [(.106, 0), (.108, .002), (.108, .022), (.105, .024)], 'pintura', (0, 0, 0), 20)
def p_clavos():
    for g, z in ((42, -.018), (-42, .018)):
        O.caja((0, -.028, z), (.46, .072, .030), 'glow', tuple(k * (.80 if z < 0 else .95) for k in OR), (0, 0, g), .006)
    a = math.radians(-42)
    for x in (-.18, .18): O.caja((x * math.cos(a) + math.sin(a) * .0, x * math.sin(a), .036), (.016, .016, .008), 'pintura', (0, 0, 0))
    O.torno((0, 0, .030), [(.030, 0), (.030, .012), (.022, .018), (0, .018)], 'glow', (1, .90, .55), 14, RX)
for n, f in (('clavos', p_clavos), ('muni', p_muni), ('letal', p_letal), ('dobles', p_doble), ('bomba', p_bomba)): poder(n, f)

if not QUE or 'marcha' in QUE: nuevo(); gamba(0, 0, 0, 1.7, (1.0, .25, .16)); saca('caja_marcha')

if not QUE or 'tablon' in QUE:
    nuevo(); MT = tuple(k * .62 for k in MAD); O.caja((0, -.018, 0), (1.42, .036, .165), 'madera', MT, bisel=.005)
    for x in (-.62, .62):
        for z in (-.045, .045): O.torno((x + R.uniform(-.01, .01), .018, z), [(.009, 0), (.008, .003), (0, .004)], 'oxido', OX, 8)
    saca('tablon')
if not QUE or 'erizo' in QUE:   # la granada: un erizo de mar con espoleta
    nuevo(); MO = H('#3a2436'); O.torno((0, 0, 0), [(0, -.036), (.022, -.031), (.036, -.016), (.040, 0), (.036, .016), (.022, .031), (0, .036)], 'plastico', MO, 20)
    for i in range(110):
        y = 1 - 2 * (i + .5) / 110; a = i * 2.39996; r = math.sqrt(1 - y * y); d = V((math.cos(a) * r, y, math.sin(a) * r))
        if y > .86: continue
        q = d.to_track_quat('Y', 'Z').to_matrix().to_4x4(); l = R.uniform(.020, .032); O.torno((0, 0, 0), [(.0022, .036), (.0016, .036 + l * .5), (0, .036 + l)], 'plastico', tuple(k * 1.5 for k in MO), 5, q)
    O.torno((0, .030, 0), [(.014, 0), (.014, .010), (.009, .013), (.009, .026), (0, .027)], 'laton', (1, 1, 1), 14); O.caja((.012, .046, 0), (.030, .005, .012), 'oxido', CR, (0, 0, -18), .001); O.tubo([(0, .062 + .010 * math.sin(k / 12 * 2 * PI), .010 * math.cos(k / 12 * 2 * PI)) for k in range(12)], .0015, 'oxido', CR, 5, cerrado=True)
    saca('erizo')
