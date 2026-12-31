"""Agarre de tirador a dos manos para la pistola -> assets/armas/agarre_pistola.json   blender -b --python agarre_pistola.py [-- foto]
Derecha metida detrás de la empuñadura, izquierda envolviéndole los dedos y los dos pulgares hacia delante. (x derecha, y al cañón, z arriba)"""
import bpy, os, json, math, sys
from mathutils import Vector as V, Matrix as M
from mathutils.bvhtree import BVHTree
A = os.path.expanduser('~/shrimp-arte/'); aqui = os.path.dirname(os.path.abspath(__file__)); DST = os.path.join(aqui, '../../assets/armas/agarre_pistola.json'); foto = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else None
bpy.ops.wm.open_mainfile(filepath=A + 'brazo.blend'); H = json.load(open(A + 'brazo_huesos.json')); S = bpy.context.scene; gr = math.radians; DD = ('indice', 'medio', 'anular', 'menique'); C = M(((1, 0, 0), (0, 0, 1), (0, -1, 0))); C4 = C.to_4x4()
with bpy.data.libraries.load(A + 'arma_pistola.blend') as (a, b): b.objects = [n for n in a.objects if n in ('arma', 'cargador', 'gatillo', 'tirador', 'cerrojo')]
G = b.objects; [S.collection.objects.link(o) for o in G]; RAD = {'indice': .0112, 'medio': .0114, 'anular': .0109, 'menique': .0099}
def sopa(obs):
    vs, fs = [], []; dg = bpy.context.evaluated_depsgraph_get()
    for o in obs:
        e = o.evaluated_get(dg); m = e.to_mesh(); n = len(vs); vs += [o.matrix_world @ v.co for v in m.vertices]; fs += [[n + i for i in p.vertices] for p in m.polygons]; e.to_mesh_clear()
    return BVHTree.FromPolygons(vs, fs)
def coloca(nudillo, dedos, arriba, izq):
    """marco de la mano: dónde cae el nudillo del índice, hacia dónde van los dedos y qué lado queda arriba"""
    y = V(dedos).normalized(); x = V(arriba) * (1 if izq else -1); x = (x - y * x.dot(y)).normalized(); R = M((x, y, x.cross(y))).transposed(); k = V(H['indice1'][0]); k.x *= -1 if izq else 1; return M.Translation(V(nudillo) - R @ k) @ R.to_4x4()
def hu(n, izq): F = M.Diagonal((-1, 1, 1)) if izq else M.Identity(3); a, b, l = (V(x) for x in H[n]); return F @ a, F @ b, ((F @ l) * (-1 if izq else 1)).normalized()
def cadena(m, d, q, izq, giro=0):
    R = M.Rotation(gr(giro), 3, 'Z'); p = hu(d + '1', izq)[0]; s = []
    for i in (1, 2, 3): a, b, l = hu(f'{d}{i}', izq); R = R @ M.Rotation(gr(-q[i - 1]), 3, l); e = p + R @ (b - a); s.append((m @ p, m @ e)); p = e
    return s
def cierra(m, d, izq, BV, tope=(85, 100, 62), ini=(0, 0, 0), hol=.95, blando=1):
    q = list(ini); viva = [1, 1, 1]
    def toca(q):
        for i, (a, b) in enumerate(cadena(m, d, q, izq)):
            for t in (.2, .45, .7, .95):
                if i == 0 and t < .5: continue
                c = a.lerp(b, t); n = BV.find_nearest(c); r = RAD[d] * (1, .93, .84)[i] * hol * (blando if i == 0 else 1)
                if n[3] < r or ((c - n[0]).dot(n[1]) < 0 and n[3] < .02): return i
        return -1
    for _ in range(130):
        for i in range(3):
            if viva[i] and q[i] < tope[i]:
                q2 = list(q); q2[i] += 1.2; k = toca(q2)
                if k < 0: q = q2
                else: viva[i] = 0; viva[:i] = [0] * i if k >= i else viva[:i]
    return [round(x, 1) for x in q]
def pulgar(m, metas, izq):
    """apunta cada falange a su meta y devuelve los giros de cada hueso (cuaterniones en el reposo de la mano, ejes de Godot)"""
    mi = m.inverted(); p = hu('pulgar1', izq)[0]; Gp = M.Identity(3); Q = []; s = []
    for i, t in enumerate(metas):
        a, b, _ = hu(f'pulgar{i + 1}', izq); v = Gp @ (b - a); G_ = v.rotation_difference((mi @ V(t)) - p).to_matrix() @ Gp; Q.append(Gp.inverted() @ G_); e = p + G_ @ (b - a); s.append(e); Gp = G_; p = e
    pp = [m @ hu('pulgar1', izq)[0]] + [m @ e for e in s]; print('dobla', [round(math.degrees((pp[i + 1] - pp[i]).angle(pp[i + 2] - pp[i + 1]))) for i in (0, 1)], 'base', [round(c, 3) for c in pp[0]], 'reposo', [[round(c, 3) for c in m @ hu(f'pulgar{i}', izq)[1]] for i in (1, 2, 3)])
    print('pulgar', 'izq' if izq else 'der', [[round(c, 3) for c in m @ e] for e in s]); return Q
def posa(ob, m, ang, Q, izq):
    ob.matrix_world = m
    for d in ang:
        for i in (1, 2, 3):
            pb = ob.pose.bones[f'{d}{i}']; L = pb.bone.matrix_local.to_3x3(); l = hu(f'{d}{i}', izq)[2]; R = Q[i - 1] if d == 'pulgar' else M.Rotation(gr(-ang[d][i - 1]), 3, l); pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = (L.inverted() @ R @ L).to_quaternion()
    bpy.context.view_layer.update()
def guarda(m, ang, Q, izq): g = C4 @ m @ C4.inverted(); return dict(mano=[list(r) for r in g], dedos=ang, ejes={f'{d}{i}': list((C @ hu(f'{d}{i}', izq)[2]).normalized()) for d in ang for i in (1, 2, 3)}, izq=izq, pul=[[q.x, q.y, q.z, q.w] for q in ((C @ r @ C.inverted()).to_quaternion() for r in Q)])
# ---- derecha
md = coloca((.0365, -.021, -.019), (.20, .95, -.26), (0, .26, .97), 0)
P_D = ((-.030, -.050, -.004), (-.031, -.014, .000), (-.029, .020, .001))
exec(os.environ.get('PR', ''))
B0 = sopa(G); ad = {d: cierra(md, d, 0, B0) for d in DD[1:]}; ad = dict(indice=[10, 50, 30], **ad, pulgar=[0, 0, 0]); qd = pulgar(md, P_D, 0); posa(bpy.data.objects['Esqueleto'], md, ad, qd, 0)
# ---- izquierda, sobre los dedos de la derecha
mi = coloca((-.052, .012, -.043), (-.12, .93, -.30), (0, .43, .90), 1); P_I = ((-.044, -.024, -.012), (-.038, .012, -.013), (-.033, .040, -.013))
exec(os.environ.get('PR2', ''))
B1 = sopa(G + [bpy.data.objects['brazo']]); ai = {d: cierra(mi, d, 1, B1, tope=(48, 88, 55), hol=.80, blando=.45) for d in DD}; ai = {d: [q[0], q[1] + 6, q[2] + 16] for d, q in ai.items()}; ai['pulgar'] = [0, 0, 0]; qi = pulgar(mi, P_I, 1); posa(bpy.data.objects['Esqueleto_i'], mi, ai, qi, 1); print(ad, ai)
V_ = json.load(open(DST)); V_['derecha'] = guarda(md, ad, qd, 0); V_['izquierda'] = guarda(mi, ai, qi, 1); json.dump(V_, open(DST, 'w'))
if foto:
    w = bpy.data.worlds.new('w2'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.35, .38, .43, 1); l = bpy.data.lights.new('l', 'SUN'); l.energy = 3; o = bpy.data.objects.new('l', l); S.collection.objects.link(o); o.rotation_euler = (.7, .4, .3)
    def mat(n, c): m = bpy.data.materials.new(n); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*c, 1); return m
    for obs, c in ((G, (.20, .22, .26)), ([bpy.data.objects['brazo']], (.55, .30, .16)), ([bpy.data.objects['brazo_i']], (.20, .42, .22))):
        k = mat('m', c)
        for o in obs: o.data.materials.clear(); o.data.materials.append(k)
    S.render.engine = 'CYCLES'; S.cycles.samples = 8; S.cycles.use_denoising = True; S.render.resolution_x = 640; S.render.resolution_y = 480
    for i, (p, a_, f_) in enumerate((((-.04, -.42, .20), (0, 0, -.02), 50), ((-.45, .02, -.0), (0, 0, -.03), 55), ((.45, .06, .02), (0, 0, -.03), 55), ((.0, .45, .05), (0, 0, -.03), 55))):
        c = bpy.data.cameras.new('c'); c.lens = f_; c.clip_start = .01; o = bpy.data.objects.new('c', c); S.collection.objects.link(o); o.location = p; o.rotation_euler = (V(a_) - V(p)).to_track_quat('-Z', 'Y').to_euler(); S.camera = o; S.render.filepath = foto + '_%d.png' % i; bpy.ops.render.render(write_still=True)
