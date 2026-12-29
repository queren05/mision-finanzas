"""blender -b --python-use-system-env --python ver.py -- fichero.npz salida.png [ángulo...]"""
import bpy, sys, numpy as np, math
a = sys.argv[sys.argv.index('--') + 1:]; d = np.load(a[0]); bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new('m'); v, f = d['v'], d['f']; me.vertices.add(len(v)); me.vertices.foreach_set('co', v.ravel()); me.loops.add(len(f) * 3); me.loops.foreach_set('vertex_index', f.ravel()); me.polygons.add(len(f)); me.polygons.foreach_set('loop_start', np.arange(0, len(f) * 3, 3)); me.polygons.foreach_set('loop_total', np.full(len(f), 3)); me.update(); me.validate()
me.polygons.foreach_set('use_smooth', np.ones(len(f), bool))
def attr(n, x):
    c = me.attributes.new(n, 'FLOAT_COLOR', 'POINT'); c.data.foreach_set('color', np.concatenate([x, np.ones((len(x), 1))], 1).astype(np.float32).ravel())
attr('col', np.where(d['col'] <= .04045, d['col'] / 12.92, ((d['col'] + .055) / 1.055) ** 2.4)); attr('rm', np.stack([d['rug'], d['met'], d['rug']], 1))
o = bpy.data.objects.new('m', me); bpy.context.collection.objects.link(o)
m = bpy.data.materials.new('m'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; ca = t.nodes.new('ShaderNodeVertexColor'); ca.layer_name = 'col'; rm = t.nodes.new('ShaderNodeVertexColor'); rm.layer_name = 'rm'; se = t.nodes.new('ShaderNodeSeparateColor')
t.links.new(ca.outputs[0], b.inputs['Base Color']); t.links.new(rm.outputs[0], se.inputs[0]); t.links.new(se.outputs[0], b.inputs['Roughness']); t.links.new(se.outputs[1], b.inputs['Metallic']); me.materials.append(m)
def luz(p, e, c, s):
    l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.color = c; l.size = s; q = bpy.data.objects.new('l', l); q.location = p; bpy.context.collection.objects.link(q); from mathutils import Vector; q.rotation_euler = (Vector((0, 0, 1.1)) - Vector(p)).to_track_quat('-Z', 'Y').to_euler()
luz((-2, -2.5, 3), 160, (1, .9, .78), 1.2); luz((2.6, 1.8, 2.4), 190, (.5, .7, 1), 1); luz((2, -3, .8), 35, (.8, .9, 1), 2)
w = bpy.data.worlds.new('w'); bpy.context.scene.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.05, .06, .075, 1)
S = bpy.context.scene; S.render.engine = 'CYCLES'; S.cycles.samples = 24; S.cycles.use_denoising = True; S.view_settings.view_transform = 'AgX'; S.render.resolution_x = 620; S.render.resolution_y = 900
c = bpy.data.cameras.new('c'); c.lens = 70; co = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(co); S.camera = co
from mathutils import Vector
for i, s in enumerate(a[2:] or ['20', '200']):
    p = [float(q) for q in s.split(',')]; an = math.radians(p[0]); r = p[1] if len(p) > 1 else 4.6; z = p[2] if len(p) > 2 else 1.0
    co.location = (math.sin(an) * r, -math.cos(an) * r, z + .25); co.rotation_euler = (Vector((0, 0, z)) - co.location).to_track_quat('-Z', 'Y').to_euler()
    S.render.filepath = a[1].replace('.png', '_%d.png' % i); bpy.ops.render.render(write_still=True)
