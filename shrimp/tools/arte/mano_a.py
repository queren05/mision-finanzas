"""La mano, paso 1 (Blender + MPFB, base humana libre CC0): mano derecha de hombre llevada a los huesos del juego -> ~/shrimp-arte/mano_base.npz
blender -b --python mano_a.py"""
import bpy, os, json, numpy as np
from mathutils import Vector as V
A = os.path.expanduser('~/shrimp-arte/'); H_ = {k: [np.array(x) for x in v] for k, v in json.load(open(A + 'brazo_huesos.json')).items()}
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
import addon_utils; addon_utils.enable('bl_ext.user_default.mpfb', default_set=False)
from bl_ext.user_default.mpfb.services.humanservice import HumanService as H
from bl_ext.user_default.mpfb.services.targetservice import TargetService as Ta
m = Ta.get_default_macro_info_dict(); m.update(dict(gender=1.0, age=.55, muscle=.62, weight=.48, height=.6)); m['race'] = dict(caucasian=1, african=0, asian=0)
b = H.create_human(mask_helpers=True, detailed_helpers=True, extra_vertex_groups=True, feet_on_ground=True, scale=.1, macro_detail_dict=m); rig = H.add_builtin_rig(b, 'mixamo'); R = rig.matrix_world
B = {x.name.split(':')[-1]: x for x in rig.data.bones}; print([n for n in B if n.startswith('Right')])
for q in b.modifiers: q.show_viewport = False
dg = bpy.context.evaluated_depsgraph_get(); e = b.evaluated_get(dg); me = e.to_mesh(); X = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', X); X = X.reshape(-1, 3); W4 = np.array(b.matrix_world); X = X @ W4[:3, :3].T + W4[:3, 3]; caras = [p.vertices[:] for p in me.polygons]
hd = lambda n: np.array(R @ B['Right' + n].head_local); tl = lambda n: np.array(R @ B['Right' + n].tail_local); uni = lambda v: v / np.linalg.norm(v)
ES = {'indice': 'HandIndex', 'medio': 'HandMiddle', 'anular': 'HandRing', 'menique': 'HandPinky', 'pulgar': 'HandThumb'}; W0 = hd('Hand')
def marco(l, d): d = uni(d); l = uni(l - d * (l @ d)); return np.stack([l, d, np.cross(l, d)], 1)      # lado, largo, dorso
lat = hd('HandPinky1') - hd('HandIndex1'); FM = marco(lat, hd('HandMiddle1') - W0); print('dorso', FM[:, 2])
nud = np.array([hd(ES[k] + '1') for k in ('indice', 'medio', 'anular', 'menique')]); L = (nud - W0) @ FM; T = np.array([H_[k + '1'][0] for k in ('indice', 'medio', 'anular', 'menique')])
sx = np.ptp(T[:, 0]) / np.ptp(L[:, 0]); sy = T[:, 1].mean() / L[:, 1].mean(); g = (sx + sy) / 2; print('escala', sx, sy, 'nudillos', L.round(4).tolist()); o = np.array([T[:, 0].mean() - sx * L[:, 0].mean(), 0, T[:, 2].mean() - g * L[:, 2].mean()])
TR = {'Hand': (np.diag([sx, sy, g]) @ FM.T, o - np.diag([sx, sy, g]) @ FM.T @ W0)}
fa = hd('ForeArm'); Fa = marco(lat, W0 - fa); K = np.diag([g * .98, .27 / np.linalg.norm(W0 - fa), g * .98]) @ Fa.T; TR['ForeArm'] = (K, -K @ W0)
for k, n in ES.items():
    p = [hd(n + '1'), hd(n + '2'), hd(n + '3')]; p.append(hd(n + '4') if 'Right' + n + '4' in B else tl(n + '3'))
    if k == 'pulgar':
        d1, d3 = uni(p[1] - p[0]), uni(p[3] - p[2]); hacia = d3 - d1 * (d3 @ d1); print('pulgar dobla', np.degrees(np.arcsin(min(1, np.linalg.norm(hacia)))))
    for i in range(3):
        d = p[i + 1] - p[i]; a, c, l = H_[f'{k}{i + 1}']
        ls = np.cross(d, FM[:, 2]) if k != 'pulgar' else np.cross(d, -hacia); ls = ls if k == 'pulgar' else lat; gr = g * (1.0 if k != 'pulgar' else (1.40, 1.40, 1.30)[i])
        K = marco(l, c - a) @ np.diag([gr, np.linalg.norm(c - a) / np.linalg.norm(d), gr]) @ marco(ls, d).T; TR[f'{n}{i + 1}'] = (K, a - K @ p[i])
G = {q.index: q.name.split(':')[-1] for q in b.vertex_groups}; Y = np.zeros_like(X); Wt = np.zeros(len(X)); dom = np.zeros(len(X), bool); fin = np.zeros(len(X))
NN = list(TR); PW = np.zeros((len(X), len(NN)))
for v in b.data.vertices:
    for q in v.groups:
        n = G[q.group]
        if not n.startswith('Right'): continue
        n = n[5:]; n = n if n in TR else n[:-1] + '3' if n[:-1] + '3' in TR else None
        if n: PW[v.index, NN.index(n)] += q.weight
Wt = PW.sum(1); PW /= np.maximum(Wt, 1e-6)[:, None]
# la raíz del pulgar se reparte con la palma: sin esto queda un tendón suelto en vez de músculo
AR = np.array([(c[i], c[(i + 1) % len(c)]) for c in caras for i in range(len(c))]); AR = AR[(Wt[AR] > .08).all(1)]; cer = np.clip(1 - np.abs(PW[:, NN.index('HandThumb1')] * 2 - 1), 0, 1); zo = (PW[:, NN.index('HandThumb1')] > .02) & (PW[:, NN.index('HandThumb2')] < .5)
for _ in range(5):
    Z = np.zeros_like(PW); c_ = np.zeros(len(PW)); np.add.at(Z, AR[:, 0], PW[AR[:, 1]]); np.add.at(Z, AR[:, 1], PW[AR[:, 0]]); np.add.at(c_, AR.ravel(), 1); PW = np.where((zo & (c_ > 0))[:, None], .4 * PW + .6 * Z / np.maximum(c_, 1)[:, None], PW)
Y = sum(PW[:, i:i + 1] * (X @ TR[n][0].T + TR[n][1]) for i, n in enumerate(NN)); fin = sum(PW[:, i] for i, n in enumerate(NN) if n[-1] == '3')
cue = {q.name: q.index for q in b.vertex_groups}['body']; piel = np.array([any(q.group == cue and q.weight > .5 for q in v.groups) for v in b.data.vertices]); from collections import Counter
Lp = (X - W0) @ FM; zona = (Lp[:, 1] > .02) & (Lp[:, 1] < .09) & (np.abs(Lp[:, 0]) < .06) & (np.abs(Lp[:, 2]) < .05) & piel; print('ZONA', zona.sum(), Counter(q.name for q in b.vertex_groups for _ in [0] if q.name.split(':')[-1] in ('RightHand', 'LeftHand')), Counter(G[q.group] for k in np.nonzero(zona)[0] for q in b.data.vertices[int(k)].groups if q.weight > .05).most_common(14)); ok = (Wt > .08) & piel; ok &= Y[:, 1] > -.10
fs = [f for f in caras if all(ok[i] for i in f)]; us = np.unique(np.concatenate(fs)); mp = -np.ones(len(X), int); mp[us] = np.arange(len(us)); me2 = bpy.data.meshes.new('m'); me2.from_pydata(Y[us].tolist(), [], [[int(mp[i]) for i in f] for f in fs]); me2.update(); ob = bpy.data.objects.new('m', me2); S.collection.objects.link(ob); at = me2.attributes.new('fin', 'FLOAT', 'POINT'); at.data.foreach_set('value', fin[us].astype(np.float32)); print('malla', len(us), len(fs))
import bmesh
def activo(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
activo(ob); bm = bmesh.new(); bm.from_mesh(me2); bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me2); bm.free()
q = ob.modifiers.new('s', 'SUBSURF'); q.levels = 2; bpy.ops.object.modifier_apply(modifier='s'); obs = [ob]
def bola(c, r, ejes):
    from mathutils import Matrix as M_
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1); o = bpy.context.object; o.matrix_world = M_.Translation(V(c)) @ M_(np.array(ejes).T.tolist()).to_4x4() @ M_.Diagonal((*r, 1)); obs.append(o)
p0, p1, pl = H_['pulgar1']; ej = uni(p1 - p0); de = np.cross(pl, ej); L1 = np.linalg.norm(p1 - p0)
bola(p0 + ej * L1 * .50 + np.array([.006, 0, .002]), (.0128, L1 * .74, .0112), (pl, ej, de))                      # músculo del pulgar
iz = H_['indice1'][0]; ce = (p0 + ej * L1 * .80 + iz * np.array([1, .72, 1])) / 2; d = uni(iz * np.array([1, .72, 1]) - (p0 + ej * L1 * .80)); no = uni(np.cross(d, ej)); bola(ce, (.0185, .0190, .0068), (d, np.cross(no, d), no))   # membrana hasta el índice
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = ob; bpy.ops.object.join(); q = ob.modifiers.new('r', 'REMESH'); q.mode = 'VOXEL'; q.voxel_size = .00085; bpy.ops.object.modifier_apply(modifier='r')
me2 = ob.data; g_ = ob.vertex_groups.new(name='z'); X2 = np.empty(len(me2.vertices) * 3); me2.vertices.foreach_get('co', X2); X2 = X2.reshape(-1, 3); w = np.zeros(len(X2))
for a, b_, r in ((p0, p1, .030), (p0 + ej * L1 * .8, iz * np.array([1, .72, 1]), .026)): ab = b_ - a; h = np.clip(((X2 - a) @ ab) / (ab @ ab), 0, 1); w = np.maximum(w, np.clip(1.6 * (1 - np.linalg.norm(X2 - a - h[:, None] * ab, axis=1) / r), 0, 1))
w[X2[:, 1] < -.004] = 0; w = np.maximum(w, .06); [g_.add([i], float(x), 'REPLACE') for i, x in enumerate(w)]
q = ob.modifiers.new('s', 'SMOOTH'); q.factor = .5; q.iterations = 70; q.vertex_group = 'z'; bpy.ops.object.modifier_apply(modifier='s'); q = ob.modifiers.new('t', 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t'); me2 = ob.data
v = np.empty(len(me2.vertices) * 3); me2.vertices.foreach_get('co', v); f = np.empty(len(me2.polygons) * 3, int); me2.polygons.foreach_get('vertices', f); f = f.reshape(-1, 3); v = v.reshape(-1, 3)
vol = np.einsum('ij,ij->i', v[f[:, 0]], np.cross(v[f[:, 1]], v[f[:, 2]])).sum(); f = f if vol > 0 else f[:, ::-1]; np.savez(A + 'mano_base.npz', v=v, f=f); print('HECHO', len(v), len(f), v.min(0).round(3), v.max(0).round(3))
