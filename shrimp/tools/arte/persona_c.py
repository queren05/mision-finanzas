"""Infectados, paso 3 de 3: materiales, esqueleto del juego y .glb. blender -b --python persona_c.py -- <tipo>"""
import bpy, sys, os, json, numpy as np
from mathutils import Vector
tipo = sys.argv[-1]; O = os.path.expanduser('~/shrimp-arte/persona/'); bpy.ops.wm.open_mainfile(filepath=O + tipo + '.blend'); o = bpy.data.objects[tipo]; me = o.data; S = bpy.context.scene
J = {'Hips': (0, .02, .98), 'Spine': (0, .02, 1.08), 'Spine1': (0, .03, 1.20), 'Spine2': (0, .04, 1.33), 'Neck': (0, .03, 1.50), 'Head': (0, .01, 1.57), 'HeadTop_End': (0, 0, 1.82), 'Shoulder': (.05, .03, 1.45), 'Arm': (.19, .04, 1.44), 'ForeArm': (.388, .05, 1.242), 'Hand': (.565, .02, 1.065), 'HandMiddle1': (.625, .0, 1.0), 'HandMiddle2': (.665, -.01, .955), 'UpLeg': (.095, .02, .94), 'Leg': (.118, .005, .52), 'Foot': (.128, .045, .10), 'ToeBase': (.133, -.09, .03), 'Toe_End': (.137, -.17, .03)}
def imagen(s, c): i = bpy.data.images.load(O + tipo + s); i.name = tipo + s[:-4]; i.colorspace_settings.name = 'sRGB' if c else 'Non-Color'; return i
ic, in_, io = imagen('_c.png', 1), imagen('_n.png', 0), imagen('_orm.png', 0); viejos = [m.name[3:] for m in me.materials]; mi = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', mi)
def material(n, corta):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; tx = lambda i: (lambda q: (setattr(q, 'image', i), q)[1])(t.nodes.new('ShaderNodeTexImage')); q = tx(ic); t.links.new(q.outputs[0], b.inputs['Base Color'])
    if corta: g = t.nodes.new('ShaderNodeMath'); g.operation = 'GREATER_THAN'; g.inputs[1].default_value = .5; t.links.new(q.outputs[1], g.inputs[0]); t.links.new(g.outputs[0], b.inputs['Alpha'])
    else: m.use_backface_culling = True
    q = tx(io); s = t.nodes.new('ShaderNodeSeparateColor'); t.links.new(q.outputs[0], s.inputs[0]); t.links.new(s.outputs[1], b.inputs['Roughness']); t.links.new(s.outputs[2], b.inputs['Metallic']); nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(tx(in_).outputs[0], nm.inputs[1]); t.links.new(nm.outputs[0], b.inputs['Normal']); return m
me.materials.clear(); me.materials.append(material(tipo + '_piel', False)); me.materials.append(material(tipo + '_tela', True)); cor = np.array([v in ('tela', 'pelo') for v in viejos]); me.polygons.foreach_set('material_index', cor[mi].astype(np.int32))
me.uv_layers.remove(me.uv_layers['orig'])
ar = bpy.data.armatures.new('Esqueleto'); ao = bpy.data.objects.new('Esqueleto', ar); S.collection.objects.link(ao); bpy.ops.object.select_all(action='DESELECT'); ao.select_set(True); bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode='EDIT')
def hueso(n, a, b, p): e = ar.edit_bones.new('mixamorig' + n); e.head = a; e.tail = b; e.parent = ar.edit_bones['mixamorig' + p] if p else None
for n, h, p in (('Hips', 'Spine', None), ('Spine', 'Spine1', 'Hips'), ('Spine1', 'Spine2', 'Spine'), ('Spine2', 'Neck', 'Spine1'), ('Neck', 'Head', 'Spine2'), ('Head', 'HeadTop_End', 'Neck')): hueso(n, J[n], J[h], p)
for s, L in ((1, 'Left'), (-1, 'Right')):
    q = lambda n: Vector((J[n][0] * s, J[n][1], J[n][2]))
    for n, h, p in (('Shoulder', 'Arm', 'Spine2'), ('Arm', 'ForeArm', L + 'Shoulder'), ('ForeArm', 'Hand', L + 'Arm'), ('Hand', 'HandMiddle1', L + 'ForeArm'), ('HandMiddle1', 'HandMiddle2', L + 'Hand'), ('UpLeg', 'Leg', 'Hips'), ('Leg', 'Foot', L + 'UpLeg'), ('Foot', 'ToeBase', L + 'Leg'), ('ToeBase', 'Toe_End', L + 'Foot')): hueso(L + n, q(n), q(h), p)
HX = json.load(open(O + tipo + '_huesos.json')); us = {g.name for g in o.vertex_groups}
fal = dict(HX)
while fal:
    for n in list(fal):
        a, b, p = fal[n]
        if 'mixamorig' + p in ar.edit_bones: 
            if 'Dedo' not in n and 'Pulgar' not in n or n in us: hueso(n, a, b, p)
            del fal[n]
        elif p not in fal: print('SIN PADRE', n, p); del fal[n]
bpy.ops.object.mode_set(mode='OBJECT')
for g in o.vertex_groups: g.name = 'mixamorig' + g.name
hay = {b.name for b in ar.bones}; print('GRUPOS SIN HUESO', [g.name for g in o.vertex_groups if g.name not in hay])
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4); bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
sin = sum(1 for v in me.vertices if not v.groups); print('VERTICES SIN HUESO', sin)
o.parent = ao; m = o.modifiers.new('a', 'ARMATURE'); m.object = ao
ao.animation_data_create(); ao.animation_data.action = bpy.data.actions.new('Orig')
for f in (0, 24): pb = ao.pose.bones['mixamorigHips']; pb.rotation_mode = 'QUATERNION'; pb.keyframe_insert('rotation_quaternion', frame=f)
ao.select_set(True); d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/infectados/' + tipo + '.glb')
bpy.ops.export_scene.gltf(filepath=d, export_format='GLB', use_selection=True, export_image_format='AUTO', export_animations=True); print('EXPORTADO', tipo, os.path.getsize(d) // 1024, 'KB', len(me.polygons))
