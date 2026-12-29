"""Objetos sueltos (los iluminan las luces en vivo): soporte de arma y reja corredera"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, math; from piezas import *; import utileria as U; from utileria import *
bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); U.usa(O); O.zona = 'M'; V1, V2 = H('#5b6b45'), H('#49573a'); ON = U.FU + 'BlackOpsOne.ttf'; OX = H('#6f706c')
R = O.rng
# ---- soporte de pared: tablas viejas, fleje y dos ganchos. El centro es el origen; la pared queda en z=0
for i in range(4): O.caja((R.uniform(-.012, .012), -.265 + i * .135, .022), (1.16 + R.uniform(-.03, .03), .126, .028), 'madera', tuple(k * .62 for k in MAD), bisel=.004)
for x in (-.42, .42): O.caja((x, -.29, .046), (.055, .58, .018), 'oxido', OX, bisel=.004); [O.torno((x, y, .056), [(0, .008), (.010, .005), (.012, 0)], 'oxido', (.7, .7, .7), 8, Matrix.Rotation(math.pi / 2, 4, 'X')) for y in (-.22, .22)]
for x in (-.20, .17): O.tubo([(x, -.02, .05), (x, -.035, .075), (x, -.040, .115), (x, -.010, .125)], .008, 'oxido', OX, 6)
O.caja((0, .288, .05), (.30, .035, .06), 'pintura', NEGRO, bisel=.008); O.caja((0, .284, .055), (.26, .008, .035), 'luz_calida')
O.objetos(); bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/soporte.glb'), export_format='GLB', export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_tangents=True)

bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); U.usa(O); O.zona = 'M'; R = O.rng
# ---- reja corredera de 2,4 x 2,6
W, HH = 2.44, 2.62; T = H('#4c5a52')
for y in (.05, 1.0, 1.12, HH - .06): O.caja((0, y, 0), (W, .06, .05), 'pintura', T, bisel=.008)
for x in (-W / 2 + .03, W / 2 - .03): O.caja((x, .04, 0), (.06, HH - .04, .055), 'pintura', T, bisel=.008)
for i in range(19): x = -W / 2 + .13 + i * (W - .26) / 18; O.cil((x, .07, 0), .013, HH - .12, 'oxido', H('#8d918e'), 8)
O.caja((-W / 2 + .30, .96, 0), (.34, .24, .10), 'pintura', NEGRO, bisel=.012); O.torno((-W / 2 + .30, 1.10, .05), [(.035, 0), (.035, .012), (.010, .014), (0, .008)], 'laton', (1, 1, 1), 14, Matrix.Rotation(math.pi / 2, 4, 'X')); O.caja((.35, .985, .02), (.62, .20, .03), 'pintura', AMAR, bisel=.006); O.texto('CERRADO', (.35, 1.085, .037), .10, 'plastico', NEGRO, 0, .004, ON)
for x in (-.9, .9): O.torno((x, HH - .02, 0), [(0, -.02), (.05, -.02), (.05, .02), (0, .02)], 'oxido', OX, 14, Matrix.Rotation(math.pi / 2, 4, 'X'))
O.objetos(); bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/reja.glb'), export_format='GLB', export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_tangents=True)

bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); U.usa(O); O.zona = 'M'; R = O.rng
# ---- suero: gradilla de acero con tres viales
O.caja((0, 0, 0), (.34, .02, .16), 'plastico', (.72, .75, .74), bisel=.005); O.caja((0, .11, 0), (.34, .012, .12), 'plastico', (.72, .75, .74), bisel=.004)
for s in (-1, 1): O.caja((s * .16, .01, 0), (.012, .11, .12), 'plastico', (.72, .75, .74), bisel=.003)
for x in (-.095, 0, .095): O.torno((x, .02, 0), [(0, 0), (.026, .002), (.026, .125), (.020, .140), (0, .140)], 'led', (1, 1, 1), 14); O.torno((x, .16, 0), [(.021, 0), (.021, .028), (0, .028)], 'plastico', H('#d9d9d4'), 14)
O.objetos(); bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/suero.glb'), export_format='GLB', export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_tangents=True)
