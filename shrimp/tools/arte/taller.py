"""Taller de armas: herramientas y materiales comunes (from taller import *)
blender -b --python arma.py -- [vista|hornea]   (cañón hacia +Y de Blender = -Z de Godot; origen en el gatillo)"""
import bpy, bmesh, math, sys, os, numpy as np
from mathutils import Vector as V, Matrix as M
A = os.path.expanduser('~/shrimp-arte/'); modo = 'vista'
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
def barra(sec, y0, y1, mat, grupo='arma', r=.0006, corta=(), seg=2, ang=30):
    """sección (x,z) estirada a lo largo del cañón"""
    bm = bmesh.new(); a = [bm.verts.new((x, y0, z)) for x, z in sec]; b = [bm.verts.new((x, y1, z)) for x, z in sec]; n = len(sec); bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('b'); bm.to_mesh(me); o = nuevo(me, 'b', mat, grupo)
    for c in corta: resta(o, c)
    return bisel(o, r, seg, ang)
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
SOLV = 'FAST'
def resta(o, c):
    m = o.modifiers.new('b', 'BOOLEAN'); m.object = c; m.operation = 'DIFFERENCE'; m.solver = SOLV; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='b'); quita(c)
def quita(c):
    for g in PZ.values():
        if c in g: g.remove(c)
    bpy.data.objects.remove(c)
def une(o, c):
    m = o.modifiers.new('b', 'BOOLEAN'); m.object = c; m.operation = 'UNION'; m.solver = SOLV; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='b'); quita(c)
def canta(o, ang=24):
    """caras planas planas de verdad: solo suaviza por debajo de ese ángulo"""
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(o.data)
    if 'custom_normal' in o.data.attributes: o.data.attributes.remove(o.data.attributes['custom_normal'])
    o.data.set_sharp_from_angle(angle=math.radians(ang)); return o
def corte(c, t, r=0, giro=(0, 0, 0)): return caja(c, t, 'corte', 'corte', r, giro)
def hueco(largo, ancho, alto, c, eje=0):   # ranura con los extremos redondos
    pts = [(c[1] - largo / 2 + ancho / 2 + math.cos(a) * ancho / 2, c[2] + math.sin(a) * ancho / 2) for a in np.linspace(math.pi / 2, math.pi * 1.5, 8)] + [(c[1] + largo / 2 - ancho / 2 + math.cos(a) * ancho / 2, c[2] + math.sin(a) * ancho / 2) for a in np.linspace(-math.pi / 2, math.pi / 2, 8)]
    return perfil(pts, alto, 'corte', 'corte', 0, x=c[0])
def tornillo(c, r=.0035, lado=1, mat='acero'):
    torno([(0, r), (.0012, r), (.0018, r * .82), (.0018, r * .45), (.0006, r * .42), (.0006, 0)], mat, eje='X', c=c, n=14) if lado > 0 else torno([(0, r), (-.0012, r), (-.0018, r * .82), (-.0018, r * .45), (-.0006, r * .42), (-.0006, 0)], mat, eje='X', c=c, n=14)
def ochavo(y0, y1, r, mat, k=.42, cz=.034):
    p = []; 
    for sx, sz in ((1, 1), (-1, 1), (-1, -1), (1, -1)): p += [(sx * r, sz * r * k), (sx * r * k, sz * r)] if sx * sz > 0 else [(sx * r * k, sz * r), (sx * r, sz * r * k)]
    bm = bmesh.new(); a = [bm.verts.new((x, y0, cz + z)) for x, z in p]; b = [bm.verts.new((x, y1, cz + z)) for x, z in p]; bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(8): bm.faces.new((a[i], b[i], b[(i + 1) % 8], a[(i + 1) % 8]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('o'); bm.to_mesh(me); return nuevo(me, 'o', mat, 'arma')
def texto(t, c, h, lado, mat='letra', gz=0):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = t; cu.size = h * 1.4; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 2; cu.extrude = .00012; o = bpy.data.objects.new('t', cu); me = bpy.data.meshes.new_from_object(o); bpy.data.objects.remove(o)
    me.transform(M.Translation(V(c)) @ (M.Rotation(math.pi / 2, 4, 'Z') if lado > 0 else M.Rotation(-math.pi / 2, 4, 'Z')) @ M.Rotation(math.pi / 2, 4, 'X')); nuevo(me, 't', mat, 'arma', False)
AC = (.42, .41, .40)
# ============ materiales (Cycles)
def material(m, col, rug, met, gasto=0, col2=None, grano=0, moteado=0, veta=False, cuadros=0):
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
    c = mz(mate('MULTIPLY', r1, .5), col, tuple(x * .62 for x in col))
    if veta:
        mv = N('Mapping'); mv.inputs['Scale'].default_value = (170, 9, 95); L.new(tc, mv.inputs[0]); rv = N('TexNoise'); rv.inputs['Scale'].default_value = 1; rv.inputs['Detail'].default_value = 5; rv.inputs['Distortion'].default_value = 1.2; L.new(mv.outputs[0], rv.inputs['Vector']); c = mz(mate('SMOOTH_MIN', mate('MULTIPLY', mate('MAXIMUM', mate('SUBTRACT', rv.outputs[0], .42), 0), 4.5), 1, .1), c, tuple(x * .30 for x in col))
    c = mz(ga, c, col2 or tuple(min(1, x * 2.2 + .05) for x in col)); c = mz(mate('MINIMUM', mate('MULTIPLY', suc, .9), .85), c, (.020, .014, .009)); L.new(c, b.inputs['Base Color'])
    ru = mate('ADD', mate('ADD', rug - .10, mate('MULTIPLY', r2, .10)), mate('MULTIPLY', r1, .14)); ru = mate('ADD', mate('SUBTRACT', ru, mate('MULTIPLY', ga, .16 if met or col2 else .05)), mate('MULTIPLY', suc, .25)); L.new(mate('MINIMUM', ru, 1), b.inputs['Roughness'])
    if col2 and not met: L.new(mate('MULTIPLY', ga, .9), b.inputs['Metallic'])
    else: b.inputs['Metallic'].default_value = met
    h = mate('MULTIPLY', r2, .25)
    if moteado: vo = N('TexVoronoi'); vo.inputs['Scale'].default_value = moteado; L.new(tc, vo.inputs['Vector']); h = mate('ADD', h, mate('MULTIPLY', vo.outputs[0], -1.6))
    if cuadros:   # picado en rombos de las cachas
        sp = N('SeparateXYZ'); L.new(tc, sp.inputs[0]); d = [mate('PINGPONG', mate('MULTIPLY', mate('ADD', mate('MULTIPLY', sp.outputs[1], a), mate('MULTIPLY', sp.outputs[2], b_)), 1 / cuadros), .5) for a, b_ in ((.88, .47), (.47, -.88))]
        h = mate('ADD', h, mate('MULTIPLY', mate('SMOOTH_MIN', mate('MULTIPLY', d[0], 3), mate('MULTIPLY', d[1], 3), .2), 3.2))
    bu = N('Bump'); bu.inputs['Distance'].default_value = grano; bu.inputs['Strength'].default_value = 1; L.new(h, bu.inputs['Height']); L.new(bv.outputs[0], bu.inputs['Normal']); L.new(bu.outputs[0], b.inputs['Normal'])
TABLA = {'nitro': dict(col=(.030, .031, .034), rug=.44, met=1, gasto=.40, col2=(.26, .26, .27), grano=.00005), 'poli': dict(col=(.0165, .0168, .0180), rug=.60, met=0, gasto=.18, grano=.00016), 'rugoso': dict(col=(.0135, .0137, .0145), rug=.78, met=0, gasto=.15, grano=.00055, moteado=900), 'brillo': dict(col=(.10, .75, .85), rug=.2, met=0), 'pavon': dict(col=(.085, .090, .102), rug=.36, met=1, gasto=.85, col2=(.46, .45, .43), grano=.00004), 'pavon2': dict(col=(.060, .062, .068), rug=.50, met=1, gasto=.75, col2=(.40, .39, .37), grano=.00007), 'nogal': dict(col=(.115, .046, .020), rug=.46, met=0, gasto=.45, col2=(.22, .12, .06), grano=.0002, veta=True), 'cacha': dict(col=(.100, .040, .018), rug=.55, met=0, gasto=.5, col2=(.20, .11, .055), grano=.00026, veta=True, cuadros=.00125),
    'metal': dict(col=(.028, .030, .034), rug=.46, met=0, gasto=1.0, col2=AC, grano=.00010), 'polimero': dict(col=(.022, .023, .025), rug=.62, met=0, gasto=.35, grano=.00022), 'verde': dict(col=(.105, .100, .062), rug=.60, met=0, gasto=.8, col2=(.20, .195, .15), grano=.00016),
    'goma': dict(col=(.016, .016, .017), rug=.80, met=0, gasto=.15, grano=.00030, moteado=1100), 'acero': dict(col=(.23, .225, .22), rug=.36, met=1, gasto=.6, col2=(.5, .49, .47), grano=.00006), 'laton': dict(col=(.62, .40, .13), rug=.30, met=1, gasto=.3, col2=(.8, .6, .3), grano=.00004),
    'cinta': dict(col=(.62, .16, .02), rug=.70, met=0, gasto=.7, col2=(.35, .12, .04), grano=.0003), 'letra': dict(col=(.52, .50, .44), rug=.75, met=0, gasto=1.2, col2=(.12, .12, .11), grano=.0001), 'vidrio': dict(col=(.012, .02, .032), rug=.06, met=0, grano=0), 'faro': dict(col=(.8, .82, .85), rug=.1, met=0, grano=0),
    'arena': dict(col=(.235, .185, .115), rug=.62, met=0, gasto=.8, col2=(.36, .33, .27), grano=.00016), 'gris': dict(col=(.075, .080, .088), rug=.52, met=0, gasto=.9, col2=(.42, .41, .40), grano=.00012), 'rojo': dict(col=(.38, .02, .015), rug=.45, met=0, gasto=.2, grano=.0001), 'madera': dict(col=(.150, .058, .022), rug=.50, met=0, gasto=.5, col2=(.27, .15, .075), grano=.0002, veta=True), 'punto': dict(col=(.15, .9, .2), rug=.4, met=0, grano=0)}

def remata(nombre, foto_=None):
    """materiales, une por piezas y guarda arma_<nombre>.blend"""
    global O
    for o in PZ.pop('corte', []): bpy.data.objects.remove(o)
    for n, k in TABLA.items():
        if n in bpy.data.materials: material(bpy.data.materials[n], **k)
    O = {}
    for g, l in PZ.items():
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in l]; bpy.context.view_layer.objects.active = l[0]; bpy.ops.object.join() if len(l) > 1 else None; O[g] = l[0]; l[0].name = g; l[0].data.name = g; aplica(l[0], 'TRIANGULATE')
    print({g: len(o.data.polygons) for g, o in O.items()}, 'total', sum(len(o.data.polygons) for o in O.values()))
    S.render.engine = 'CYCLES'; S.view_settings.view_transform = 'AgX'; bpy.ops.wm.save_as_mainfile(filepath=A + f'arma_{nombre}.blend')
    if foto_ and nombre == 'pistola': luces(); foto(foto_ + '_1.png', (-.46, -.18, .10), (0, .025, -.040), 52, 1300, 800, 32); foto(foto_ + '_2.png', (.38, .29, .15), (0, .025, -.034), 62, 1300, 800, 32)
    elif foto_: luces(); foto(foto_ + '_1.png', (-.62, -.22, .16), (0, .10, -.02), 42, 1100, 620, 24); foto(foto_ + '_2.png', (.50, .42, .20), (0, .09, -.02), 38, 1100, 620, 24)
def luces():
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.05, .06, .08, 1)
    for p, e, c, s in (((.6, .3, .9), 14, (1, .93, .82), .5), ((-.9, .4, .3), 9, (.6, .8, 1), .6), ((.2, -.8, .5), 7, (1, .7, .45), .4)):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.color = c; l.size = s; o = bpy.data.objects.new('l', l); S.collection.objects.link(o); o.location = p; o.rotation_euler = (V((0, .05, 0)) - V(p)).to_track_quat('-Z', 'Y').to_euler()
def foto(n, p, a, f=70, w=1500, h=800, m=64):
    ca = bpy.data.cameras.new('c'); ca.lens = f; ca.clip_start = .01; o = bpy.data.objects.new('c', ca); S.collection.objects.link(o); o.location = p; o.rotation_euler = (V(a) - V(p)).to_track_quat('-Z', 'Y').to_euler(); S.camera = o; S.render.resolution_x = w; S.render.resolution_y = h; S.cycles.samples = m; S.cycles.use_denoising = True; S.render.filepath = n; bpy.ops.render.render(write_still=True)
