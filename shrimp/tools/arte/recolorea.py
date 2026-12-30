"""Pasa los colores nuevos de una zona a su archivo ya horneado, sin repetir la luz (misma geometría): MAPA=prision blender -b --python recolorea.py -- Cg"""
import bpy, os, sys, numpy as np
A = os.path.expanduser('~/shrimp-arte/'); z = sys.argv[-1]; bpy.ops.wm.open_mainfile(filepath=A + f'luz/{z}.blend')
with bpy.data.libraries.load(A + os.environ['MAPA'] + '.blend') as (a, b): b.objects = [n for n in a.objects if n.startswith(z + '__')]
for n in b.objects:
    o = next((q for q in bpy.context.scene.objects if q.name.split('.')[0] == n.name.split('.')[0]), None)
    if o is None or len(o.data.loops) != len(n.data.loops) or len(o.data.vertices) != len(n.data.vertices): print('NO CASA', n.name); continue
    c = np.empty(len(n.data.loops) * 4, 'f'); n.data.color_attributes['Col'].data.foreach_get('color_srgb', c); p = np.empty(len(n.data.vertices) * 3, 'f'); q = p.copy(); n.data.vertices.foreach_get('co', p); o.data.vertices.foreach_get('co', q); print(n.name, 'movido', round(float(np.abs(p - q).max()), 4)) if np.abs(p - q).max() > .001 else None
    o.data.color_attributes['Col'].data.foreach_set('color_srgb', c)
for n in list(b.objects): bpy.data.objects.remove(n)
bpy.ops.wm.save_as_mainfile(filepath=A + f'luz/{z}.blend')
