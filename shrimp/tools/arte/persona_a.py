"""Infectados, paso 1 de 3 (Blender + MPFB, base humana libre CC0): persona, ropa, pelo y dientes, colocados sobre el esqueleto del juego y con un solo atlas.
blender -b --python persona_a.py -- <tipo> [textura]  ->  ~/shrimp-arte/persona/<tipo>.blend y <tipo>_mapas.npz"""
import bpy, sys, os, json, math, numpy as np
from mathutils import Vector as V, Matrix, kdtree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from persona_tipos import TIPOS
import functools, faulthandler; print = functools.partial(print, flush=True); faulthandler.dump_traceback_later(70, exit=False)
ar = sys.argv[sys.argv.index('--') + 1:]; tipo = ar[0]; T = int(ar[1]) if len(ar) > 1 else 2048; P = TIPOS[tipo]
A = os.path.expanduser('~/shrimp-arte/'); D = A + 'mpfb/datos/'; O = A + 'persona/'; os.makedirs(O, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
import addon_utils; addon_utils.enable('bl_ext.user_default.mpfb', default_set=False)
from bl_ext.user_default.mpfb.services.humanservice import HumanService as H
from bl_ext.user_default.mpfb.services.targetservice import TargetService as Ta
import bl_ext.user_default.mpfb as _m
MD = os.path.dirname(_m.__file__) + '/data/'
# ---------------------------------------------------------------- persona
m = Ta.get_default_macro_info_dict(); m.update(P['macro']); r_ = P.get('raza', (1, 0, 0)); m['race'] = dict(caucasian=r_[0], african=r_[1], asian=r_[2])
b = H.create_human(mask_helpers=True, detailed_helpers=True, extra_vertex_groups=True, feet_on_ground=True, scale=.1, macro_detail_dict=m)
for t, w in P['rasgos'].items():
    for lado in (('l', 'r') if t.split('/')[1].startswith('*') else ('',)): Ta.load_target(b, MD + 'targets/' + t.replace('*', lado) + '.target.gz', weight=w)
for t, w in P['gesto'].items():
    for lado in (('left', 'right') if '*' in t else ('',)): Ta.load_target(b, MD + 'targets/expression/units/caucasian/' + t.replace('*', lado) + '.target.gz', weight=w)
rig = H.add_builtin_rig(b, 'mixamo'); piezas = [('piel', b, D + 'skins/' + P['piel'])]
for cl, f in P['cosas']:
    tp = {'ojo': 'Eyes', 'diente': 'Teeth', 'lengua': 'Tongue', 'pelo': 'Hair', 'ceja': 'Eyebrows', 'tela': 'Clothes', 'bota': 'Clothes'}[cl]; o = H.add_mhclo_asset(D + f + '/' + os.path.basename(f) + '.mhclo', b, asset_type=tp, subdiv_levels=0, material_type='MAKESKIN'); piezas.append((cl, o, D + f))
# ---------------------------------------------------------------- al esqueleto del juego
J = {'Hips': (0, .02, .98), 'Spine': (0, .02, 1.08), 'Spine1': (0, .03, 1.20), 'Spine2': (0, .04, 1.33), 'Neck': (0, .03, 1.50), 'Head': (0, .01, 1.57), 'HeadTop_End': (0, 0, 1.82), 'Shoulder': (.05, .03, 1.45), 'Arm': (.19, .04, 1.44), 'ForeArm': (.388, .05, 1.242), 'Hand': (.565, .02, 1.065), 'HandMiddle1': (.625, .0, 1.0), 'HandMiddle2': (.665, -.01, .955), 'UpLeg': (.095, .02, .94), 'Leg': (.118, .005, .52), 'Foot': (.128, .045, .10), 'ToeBase': (.133, -.09, .03), 'Toe_End': (.137, -.17, .03)}
SIG = {'Hips': 'Spine', 'Spine': 'Spine1', 'Spine1': 'Spine2', 'Spine2': 'Neck', 'Neck': 'Head', 'Shoulder': 'Arm', 'Arm': 'ForeArm', 'ForeArm': 'Hand', 'Hand': 'HandMiddle1', 'UpLeg': 'Leg', 'Leg': 'Foot', 'Foot': 'ToeBase'}
R = rig.matrix_world; BO = {x.name.split(':')[1]: x for x in rig.data.bones}; ca = lambda n: np.array(R @ BO[n].head_local)
def dst(n):
    s = 1 if n.startswith('Left') else -1; k = n[4:] if s > 0 and n.startswith('Left') else (n[5:] if n.startswith('Right') else n); q = np.array(J[k], float); return q * ([s, 1, 1] if n[:4] == 'Left' or n[:5] == 'Right' else [1, 1, 1])
bod = np.empty(len(b.data.vertices) * 3); 
def coords(o):
    dg = bpy.context.evaluated_depsgraph_get(); ms = [(q, q.show_viewport) for q in o.modifiers]
    for q, _ in ms: q.show_viewport = False
    dg.update(); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = e.to_mesh(); x = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', x); x = x.reshape(-1, 3); e.to_mesh_clear(); W = np.array(o.matrix_world); return x @ W[:3, :3].T + W[:3, 3]
CO = [coords(o) for _, o, _ in piezas]; gi = {g.name: g.index for g in b.vertex_groups}
def grupo(o, n):
    k = o.vertex_groups.get(n); w = np.zeros(len(o.data.vertices))
    if k is None: return w
    for v in o.data.vertices:
        for g in v.groups:
            if g.group == k.index: w[v.index] = g.weight
    return w
cu = grupo(b, 'body') > .5; alto = CO[0][cu][:, 2].max(); esc = 1.80 / alto * P.get('escala', 1.0); print('PASO cuerpo', flush=True); print('ALTO', alto, 'ESC', esc)
def giro(a, c):
    a = a / np.linalg.norm(a); c = c / np.linalg.norm(c); return np.array(V(a).rotation_difference(V(c)).to_matrix())
TR = {}
for n in BO:
    q = n[4:] if n.startswith('Left') else (n[5:] if n.startswith('Right') else n); L = n[:len(n) - len(q)]
    if q in SIG and (L + SIG[q]) in BO or q == 'Hand':
        si = L + (SIG[q] if q != 'Hand' else 'HandMiddle1'); a0, a1 = ca(n), ca(si); c0, c1 = dst(n), dst(si); r = giro(a1 - a0, c1 - c0); u = (a1 - a0) / np.linalg.norm(a1 - a0); e = np.linalg.norm(c1 - c0) / np.linalg.norm(a1 - a0)
        if q == 'Hand': e = esc
        g = esc * P.get('grueso', {}).get(q, 1.0); K = r @ (g * np.eye(3) + (e - g) * np.outer(u, u)); TR[n] = (K, c0 - K @ a0)
    elif q == 'Head': g = esc * P.get('cabeza', 1.0); TR[n] = (np.eye(3) * g, dst(n) - ca(n) * g)
    elif q == 'ToeBase': TR[n] = (np.eye(3) * esc, dst(n) - ca(n) * esc)
for n in BO:   # dedos: rígidos con la mano
    if n not in TR: L = 'Left' if n.startswith('Left') else 'Right'; TR[n] = TR[L + 'Hand']
NOM = {}
for n in BO:
    L = 'Left' if n.startswith('Left') else 'Right'; q = n[len(L):] if n[:4] in ('Left', 'Righ') else n; t = n
    for i, f in enumerate(('Index', 'Middle', 'Ring', 'Pinky')):
        if q.startswith('Hand' + f): t = f'{L}Dedo{i}' + ('a' if q[-1] == '1' else 'b')
    if q.startswith('HandThumb'): t = L + 'Pulgar' + ('a' if q[-1] == '1' else 'b')
    NOM[n] = t
aplica = lambda n, p: TR[n][0] @ p + TR[n][1]
HX = {}
for L in ('Left', 'Right'):
    for i, f in enumerate(('Index', 'Middle', 'Ring', 'Pinky')):
        a, c, e = (aplica(L + 'Hand', ca(f'{L}Hand{f}{k}')) for k in (1, 2, 3)); HX[f'{L}Dedo{i}a'] = [a.tolist(), c.tolist(), L + 'Hand']; HX[f'{L}Dedo{i}b'] = [c.tolist(), (e + (e - c) * .8).tolist(), f'{L}Dedo{i}a']
    a, c, e = (aplica(L + 'Hand', ca(f'{L}HandThumb{k}')) for k in (1, 2, 3)); HX[L + 'Pulgara'] = [a.tolist(), c.tolist(), L + 'Hand']; HX[L + 'Pulgarb'] = [c.tolist(), (e + (e - c) * .8).tolist(), L + 'Pulgara']
# mandíbula: pesos del esqueleto completo; dientes y lengua por cercanía a sus guías
wj = np.zeros(len(CO[0])); PJ = json.load(open(MD + 'rigs/standard/weights.default.json'))['weights']
for n in PJ:
    if n in ('jaw', 'oris04.L', 'oris04.R', 'oris06', 'oris06.L', 'oris06.R', 'oris07.L', 'oris07.R', 'oris05') or n.startswith('tongue'):
        if n.startswith('oris05'): continue
        for i, w in PJ[n]:
            if i < len(wj): wj[i] += w
wj = np.clip(wj, 0, 1); aba = grupo(b, 'helper-lower-teeth') > .5; arr_ = grupo(b, 'helper-upper-teeth') > .5; wj[aba] = 1; wj[arr_] = 0
jj = CO[0][grupo(b, 'joint-jaw') > .5]; pj = aplica('Head', jj.mean(0)) if len(jj) else np.array([0, 0, 1.63]); print('JAW', pj, len(jj))
oj = [CO[0][grupo(b, f'helper-{l}-eye') > .5].mean(0) for l in 'lr']; oj = [aplica('Head', q) for q in oj]; print('OJOS', oj)
NB = sorted(set(NOM.values())) + ['Jaw']; IB = {n: i for i, n in enumerate(NB)}
def pesos(o, x, cl):
    W = np.zeros((len(x), len(NB))); K = np.zeros((len(x), 3, 3)); t = np.zeros((len(x), 3)); s = np.zeros(len(x)); W0 = {g.index: g.name.split(':')[1] for g in o.vertex_groups if g.name.startswith('mixamorig:')}
    for v in o.data.vertices:
        for g in v.groups:
            if g.group in W0 and g.weight > .001: n = W0[g.group]; W[v.index, IB[NOM[n]]] += g.weight; K[v.index] += g.weight * TR[n][0]; t[v.index] += g.weight * TR[n][1]; s[v.index] += g.weight
    f = s < .01; print(o.name, 'sin peso', f.sum())
    if f.any(): W[f] = 0; W[f, IB['Head']] = 1; K[f] = TR['Head'][0]; t[f] = TR['Head'][1]; s[f] = 1
    W /= s[:, None]; K /= s[:, None, None]; t /= s[:, None]
    if cl in ('ojo', 'diente', 'lengua', 'pelo', 'ceja'): W[:] = 0; W[:, IB['Head']] = 1; K[:] = TR['Head'][0]; t[:] = TR['Head'][1]
    if cl == 'piel': j = wj
    elif cl == 'lengua': j = np.ones(len(x))
    elif cl == 'diente':
        q = np.where(aba | arr_)[0]; kd = kdtree.KDTree(len(q)); [kd.insert(CO[0][i], int(i)) for i in q]; kd.balance(); j = np.array([wj[kd.find(p)[1]] for p in x]); j = (j > .5) * 1.0
    else: j = np.zeros(len(x))
    W *= (1 - j)[:, None]; W[:, IB['Jaw']] += j; return W, np.einsum('nij,nj->ni', K, x) + t
objs = []; PE = []
for k, ((cl, o, ruta), x) in enumerate(zip(piezas, CO)):
    W, y = pesos(o, x, cl); tapa = np.zeros(len(x), bool)
    if cl == 'piel':
        tapa = ~cu
        cub = np.zeros(len(x), bool)
        for g in o.vertex_groups:
            if g.name.lower().startswith('delete'): cub |= grupo(o, g.name) > .5
        HU = P.get('rotos', []); cerca = np.zeros(len(x), bool)
        for c, r in HU: cerca |= np.linalg.norm(y - np.array(c), axis=1) < r + .035
        for e_ in P.get('asoma', []): cerca |= e_(y)
        ar_ = np.array([e.vertices[:] for e in o.data.edges]); ve = ~cub
        for _ in range(4): z = ve.copy(); z[ar_[:, 0]] |= ve[ar_[:, 1]]; z[ar_[:, 1]] |= ve[ar_[:, 0]]; ve = z
        cerca |= ve; tapa |= cub & ~cerca
        if P.get('sin'): tapa |= P['sin'](y)
        # demacrado: mejillas, sienes y cuencas hacia dentro, y las heridas con hondura
        me_ = o.data; no_ = np.empty(len(x) * 3); me_.vertices.foreach_set('co', y.ravel()); me_.update(); me_.vertices.foreach_get('normal', no_); no_ = no_.reshape(-1, 3); hu = np.zeros(len(x)); ez = (oj[0][2] + oj[1][2]) / 2; ey = oj[0][1]
        for sx in (-1, 1):
            for c_, r_2, k_ in (((.047, ey + .042, ez - .052), (.020, .03, .026), .0085), ((.062, ey + .045, ez + .030), (.02, .035, .028), .0060), ((.031, ey - .005, ez - .017), (.022, .03, .008), .0035), ((.034, ey - .01, ez + .014), (.020, .03, .006), .0025)): hu += k_ * P.get('demacrado', 1.0) * np.exp(-(((y - np.array(c_) * [sx, 1, 1]) / np.array(r_2)) ** 2).sum(1))
        for c_, r_2 in P.get('heridas', []): d_ = np.sqrt((((y - np.array(c_)) / np.array(r_2)) ** 2).sum(1)); hu += .0045 * np.clip(1.15 - d_, 0, 1)
        meti = cub & ~ve; y = y - no_ * (hu + (cub & ~np.any([e_(y) for e_ in P.get('asoma', [])] + [np.zeros(len(x), bool)], axis=0)) * .010)[:, None]
        print('TAPADOS', cub.sum(), 'QUEDAN', (~tapa).sum())
    o.modifiers.clear(); 
    if o.data.shape_keys: o.shape_key_clear()
    o.parent = None; o.matrix_world = Matrix(); o.data.vertices.foreach_set('co', y.ravel()); o.vertex_groups.clear()
    for i, n in enumerate(NB):
        w = W[:, i]; q = np.where(w > .004)[0]
        if len(q): g = o.vertex_groups.new(name=n); [g.add([int(z)], float(w[z]), 'REPLACE') for z in q]
    if tapa.any() or cl == 'piel':
        import bmesh; bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[int(i)] for i in np.where(tapa)[0]], context='VERTS'); bm.to_mesh(o.data); bm.free()
    red = {'ojo': .5, 'diente': .30, 'lengua': .8, 'tela': .55, 'pelo': .7, 'bota': .5}.get(cl, 1.0)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    if red < 1: d = o.modifiers.new('d', 'DECIMATE'); d.ratio = red; bpy.ops.object.modifier_apply(modifier='d')
    while len(o.data.uv_layers) > 1: o.data.uv_layers.remove(o.data.uv_layers[-1])
    o.data.uv_layers[0].name = 'orig'; u = np.empty(len(o.data.loops) * 2, np.float32); o.data.uv_layers[0].data.foreach_get('uv', u); n2 = o.data.uv_layers.new(name='nueva'); n2.data.foreach_set('uv', u)
    # material de lectura: la foto original
    F_ = [f for f in os.listdir(ruta) if f.endswith('.png')]; dif = next((f for f in F_ if 'diffuse' in f), next((f for f in F_ if not any(z in f for z in ('normal', '_ao', 'spec', 'bump', 'thumb'))), None)); nr = next((f for f in F_ if 'normal' in f), None)
    if cl == 'ojo': dif = None
    ma = bpy.data.materials.new(f'{k:02d}_{cl}'); ma.use_nodes = True; t = ma.node_tree; t.nodes.clear(); ou = t.nodes.new('ShaderNodeOutputMaterial'); ou.name = 'S'; uvn = t.nodes.new('ShaderNodeUVMap'); uvn.uv_map = 'orig'; bs = t.nodes.new('ShaderNodeBsdfPrincipled'); bs.name = 'B'; em = t.nodes.new('ShaderNodeEmission'); em.name = 'E'
    if cl == 'ojo': dif = os.path.join(D, 'eyes/materials/brown_eye.png')
    if dif:
        i = t.nodes.new('ShaderNodeTexImage'); i.name = 'C'; i.image = bpy.data.images.load(os.path.join(ruta, dif)); t.links.new(uvn.outputs[0], i.inputs[0]); print('IMAGEN', cl, dif, tuple(i.image.size))
    if nr: i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(os.path.join(ruta, nr)); i.image.colorspace_settings.name = 'Non-Color'; t.links.new(uvn.outputs[0], i.inputs[0]); q = t.nodes.new('ShaderNodeNormalMap'); q.uv_map = 'orig'; t.links.new(i.outputs[0], q.inputs[1]); t.links.new(q.outputs[0], bs.inputs['Normal'])
    o.data.materials.clear(); o.data.materials.append(ma); o.data.polygons.foreach_set('material_index', np.zeros(len(o.data.polygons), np.int32)); objs.append(o)
    print('PIEZA', cl, o.name, 'caras', sum(len(p.vertices) - 2 for p in o.data.polygons))
# ---------------------------------------------------------------- caparazón y antenas
def suelta(n, v, f, w, uvs=None):
    me = bpy.data.meshes.new(n); me.from_pydata([tuple(q) for q in v], [], [tuple(int(z) for z in q) for q in f]); o = bpy.data.objects.new(n, me); S.collection.objects.link(o); gr = {}
    if isinstance(w, str): w = [{w: 1.0}] * len(v)
    for i, d_ in enumerate(w):
        for k, z in d_.items(): gr.setdefault((k, round(float(z), 3)), []).append(i)
    for (k, z), q in gr.items(): (o.vertex_groups.get(k) or o.vertex_groups.new(name=k)).add(q, z, 'REPLACE')
    k = len(objs); ma = bpy.data.materials.new(f'{k:02d}_{n}'); ma.use_nodes = True; t = ma.node_tree; t.nodes.clear(); ou = t.nodes.new('ShaderNodeOutputMaterial'); ou.name = 'S'; t.nodes.new('ShaderNodeBsdfPrincipled').name = 'B'; t.nodes.new('ShaderNodeEmission').name = 'E'; me.materials.append(ma); objs.append(o); return o
if os.path.exists(O + tipo + '_concha.npz'):
    Z = np.load(O + tipo + '_concha.npz')
    for i in range(int(Z['n'])):
        wz = str(Z[f'h{i}']); nz = [str(q) for q in Z[f'N{i}']]; garra_ = (Z[f'b{i}'] >= 0).any(); L_ = 'Left' if wz.startswith('Left') else 'Right'
        if garra_:
            cd, mu = dst(L_ + 'ForeArm'), dst(L_ + 'Hand'); hm = dst(L_ + 'Arm'); r1 = (Z[f'v{i}'] - cd) @ ((mu - hm) / np.linalg.norm(mu - hm)); r2 = (Z[f'v{i}'] - mu) @ ((mu - cd) / np.linalg.norm(mu - cd)); wz = [{nz[int(q)]: 1.0} if q >= 0 else ({L_ + 'Hand': 1.0} if b_ > -.01 else {L_ + 'ForeArm': 1.0} if a_ > 0 else {L_ + 'Arm': 1.0}) for q, a_, b_ in zip(Z[f'b{i}'], r1, r2)]
        o = suelta('concha', Z[f'v{i}'], Z[f'f{i}'], wz); HX.update(json.loads(str(Z[f'X{i}']))); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, P.get('caras_concha', 2600) / len(o.data.polygons)); bpy.ops.object.modifier_apply(modifier='d')
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.004); bpy.ops.object.mode_set(mode='OBJECT'); o.data.uv_layers[0].name = 'orig'; n2 = o.data.uv_layers.new(name='nueva')
        for a_, b_ in zip(n2.data, o.data.uv_layers['orig'].data): a_.uv = b_.uv
if P.get('antenas'):
    v = []; f = []; w = []; uu = []; n = 15; K = 5; g_ = P['antenas']
    for s in (-1, 1):
        L0 = 'L' if s > 0 else 'R'
        for x, Lg, r in ((.040, .62 * g_, .0034), (.022, .28 * g_, .0024)):
            bb = len(v); c = lambda t: np.array((s * (x + .30 * Lg * t + .05 * math.sin(t * 5)), -.083 - .55 * Lg * t + .5 * Lg * t * t, 1.752 + Lg * (.62 * t - .75 * t * t))); T0 = 1.0 if x > .03 else .47
            if x > .03: 
                for k in range(3): HX[f'Ant{L0}{k + 1}'] = [c(k / 3).tolist(), c((k + 1) / 3).tolist(), 'Head' if k == 0 else f'Ant{L0}{k}']
            for i in range(n):
                t = i / (n - 1); q = r * (1 - .82 * t) * (1 + .22 * (i % 2)); C0 = c(t)
                for k in range(K): a = k * 2 * math.pi / K; v.append((C0[0] + math.cos(a) * q, C0[1] + .3 * math.sin(a) * q, C0[2] + math.sin(a) * q)); tt = min(2.999, t * 3 * T0); j_ = int(tt); fr = max(0, (tt - j_ - .6) / .8); w.append({f'Ant{L0}{j_ + 1}': 1 - fr, **({f'Ant{L0}{j_ + 2}': fr} if fr > 0 and j_ < 2 else {})}); uu.append((k / K * .05, t))
            for i in range(n - 1):
                for k in range(K): a, b_ = bb + i * K + k, bb + i * K + (k + 1) % K; f += [(a, b_, a + K), (b_, b_ + K, a + K)]
    o = suelta('concha', v, f, w)
    for nm in ('orig', 'nueva'):
        l_ = o.data.uv_layers.new(name=nm)
        for lp in o.data.loops: l_.data[lp.index].uv = uu[lp.vertex_index]
print('PASO unir', flush=True); bpy.data.objects.remove(rig); bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = tipo; me = o.data; me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool)); me.uv_layers.active = me.uv_layers['nueva']; me.uv_layers['nueva'].active_render = True
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
print('PASO islas', flush=True)
# más textura donde se mira: cara y manos
nl = len(me.loops); uv = np.empty(nl * 2, np.float32); me.uv_layers['nueva'].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); li = np.empty(nl, np.int64); me.loops.foreach_get('vertex_index', li); npol = len(me.polygons); mi = np.empty(npol, np.int32); me.polygons.foreach_get('material_index', mi); ce = np.empty(npol * 3); me.polygons.foreach_get('center', ce); ce = ce.reshape(-1, 3); CLA = [q.name[3:] for q in me.materials]
cl_ = {}; pad = np.arange(npol)
def raiz(i):
    while pad[i] != i: pad[i] = pad[pad[i]]; i = pad[i]
    return i
for l in range(nl):
    k = (int(li[l]), round(float(uv[l, 0]), 5), round(float(uv[l, 1]), 5)); f = l // 3
    if k in cl_: pad[raiz(f)] = raiz(cl_[k])
    else: cl_[k] = f
is_ = np.array([raiz(i) for i in range(npol)])
for i in np.unique(is_):
    q = np.where(is_ == i)[0]; c = CLA[mi[q[0]]]; z = ce[q]; e = {'piel': 1.25, 'ojo': 1.5, 'diente': 1.4, 'lengua': .8, 'pelo': .9, 'bota': .8, 'concha': 1.0, 'tela': 1.0, 'ceja': .7}.get(c, 1)
    if c == 'piel' and np.median(z[:, 2]) > 1.5: e = 2.1
    elif c == 'piel' and np.median(np.abs(z[:, 0])) > .5: e = 1.5
    ll = (q[:, None] * 3 + np.arange(3)).ravel(); uv[ll] = (uv[ll] - uv[ll].mean(0)) * e
me.uv_layers['nueva'].data.foreach_set('uv', uv.ravel()); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=.0018, shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
print('PASO mapas', flush=True)
# ---------------------------------------------------------------- mapas
S.render.engine = 'CYCLES'; S.cycles.samples = 1; S.render.bake.margin = 0; S.render.bake.use_clear = True; w = bpy.data.worlds.new('w'); S.world = w; w.light_settings.distance = .22; OUT = {}
im = bpy.data.images.new('h', T, T, alpha=True, float_buffer=True); im.colorspace_settings.name = 'Non-Color'
for q in me.materials: n = q.node_tree.nodes.new('ShaderNodeTexImage'); n.name = 'H'; n.image = im; q.node_tree.nodes.active = n
def hornea(n, tipo_b, fn=None, mu=1):
    for i, q in enumerate(me.materials):
        t = q.node_tree; 
        for l in list(t.nodes['S'].inputs[0].links) + list(t.nodes['E'].inputs[0].links): t.links.remove(l)
        if fn: s = fn(i, q.name[3:], t); s is not None and t.links.new(s, t.nodes['E'].inputs[0]); t.links.new(t.nodes['E'].outputs[0], t.nodes['S'].inputs[0])
        else: t.links.new(t.nodes['B'].outputs[0], t.nodes['S'].inputs[0])
    S.cycles.samples = mu; bpy.ops.object.bake(type=tipo_b); x = np.empty(T * T * 4, np.float32); im.pixels.foreach_get(x); OUT[n] = x.reshape(T, T, 4)[..., :3].astype(np.float32); print('MAPA', n, flush=True)
def cte(v):
    def f(i, c, t): q = t.nodes.new('ShaderNodeRGB'); q.outputs[0].default_value = v(i, c); return q.outputs[0]
    return f
def geo(k): return lambda i, c, t: (t.nodes.get('G') or [setattr(q := t.nodes.new('ShaderNodeNewGeometry'), 'name', 'G'), q][1]).outputs[k]
S.view_settings.view_transform = 'Standard'
hornea('pos', 'EMIT', geo(0)); hornea('nor', 'EMIT', geo(1)); hornea('id', 'EMIT', cte(lambda i, c: ((i + 1) / 32, 0, 0, 1)))
hornea('foto', 'EMIT', lambda i, c, t: t.nodes['C'].outputs[0] if t.nodes.get('C') else None); hornea('alfa', 'EMIT', lambda i, c, t: t.nodes['C'].outputs[1] if t.nodes.get('C') else cte(lambda i, c: (1, 1, 1, 1))(i, c, t))
hornea('tan', 'NORMAL'); hornea('ao', 'AO', None, 32)
np.savez(O + tipo + '_mapas.npz', **OUT, clases=np.array(CLA), ojos=np.array(oj), jaw=pj)
HX['Jaw'] = [pj.tolist(), (pj + [0, -.09, -.045]).tolist(), 'Head']; json.dump(HX, open(O + tipo + '_huesos.json', 'w')); bpy.data.images.remove(im); bpy.ops.wm.save_as_mainfile(filepath=O + tipo + '.blend'); print('LISTO', len(me.polygons), 'triángulos')
