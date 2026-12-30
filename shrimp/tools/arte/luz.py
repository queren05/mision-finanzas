"""blender -b ~/shrimp-arte/muelle.blend --python luz.py -- vista <salida.png> <x,y,z> <mirar x,y,z> [muestras]
   … -- hornea <zona> <tamaño> <muestras>   -> ~/shrimp-arte/luz/<zona>.npy + lonja_<zona>.blend"""
import bpy, sys, os, json, math; from mathutils import Vector as V
A = os.path.expanduser('~/shrimp-arte/'); T = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/tex/')
ar = sys.argv[sys.argv.index('--') + 1:]; sc = bpy.context.scene; B = lambda p: V((p[0], -p[2], p[1]))
EMI = {'luz_calida': ((1, .72, .42), 14), 'luz_fria': ((.72, .9, 1), 12), 'neon_rojo': ((1, .07, .05), 9), 'neon_rosa': ((1, .1, .35), 9), 'neon_azul': ((.1, .55, 1), 9), 'led': ((1, .55, .12), 6), 'led_rojo': ((1, .1, .05), 7), 'ventana': ((1, .62, .28), 1.6), 'fuego': ((1, .32, .05), 14)}
LISO = {'cristal': ((.02, .03, .035), .08, 0), 'laton': ((.75, .55, .25), .3, 1), 'raya': ((.7, .5, .12), .7, 0)}
def materiales():
    for m in bpy.data.materials:
        n = m.name; m.use_nodes = True; t = m.node_tree; t.nodes.clear(); o = t.nodes.new('ShaderNodeOutputMaterial'); L = t.links.new
        if n in EMI: e = t.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (*EMI[n][0], 1); e.inputs[1].default_value = EMI[n][1]; L(e.outputs[0], o.inputs[0]); continue
        b = t.nodes.new('ShaderNodeBsdfPrincipled'); L(b.outputs[0], o.inputs[0])
        if n in LISO: c, r, me = LISO[n]; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = me; continue
        def im(s, nc): p = T + n + s; i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(p, check_existing=True); i.image.colorspace_settings.name = 'Non-Color' if nc else 'sRGB'; return i
        c = im('_c.png' if n == 'red' else '_c.jpg', False); v = t.nodes.new('ShaderNodeVertexColor'); v.layer_name = 'Col'; x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; L(c.outputs[0], x.inputs[6]); L(v.outputs[0], x.inputs[7]); L(x.outputs[2], b.inputs['Base Color'])
        if n == 'red': L(c.outputs[1], b.inputs['Alpha']); b.inputs['Roughness'].default_value = .9; continue
        r = im('_orm.jpg', True); s = t.nodes.new('ShaderNodeSeparateColor'); L(r.outputs[0], s.inputs[0]); L(s.outputs[1], b.inputs['Roughness'])
        if ar[0] == 'vista': k = im('_n.png', True); q = t.nodes.new('ShaderNodeNormalMap'); L(k.outputs[0], q.inputs[1]); L(q.outputs[0], b.inputs['Normal']); L(s.outputs[2], b.inputs['Metallic'])
def luces():
    for i, l in enumerate(json.load(open(A + os.environ.get('MAPA', 'muelle') + '_luces.json'))['luces']):
        d = bpy.data.lights.new(f'l{i}', l['tipo']); d.color = l['color']; d.energy = l['w']; o = bpy.data.objects.new(d.name, d); o.location = B(l['p']); sc.collection.objects.link(o)
        if l['tipo'] == 'AREA': d.shape = 'RECTANGLE'; d.size, d.size_y = l['area']
        else: d.shadow_soft_size = l['r']
        if l['tipo'] == 'SPOT': d.spot_size = math.radians(l['ang']); d.spot_blend = .6
        if l['d']: o.rotation_euler = B(l['d']).to_track_quat('-Z', 'Y').to_euler()
    s = bpy.data.lights.new('luna', 'SUN'); s.color = (.45, .62, 1); s.energy = .55; s.angle = .03; o = bpy.data.objects.new('luna', s); o.rotation_euler = B((-.45, -.75, -.55)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.13, .22, .40, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .22
def motor(n):
    sc.render.engine = 'CYCLES'; sc.cycles.samples = n; sc.cycles.use_denoising = True; sc.cycles.denoiser = 'OPENIMAGEDENOISE'; sc.cycles.max_bounces = 5; sc.cycles.diffuse_bounces = 4; sc.cycles.sample_clamp_indirect = 6; sc.cycles.caustics_reflective = sc.cycles.caustics_refractive = False; sc.render.threads_mode = 'AUTO'; sc.cycles.use_light_tree = True
CLAVE = bool(os.environ.get('CLAVE')); SUF = '_clave' if CLAVE else ''   # CLAVE=1: solo la luz directa de las lámparas principales (Ultra la resta y la pone en vivo)
materiales(); luces()
if CLAVE:
    for i, l in enumerate(json.load(open(A + os.environ.get('MAPA', 'muelle') + '_luces.json'))['luces']):
        if not l.get('clave'): bpy.data.objects.remove(bpy.data.objects[f'l{i}'])
    bpy.data.objects.remove(bpy.data.objects['luna']); sc.world.node_tree.nodes['Background'].inputs[1].default_value = 0
    for m in bpy.data.materials:
        for q in m.node_tree.nodes if m.use_nodes else ():
            if q.type == 'EMISSION': q.inputs[1].default_value = 0
for o in list(sc.objects):
    if o.name.startswith('col_'): bpy.data.objects.remove(o)
if ar[0] == 'vista':
    motor(int(ar[-1])); sc.render.resolution_x, sc.render.resolution_y = 960, 540; sc.view_settings.view_transform = 'AgX'; sc.view_settings.exposure = .9
    for k in range(1, len(ar) - 1, 3):
        c = bpy.data.cameras.new('c'); c.lens = 22; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); p, m = (B([float(q) for q in s.split(',')]) for s in ar[k + 1:k + 3]); o.location = p; o.rotation_euler = (m - p).to_track_quat('-Z', 'Y').to_euler(); sc.camera = o; sc.render.filepath = ar[k]; bpy.ops.render.render(write_still=True)

if ar[0] == 'hornea':
    zona, tam, n = ar[1], int(ar[2]), int(ar[3]); motor(n); bpy.context.view_layer.objects.active = None
    ob = [o for o in sc.objects if o.type == 'MESH' and (o.name.split('__')[0] == zona or False)]
    ba = [o for o in ob if o.data.materials[0].name not in EMI]
    for o in sc.objects: o.select_set(False)
    for o in ba: u = o.data.uv_layers.new(name='Luz'); o.data.uv_layers.active = u; o.select_set(True)
    bpy.context.view_layer.objects.active = ba[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, area_weight=0, correct_aspect=False, scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=False, margin_method='FRACTION', margin=2.2 / tam, shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')
    im = bpy.data.images.new('luz_' + zona, tam, tam, float_buffer=True, alpha=True); im.generated_color = (0, 0, 0, 0)
    for m in {o.data.materials[0] for o in ba}:
        t = m.node_tree
        if m.name in LISO: next(q for q in t.nodes if q.type == 'BSDF_PRINCIPLED').inputs['Metallic'].default_value = 0
        q = t.nodes.new('ShaderNodeTexImage'); q.image = im; t.nodes.active = q; w = t.nodes.new('ShaderNodeUVMap'); w.uv_map = 'UVMap'
        for a in t.nodes:
            if a.type == 'TEX_IMAGE' and a != q: t.links.new(w.outputs[0], a.inputs[0])
    b = sc.render.bake; b.use_pass_direct = True; b.use_pass_indirect = not CLAVE; b.use_pass_color = False; b.margin = 3; b.margin_type = 'EXTEND'; b.use_selected_to_active = False
    import time, numpy as np; t0 = time.time(); bpy.ops.object.bake(type='DIFFUSE', use_clear=False); print('HORNEADO', zona, round(time.time() - t0), 's')
    # limpiar el ruido con el compositor
    sc.use_nodes = True; t = sc.node_tree; t.nodes.clear(); i = t.nodes.new('CompositorNodeImage'); i.image = im; d = t.nodes.new('CompositorNodeDenoise'); d.use_hdr = True; v = t.nodes.new('CompositorNodeComposite'); t.links.new(i.outputs[0], d.inputs[0]); t.links.new(d.outputs[0], v.inputs[0])
    for o in list(sc.objects):
        if o.type != 'CAMERA' and o not in ob: o.hide_render = True
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; os.makedirs(A + 'luz', exist_ok=True)
    for l in sc.view_layers: l.use = False
    sc.render.resolution_x = sc.render.resolution_y = tam; sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '32'; sc.render.filepath = A + f'luz/{zona}{SUF}.exr'; im.pack()
    a0 = np.empty(tam * tam * 4, 'f'); im.pixels.foreach_get(a0); np.save(A + f'luz/{zona}{SUF}_bruto.npy', a0.reshape(tam, tam, 4)); bpy.ops.render.render(write_still=True)
    e = bpy.data.images.load(sc.render.filepath); a = np.empty(tam * tam * 4, 'f'); e.pixels.foreach_get(a); a = a.reshape(tam, tam, 4); np.save(A + f'luz/{zona}{SUF}.npy', a); print('cubierto', (a0[3::4] > 0).mean().round(2), 'media', a[..., :3][a0.reshape(tam, tam, 4)[..., 3] > 0].mean(0), 'p99', np.percentile(a[..., :3], 99.5))
    for o in list(sc.objects):
        if o not in ob: bpy.data.objects.remove(o)
        else: o.hide_render = False
    if not CLAVE: bpy.ops.wm.save_as_mainfile(filepath=A + f'luz/{zona}.blend')
