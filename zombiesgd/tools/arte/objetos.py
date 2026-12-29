"""blender -b --python objetos.py : la caja misteriosa y la Forja (modelo, texturas horneadas y GLB en assets/models/props)"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np; from piezas import *
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/maps/lonja/textures/'); DST = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/models/props/'); FU = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/fonts/BlackOpsOne.ttf')
EMI = {'brasa': ((1, .28, .05), 1.5), 'magia': ((.50, .18, 1), 1.3), 'oro_luz': ((1, .70, .26), 1.4), 'azul_luz': ((.30, .70, 1), 1.5)}
TT = {'oro': ('oxido', (.9, .62, .22), 1, .35), 'hierro': ('oxido', (.36, .36, .40), .85, .5), 'cobre': ('oxido', (.85, .42, .25), .9, .4), 'roja': ('pintura', (.62, .13, .10), .0, .5), 'mad': ('tablas', (1.0, .72, .5), 0, .75), 'mad2': ('madera', (.75, .5, .32), 0, .8), 'cuero': ('goma', (3.0, 1.6, .9), 0, .6), 'negro': ('goma', (1, 1, 1), 0, .7), 'esfera': ('plastico', (.9, .88, .8), 0, .4), 'ladr': ('ladrillo', (.8, .7, .65), 0, .9)}
def cosa(O, nombre): return [o for o in O.objetos().values()]
def caja_mis():
    O = Obra(); W, D, H = .85, .36, .56; O.zona = 'cuerpo'
    for k in range(4):   # tablones
        y = .05 + k * .125
        for s in (-1, 1): O.caja((0, y, s * (D - .02)), (2 * W - .06, .118, .045), 'mad', (1, 1, 1), bisel=.008)
        for s in (-1, 1): O.caja((s * (W - .02), y, 0), (.045, .118, 2 * D - .06), 'mad', (1, 1, 1), bisel=.008)
    O.caja((0, .02, 0), (2 * W - .06, .04, 2 * D - .06), 'mad2'); O.caja((0, .47, 0), (2 * W - .12, .02, 2 * D - .12), 'azul_luz')
    for sx in (-1, 1):
        for sz in (-1, 1): O.caja((sx * (W - .01), 0, sz * (D - .01)), (.11, H, .11), 'mad2', bisel=.012); [O.caja((sx * (W - .008), y, sz * (D - .008)), (.135, .075, .135), 'oro', bisel=.012) for y in (0, H - .09)]
    for x in (-.32, .32):
        O.caja((x, .01, D + .008), (.075, H - .02, .02), 'oro', bisel=.006); [O.torno((x, y, D + .02), [(0, .012), (.014, .008), (.018, 0)], 'oro', (1, 1, 1), 8, Matrix.Rotation(math.pi / 2, 4, 'X')) for y in (.07, .2, .36, .5)]
    for y in (.0, H - .05): O.caja((0, y, D + .004), (2 * W - .2, .045, .018), 'oro', bisel=.005); O.caja((0, y, -D - .004), (2 * W - .2, .045, .018), 'oro', bisel=.005)
    for x in (-.59, 0, .59): O.texto('?', (x, .29, D + .012), .23, 'oro_luz', (1, 1, 1), 0, .022, FU)
    for s in (-1, 1):   # asas de cuerda y cangrejo de latón
        O.tubo([(s * (W + .012), .36, -.13), (s * (W + .06), .30, -.09), (s * (W + .075), .26, 0), (s * (W + .06), .30, .09), (s * (W + .012), .36, .13)], .018, 'cuero', (1, 1, 1), 7)
    O.zona = 'tapa'; n = 9; R = D + .015   # tapa abombada; el eje de giro está en (0, .56, -.36)
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n; am = (a0 + a1) / 2; O.caja((0, H + .02 + math.sin(am) * R * .62 - .02, math.cos(am) * R), (2 * W - .02, .035, R * math.pi / n * .92), 'mad', (1, 1, 1), (math.degrees(math.atan2(math.cos(am) , math.sin(am) * .62)) if 1 else 0, 0, 0), .006)
    def arco(x, w, mat, r): O.caras([(x + s * w / 2, H + .02 + math.sin(math.pi * i / 14) * (r * .62 + e), math.cos(math.pi * i / 14) * (r + e)) for e in (0, .025) for i in range(15) for s in (-1, 1)], [f for i in range(14) for f in ((30 + 2 * i, 30 + 2 * i + 1, 30 + 2 * i + 3, 30 + 2 * i + 2), (2 * i, 2 * i + 2, 32 + 2 * i, 30 + 2 * i), (2 * i + 1, 31 + 2 * i, 33 + 2 * i, 2 * i + 3))], mat)
    for x in (-W + .04, -.32, .32, W - .04): arco(x, .085, 'oro', R + .012)
    for s in (-1, 1): O.caras([(s * (W - .03), H + .01, 0)] + [(s * (W - .03), H + .02 + math.sin(math.pi * i / 14) * R * .6, math.cos(math.pi * i / 14) * R * .98) for i in range(15)], [((0, i + 2, i + 1) if s > 0 else (0, i + 1, i + 2)) for i in range(14)], 'mad2')
    O.caja((0, H, D + .02), (2 * W - .04, .05, .03), 'oro', bisel=.006); O.caja((0, H - .09, D + .03), (.17, .17, .04), 'oro', bisel=.015); O.torno((0, H - .005, D + .05), [(0, .01), (.022, .01), (.024, 0)], 'negro', (1, 1, 1), 10, Matrix.Rotation(math.pi / 2, 4, 'X'))
    return O
def forja():
    O = Obra(); O.zona = 'forja'
    O.caja((0, 0, 0), (1.5, .14, 1.04), 'hierro', bisel=.03); O.caja((0, .14, -.05), (1.34, .62, .84), 'ladr', mundo=True); O.caja((0, .76, -.05), (1.46, .09, .96), 'hierro', bisel=.02)
    # boca del horno
    O.caja((0, .20, .36), (.86, .50, .04), 'negro'); O.caja((0, .22, .375), (.72, .42, .02), 'brasa'); [O.caja((x, .2, .41), (.028, .48, .028), 'hierro', bisel=.005) for x in (-.27, -.135, 0, .135, .27)]
    for s in (-1, 1): O.caja((s * .43, .16, .39), (.08, .60, .09), 'hierro', bisel=.012)
    O.caja((0, .68, .39), (.94, .07, .09), 'hierro', bisel=.012)
    # cuerpo de la prensa
    O.caja((0, .85, -.14), (1.16, .82, .62), 'roja', bisel=.05); O.caja((0, 1.0, .19), (.98, .36, .05), 'negro', bisel=.01); O.caja((0, 1.03, .20), (.90, .30, .035), 'magia')
    for y in (.96, 1.36): O.caja((0, y, .22), (1.08, .055, .06), 'oro', bisel=.012)
    for s in (-1, 1): O.caja((s * .52, .96, .22), (.055, .45, .06), 'oro', bisel=.012)
    O.texto('LA FORJA', (0, 1.52, .185), .15, 'magia', (1, 1, 1), 0, .03, FU)
    for sx in (-1, 1):
        for y in (.92, 1.6): O.torno((sx * .53, y, .17), [(0, .02), (.018, .015), (.024, 0)], 'oro', (1, 1, 1), 8, Matrix.Rotation(math.pi / 2, 4, 'X'))
        # columnas de cobre con anillos
        O.torno((sx * .66, .85, .12), [(.055, 0), (.075, .02), (.075, .06), (.045, .09), (.045, .74), (.075, .77), (.075, .81), (.04, .84)], 'cobre', (1, 1, 1), 14)
        O.tubo([(sx * .66, 1.68, .12), (sx * .66, 1.86, .1), (sx * .5, 1.98, 0), (sx * .28, 1.96, -.1)], .034, 'cobre', (1, 1, 1), 9)
        # pinzas de cangrejo coronando
        p = [(sx * .42, 1.72, .02), (sx * .60, 1.95, .1), (sx * .56, 2.16, .16)]; O.tubo(p, [.05, .065, .08], 'roja', (1, 1, 1), 9); O.tubo([(sx * .56, 2.14, .16), (sx * .70, 2.30, .17), (sx * .62, 2.50, .17), (sx * .48, 2.55, .17)], [.085, .085, .05, .008], 'roja', (1, 1, 1), 9); O.tubo([(sx * .53, 2.17, .16), (sx * .46, 2.32, .17), (sx * .46, 2.46, .17)], [.055, .045, .008], 'roja', (1, 1, 1), 9)
    # caldera y chimenea
    O.torno((0, 1.67, -.12), [(.40, 0), (.42, .03), (.36, .08), (.34, .22), (.24, .33), (.12, .37), (.12, .85), (.16, .86), (.16, .92), (.1, .92)], 'cobre', (1, 1, 1), 22); O.torno((0, 1.80, .235), [(.105, -.02), (.11, .02), (.085, .03), (.085, .022), (0, .022)], 'oro', (1, 1, 1), 18, Matrix.Rotation(math.pi / 2, 4, 'X')); O.torno((0, 1.80, .262), [(.083, 0), (0, .001)], 'esfera', (1, 1, 1), 16, Matrix.Rotation(math.pi / 2, 4, 'X')); O.caja((.018, 1.80, .27), (.008, .07, .006), 'roja', (1, 1, 1), (0, 0, -40))
    # engranajes y volante
    def rueda(c, r, n, g, mat): 
        M = Matrix.Translation(V(c)) @ Matrix.Rotation(math.pi / 2, 4, 'Z'); O.torno(c, [(r * .22, -g), (r * .22, g), (r * .3, g), (r * .3, g * .5), (r * .78, g * .5), (r * .78, g), (r, g), (r, -g)], mat, (1, 1, 1), 24, Matrix.Rotation(math.pi / 2, 4, 'Z'))
        for i in range(n): a = 2 * math.pi * i / n; O.caja((c[0], c[1] + math.sin(a) * r * 1.04 - .02, c[2] + math.cos(a) * r * 1.04), (g * 1.9, .04, .05), mat, (1, 1, 1), (-math.degrees(a), 0, 0), .004)
    rueda((-.64, 1.22, -.18), .24, 16, .035, 'hierro'); rueda((-.63, 1.52, .0), .13, 10, .03, 'oro'); rueda((.64, 1.18, -.2), .27, 0, .03, 'roja'); O.tubo([(.64, 1.18, -.2), (.76, 1.18, -.2)], .03, 'oro', (1, 1, 1), 8)
    O.torno((.60, .85, .36), [(.10, 0), (.10, .05), (.05, .07), (.05, .12), (.12, .14), (.14, .20), (0, .21)], 'hierro', (1, 1, 1), 14)
    return O
def hornea(O, nombre, tam, partes):
    O.objetos(); ob = [o for o in bpy.context.scene.objects if o.type == 'MESH']; bpy.ops.object.select_all(action='DESELECT')
    for m in bpy.data.materials:
        m.use_nodes = True; t = m.node_tree; t.nodes.clear(); L = t.links.new; out = t.nodes.new('ShaderNodeOutputMaterial'); b = t.nodes.new('ShaderNodeBsdfPrincipled'); L(b.outputs[0], out.inputs[0])
        if m.name in EMI: b.inputs['Base Color'].default_value = (*EMI[m.name][0], 1); continue
        f, c, me, ro = TT[m.name]; uv = t.nodes.new('ShaderNodeUVMap'); uv.uv_map = 'UVMap'
        def im(s, nc): i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(T + f + s, check_existing=True); i.image.colorspace_settings.name = 'Non-Color' if nc else 'sRGB'; mp = t.nodes.new('ShaderNodeMapping'); k = 2.2; mp.inputs['Scale'].default_value = (k, k, k); L(uv.outputs[0], mp.inputs[0]); L(mp.outputs[0], i.inputs[0]); return i
        x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; x.inputs[7].default_value = (*c, 1); L(im('_c.jpg', False).outputs[0], x.inputs[6])
        # óxido y suciedad en los rincones, canto gastado: con la curvatura (Bevel no hace falta)
        L(x.outputs[2], b.inputs['Base Color']); n = t.nodes.new('ShaderNodeNormalMap'); L(im('_n.png', True).outputs[0], n.inputs[1]); L(n.outputs[0], b.inputs['Normal']); s = t.nodes.new('ShaderNodeSeparateColor'); L(im('_orm.jpg', True).outputs[0], s.inputs[0]); mr = t.nodes.new('ShaderNodeMath'); mr.operation = 'MULTIPLY'; mr.inputs[1].default_value = ro * 1.5; L(s.outputs[1], mr.inputs[0]); L(mr.outputs[0], b.inputs['Roughness']); b['me'] = me
    ho = [o for o in ob if o.data.materials[0].name not in EMI]
    for o in ho: o.data.uv_layers.new(name='A'); o.data.uv_layers.active = o.data.uv_layers['A']; o.select_set(True)
    bpy.context.view_layer.objects.active = ho[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=False, margin_method='FRACTION', margin=2.5 / tam); bpy.ops.object.mode_set(mode='OBJECT')
    for o in ho: o.data.uv_layers['A'].active_render = False
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.render.bake.margin = 6; sc.render.bake.use_pass_direct = sc.render.bake.use_pass_indirect = False; sc.render.bake.use_pass_color = True; w = bpy.data.worlds.new('w'); sc.world = w; w.light_settings.distance = .35
    for o in ho:
        if hasattr(o.data.uv_layers['A'], 'active_render'): o.data.uv_layers['UVMap'].active_render = True
    def pasa(tipo, n, met=False):
        i = bpy.data.images.new(tipo + str(met), tam, tam, float_buffer=True); sc.cycles.samples = n
        for m in {o.data.materials[0] for o in ho}:
            q = m.node_tree.nodes.new('ShaderNodeTexImage'); q.image = i; m.node_tree.nodes.active = q
        bpy.ops.object.bake(type=tipo); a = np.empty(tam * tam * 4, 'f'); i.pixels.foreach_get(a); return a.reshape(tam, tam, 4)[..., :3]
    c = pasa('DIFFUSE', 1); r = pasa('ROUGHNESS', 1)[..., 0]; nn = pasa('NORMAL', 1); ao = pasa('AO', 64)[..., 0]
    for m in {o.data.materials[0] for o in ho}:   # el metal se hornea como emisión
        t = m.node_tree; e = t.nodes.new('ShaderNodeEmission'); k = TT[m.name][2]; e.inputs[0].default_value = (k, k, k, 1); t.links.new(e.outputs[0], next(q for q in t.nodes if q.type == 'OUTPUT_MATERIAL').inputs[0])
    me = pasa('EMIT', 1)[..., 0]; s = lambda x: np.where(x < .0031308, x * 12.92, 1.055 * np.clip(x, 1e-6, None) ** (1 / 2.4) - .055)
    def guarda(n, a): im = bpy.data.images.new(nombre + n, tam, tam); im.colorspace_settings.name = 'Non-Color' if n != '_c' else 'sRGB'; q = np.ones((tam, tam, 4), 'f'); q[..., :3] = a; im.pixels.foreach_set(q.ravel()); im.filepath_raw = f'/tmp/claude-1000/{nombre}{n}.png'; im.file_format = 'PNG'; im.save(); im.pack(); return im
    A3 = np.clip(ao, 0, 1)[..., None]; ic = guarda('_c', s(np.clip(c * 1.25 * (.35 + .65 * A3), 0, 1))); io = guarda('_orm', np.dstack([ao, np.clip(r, .12, 1), me])); ino = guarda('_n', nn)
    mt = bpy.data.materials.new(nombre); mt.use_nodes = True; t = mt.node_tree; b = t.nodes['Principled BSDF']; L = t.links.new; q = [t.nodes.new('ShaderNodeTexImage') for _ in range(3)]; q[0].image, q[1].image, q[2].image = ic, io, ino; L(q[0].outputs[0], b.inputs['Base Color']); z = t.nodes.new('ShaderNodeSeparateColor'); L(q[1].outputs[0], z.inputs[0]); L(z.outputs[1], b.inputs['Roughness']); L(z.outputs[2], b.inputs['Metallic']); n = t.nodes.new('ShaderNodeNormalMap'); L(q[2].outputs[0], n.inputs[1]); L(n.outputs[0], b.inputs['Normal'])
    for o in ho: o.data.materials[0] = mt; o.data.uv_layers.remove(o.data.uv_layers['UVMap'])
    for k, (co, fz) in EMI.items():
        m = bpy.data.materials.get(k)
        if m: b = next(q for q in m.node_tree.nodes if q.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (0, 0, 0, 1); b.inputs['Emission Color'].default_value = (*co, 1); b.inputs['Emission Strength'].default_value = fz
    for o in ob:
        if o not in ho: o.data.uv_layers[0].name = 'A'
    gr = {p: [o for o in ob if o.name.startswith(p + '__')] for p in partes}; ac = {p: next(o for o in gr[p] if o in ho) for p in partes}
    for p in partes:
        g = gr[p]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in g]; bpy.context.view_layer.objects.active = ac[p]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = p; o.data.color_attributes.remove(o.data.color_attributes[0]); print(nombre, p, 'triángulos', sum(len(f.vertices) - 2 for f in o.data.polygons))
        if p == 'tapa': sc.cursor.location = (0, .36, .56); bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.export_scene.gltf(filepath=DST + nombre + '.glb', export_format='GLB', export_image_format='JPEG', export_jpeg_quality=92, export_yup=True, export_animations=False)
for f, n, t, p in ((caja_mis, 'caja_misteriosa', 1024, ('cuerpo', 'tapa')), (forja, 'forja', 1024, ('forja',))): bpy.ops.wm.read_factory_settings(use_empty=True); hornea(f(), n, t, p)
