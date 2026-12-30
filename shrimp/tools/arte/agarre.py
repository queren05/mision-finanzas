"""Cierra los dedos hasta tocar el arma -> assets/armas/agarres.json ; -- <foto> para ver"""
import bpy, os, json, math, sys, numpy as np
from mathutils import Vector as V, Matrix as M, Euler
from mathutils.bvhtree import BVHTree
A = os.path.expanduser('~/shrimp-arte/'); aqui = os.path.dirname(os.path.abspath(__file__)); ar = sys.argv[sys.argv.index('--') + 1:]; NOM = ar[0]; foto = ar[1] if len(ar) > 1 else None   # -- <arma> [foto] [cargador]
bpy.ops.wm.open_mainfile(filepath=A + 'brazo.blend'); H = json.load(open(A + 'brazo_huesos.json'))
with bpy.data.libraries.load(A + ('arma.blend' if NOM == 'sg4' else f'arma_{NOM}.blend')) as (a, b): b.objects = [n for n in a.objects if n in ('arma', 'cargador', 'gatillo', 'tirador', 'cerrojo')]
G = b.objects; [bpy.context.scene.collection.objects.link(o) for o in G]
vs, fs = [], []
for o in G:
    n = len(vs); vs += [v.co.copy() for v in o.data.vertices]; fs += [[n + i for i in p.vertices] for p in o.data.polygons]
BV = BVHTree.FromPolygons(vs, fs); RAD = {'indice': .0112, 'medio': .0114, 'anular': .0109, 'menique': .0099, 'pulgar': .0118}
gr = math.radians
def base(x, y, z): return M((x, y, z)).transposed().to_4x4()
# (izquierda, colocación de la mano en el arma, dedos fijos o tope por falange)
R0 = M.Translation(V((.0300, -.128, -.037))) @ M.Rotation(gr(-17), 4, 'X') @ M.Rotation(gr(8), 4, 'Z') @ base((0, 0, -1), (0, 1, 0), (1, 0, 0))
f = V((.86, .50, 0)).normalized(); Li = M.Translation(V((-.049, .150, -.0075))) @ M.Rotation(gr(-6), 4, 'Y') @ base((-f.y, f.x, 0), f, (0, 0, -1))
Lc = M.Translation(V((-.052, .055, -.150))) @ M.Rotation(gr(-10), 4, 'X') @ base((0, .35, .94), (.80, .56, -.21), (-.60, .75, -.28))
AG = {'derecha': (0, R0, {'indice': (4, 40, 24), 'medio': (30, 84, 46), 'anular': (30, 86, 46), 'menique': (32, 86, 44), 'pulgar': (24, 44, 40)}), 'izquierda': (1, Li, {}), 'cargador': (1, Lc, {})}
D_ = AG['derecha'][2]; F4 = M.Diagonal((-1, 1, 1, 1)); T_ = lambda x, y, z: M.Translation(V((x, y, z)))
if NOM == 'subfusil': AG['izquierda'] = (1, T_(0, .172, .026) @ F4 @ T_(0, -.030, -.060) @ M.Rotation(gr(13), 4, 'X') @ T_(0, .030, .060) @ R0 @ F4, dict(D_, indice=(30, 78, 44), pulgar=(20, 34, 30))); AG['cargador'] = (1, T_(0, .002, -.010) @ Lc, {})
if NOM == 'escopeta': AG['izquierda'] = (1, T_(0, .125, -.0235) @ Li, {}); AG['cargador'] = (1, T_(.012, -.010, .085) @ Lc, {})
if NOM == 'precision': AG['izquierda'] = (1, T_(-.002, .050, -.0010) @ Li, {}); AG['cargador'] = (1, T_(-.001, .012, .050) @ Lc, {})
if NOM == 'ametralladora': AG['izquierda'] = (1, T_(0, .080, -.0215) @ Li, {}); AG['cargador'] = (1, T_(-.042, .022, .035) @ Lc, {})
if NOM == 'asalto': AG['izquierda'] = (1, T_(0, .045, -.0060) @ Li, {}); AG['cargador'] = (1, T_(0, .034, .010) @ Lc, {})
if NOM == 'tambor': AG['izquierda'] = (1, T_(-.002, .110, -.0030) @ Li, {}); AG['cargador'] = (1, T_(-.018, .016, .060) @ Lc, {})
if NOM == 'buey': AG['izquierda'] = (1, T_(0, .008, -.0080) @ Li, {}); AG['cargador'] = (1, T_(-.002, .010, -.020) @ Lc, {})
if NOM == 'cachalote': AG['izquierda'] = (1, T_(-.002, .140, -.0010) @ Li, {}); AG['cargador'] = (1, T_(-.005, .030, .045) @ Lc, {})
if NOM == 'medusa': AG['izquierda'] = (1, T_(0, .050, -.0060) @ Li, {}); AG['cargador'] = (1, T_(-.004, .012, .060) @ Lc, {})
if NOM == 'pistola': R1 = T_(0, -.019, -.002) @ R0; AG['derecha'] = (0, R1, dict(D_, indice=(8, 44, 26), medio=(26, 80, 46), anular=(26, 82, 46), menique=(28, 82, 44))); AG['izquierda'] = (1, T_(-.012, .034, -.010) @ M.Rotation(gr(-16), 4, 'Z') @ F4 @ R1 @ F4, {'indice': (34, 74, 34), 'medio': (36, 78, 36), 'anular': (38, 80, 36), 'menique': (40, 80, 36), 'pulgar': (4, 10, 10)}); AG['cargador'] = (1, T_(0, -.098, -.020) @ Lc, {})
if NOM == 'pistola':   # a dos manos: índice en el disparador y pulgares tumbados a la izquierda
    d = AG['derecha'][2]; z = AG['izquierda']; d.update(indice=(4, 42, 26), medio=(38, 78, 44), anular=(36, 76, 44), menique=(36, 74, 40), pulgar=(38, -35, -30)); AG['derecha'] = (0, T_(.012, .029, .011) @ AG['derecha'][1], d); AG['izquierda'] = (1, T_(-.022, .030, .004) @ z[1], dict(z[2], pulgar=(34, -30, -20)))
if os.environ.get('PR'): exec(os.environ['PR'])
def orto(m): q = m.to_3x3(); x = q.col[0].normalized(); y = (q.col[1] - x * q.col[1].dot(x)).normalized(); return M.Translation(m.translation) @ M((x, y, x.cross(y))).transposed().to_4x4()
sal = {}
for nom, (izq, m, fijo) in AG.items():
    m = orto(m); F_ = M.Diagonal((-1, 1, 1)) if izq else M.Identity(3); ang = {}
    for d in ('indice', 'medio', 'anular', 'menique', 'pulgar'):
        h = [[F_ @ V(x) for x in H[f'{d}{i}']] for i in (1, 2, 3)]; ej = [(-(x[2]) if izq else x[2]).normalized() for x in h]; q = [0, 0, 0]
        def seg(q):
            R = M.Identity(3); p = h[0][0].copy(); S_ = []
            for i in range(3): R = R @ M.Rotation(gr(-q[i]), 3, ej[i]); e = p + R @ (h[i][1] - h[i][0]); S_.append((p.copy(), e.copy())); p = e
            return S_
        def toca(q, hasta=3):
            for i, (a, b_) in enumerate(seg(q)):
                for t in (.15, .4, .65, .9, 1.0):
                    if i == 0 and t < .5: continue
                    c = m @ a.lerp(b_, t); r = RAD[d] * (1, .93, .84)[i]; n = BV.find_nearest(c)
                    if n[3] < r * .92 or (c - n[0]).dot(n[1]) < -.0005 and n[3] < .02: return i
            return -1
        if fijo.get(d): q = list(fijo[d])
        else:
            tope = (75, 95, 70) if d != 'pulgar' else (30, 45, 50); viva = [1, 1, 1]; ini = toca(q)
            for paso in range(100):
                for i in range(3):
                    if not viva[i] or q[i] >= tope[i]: continue
                    q2 = list(q); q2[i] += (1.2, 1.5, 1.1)[i]; k = toca(q2)
                    if k >= 0 and paso > 1:
                        if k >= i: viva[i] = 0
                        for z in range(i): viva[z] = 0 if k >= z else viva[z]
                        if k < i: q = q2
                    else: q = q2
        ang[d] = [round(x, 1) for x in q]
    C = M(((1, 0, 0), (0, 0, 1), (0, -1, 0)))   # Blender -> Godot
    g = C.to_4x4() @ m @ C.inverted().to_4x4(); sal[nom] = dict(mano=[list(r) for r in g], dedos=ang, ejes={f'{d}{i}': list(C @ ((-(F_ @ V(H[f'{d}{i}'][2]))) if izq else V(H[f'{d}{i}'][2])).normalized()) for d in ang for i in (1, 2, 3)}, izq=izq); print(nom, ang)
if not os.environ.get('PR'): json.dump(sal, open(os.path.join(aqui, f'../../assets/armas/agarre_{NOM}.json'), 'w'))
if foto:
    S = bpy.context.scene
    def posa(ob, nom):
        s = sal[nom]; izq = s['izq']; m = orto(AG[nom][1]); F_ = M.Diagonal((-1, 1, 1)) if izq else M.Identity(3); ob.matrix_world = m
        for d, q in s['dedos'].items():
            for i in (1, 2, 3): pb = ob.pose.bones[f'{d}{i}']; l = (-(F_ @ V(H[f'{d}{i}'][2])) if izq else V(H[f'{d}{i}'][2])).normalized(); L = pb.bone.matrix_local.to_3x3(); pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = (L.inverted() @ M.Rotation(gr(-q[i - 1]), 3, l) @ L).to_quaternion()
    posa(bpy.data.objects['Esqueleto'], 'derecha'); posa(bpy.data.objects['Esqueleto_i'], ar[-1] if ar[-1] in sal else 'izquierda')
    w = bpy.data.worlds.new('w2'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.3, .33, .38, 1); l = bpy.data.lights.new('l', 'SUN'); l.energy = 2.5; o = bpy.data.objects.new('l', l); S.collection.objects.link(o); o.rotation_euler = (.7, .4, .3)
    gm = bpy.data.materials.new('gris'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.25, .27, .3, 1)
    for o in G: o.data.materials.clear(); o.data.materials.append(gm)
    S.render.engine = 'CYCLES'; S.cycles.samples = 6; S.cycles.use_denoising = True; S.render.resolution_x = 560; S.render.resolution_y = 420
    for i, (p, a_, f_) in enumerate((((-.06, -.30, .14), (.0, .05, -.02), 42), ((-.45, .02, -.02), (0, -.0, -.04), 55), ((.45, .06, .02), (0, .0, -.04), 55), ((.05, .1, -.55), (0, .08, 0), 40))):
        c = bpy.data.cameras.new('c'); c.lens = f_; c.clip_start = .01; o = bpy.data.objects.new('c', c); S.collection.objects.link(o); o.location = p; o.rotation_euler = (V(a_) - V(p)).to_track_quat('-Z', 'Y').to_euler(); S.camera = o; S.render.filepath = foto + '_%d.png' % i; bpy.ops.render.render(write_still=True)
