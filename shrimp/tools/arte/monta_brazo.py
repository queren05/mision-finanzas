"""brazo_alta.npz -> assets/armas/brazo.glb (malla ligera, texturas, esqueleto) y agarres.json (dedos cerrados hasta tocar el arma)
blender -b --python monta_brazo.py"""
import bpy, os, json, math, numpy as np
from mathutils import Vector as V, Matrix as M
from mathutils.bvhtree import BVHTree
A = os.path.expanduser('~/shrimp-arte/'); T = 2048; TR = 14000; bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; d = np.load(A + 'brazo_alta.npz'); H = json.load(open(A + 'brazo_huesos.json')); aqui = os.path.dirname(os.path.abspath(__file__)); DST = os.path.join(aqui, '../../assets/armas/')
def malla(n, v, f):
    me = bpy.data.meshes.new(n); me.vertices.add(len(v)); me.vertices.foreach_set('co', v.astype(np.float32).ravel()); me.loops.add(len(f) * 3); me.loops.foreach_set('vertex_index', f.ravel()); me.polygons.add(len(f)); me.polygons.foreach_set('loop_start', np.arange(0, len(f) * 3, 3)); me.update(); me.validate(); me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool)); o = bpy.data.objects.new(n, me); S.collection.objects.link(o); return o
def activo(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
alta = malla('alta', d['v'], d['f']); baja = malla('brazo', d['v'], d['f']); L = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
for n, x in (('col', L(d['col'])), ('rm', np.stack([np.ones(len(d['rug'])), d['rug'], d['met']], 1))): c = alta.data.attributes.new(n, 'FLOAT_COLOR', 'POINT'); c.data.foreach_set('color', np.concatenate([x, np.ones((len(x), 1))], 1).astype(np.float32).ravel())
activo(baja); m = baja.modifiers.new('d', 'DECIMATE'); m.ratio = 40000 / len(d['f']); bpy.ops.object.modifier_apply(modifier='d'); g = baja.vertex_groups.new(name='w')
for q in baja.data.vertices: g.add([q.index], .35 if q.co.y > .055 else (.6 if q.co.y > -.03 else 1.0), 'REPLACE')
m = baja.modifiers.new('d', 'DECIMATE'); m.vertex_group = 'w'; m.ratio = TR / len(baja.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
while len(baja.data.polygons) > TR * 1.05: m = baja.modifiers.new('d', 'DECIMATE'); m.ratio = TR / len(baja.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
baja.vertex_groups.clear(); print('TRIS', len(baja.data.polygons)); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.003); bpy.ops.object.mode_set(mode='OBJECT')
S.render.engine = 'CYCLES'; S.render.bake.use_selected_to_active = True; S.render.bake.cage_extrusion = .004; S.render.bake.max_ray_distance = .012; S.render.bake.margin = 6
ma = bpy.data.materials.new('alta'); ma.use_nodes = True; t = ma.node_tree; em = t.nodes.new('ShaderNodeEmission'); vc = t.nodes.new('ShaderNodeVertexColor'); ou = t.nodes['Material Output']; t.links.new(vc.outputs[0], em.inputs[0]); alta.data.materials.append(ma); mb = bpy.data.materials.new('brazo'); mb.use_nodes = True; tb = mb.node_tree; baja.data.materials.append(mb); no = tb.nodes.new('ShaderNodeTexImage'); tb.nodes.active = no
def hornea(n, tipo, col=False, capa=None, mu=1):
    i = bpy.data.images.new(n, T, T); i.colorspace_settings.name = 'sRGB' if col else 'Non-Color'; no.image = i; S.cycles.samples = mu; activo(baja); alta.select_set(True); bpy.context.view_layer.objects.active = baja; 
    if capa: vc.layer_name = capa; t.links.new(em.outputs[0], ou.inputs[0])
    else: t.links.new(t.nodes['Principled BSDF'].outputs[0], ou.inputs[0])
    bpy.ops.object.bake(type=tipo); x = np.empty(T * T * 4, np.float32); i.pixels.foreach_get(x); return i, x.reshape(T, T, 4)
S.world = bpy.data.worlds.new('w'); S.world.light_settings.distance = .02
ic, c = hornea('c', 'EMIT', True, 'col'); ir, r = hornea('r', 'EMIT', False, 'rm'); inn, nn = hornea('n', 'NORMAL'); ia, ao = hornea('ao', 'AO', False, None, 32); c[..., :3] *= (.35 + .65 * ao[..., :1]); r[..., 0] = ao[..., 0]
for i, x, n in ((ic, c, 'c'), (ir, r, 'orm'), (inn, nn, 'n')): x[..., 3] = 1; i.pixels.foreach_set(np.clip(x, 0, 1).ravel()); i.file_format = 'PNG'; i.filepath_raw = A + 'brazo_%s.png' % n; i.save()
bs = tb.nodes['Principled BSDF']; tb.nodes.remove(no); tx = lambda i: (lambda q: (setattr(q, 'image', i), q)[1])(tb.nodes.new('ShaderNodeTexImage')); tb.links.new(tx(ic).outputs[0], bs.inputs['Base Color']); q = tx(ir); se = tb.nodes.new('ShaderNodeSeparateColor'); tb.links.new(q.outputs[0], se.inputs[0]); tb.links.new(se.outputs[1], bs.inputs['Roughness']); tb.links.new(se.outputs[2], bs.inputs['Metallic']); nm = tb.nodes.new('ShaderNodeNormalMap'); tb.links.new(tx(inn).outputs[0], nm.inputs[1]); tb.links.new(nm.outputs[0], bs.inputs['Normal'])
# esqueleto
ar = bpy.data.armatures.new('E'); ob = bpy.data.objects.new('Esqueleto', ar); S.collection.objects.link(ob); activo(ob); bpy.ops.object.mode_set(mode='EDIT'); DD = ('indice', 'medio', 'anular', 'menique', 'pulgar')
def hueso(n, p):
    a, b, l = (V(x) for x in H[n]); e = ar.edit_bones.new(n); e.head = a; e.tail = b; e.align_roll((l.cross(b - a)).normalized()); e.parent = ar.edit_bones.get(p) if p else None
hueso('brazo', None); hueso('antebrazo', 'brazo'); hueso('mano', 'antebrazo')
for n in DD: [hueso(f'{n}{i}', f'{n}{i - 1}' if i > 1 else 'mano') for i in (1, 2, 3)]
bpy.ops.object.mode_set(mode='OBJECT'); bn = [b.name for b in ar.bones]; X = np.array([v.co for v in baja.data.vertices]); D = np.empty((len(X), len(bn)))
RG = {'brazo': .05, 'antebrazo': .042, 'mano': .0}
for i, n in enumerate(bn):
    a, b = np.array(H[n][0]), np.array(H[n][1]); ab = b - a; h = np.clip(((X - a) @ ab) / (ab @ ab), 0, 1); D[:, i] = np.linalg.norm(X - a - h[:, None] * ab, axis=1)
    if n == 'mano': q = np.abs(X - [0, .045, 0]) - [.034, .045, .008]; D[:, i] = np.linalg.norm(np.maximum(q, 0), axis=1) + .004; D[:, i] += np.clip(-X[:, 1] - .015, 0, 1) * 1.5
    elif n in RG: D[:, i] = np.maximum(D[:, i] - RG[n], 0) + np.clip(X[:, 1] - (.0 if n == 'antebrazo' else -.26), 0, 1) * 3
    elif n == 'pulgar1': D[:, i] += .011 * np.clip(1 - h / .75, 0, 1)   # la base del músculo se queda con la palma
    elif n[-1] == '1': D[:, i] += np.clip(H[n][0][1] - .006 - X[:, 1], 0, 1) * 2
W = np.exp(-(D - D.min(1, keepdims=True)) / .0032); W[W < .03] = 0; E_ = np.array([e.vertices[:] for e in baja.data.edges]); W /= W.sum(1, keepdims=True)
for _ in range(6):
    Y = np.zeros_like(W); g = np.zeros(len(W)); np.add.at(Y, E_[:, 0], W[E_[:, 1]]); np.add.at(Y, E_[:, 1], W[E_[:, 0]]); np.add.at(g, E_[:, 0], 1); np.add.at(g, E_[:, 1], 1); W = .5 * W + .5 * Y / np.maximum(g, 1)[:, None]
o4 = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, o4, 0, 1); W /= W.sum(1, keepdims=True)
for i, n in enumerate(bn):
    g = baja.vertex_groups.new(name=n); [g.add([int(k)], float(W[k, i]), 'REPLACE') for k in np.nonzero(W[:, i] > .01)[0]]
baja.parent = ob; baja.modifiers.new('a', 'ARMATURE').object = ob; bpy.data.objects.remove(alta)
# el izquierdo: espejo de la malla y del esqueleto
def espejo():
    b2 = baja.copy(); b2.data = baja.data.copy(); b2.name = 'brazo_i'; S.collection.objects.link(b2); ar2 = ar.copy(); o2 = bpy.data.objects.new('Esqueleto_i', ar2); S.collection.objects.link(o2); b2.data.transform(M.Diagonal((-1, 1, 1, 1))); b2.data.flip_normals(); activo(o2); bpy.ops.object.mode_set(mode='EDIT')
    for e in ar2.edit_bones: a, b, l = (V(x) for x in H[e.name]); f = M.Diagonal((-1, 1, 1)); e.head, e.tail = f @ a, f @ b; e.align_roll((f @ l.cross(b - a)).normalized())
    bpy.ops.object.mode_set(mode='OBJECT'); b2.parent = o2; b2.modifiers['a'].object = o2; return b2, o2
b2, o2 = espejo()
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in (baja, ob)]; bpy.context.view_layer.objects.active = ob; K = dict(export_format='GLB', use_selection=True, export_image_format='JPEG', export_jpeg_quality=93, export_tangents=True, export_animations=False, export_rest_position_armature=True); bpy.ops.export_scene.gltf(filepath=DST + 'brazo_d.glb', **K)
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in (b2, o2)]; bpy.context.view_layer.objects.active = o2; bpy.ops.export_scene.gltf(filepath=DST + 'brazo_i.glb', **K)
bpy.ops.wm.save_as_mainfile(filepath=A + 'brazo.blend'); print('EXPORTADO', os.path.getsize(DST + 'brazo_d.glb') // 1024)
