"""blender -b arma_<nombre>.blend --python hornea_arma.py -- <nombre> -> assets/armas/<nombre>.glb"""
import bpy, math, os, sys, numpy as np
NOM = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "sg4"
A = os.path.expanduser('~/shrimp-arte/'); T = 2048; S = bpy.context.scene; S.render.engine = 'CYCLES'; O = [o for o in S.objects if o.type == 'MESH' and o.name not in ('lente', 'brillo')]; OT = list(O)
bpy.ops.object.select_all(action='DESELECT')
for o in O: o.select_set(True)
bpy.context.view_layer.objects.active = O[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, area_weight=0, scale_to_bounds=False)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=.0022, shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
im = {n: bpy.data.images.new(n, T, T) for n in ('c', 'r', 'm', 'n')}
for n in 'rmn': im[n].colorspace_settings.name = 'Non-Color'
mats = {m for o in O for m in o.data.materials}; nodos = {}
for m in mats: q = m.node_tree.nodes.new('ShaderNodeTexImage'); m.node_tree.nodes.active = q; nodos[m] = q
S.render.bake.margin = 5; S.render.bake.use_clear = False
def hornea(n, tipo, muestras):
    S.cycles.samples = muestras; S.cycles.use_denoising = False
    for m in mats: nodos[m].image = im[n]
    for o in O:
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.bake(type=tipo)
    print('hecho', n, flush=True)
hornea('n', 'NORMAL', 8); hornea('r', 'ROUGHNESS', 8)
for n, ent in (('c', 'Base Color'), ('m', 'Metallic')):
    for m in mats:
        t = m.node_tree; b = t.nodes['Principled BSDF']; e = t.nodes.get('EmiX') or t.nodes.new('ShaderNodeEmission'); e.name = 'EmiX'; s = b.inputs[ent]; [t.links.remove(l) for l in list(e.inputs[0].links)]
        if s.is_linked: t.links.new(s.links[0].from_socket, e.inputs[0])
        else: v = s.default_value; e.inputs[0].default_value = tuple(v) if hasattr(v, '__len__') else (v, v, v, 1)
        t.links.new(e.outputs[0], t.nodes['Material Output'].inputs[0])
    hornea(n, 'EMIT', 12)
def px(i): x = np.empty(T * T * 4, np.float32); i.pixels.foreach_get(x); return x.reshape(T, T, 4)
r, me = px(im['r']), px(im['m']); orm = np.ones_like(r); orm[..., 1] = r[..., 0]; orm[..., 2] = me[..., 0]; io = bpy.data.images.new('orm', T, T); io.colorspace_settings.name = 'Non-Color'; io.pixels.foreach_set(orm.ravel())
for n, i in (('c', im['c']), ('n', im['n']), ('orm', io)): i.filepath_raw = A + NOM + '_%s.png' % n; i.file_format = 'PNG'; i.save()
f = bpy.data.materials.new(NOM); f.use_nodes = True; t = f.node_tree; b = t.nodes['Principled BSDF']; tx = lambda i: (lambda q: (setattr(q, 'image', i), q)[1])(t.nodes.new('ShaderNodeTexImage'))
t.links.new(tx(im['c']).outputs[0], b.inputs['Base Color']); q = tx(io); s = t.nodes.new('ShaderNodeSeparateColor'); t.links.new(q.outputs[0], s.inputs[0]); t.links.new(s.outputs[1], b.inputs['Roughness']); t.links.new(s.outputs[2], b.inputs['Metallic']); nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(tx(im['n']).outputs[0], nm.inputs[1]); t.links.new(nm.outputs[0], b.inputs['Normal'])
for o in O: o.data.materials.clear(); o.data.materials.append(f)
bpy.ops.object.select_all(action='DESELECT')
for o in O + [o for o in S.objects if o.name in ('lente', 'brillo')]: o.select_set(True)
d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/armas/' + NOM + '.glb'); bpy.ops.export_scene.gltf(filepath=d, export_format='GLB', use_selection=True, export_image_format='JPEG', export_jpeg_quality=94, export_tangents=True, export_animations=False); print('EXPORTADO', os.path.getsize(d) // 1024)
