"""Fusil compacto «SG-4 Lonja»: modelo, texturas horneadas y exportación.
blender -b --python arma.py -- [vista|hornea]   (cañón hacia +Y de Blender = -Z de Godot; origen en el gatillo)"""
import bpy, bmesh, math, sys, os, numpy as np
from mathutils import Vector as V, Matrix as M
A = os.path.expanduser('~/shrimp-arte/'); modo = (sys.argv[sys.argv.index('--') + 1:] or ['vista'])[0]
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; PZ = {}
def nuevo(me, n, mat, grupo, suave=True):
    o = bpy.data.objects.new(n, me); S.collection.objects.link(o); m = bpy.data.materials.get(mat) or bpy.data.materials.new(mat); me.materials.clear(); me.materials.append(m); PZ.setdefault(grupo, []).append(o)
    me.polygons.foreach_set('use_smooth', [suave] * len(me.polygons)); return o
def aplica(o, tipo, **k):
    m = o.modifiers.new('m', tipo)
    for a, b in k.items(): setattr(m, a, b)
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='m'); o.select_set(False)
import time; T0 = time.time()
def bisel(o, r, seg=2, ang=30):
    if r > 0: aplica(o, 'BEVEL', width=r, segments=seg, limit_method='ANGLE', angle_limit=math.radians(ang), harden_normals=False)
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); aplica(o, 'WEIGHTED_NORMAL', keep_sharp=False, weight=80); return o
def perfil(pts, ancho, mat, grupo='arma', r=.0012, x=0, seg=2, redondo=0, corta=(), afina=0):
    """silueta (y,z) extruida en x; redondo: suaviza las esquinas de la silueta; corta: lista de objetos a restar"""
    P = [V((0, a, b)) for a, b in pts]
    if redondo:
        Q = []; n = len(P)
        for i in range(n):
            a, b, c = P[i - 1], P[i], P[(i + 1) % n]; d = min(redondo, (a - b).length * .45, (c - b).length * .45); p = b + (a - b).normalized() * d; q = b + (c - b).normalized() * d
            Q += [(p * (1 - t) ** 2 + b * 2 * t * (1 - t) + q * t * t) for t in (0, .25, .5, .75, 1)]
        P = Q
    bm = bmesh.new(); n = len(P); L = [bm.verts.new((x - ancho / 2, p.y, p.z)) for p in P]; R = [bm.verts.new((x + ancho / 2, p.y, p.z)) for p in P]
    bm.faces.new(L); bm.faces.new(R[::-1])
    for i in range(n): bm.faces.new((L[i], R[i], R[(i + 1) % n], L[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('p'); bm.to_mesh(me); o = nuevo(me, 'p', mat, grupo)
    for c in corta: resta(o, c)
    return bisel(o, r, seg)
def caja(c, t, mat, grupo='arma', r=.0008, giro=(0, 0, 0), seg=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); me = bpy.data.meshes.new('c'); bm.to_mesh(me); o = nuevo(me, 'c', mat, grupo); me.transform(M.Translation(V(c)) @ M.Rotation(math.radians(giro[2]), 4, 'Z') @ M.Rotation(math.radians(giro[1]), 4, 'Y') @ M.Rotation(math.radians(giro[0]), 4, 'X') @ M.Diagonal(V((*t, 1)))); return bisel(o, r, seg)
def torno(perf, mat, grupo='arma', eje='Y', c=(0, 0, 0), n=28, r=0, aplasta=1):
    """perf: [(posición a lo largo, radio)]"""
    bm = bmesh.new(); an = []
    for y, q in perf: an.append([bm.verts.new((math.cos(2 * math.pi * k / n) * q * aplasta, y, math.sin(2 * math.pi * k / n) * q)) for k in range(n)])
    for a, b in zip(an, an[1:]):
        for k in range(n): bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if perf[0][1] > .0001: bm.faces.new(an[0][::-1])
    if perf[-1][1] > .0001: bm.faces.new(an[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('t'); bm.to_mesh(me)
    R = {'Y': M(), 'X': M.Rotation(-math.pi / 2, 4, 'Z'), 'Z': M.Rotation(math.pi / 2, 4, 'X')}[eje]; me.transform(M.Translation(V(c)) @ R); o = nuevo(me, 't', mat, grupo); return bisel(o, r, 2, 35)
def resta(o, c):
    m = o.modifiers.new('b', 'BOOLEAN'); m.object = c; m.operation = 'DIFFERENCE'; m.solver = 'FAST'; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='b'); quita(c)
def quita(c):
    for g in PZ.values():
        if c in g: g.remove(c)
    bpy.data.objects.remove(c)
def corte(c, t, r=0, giro=(0, 0, 0)): return caja(c, t, 'corte', 'corte', r, giro)
def hueco(largo, ancho, alto, c, eje=0):   # ranura con los extremos redondos
    pts = [(c[1] - largo / 2 + ancho / 2 + math.cos(a) * ancho / 2, c[2] + math.sin(a) * ancho / 2) for a in np.linspace(math.pi / 2, math.pi * 1.5, 8)] + [(c[1] + largo / 2 - ancho / 2 + math.cos(a) * ancho / 2, c[2] + math.sin(a) * ancho / 2) for a in np.linspace(-math.pi / 2, math.pi / 2, 8)]
    return perfil(pts, alto, 'corte', 'corte', 0, x=c[0])
def tornillo(c, r=.0035, lado=1, mat='acero'):
    torno([(0, r), (.0012, r), (.0018, r * .82), (.0018, r * .45), (.0006, r * .42), (.0006, 0)], mat, eje='X', c=c, n=14) if lado > 0 else torno([(0, r), (-.0012, r), (-.0018, r * .82), (-.0018, r * .45), (-.0006, r * .42), (-.0006, 0)], mat, eje='X', c=c, n=14)
# ============ cajón de mecanismos
inf = perfil([(-.098, .018), (.108, .018), (.112, .002), (.108, -.030), (.040, -.040), (.034, -.022), (-.030, -.018), (-.060, -.020), (-.080, -.004), (-.100, .004)], .025, 'metal', r=.0018, redondo=.006, corta=[corte((0, .074, -.02), (.0205, .054, .09))])
perfil([(.030, -.046), (.114, -.036), (.114, -.022), (.030, -.026)], .029, 'metal', r=.002, redondo=.003, corta=[corte((0, .074, -.03), (.0212, .056, .05))])   # boca del cargador
sup = perfil([(-.104, .017), (.122, .017), (.124, .030), (.122, .050), (.100, .0555), (-.085, .0555), (-.104, .046)], .0265, 'metal', r=.0045, seg=3, redondo=.004, corta=[corte((.0135, .052, .0375), (.012, .066, .0165), .001)])
torno([(-.10, .0128), (.02, .0128), (.022, .0118), (.09, .0118)], 'metal', c=(-.0, -.002, .034), n=24)   # refuerzo cilíndrico que asoma a los lados
caja((.0118, -.0, .0475), (.006, .030, .010), 'metal', r=.0022); torno([(-.004, .0072), (.016, .0066), (.018, .0055)], 'metal', c=(.0125, -.004, .043), n=18)   # empujador
perfil([(.018, .047), (.026, .051), (.026, .027), (.018, .023)], .006, 'metal', x=.0142, r=.0014)   # deflector
caja((.0135, .052, .0275), (.0022, .064, .0018), 'acero', r=.0005); caja((.0152, .078, .0262), (.002, .012, .003), 'acero', r=.0006)   # tapa abierta de la ventana
# cerrojo (se mueve)
torno([(-.034, .0088), (.030, .0088), (.032, .0078)], 'acero', 'cerrojo', c=(.0030, .053, .0375), n=20); caja((.0108, .058, .0375), (.0016, .010, .005), 'laton', 'cerrojo', r=.0005)
perfil([(-.112, .049), (-.096, .0535), (-.088, .0535), (-.088, .047), (-.110, .044)], .034, 'polimero', 'tirador', r=.0016); caja((-.0155, -.099, .049), (.007, .014, .0085), 'polimero', 'tirador', r=.0018)
for y, z in ((-.074, .010), (.096, .008), (-.018, -.006), (.006, -.006)):
    tornillo((.0125, y, z), .0036, 1); tornillo((-.0125, y, z), .0036, -1)
torno([(0, .0058), (.0032, .0056), (.0040, .0045)], 'metal', eje='X', c=(-.0165, -.036, -.004), n=16); caja((-.0195, -.029, -.0035), (.0032, .019, .0052), 'metal', r=.0014, giro=(-18, 0, 0))   # selector
perfil([(.036, .004), (.050, .006), (.050, -.012), (.040, -.014)], .004, 'metal', x=.0142, r=.0010, redondo=.003); caja((-.0145, .036, .004), (.004, .010, .022), 'metal', r=.0012)   # retén del cargador y del cerrojo
# guardamonte y gatillo
g = [(-.028, -.020), (-.026, -.040), (-.014, -.050), (.022, -.0505), (.034, -.044), (.036, -.026), (.032, -.026), (.030, -.041), (.020, -.0465), (-.012, -.046), (-.022, -.038), (-.024, -.020)]
perfil(g, .011, 'metal', r=.0010); perfil([(-.004, -.012), (.006, -.012), (.006, -.022), (.0095, -.033), (.0125, -.041), (.0085, -.041), (.002, -.034), (-.002, -.022)], .0065, 'acero', 'gatillo', r=.0014, redondo=.003)
# empuñadura
perfil([(-.026, -.014), (-.030, -.026), (-.040, -.060), (-.054, -.104), (-.058, -.118), (-.054, -.124), (-.020, -.119), (-.014, -.112), (-.016, -.094), (-.008, -.066), (-.004, -.052), (-.006, -.040), (.002, -.030), (.000, -.014)][::-1], .030, 'goma', r=.0085, seg=4, redondo=.010)
perfil([(-.057, -.121), (-.020, -.116), (-.0195, -.1245), (-.056, -.1295)], .0305, 'polimero', r=.002, redondo=.003)
# ============ guardamanos ochavado con ranuras
def ochavo(y0, y1, r, mat, k=.42, cz=.034):
    p = []; 
    for sx, sz in ((1, 1), (-1, 1), (-1, -1), (1, -1)): p += [(sx * r, sz * r * k), (sx * r * k, sz * r)] if sx * sz > 0 else [(sx * r * k, sz * r), (sx * r, sz * r * k)]
    bm = bmesh.new(); a = [bm.verts.new((x, y0, cz + z)) for x, z in p]; b = [bm.verts.new((x, y1, cz + z)) for x, z in p]; bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(8): bm.faces.new((a[i], b[i], b[(i + 1) % 8], a[(i + 1) % 8]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('o'); bm.to_mesh(me); return nuevo(me, 'o', mat, 'arma')
gm = ochavo(.124, .392, .0225, 'verde')
hu = ochavo(.118, .400, .0180, 'corte'); resta(gm, hu)
for i in range(5):
    y = .160 + i * .050
    for sx in (1, -1): resta(gm, hueco(.036, .0085, .012, (sx * .0215, y, .034)))
    c = caja((0, y, .0115), (.0085, .036, .012), 'corte', 'corte', 0); resta(gm, c)
for i in range(6):
    for sx in (1, -1): c = corte((sx * .0172, .146 + i * .046, .0515), (.012, .020, .006), 0, (0, sx * 45, 0)); resta(gm, c)
bisel(gm, .0009, 2, 32); torno([(.118, .0212), (.128, .0212)], 'metal', c=(0, 0, .034), n=28, r=.0008); perfil([(.386, .0125), (.394, .0125), (.394, .0555), (.386, .0555)], .040, 'metal', r=.002) if False else None
# cañón, toma de gases y bocacha
torno([(.12, .0098), (.30, .0098), (.302, .0086), (.455, .0082)], 'acero', c=(0, 0, .034), n=24); torno([(.30, .013), (.328, .013)], 'metal', c=(0, 0, .034), r=.001); torno([(.124, .0032), (.330, .0032)], 'acero', c=(0, 0, .0475), n=12)
b = torno([(.440, .0105), (.446, .0125), (.505, .0125), (.510, .0112), (.510, .0052), (.460, .0052)], 'metal', c=(0, 0, .034), n=30, r=.0005)
for i in range(3):
    c = corte((0, .462 + i * .0145, .036), (.04, .0065, .0125), 0); resta(b, c)
bisel(b, .0005, 1, 35); torno([(.434, .0112), (.440, .0112)], 'acero', c=(0, 0, .034), n=6)
# ============ carril superior con dientes
perfil([(-.092, .0535), (.392, .0535), (.392, .0585), (-.092, .0585)], .0158, 'metal', r=.0006)
for i in range(47): caja((0, -.0875 + i * .01020, .0602), (.0212, .0056, .0046), 'metal', r=.0009, seg=1)
# ============ culata
torno([(-.225, .0142), (-.100, .0142)], 'metal', c=(0, 0, .030), n=24); torno([(-.106, .0172), (-.100, .0172)], 'acero', c=(0, 0, .030), n=8)
perfil([(-.300, .053), (-.170, .053), (-.158, .046), (-.150, .022), (-.156, .012), (-.190, .010), (-.215, -.010), (-.268, -.066), (-.292, -.072), (-.303, -.066)], .032, 'verde', r=.0055, seg=3, redondo=.010, corta=[hueco(.060, .020, .08, (0, -.250, -.004)), corte((0, -.235, .0305), (.0290, .20, .0290), .002)])
perfil([(-.313, .056), (-.299, .056), (-.300, -.074), (-.308, -.076), (-.316, -.066)], .036, 'goma', r=.004, seg=3, redondo=.005); perfil([(-.200, .008), (-.176, .008), (-.176, -.004), (-.196, -.004)], .012, 'polimero', r=.0015, redondo=.002)
for sx in (1, -1): torno([(0, .0062), (.0025 * sx, .0062), (.0025 * sx, .0040), (-.002 * sx, .0040)], 'acero', eje='X', c=(sx * .0155, -.283, -.038), n=16)
# ============ cargador curvo
def cargador():
    pts = []; R = .36; cy, cz = .074 + R, -.018
    f = lambda a, r: (cy - math.cos(a) * r, cz - math.sin(a) * r)
    an = np.linspace(-.05, .47, 12); ext = [f(a, R + .0255) for a in an]; inn = [f(a, R - .0255) for a in an]
    perfil(ext + inn[::-1], .0198, 'polimero', 'cargador', r=.0022, seg=2)
    for a in np.linspace(.16, .41, 6): p, q = f(a, R + .0262), f(a, R - .0262); c = V((0, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2)); caja(c, (.0218, .0524, .0036), 'polimero', 'cargador', r=.0011, giro=(math.degrees(a), 0, 0))
    a = .475; c = f(a, R); caja((0, c[0], c[1]), (.0245, .058, .011), 'goma', 'cargador', r=.0026, giro=(math.degrees(a), 0, 0))
    a = -.055; c = f(a, R)
    for k, x in ((0, .0035), (1, -.0035)): torno([(-.026, .0044), (.010, .0044), (.013, .0032), (.026, .0014), (.027, 0)], 'laton', 'cargador', c=(x, c[0], c[1] + .003 - k * .006), n=12)
cargador()
# ============ visor de punto rojo
cz = .0625; perfil([(-.012, cz), (.050, cz), (.050, cz + .008), (.044, cz + .012), (-.006, cz + .012), (-.012, cz + .008)], .026, 'polimero', r=.0016); caja((.0165, .019, cz + .006), (.006, .020, .008), 'acero', r=.0012); torno([(0, .005), (.006, .005)], 'acero', eje='X', c=(.0185, .019, cz + .006), n=6)
def marco():
    o = perfil([(-.002, cz + .010), (.042, cz + .010), (.045, cz + .020), (.040, cz + .0455), (.004, cz + .0455), (-.002, cz + .036)], .034, 'polimero', r=0, redondo=.004); c = perfil([(-.02, cz + .0145), (.06, cz + .0145), (.06, cz + .0420), (-.02, cz + .0420)], .0270, 'corte', 'corte', r=.004, seg=3); resta(o, c); bisel(o, .0011, 2, 35)
marco(); torno([(0, .0055), (.0045, .0055), (.005, .0048)], 'polimero', eje='X', c=(.0170, .024, cz + .024), n=20)
bm = bmesh.new(); v = [bm.verts.new((x, .034, z)) for x, z in ((-.0142, cz + .013), (.0142, cz + .013), (.0142, cz + .0432), (-.0142, cz + .0432))]; bm.faces.new(v); me = bpy.data.meshes.new('l'); bm.to_mesh(me); nuevo(me, 'l', 'lente', 'lente')
# miras abatidas de reserva, linterna y empuñadura delantera
for y in (-.076, .372): perfil([(y - .014, .062), (y + .014, .062), (y + .014, .067), (y + .004, .0705), (y - .014, .0705)], .017, 'polimero', r=.0012); torno([(-.010, .0028), (.010, .0028)], 'acero', eje='X', c=(0, y + .010, .066), n=10)
torno([(.285, .0085), (.288, .0095), (.345, .0095), (.349, .0125), (.378, .0125), (.380, .0112), (.380, .0100), (.374, .0098)], 'metal', c=(-.0345, 0, .040), n=24, r=.0004); torno([(.3735, .0098), (.3737, 0)], 'faro', c=(-.0345, 0, .040), n=20); caja((-.0265, .318, .040), (.010, .030, .012), 'polimero', r=.0016); torno([(.280, .0070), (.286, .0074)], 'goma', c=(-.0345, 0, .040), n=16)
perfil([(.236, .0110), (.300, .0110), (.300, .003), (.286, -.004), (.268, -.020), (.258, -.024), (.246, -.018), (.236, .000)], .024, 'polimero', r=.0045, seg=3, redondo=.006)   # tope de mano
# cinta naranja y letras
torno([(-.004, .0238), (.010, .0238)], 'cinta', c=(0, .366, .034), n=8, r=.0002) if False else None
def texto(t, c, h, lado, mat='letra', gz=0):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = t; cu.size = h * 1.4; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 2; cu.extrude = .00012; o = bpy.data.objects.new('t', cu); me = bpy.data.meshes.new_from_object(o); bpy.data.objects.remove(o)
    me.transform(M.Translation(V(c)) @ (M.Rotation(math.pi / 2, 4, 'Z') if lado > 0 else M.Rotation(-math.pi / 2, 4, 'Z')) @ M.Rotation(math.pi / 2, 4, 'X')); nuevo(me, 't', mat, 'arma', False)
texto('SG-4', (-.0134, -.052, .0085), .0062, -1); texto('LONJA  5,56', (-.0134, .086, -.004), .0030, -1); texto('17', (.0162, -.200, .028), .018, 1); texto('17', (-.0162, -.200, .028), .018, -1)
torno([(-.150, .0147), (-.136, .0147)], 'cinta', c=(0, 0, .030), n=24, r=.0003)
quedan = PZ.pop('corte', []); [bpy.data.objects.remove(o) for o in quedan]
# ============ materiales (Cycles)
def material(m, col, rug, met, gasto=0, col2=None, grano=0, moteado=0):
    m.use_nodes = True; t = m.node_tree; n = t.nodes; L = t.links; b = n['Principled BSDF']; N = lambda k: n.new('ShaderNode' + k)
    def mate(op, a, b_, c=None):
        q = N('Math'); q.operation = op
        for i, x in enumerate((a, b_, c)):
            if x is None: continue
            if isinstance(x, (int, float)): q.inputs[i].default_value = x
            else: L.new(x, q.inputs[i])
        return q.outputs[0]
    tc = N('TexCoord').outputs['Object']; bv = N('Bevel'); bv.samples = 12; bv.inputs[0].default_value = .0014; ge = N('NewGeometry'); dt = N('VectorMath'); dt.operation = 'DOT_PRODUCT'; L.new(bv.outputs[0], dt.inputs[0]); L.new(ge.outputs['Normal'], dt.inputs[1])
    def ruido(e, d=4, ds=0): q = N('TexNoise'); q.inputs['Scale'].default_value = e; q.inputs['Detail'].default_value = d; q.inputs['Distortion'].default_value = ds; L.new(tc, q.inputs['Vector']); return q.outputs[0]
    canto = mate('MULTIPLY', mate('SUBTRACT', 1, dt.outputs['Value']), 9.0); r1, r2 = ruido(55), ruido(320, 6)
    ga = mate('SMOOTH_MIN', mate('MULTIPLY', mate('MAXIMUM', mate('SUBTRACT', mate('ADD', canto, mate('MULTIPLY', r1, .55)), .36), 0), 4.0 * gasto), 1.0, .1)
    mp = N('Mapping'); mp.inputs['Scale'].default_value = (30, 420, 60); mp.inputs['Rotation'].default_value = (.5, .3, .8); L.new(tc, mp.inputs[0]); ra = N('TexNoise'); ra.inputs['Scale'].default_value = 1.0; ra.inputs['Detail'].default_value = 3; L.new(mp.outputs[0], ra.inputs['Vector'])
    ray = mate('MULTIPLY', mate('MAXIMUM', mate('SUBTRACT', ra.outputs[0], .70), 0), 5.0 * min(1, gasto)); ga = mate('MINIMUM', mate('ADD', ga, ray), 1)
    ao = N('AmbientOcclusion'); ao.samples = 12; ao.inputs['Distance'].default_value = .010; suc = mate('MULTIPLY', mate('SUBTRACT', 1, ao.outputs['AO']), mate('ADD', .35, r1))
    def mz(f, a, b_): q = N('MixRGB'); L.new(f, q.inputs[0]); [L.new(x, q.inputs[i]) if not isinstance(x, tuple) else setattr(q.inputs[i], 'default_value', (*x, 1)) for i, x in ((1, a), (2, b_))]; return q.outputs[0]
    c = mz(mate('MULTIPLY', r1, .5), col, tuple(x * .62 for x in col)); c = mz(ga, c, col2 or tuple(min(1, x * 2.2 + .05) for x in col)); c = mz(mate('MINIMUM', mate('MULTIPLY', suc, .9), .85), c, (.020, .014, .009)); L.new(c, b.inputs['Base Color'])
    ru = mate('ADD', mate('ADD', rug - .10, mate('MULTIPLY', r2, .10)), mate('MULTIPLY', r1, .14)); ru = mate('ADD', mate('SUBTRACT', ru, mate('MULTIPLY', ga, .16 if met or col2 else .05)), mate('MULTIPLY', suc, .25)); L.new(mate('MINIMUM', ru, 1), b.inputs['Roughness'])
    if col2 and not met: L.new(mate('MULTIPLY', ga, .9), b.inputs['Metallic'])
    else: b.inputs['Metallic'].default_value = met
    h = mate('MULTIPLY', r2, .25)
    if moteado: vo = N('TexVoronoi'); vo.inputs['Scale'].default_value = moteado; L.new(tc, vo.inputs['Vector']); h = mate('ADD', h, mate('MULTIPLY', vo.outputs[0], -1.6))
    bu = N('Bump'); bu.inputs['Distance'].default_value = grano; bu.inputs['Strength'].default_value = 1; L.new(h, bu.inputs['Height']); L.new(bv.outputs[0], bu.inputs['Normal']); L.new(bu.outputs[0], b.inputs['Normal'])
AC = (.42, .41, .40)
for n, k in {'metal': dict(col=(.028, .030, .034), rug=.46, met=0, gasto=1.0, col2=AC, grano=.00010), 'polimero': dict(col=(.022, .023, .025), rug=.62, met=0, gasto=.35, grano=.00022), 'verde': dict(col=(.105, .100, .062), rug=.60, met=0, gasto=.8, col2=(.20, .195, .15), grano=.00016),
    'goma': dict(col=(.016, .016, .017), rug=.80, met=0, gasto=.15, grano=.00030, moteado=1100), 'acero': dict(col=(.23, .225, .22), rug=.36, met=1, gasto=.6, col2=(.5, .49, .47), grano=.00006), 'laton': dict(col=(.62, .40, .13), rug=.30, met=1, gasto=.3, col2=(.8, .6, .3), grano=.00004),
    'cinta': dict(col=(.62, .16, .02), rug=.70, met=0, gasto=.7, col2=(.35, .12, .04), grano=.0003), 'letra': dict(col=(.52, .50, .44), rug=.75, met=0, gasto=1.2, col2=(.12, .12, .11), grano=.0001), 'faro': dict(col=(.8, .82, .85), rug=.1, met=0, grano=0)}.items():
    if n in bpy.data.materials: material(bpy.data.materials[n], **k)
O = {}
for g, l in PZ.items():
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.join() if len(l) > 1 else None; O[g] = l[0]; l[0].name = g; l[0].data.name = g; aplica(l[0], 'TRIANGULATE')
print({g: len(o.data.polygons) for g, o in O.items()}, 'total', sum(len(o.data.polygons) for o in O.values()))
def luces():
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.05, .06, .08, 1)
    for p, e, c, s in (((.6, .3, .9), 14, (1, .93, .82), .5), ((-.9, .4, .3), 9, (.6, .8, 1), .6), ((.2, -.8, .5), 7, (1, .7, .45), .4)):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.color = c; l.size = s; o = bpy.data.objects.new('l', l); S.collection.objects.link(o); o.location = p; o.rotation_euler = (V((0, .05, 0)) - V(p)).to_track_quat('-Z', 'Y').to_euler()
def foto(n, p, a, f=70, w=1500, h=800, m=64):
    ca = bpy.data.cameras.new('c'); ca.lens = f; ca.clip_start = .01; o = bpy.data.objects.new('c', ca); S.collection.objects.link(o); o.location = p; o.rotation_euler = (V(a) - V(p)).to_track_quat('-Z', 'Y').to_euler(); S.camera = o; S.render.resolution_x = w; S.render.resolution_y = h; S.cycles.samples = m; S.cycles.use_denoising = True; S.render.filepath = n; bpy.ops.render.render(write_still=True)
S.render.engine = 'CYCLES'; S.view_settings.view_transform = 'AgX'
bpy.ops.wm.save_as_mainfile(filepath=A + 'arma.blend')
if modo == 'vista':
    luces(); Z = sys.argv[sys.argv.index('--') + 2]; foto(Z + '_1.png', (-.50, -.10, .10), (0, .045, -.03), 50, 1200, 800, 32); foto(Z + '_2.png', (.42, -.32, .26), (.0, .07, .02), 38, 1200, 800, 32)
