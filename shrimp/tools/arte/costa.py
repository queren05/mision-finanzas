"""El horizonte: pueblo en las colinas, puerto, faro, mercantes y mar, en una panorámica con transparencia -> assets/mapa/costa.png
blender -b --python costa.py -- <ancho> <muestras>"""
import bpy, sys, os, math, random, numpy as np
from mathutils import Vector as V, Matrix, noise
ar = sys.argv[sys.argv.index('--') + 1:]; W = int(ar[0]); A = os.path.expanduser('~/shrimp-arte/'); DST = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/costa.png'); T = os.path.join(os.path.dirname(DST), 'tex/')
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; R = random.Random(11)
NIEBLA = (.017, .028, .050)
def mat(n, c, r=.8, e=None, f=0, niebla=520, img=None, me=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; o = t.nodes['Material Output']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = me
    if e: b.inputs['Emission Color'].default_value = (*e, 1); b.inputs['Emission Strength'].default_value = f
    if img: i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(T + img, check_existing=True); x = t.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; t.links.new(i.outputs[0], x.inputs[6]); x.inputs[7].default_value = (*c, 1); t.links.new(x.outputs[2], b.inputs['Base Color'])
    k = t.nodes.new('ShaderNodeCameraData'); q = t.nodes.new('ShaderNodeMath'); q.operation = 'DIVIDE'; q.inputs[1].default_value = -niebla; t.links.new(k.outputs['View Distance'], q.inputs[0]); ex = t.nodes.new('ShaderNodeMath'); ex.operation = 'EXPONENT'; t.links.new(q.outputs[0], ex.inputs[0]); em = t.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = (*NIEBLA, 1); mx = t.nodes.new('ShaderNodeMixShader'); t.links.new(ex.outputs[0], mx.inputs[0]); t.links.new(em.outputs[0], mx.inputs[1]); t.links.new(b.outputs[0], mx.inputs[2]); t.links.new(mx.outputs[0], o.inputs[0]); return m
M = dict(tierra=mat('tierra', (.035, .045, .03)), cal=mat('cal', (.62, .58, .50)), cal2=mat('cal2', (.50, .36, .24)), cal3=mat('cal3', (.34, .42, .48)), teja=mat('teja', (.22, .08, .05)), ventana=mat('ventana', (0, 0, 0), .5, (1, .60, .26), 5, 1100), ventana2=mat('ventana2', (0, 0, 0), .5, (.75, .88, 1), 4, 1100), oscura=mat('oscura', (.01, .012, .016), .1), foco=mat('foco', (0, 0, 0), .5, (1, .66, .32), 130, 1500), focof=mat('focof', (0, 0, 0), .5, (.8, .92, 1), 120, 1500), rojo=mat('rojo', (0, 0, 0), .5, (1, .06, .03), 70, 1500), metal=mat('metal', (.42, .20, .09), .5, img='pintura_c.jpg'), gris=mat('gris', (.30, .32, .34), .6), chapa=mat('chapa', (.3, .38, .42), .5), asf=mat('asf', (.10, .10, .105), .35), arbol=mat('arbol', (.02, .035, .018)))
CO = [mat('c%d' % i, c, .6) for i, c in enumerate(((.05, .13, .21), (.24, .04, .05), (.40, .13, .05), (.45, .40, .28), (.40, .24, .06), (.07, .15, .11)))]
B = {}
def pon(m, vs, fs): b = B.setdefault(m, ([], [])); n = len(b[0]); b[0].extend(vs); b[1].extend([[n + k for k in f] for f in fs])
def caja(m, c, s, g=0):
    ca, sa = math.cos(g), math.sin(g); vs = []
    for i in (-1, 1):
        for j in (-1, 1):
            for k in (0, 1): x, y = i * s[0] / 2, j * s[1] / 2; vs.append((c[0] + x * ca - y * sa, c[1] + x * sa + y * ca, c[2] + k * s[2]))
    pon(m, vs, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
def luz(p, c, w, r=.6): l = bpy.data.lights.new('l', 'POINT'); l.energy = w; l.color = c; l.shadow_soft_size = r; o = bpy.data.objects.new('l', l); o.location = p; S.collection.objects.link(o)
# ángulo 0 = este (+x), 90 = norte (-z de Godot = +y de Blender)
def costa_r(a): return 210 + 45 * noise.noise(V((math.cos(a) * 1.7, math.sin(a) * 1.7, 3))) + (60 if a < 0 else 0)
def alto(x, y):
    r = math.hypot(x, y); a = math.atan2(y, x); c = costa_r(a); t = max(0, (r - c) / 420); sector = 1 / (1 + math.exp(-(math.degrees(a) + 26) * .25)) / (1 + math.exp((math.degrees(a) - 172) * .2)) if a > -2 else 0
    return -2 + sector * (4 * min(1, max(0, (r - c + 25) / 25)) + 150 * t ** 1.25 * (.65 + .8 * (noise.noise(V((x * .0045, y * .0045, 1))) + .35 * noise.noise(V((x * .013, y * .013, 5))))))
NA, NR = 520, 70; vs = []; 
for j in range(NR + 1):
    r = 150 + (j / NR) ** 1.3 * 850
    for i in range(NA + 1): a = math.radians(-60 + 250 * i / NA); x, y = math.cos(a) * r, math.sin(a) * r; vs.append((x, y, alto(x, y)))
w = NA + 1; pon('tierra', vs, [(j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i) for j in range(NR) for i in range(NA)])
def casa(x, y, z, g, an, fo, h, m):
    """casa con tejado a dos aguas, huecos de verdad y luz en algunas ventanas"""
    ca, sa = math.cos(g), math.sin(g); P = lambda a, b, c: (x + a * ca - b * sa, y + a * sa + b * ca, z + c); caja(m, (x, y, z - 6), (an, fo, h + 6), g); t = fo * .30; e = .35
    pon('teja', [P(-an / 2 - e, -fo / 2 - e, h - .1), P(an / 2 + e, -fo / 2 - e, h - .1), P(an / 2 + e, 0, h + t), P(-an / 2 - e, 0, h + t), P(-an / 2 - e, fo / 2 + e, h - .1), P(an / 2 + e, fo / 2 + e, h - .1)], [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1)])
    if R.random() < .5: q = P(an * .28, fo * .1, 0); caja(m, (q[0], q[1], z + h), (.7, .7, t + 1.0), g)
    n = max(1, int(an / 2.3))
    for p in range(int(h / 2.9)):
        for i in range(n):
            for s in (-1, 1):
                u = (i - (n - 1) / 2) * an / n; q = P(u, s * (fo / 2 + .02), .9 + p * 2.9); f = R.random(); caja('ventana' if f < .30 else 'ventana2' if f < .34 else 'oscura', q, (1.0, .12, 1.35), g)
nc = 0
for _ in range(9000):
    a = math.radians(R.uniform(-28, 168)); r = costa_r(a) + 8 + 330 * R.random() ** 1.7; x, y = math.cos(a) * r, math.sin(a) * r; z = alto(x, y); d = noise.noise(V((x * .008, y * .008, 9))) + .5 - (r - costa_r(a)) / 420
    if z < 1.2 or R.random() > d * 1.5: continue
    k = R.random(); casa(x, y, z, math.pi / 2 + a + R.uniform(-.25, .25), R.uniform(7, 14), R.uniform(7, 10), R.choice([3.2, 6.0, 6.0, 9.0, 11.8]), 'cal' if k < .68 else 'cal2' if k < .85 else 'cal3'); nc += 1
    if nc > 1500: break
for _ in range(230):   # farolas
    a = math.radians(R.uniform(-28, 168)); r = costa_r(a) + (4 if R.random() < .5 else R.uniform(5, 260)); x, y = math.cos(a) * r, math.sin(a) * r; z = alto(x, y) + 6.5
    if z < 5: continue
    caja('gris', (x, y, z - 7), (.16, .16, 7)); caja('foco', (x, y, z), (.7, .7, .3)); (_ % 2 == 0) and luz((x, y, z - .6), (1, .62, .28), 2600)
for _ in range(2600):   # arbolado
    a = math.radians(R.uniform(-30, 170)); r = costa_r(a) + R.uniform(20, 600); x, y = math.cos(a) * r, math.sin(a) * r; z = alto(x, y)
    if z < 3: continue
    s = R.uniform(2.5, 5); n = 7; pon('arbol', [(x + math.cos(i * 6.283 / n) * s * q, y + math.sin(i * 6.283 / n) * s * q, z + h * s) for q, h in ((.3, 0), (1, .7), (.8, 1.5), (.25, 2.0)) for i in range(n)], [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(3) for i in range(n)])
# iglesia, chimeneas de la conservera y faro
ia = math.radians(24); ir = costa_r(ia) + 95; ix, iy = math.cos(ia) * ir, math.sin(ia) * ir; iz = alto(ix, iy); casa(ix, iy, iz, ia, 13, 26, 13, 'cal'); caja('cal', (ix - 9, iy - 6, iz - 5), (6.5, 6.5, 32), ia); pon('teja', [(ix - 9 + s * 3.8, iy - 6 + t * 3.8, iz + 27) for s in (-1, 1) for t in (-1, 1)] + [(ix - 9, iy - 6, iz + 36)], [(0, 1, 4), (1, 3, 4), (3, 2, 4), (2, 0, 4)]); luz((ix - 16, iy - 14, iz + 8), (1, .72, .4), 26000)
def torno(m, c, pr, n=20): pon(m, [(c[0] + math.cos(6.2832 * i / n) * r, c[1] + math.sin(6.2832 * i / n) * r, c[2] + h) for r, h in pr for i in range(n)], [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(pr) - 1) for i in range(n)])
for q, h in ((62, 46), (66, 40), (118, 52)):
    a = math.radians(q); r = costa_r(a) + 22; x, y = math.cos(a) * r, math.sin(a) * r; torno('cal2', (x, y, 0), [(2.6, 0), (1.7, h), (2.0, h), (2.0, h + 1)]); [caja('rojo', (x - 1.8 * math.cos(a), y - 1.8 * math.sin(a), k), (.6, .6, .6)) for k in (h, h * .6)]; caja('chapa', (x + 14, y - 14, -1), (34, 20, 12), a); [caja('ventana2', (x + 14 - 10.5 * math.cos(a) + (i - 3) * 4 * -math.sin(a), y - 14 - 10.5 * math.sin(a) + (i - 3) * 4 * math.cos(a), 7), (.3, 2.6, 1.6), a) for i in range(7)]
fx, fy = 330, -205; torno('tierra', (fx, fy, -2), [(60, 0), (46, 5), (30, 9), (0, 11)]); torno('cal', (fx, fy, 7), [(4.2, 0), (2.7, 27), (3.8, 27.2), (3.8, 28.2), (2.0, 28.3), (2.0, 32), (2.6, 32.2), (0, 35)]); torno('foco', (fx, fy, 35.4), [(1.7, 0), (1.7, 3)]); luz((fx, fy, 37), (1, .85, .6), 90000, 2)
for i in range(40): caja('gris', (330 - i * 5.5, -150 - i * 1.4 + R.uniform(-1, 1), -2.5), (6, 7, 4 + R.uniform(0, 1.2)), R.uniform(0, 3))     # espigón
# explanada del puerto: suelo, pilas de contenedores, naves y torres
caja('asf', (125, 45, -3), (180, 95, 3)); caja('asf', (-120, 45, -3), (185, 95, 3))
for s in (-1, 1):
    for i in range(9):
        for j in range(4):
            if (s > 0 and i == 0) or R.random() < .14: continue
            for k in range(R.randint(2, 5)):
                for q in range(2): x, y = s * (52 + i * 17 + q * 0), 2 + j * 18 + q * 2.6; caja(CO[R.randint(0, 5)].name, (x, y, k * 2.6), (12.19, 2.44, 2.58)); [caja('oscura', (x + u * .61 - 5.8, y - 1.23, k * 2.6 + .2), (.12, .05, 2.2)) for u in range(20)] if s > 0 or i < 3 else None
    for i in range(6):
        x, y = s * (46 + i * 30), 12 + (i % 2) * 34; caja('gris', (x, y, 0), (.4, .4, 24)); [caja('foco' if i % 3 else 'focof', (x + u, y - .3, 23.5 + v), (.8, .4, .6)) for u in (-1.5, 0, 1.5) for v in (0, 1)]; luz((x, y - 1.2, 23), (1, .68, .36) if i % 3 else (.75, .88, 1), 15000, 1)
# grúas pórtico como la del muelle
with bpy.data.libraries.load(A + 'muelle.blend') as (a, b): b.objects = [n for n in a.objects if n.startswith('G__')]
GM = {'pintura': 'metal', 'oxido': 'gris', 'panel': 'gris', 'luz_fria': 'focof', 'led_rojo': 'rojo', 'ventana': 'ventana', 'goma': 'oscura', 'plastico': 'cal', 'cristal': 'oscura'}
for k, (x, y, g) in enumerate(((62, 0, 0), (100, 0, 0), (150, 0, 0), (205, 2, 0), (-64, 0, 0), (-112, 0, 0), (-160, 0, 0))):
    for o in b.objects:
        if k == 0: o.data.materials.clear(); o.data.materials.append(M.get(GM.get(o.name.split('__')[1], 'gris')))
        q = bpy.data.objects.new('g', o.data); q.location = (x, y, -.2); S.collection.objects.link(q)
    luz((x, y - 8, 12), (.75, .88, 1), 6000, 1)
# mercantes fondeados
def barco(x, y, g, L):
    ca, sa = math.cos(g), math.sin(g); P = lambda a, b, c: (x + a * ca - b * sa, y + a * sa + b * ca, c); n = 16; an = [(-1 + 2 * i / n, L * .075 * (1 - max(0, (abs(-1 + 2 * i / n) - .6) / .4) ** 2 * .95)) for i in range(n + 1)]
    v = [P(u * L / 2, s * w * q, h + 2.5 * max(0, u) ** 4 * (h > 0)) for h, q in ((-2.5, .8), (7, 1)) for s in (-1, 1) for u, w in an]; m = n + 1; pon('oscura', v, [(i, i + 1, 2 * m + i + 1, 2 * m + i) for i in range(n)] + [(m + i, m + i + 1, 3 * m + i + 1, 3 * m + i) for i in range(n)]); pon(CO[1].name, v[2 * m:], [(i, i + 1, m + i + 1, m + i) for i in range(n)]); q = P(-L * .36, 0, 0); caja('cal', (q[0], q[1], 7), (L * .1, L * .13, 15), g)
    for k in range(4): [caja('ventana', P(-L * .36 + i * 2 - 4, s * (L * .065 + .1), 10 + k * 3), (1, .2, 1), g) for i in range(5) for s in (-1, 1)]
    for i in range(7): [caja(CO[R.randint(0, 5)].name, P(-L * .22 + i * L * .095, 0, 7 + k * 2.6), (L * .088, L * .13, 2.55), g) for k in range(R.randint(1, 4))]
    for a, h in ((-.36, 27), (.44, 20), (0, 19)): q = P(L * a, 0, h); caja('gris', (q[0], q[1], 7), (.3, .3, h - 7)); caja('foco', q, (1, 1, 1)); luz((q[0], q[1], h - 1.5), (1, .8, .55), 6000)
barco(190, -260, .5, 130); barco(-150, -330, 2.9, 160); barco(20, -520, .15, 180); barco(400, -420, 1.0, 140)
for x, y in ((90, -120), (150, -170), (-90, -150), (60, -210)): torno('rojo' if x > 100 else 'foco', (x, y, 1.2), [(0, 0), (.4, .1), (.4, .7), (0, .8)], 8)   # boyas
for n, (v, f) in B.items(): me = bpy.data.meshes.new(n); me.from_pydata(v, [], f); me.materials.append(bpy.data.materials[n]); o = bpy.data.objects.new(n, me); S.collection.objects.link(o)
# mar
me = bpy.data.meshes.new('mar'); me.from_pydata([(-3000, -3000, -2), (3000, -3000, -2), (3000, 3000, -2), (-3000, 3000, -2)], [], [(0, 1, 2, 3)]); m = mat('mar', (.004, .008, .012), .16, niebla=900); me.materials.append(m); t = m.node_tree; n1 = t.nodes.new('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value = .55; n1.inputs['Detail'].default_value = 4; ge = t.nodes.new('ShaderNodeNewGeometry'); mp = t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (.5, 1, 1); t.links.new(ge.outputs['Position'], mp.inputs[0]); t.links.new(mp.outputs[0], n1.inputs[0]); bu = t.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = .35; bu.inputs['Distance'].default_value = .5; t.links.new(n1.outputs[0], bu.inputs['Height']); t.links.new(bu.outputs[0], t.nodes['Principled BSDF'].inputs['Normal']); S.collection.objects.link(bpy.data.objects.new('mar', me))
w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.035, .055, .10, 1); s = bpy.data.lights.new('luna', 'SUN'); s.color = (.5, .66, 1); s.energy = .22; o = bpy.data.objects.new('luna', s); o.rotation_euler = V((-.5, .4, -.7)).to_track_quat('-Z', 'Y').to_euler(); S.collection.objects.link(o)
c = bpy.data.cameras.new('c'); c.type = 'PANO'; c.panorama_type = 'EQUIRECTANGULAR'; c.latitude_min = math.radians(-6); c.latitude_max = math.radians(18); c.clip_end = 5000; o = bpy.data.objects.new('c', c); o.location = (0, 0, 5); o.rotation_euler = (math.pi / 2, 0, 0); S.collection.objects.link(o); S.camera = o
S.render.engine = 'CYCLES'; S.cycles.samples = int(ar[1]); S.cycles.use_denoising = True; S.cycles.max_bounces = 3; S.cycles.use_light_tree = True; S.cycles.sample_clamp_indirect = 3; S.render.film_transparent = True; S.view_settings.view_transform = 'Standard'; S.view_settings.exposure = .5; S.render.resolution_x = W; S.render.resolution_y = int(W * 24 / 360); S.render.image_settings.color_mode = 'RGBA'; S.render.filepath = DST; print('casas', nc); bpy.ops.render.render(write_still=True)
