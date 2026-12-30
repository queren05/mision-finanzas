"""blender -b --python exporta.py : junta las zonas horneadas, las parte en trozos y saca assets/mapa/muelle.glb, las luces y los mapas de luz"""
import bpy, os, json, sys, numpy as np
from collections import defaultdict
A = os.path.expanduser('~/shrimp-arte/'); M = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/'); LADO = 14.0; N = os.environ.get('MAPA', 'muelle'); D = json.load(open(A + N + '_luces.json')); ZS = D['zonas']
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; os.makedirs(M + 'luz', exist_ok=True)
def carga(f, filtro):
    with bpy.data.libraries.load(f) as (a, b): b.objects = [n for n in a.objects if filtro(n)]
    for o in b.objects: sc.collection.objects.link(o)
    return list(b.objects)
ob = []
for z in ZS: ob += carga(A + f'luz/{z}.blend', lambda n: '__' in n)
carga(A + N + '.blend', lambda n: n.startswith('col_')); ntri = 0; npz = 0
for o in ob:
    me = o.data; g = defaultdict(list); me.calc_loop_triangles(); z, m = o.name.split('__')[:2]; m = m.split('.')[0]
    if z.startswith('puerta') or z in 'G': g[0, 0] = list(range(len(me.polygons)))
    else:
        for p in me.polygons: g[int(p.center.x // LADO), int(-p.center.y // LADO)].append(p.index)
    co = np.array([v.co for v in me.vertices]); U = [np.array([d.uv for d in l.data]) for l in me.uv_layers]; C = np.empty(len(me.loops) * 4, 'f'); me.color_attributes['Col'].data.foreach_get('color_srgb', C); C = C.reshape(-1, 4)
    for (i, k), ps in g.items():
        li = [l for p in ps for l in me.polygons[p].loop_indices]; vi = [me.loops[l].vertex_index for l in li]; un, inv = np.unique(vi, return_inverse=True); fs = []; q = 0
        for p in ps: n = me.polygons[p].loop_total; fs.append(inv[q:q + n].tolist()); q += n
        e = bpy.data.meshes.new(f'{z}__{m}__{i}_{k}'.replace('-', 'n')); e.from_pydata(co[un].tolist(), [], fs)
        for u, nm in zip(U, ('UVMap', 'Luz')): e.uv_layers.new(name=nm); e.uv_layers[nm].data.foreach_set('uv', u[li].astype('f').ravel())
        e.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER'); e.color_attributes['Col'].data.foreach_set('color_srgb', C[li].ravel()); e.color_attributes.active_color = e.color_attributes['Col']
        e.polygons.foreach_set('use_smooth', [me.polygons[p].use_smooth for p in ps]); r = bpy.data.objects.new(e.name, e); sc.collection.objects.link(r); mt = bpy.data.materials.get('M_' + m) or bpy.data.materials.new('M_' + m); e.materials.append(mt); ntri += sum(len(f) - 2 for f in fs); npz += 1
for o in ob: bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=M + N + '.glb', export_format='GLB', export_materials='EXPORT', export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_yup=True, export_normals=True, export_tangents=False)
print('piezas', npz, 'triángulos', ntri)
GAN = {'Ce': .70}   # salas que salen quemadas del horno
gz = lambda l: GAN['Ce'] if N == 'prision' and l['p'][0] > 9.6 and l['p'][2] < -21 else 1
L = [dict(p=[round(q, 2) for q in l['p']], c=l['color'], r=l['godot'][0], e=l['godot'][1], cono=l['tipo'] == 'SPOT', ang=150 if l['tipo'] == 'AREA' and l.get('clave') else l['ang'], **(dict(clave=l['clave'], d=[round(q, 4) for q in l['d']], w=l['w'] * gz(l) * (3.1 if l['tipo'] == 'AREA' else 1)) if l.get('clave') else {})) for l in D['luces'] if l['godot']]; EX = {k: v for k, v in D.items() if k not in ('luces', 'halos', 'bocas', 'col')}; json.dump(dict(EX, luces=L, halos=D['halos'], bocas=D['bocas'], col=[[[round(k, 3) for k in q] for q in c] for c in D['col']], todas=[dict(p=l['p'], c=l['color'], w=l['w'], area=l['area']) for l in D['luces']]), open(M + N + '.json', 'w'))
def saca(a, b, nom):
    a = np.where(b[..., None], a, 0); w = b.astype('f')
    for _ in range(4):   # estirar los bordes
        s = sum(np.roll(a * w[..., None], d, x) for d in (1, -1) for x in (0, 1)); n = sum(np.roll(w, d, x) for d in (1, -1) for x in (0, 1)); h = (w == 0) & (n > 0); a[h] = s[h] / n[h][:, None]; w[h] = 1
    a = np.clip(a / 4, 0, 1) ** (1 / 2.2); t = a.shape[0]; im = bpy.data.images.new(nom, t, t, alpha=False); im.colorspace_settings.name = 'Non-Color'; px = np.ones((t, t, 4), 'f'); px[..., :3] = a[::-1]; im.pixels.foreach_set(px.ravel()); im.filepath_raw = M + f'luz/{nom}.png'; im.file_format = 'PNG'; im.save()
SOLO = os.environ.get('SOLO', '').split(',') if os.environ.get('SOLO') else ZS   # SOLO=Cg: no vuelve a escribir los mapas de luz de las demás zonas
for z in SOLO:
    k = GAN.get(z, 1); a = np.load(A + f'luz/{z}.npy')[::-1, :, :3] * k; b = np.load(A + f'luz/{z}_bruto.npy')[::-1, :, 3] > 0; saca(a, b, z)
    if os.path.exists(A + f'luz/{z}_clave.npy'): saca(np.maximum(a - np.load(A + f'luz/{z}_clave.npy')[::-1, :, :3] * k, 0), b, z + '_viva')
