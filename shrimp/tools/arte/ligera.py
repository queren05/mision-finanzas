"""alta -> versión de juego: blender -b --python ligera.py -- <tipo> <triángulos> <textura>
Reduce la malla, despliega, hornea (color+oclusión, relieve, rugosidad/metal), pone esqueleto y exporta .glb"""
import bpy, sys, os, json, numpy as np, math
from mathutils.kdtree import KDTree
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
A = os.path.expanduser('~/shrimp-arte/'); a = sys.argv[sys.argv.index('--') + 1:]; tipo = a[0]; tris = int(a[1]); T = int(a[2])
J = {'Hips': (0, .02, .98), 'Spine': (0, .02, 1.08), 'Spine1': (0, .03, 1.20), 'Spine2': (0, .04, 1.33), 'Neck': (0, .03, 1.50), 'Head': (0, .01, 1.57), 'HeadTop_End': (0, 0, 1.82),
     'Shoulder': (.05, .03, 1.45), 'Arm': (.19, .04, 1.44), 'ForeArm': (.388, .05, 1.242), 'Hand': (.565, .02, 1.065), 'HandMiddle1': (.625, .0, 1.0), 'HandMiddle2': (.665, -.01, .955),
     'UpLeg': (.095, .02, .94), 'Leg': (.118, .005, .52), 'Foot': (.128, .045, .10), 'ToeBase': (.133, -.09, .03), 'Toe_End': (.137, -.17, .03)}
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; d = np.load(A + tipo + '_alta.npz')
def malla(n, v, f):
    me = bpy.data.meshes.new(n); me.vertices.add(len(v)); me.vertices.foreach_set('co', v.astype(np.float32).ravel()); me.loops.add(len(f) * 3); me.loops.foreach_set('vertex_index', f.ravel()); me.polygons.add(len(f)); me.polygons.foreach_set('loop_start', np.arange(0, len(f) * 3, 3)); me.polygons.foreach_set('loop_total', np.full(len(f), 3)); me.update(); me.validate()
    me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool)); o = bpy.data.objects.new(n, me); S.collection.objects.link(o); return o
alta = malla('alta', d['v'], d['f'])
def attr(n, x):
    c = alta.data.attributes.new(n, 'FLOAT_COLOR', 'POINT'); c.data.foreach_set('color', np.concatenate([x, np.ones((len(x), 1))], 1).astype(np.float32).ravel())
L = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
attr('mk', d['mk']); attr('col', L(d['col'])); attr('rm', np.stack([np.ones(len(d['rug'])), d['rug'], d['met']], 1))
def activo(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
# --- antenas (tubos finos) en las dos mallas
def antenas():
    v = []; f = []
    if tipo == 'bruto': largos = [(.045, .85, .011), (.025, .45, .007)]
    else: largos = [(.045, .70, .0075), (.025, .33, .005)]
    for s in (-1, 1):
        for x, Lg, r in largos:
            b = len(v); n = 9
            for i in range(n):
                t = i / (n - 1); c = Vector((s * (x + .30 * Lg * t + .05 * math.sin(t * 5)), -.10 - .55 * Lg * t + .5 * Lg * t * t, 1.755 + Lg * (.62 * t - .75 * t * t))); q = r * (1 - .8 * t)
                for k in range(3): w = k * 2.0944; v.append((c.x + math.cos(w) * q, c.y, c.z + math.sin(w) * q))
            for i in range(n - 1):
                for k in range(3):
                    A0, B0 = b + i * 3 + k, b + i * 3 + (k + 1) % 3; f += [(A0, A0 + 3, B0), (B0, A0 + 3, B0 + 3)]
    return np.array(v), np.array(f, np.int32)
baja = malla(tipo, d['v'], d['f']); activo(baja)
m = baja.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, 60000 / len(d['f'])); bpy.ops.object.modifier_apply(modifier='d')
# la cabeza y las pinzas se quedan con más detalle
g = baja.vertex_groups.new(name='menos')
for q in baja.data.vertices: g.add([q.index], .22 if q.co.z > 1.54 and abs(q.co.x) < .2 else (.35 if abs(q.co.x) > .5 else 1.0), 'REPLACE')
m = baja.modifiers.new('d', 'DECIMATE'); m.vertex_group = 'menos'; m.vertex_group_factor = 1.0; m.ratio = tris / len(baja.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
while len(baja.data.polygons) > tris * 1.05:
    m = baja.modifiers.new('d', 'DECIMATE'); m.ratio = tris / len(baja.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
baja.vertex_groups.clear(); print('TRIS', len(baja.data.polygons))
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.delete_loose(); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.004, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
# la cara y las manos se llevan más textura
uv = baja.data.uv_layers.active.data; vz = baja.data.vertices
for p in baja.data.polygons:
    c = p.center; e = 1.75 if c.z > 1.53 and abs(c.x) < .2 else (1.35 if abs(c.x) > .5 else 1.0)
    p.material_index = 0
    for li in p.loop_indices: uv[li].uv = (uv[li].uv[0] * e, uv[li].uv[1] * e)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=.0025); bpy.ops.object.mode_set(mode='OBJECT')
uv = baja.data.uv_layers.active.data
for l in uv: l.uv = (l.uv[0] * .965, l.uv[1])
baja.data.polygons.foreach_set('use_smooth', np.ones(len(baja.data.polygons), bool))
# --- horneado
S.render.engine = 'CYCLES'; S.cycles.samples = 1; S.render.bake.use_selected_to_active = True; S.render.bake.cage_extrusion = .012; S.render.bake.max_ray_distance = .035; S.render.bake.margin = 6
ma = bpy.data.materials.new('alta'); ma.use_nodes = True; t = ma.node_tree; em = t.nodes.new('ShaderNodeEmission'); vc = t.nodes.new('ShaderNodeVertexColor'); out = t.nodes['Material Output']; t.links.new(vc.outputs[0], em.inputs[0]); alta.data.materials.append(ma)
mb = bpy.data.materials.new(tipo); mb.use_nodes = True; tb = mb.node_tree; baja.data.materials.append(mb); no = tb.nodes.new('ShaderNodeTexImage'); tb.nodes.active = no
# relieve menudo: poros, trama de la tela y picado de la concha, más fino que la malla
vm = t.nodes.new('ShaderNodeVertexColor'); vm.layer_name = 'mk'; sm = t.nodes.new('ShaderNodeSeparateColor'); t.links.new(vm.outputs[0], sm.inputs[0]); tc = t.nodes.new('ShaderNodeTexCoord')
def nodo(tp, **k):
    q = t.nodes.new(tp)
    for a_, b_ in k.items():
        if a_ in q.inputs: q.inputs[a_].default_value = b_
        else: setattr(q, a_, b_)
    t.links.new(tc.outputs['Object'], q.inputs['Vector']) if 'Vector' in q.inputs else None; return q
def mat_(op, a_, b_):
    q = t.nodes.new('ShaderNodeMath'); q.operation = op
    for i_, z in enumerate((a_, b_)):
        if isinstance(z, (int, float)): q.inputs[i_].default_value = z
        else: t.links.new(z, q.inputs[i_])
    return q.outputs[0]
vo = nodo('ShaderNodeTexVoronoi', Scale=330.0); vo2 = nodo('ShaderNodeTexVoronoi', Scale=140.0); no1 = nodo('ShaderNodeTexNoise', Scale=420.0, Detail=3.0); w1 = nodo('ShaderNodeTexWave', Scale=170.0, bands_direction='Z'); w2 = nodo('ShaderNodeTexWave', Scale=170.0, bands_direction='X')
al = mat_('ADD', mat_('ADD', mat_('MULTIPLY', sm.outputs[0], mat_('MULTIPLY', vo2.outputs[0], .9)), mat_('MULTIPLY', sm.outputs[1], mat_('ADD', mat_('MULTIPLY', vo.outputs[0], 1.0), mat_('MULTIPLY', no1.outputs[0], .5)))), mat_('MULTIPLY', sm.outputs[2], mat_('MULTIPLY', mat_('ADD', w1.outputs[1], w2.outputs[1]), .42)))
bu = t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = .55; bu.inputs['Distance'].default_value = .0011; t.links.new(al, bu.inputs['Height']); t.links.new(bu.outputs[0], t.nodes['Principled BSDF'].inputs['Normal'])
# y el color también varía por debajo de la malla
mx = t.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1.0; rp = t.nodes.new('ShaderNodeMapRange'); rp.inputs[3].default_value = .72; rp.inputs[4].default_value = 1.18; t.links.new(al, rp.inputs[0]); t.links.new(vc.outputs[0], mx.inputs[6]); t.links.new(rp.outputs[0], mx.inputs[7])
def img(n, col=False):
    i = bpy.data.images.new(n, T, T, float_buffer=False); i.colorspace_settings.name = 'sRGB' if col else 'Non-Color'; return i
def hornea(n, tipo_b, col=False, capa=None, muestras=1):
    i = img(n, col); no.image = i; S.cycles.samples = muestras; activo(alta); baja.select_set(True); bpy.context.view_layer.objects.active = baja
    if capa: vc.layer_name = capa; t.links.new(mx.outputs[2] if capa == 'col' else vc.outputs[0], em.inputs[0]); t.links.new(em.outputs[0], out.inputs[0])
    else: t.links.new(t.nodes['Principled BSDF'].outputs[0], out.inputs[0])
    bpy.ops.object.bake(type=tipo_b); x = np.empty(T * T * 4, np.float32); i.pixels.foreach_get(x); return i, x.reshape(T, T, 4)
ic, col = hornea('col', 'EMIT', True, 'col'); ir, rm = hornea('orm', 'EMIT', False, 'rm'); inn, nor = hornea('nor', 'NORMAL'); w = bpy.data.worlds.new('w'); S.world = w; w.light_settings.distance = .25
io, ao = hornea('ao', 'AO', False, None, 24)
o3 = ao[..., 0]; col[..., :3] *= (.35 + .65 * o3[..., None]) ** .9; rm[..., 0] = o3
u0 = int(T * .972)   # esquina reservada para las antenas
for x, c in ((col, (.30, .10, .06)), (rm, (1, .45, 0)), (nor, (.5, .5, 1))): x[:, u0:, :3] = c
import struct
def guarda(i, x, n):
    x[..., 3] = 1; i.pixels.foreach_set(np.clip(x, 0, 1).ravel()); i.file_format = 'PNG'; i.filepath_raw = A + n; i.save(); i.source = 'FILE'; i.filepath = A + n
guarda(ic, col, tipo + '_c.png'); guarda(ir, rm, tipo + '_orm.png'); guarda(inn, nor, tipo + '_n.png')
# antenas a la baja
v, f = antenas(); an = malla('antenas', v, f); ul = an.data.uv_layers.new(name=baja.data.uv_layers.active.name)
for l in ul.data: l.uv = (.986, .5)
an.data.materials.append(mb)
# material final
bs = tb.nodes['Principled BSDF']; tb.nodes.remove(no)
def tex(i): q = tb.nodes.new('ShaderNodeTexImage'); q.image = i; return q
tb.links.new(tex(ic).outputs[0], bs.inputs['Base Color']); q = tex(ir); se = tb.nodes.new('ShaderNodeSeparateColor'); tb.links.new(q.outputs[0], se.inputs[0]); tb.links.new(se.outputs[1], bs.inputs['Roughness']); tb.links.new(se.outputs[2], bs.inputs['Metallic'])
nm = tb.nodes.new('ShaderNodeNormalMap'); tb.links.new(tex(inn).outputs[0], nm.inputs[1]); tb.links.new(nm.outputs[0], bs.inputs['Normal'])
# --- esqueleto
ar = bpy.data.armatures.new('Esqueleto'); ao_ = bpy.data.objects.new('Esqueleto', ar); S.collection.objects.link(ao_); activo(ao_); bpy.ops.object.mode_set(mode='EDIT')
def hueso(n, a, b, p, con=False): e = ar.edit_bones.new('mixamorig' + n); e.head = a; e.tail = b; e.parent = ar.edit_bones.get('mixamorig' + p) if p else None; return e
hueso('Hips', J['Hips'], J['Spine'], None); hueso('Spine', J['Spine'], J['Spine1'], 'Hips'); hueso('Spine1', J['Spine1'], J['Spine2'], 'Spine'); hueso('Spine2', J['Spine2'], J['Neck'], 'Spine1'); hueso('Neck', J['Neck'], J['Head'], 'Spine2'); hueso('Head', J['Head'], J['HeadTop_End'], 'Neck')
for s, L0 in ((1, 'Left'), (-1, 'Right')):
    q = lambda n: Vector((J[n][0] * s, J[n][1], J[n][2]))
    for n, h, p in (('Shoulder', 'Arm', 'Spine2'), ('Arm', 'ForeArm', L0 + 'Shoulder'), ('ForeArm', 'Hand', L0 + 'Arm'), ('Hand', 'HandMiddle1', L0 + 'ForeArm'), ('HandMiddle1', 'HandMiddle2', L0 + 'Hand'), ('UpLeg', 'Leg', 'Hips'), ('Leg', 'Foot', L0 + 'UpLeg'), ('Foot', 'ToeBase', L0 + 'Leg'), ('ToeBase', 'Toe_End', L0 + 'Foot')): hueso(L0 + n, q(n), q(h), p)
EX = json.load(open(A + tipo + '_huesos.json'))
for n, (h0, h1, p) in EX['huesos'].items(): hueso(n, h0, h1, p)
bpy.ops.object.mode_set(mode='OBJECT')
# pesos propios: distancia a cada hueso, sin saltar de una pierna a otra ni del brazo al tronco
bn = [b.name for b in ar.bones]; H = np.array([b.head_local for b in ar.bones]); Tt = np.array([b.tail_local for b in ar.bones]); V = np.empty(len(baja.data.vertices) * 3); baja.data.vertices.foreach_get('co', V); V = V.reshape(-1, 3)
D = np.empty((len(V), len(bn))); XN = [i for i, b in enumerate(bn) if b[9:] in EX['huesos']]
for i in range(len(bn)):
    ab = Tt[i] - H[i]; h = np.clip(((V - H[i]) @ ab) / (ab @ ab), 0, 1); D[:, i] = np.linalg.norm(V - H[i] - h[:, None] * ab, axis=1)
gordo = {'Hips': .07, 'Spine': .08, 'Spine1': .08, 'Spine2': .09, 'Neck': .02, 'Head': .06}
for i, n in enumerate(bn):
    n = n[9:]; lado = 1 if n.startswith('Left') else (-1 if n.startswith('Right') else 0); D[:, i] -= gordo.get(n, 0)
    if lado: D[:, i] += np.clip(-lado * V[:, 0], 0, 1) * 6
    if 'Middle' in n: D[:, i] += .02
    if n == 'Head': D[:, i] += np.clip(1.54 - V[:, 2], 0, 1) * 5
    elif n == 'Neck': D[:, i] += np.clip(V[:, 2] - 1.60, 0, 1) * 5
    elif 'Spine' in n or 'Shoulder' in n: D[:, i] += np.clip(V[:, 2] - 1.55, 0, 1) * 6
    if ('Arm' in n or 'Hand' in n):   # el brazo empieza donde acaba el hombro
        D[:, i] += np.clip(.155 - np.abs(V[:, 0]), 0, 1) * 5
    if n in ('Hips', 'Spine', 'Spine1', 'Spine2'): D[:, i] += np.clip(np.abs(V[:, 0]) - (.21 if tipo in ('pescador', 'marinero', 'corredor') else .29), 0, 1) * 4
    if 'UpLeg' in n: D[:, i] += np.clip(V[:, 2] - .98, 0, 1) * 4
D[:, XN] = 99; D = np.maximum(D, .004); W = np.exp(-((D - D.min(1, keepdims=True)) / .028)); W[W < .04] = 0
# lo que pertenece a dedos, mandíbula, ojos, pinza o cola va entero a su hueso
kd = KDTree(len(d['v']))
for i, q in enumerate(d['v']): kd.insert(q, i)
kd.balance(); hb = d['hb']
for i, q in enumerate(V):
    k = hb[kd.find(q)[1]]
    if k >= 0: W[i] = 0; W[i, bn.index('mixamorig' + EX['nombres'][k])] = 1
# suavizado por la malla
E_ = np.empty(len(baja.data.edges) * 2, np.int64); baja.data.edges.foreach_get('vertices', E_); E_ = E_.reshape(-1, 2)
W /= W.sum(1, keepdims=True)
for _ in range(2):
    X = np.zeros_like(W); g = np.zeros(len(W)); np.add.at(X, E_[:, 0], W[E_[:, 1]]); np.add.at(X, E_[:, 1], W[E_[:, 0]]); np.add.at(g, E_[:, 0], 1); np.add.at(g, E_[:, 1], 1); W = .5 * W + .5 * X / np.maximum(g, 1)[:, None]
o4 = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, o4, 0, 1); W /= W.sum(1, keepdims=True)
for i, n in enumerate(bn):
    g = baja.vertex_groups.new(name=n)
    for k in np.nonzero(W[:, i] > .01)[0]: g.add([int(k)], float(W[k, i]), 'REPLACE')
for si, L0 in enumerate('RL'):
    for tu in range(2):
        for i in range(9):
            t_ = i / 8 * 3 * (1.0 if tu == 0 else .47); vs = [(si * 2 + tu) * 27 + i * 3 + k for k in range(3)]; q0 = min(2, int(t_)); fr = t_ - q0; pares = [(q0, 1.0)] if q0 == 2 or fr < .6 else [(q0, 1 - (fr - .6) / .8), (q0 + 1, (fr - .6) / .8)]
            for b_, w_ in pares: n_ = f'mixamorigAnt{L0}{b_ + 1}'; (an.vertex_groups.get(n_) or an.vertex_groups.new(name=n_)).add(vs, w_, 'REPLACE')
# (canal rojo del color por vértice: cuánto se mueve la antena)
for o, q in ((baja, None), (an, v)):
    c = o.data.color_attributes.new('mov', 'BYTE_COLOR', 'POINT'); n = len(o.data.vertices); x = np.zeros((n, 4), np.float32); x[:, 3] = 1
    if q is not None: x[:, 0] = np.tile(np.repeat(np.linspace(0, 1, 9), 3), 4)
    c.data.foreach_set('color', x.ravel())
activo(an); baja.select_set(True); bpy.context.view_layer.objects.active = baja; bpy.ops.object.join()
baja.parent = ao_; mm = baja.modifiers.new('a', 'ARMATURE'); mm.object = ao_
# una animación mínima para que el importador cree el reproductor
ao_.animation_data_create(); ac = bpy.data.actions.new('Orig'); ao_.animation_data.action = ac
for fr in (0, 24):
    pb = ao_.pose.bones['mixamorigHips']; pb.rotation_mode = 'QUATERNION'; pb.keyframe_insert('rotation_quaternion', frame=fr)
bpy.data.objects.remove(alta); activo(baja); ao_.select_set(True)
dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/infectados/'); os.makedirs(dst, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=dst + tipo + '.glb', export_format='GLB', use_selection=True, export_image_format='JPEG', export_jpeg_quality=92, export_vertex_color='ACTIVE', export_all_vertex_colors=True, export_animations=True)
bpy.ops.wm.save_as_mainfile(filepath=A + tipo + '.blend'); print('EXPORTADO', os.path.getsize(dst + tipo + '.glb') // 1024, 'KB')
