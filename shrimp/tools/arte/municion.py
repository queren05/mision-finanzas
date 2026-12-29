"""Cofre de munición -> assets/mapa/municion.glb (sin hornear: lo iluminan las luces en vivo)"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, math; from piezas import *; import utileria as U; from utileria import *
bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); U.usa(O); O.zona = 'M'; V1, V2 = H('#5b6b45'), H('#49573a'); ON = U.FU + 'BlackOpsOne.ttf'; OX = H('#6f706c')
O.caja((0, .05, 0), (1.18, .40, .56), 'pintura', V1, bisel=.02); O.caja((0, .47, 0), (1.22, .13, .60), 'pintura', V1, bisel=.03)
for x in (-.52, -.18, .18, .52): O.caja((x, .05, .285), (.055, .40, .03), 'pintura', V2, bisel=.008); O.caja((x, .05, -.285), (.055, .40, .03), 'pintura', V2, bisel=.008)
for x in (-.42, .42): O.caja((x, 0, 0), (.12, .06, .58), 'madera', MAD, bisel=.008)
for y in (.07, .39): O.caja((0, y, .285), (1.18, .045, .022), 'pintura', V2, bisel=.006)
for x in (-.35, .35): O.caja((x, .40, .305), (.085, .13, .025), 'oxido', OX, bisel=.006); O.tubo([(x - .03, .44, .325), (x - .03, .40, .34), (x + .03, .40, .34), (x + .03, .44, .325)], .007, 'oxido', OX, 6)
for s in (-1, 1): O.tubo([(s * .60, .33, -.11), (s * .645, .30, -.10), (s * .645, .30, .10), (s * .60, .33, .11)], .014, 'oxido', OX, 7); O.caja((s * .60, .31, 0), (.02, .06, .28), 'oxido', OX, bisel=.005)
O.texto('5.56', (0, .265, .287), .13, 'plastico', H('#d8c98a'), 0, .004, ON); O.texto('MUNICION', (0, .165, .287), .062, 'plastico', H('#d8c98a'), 0, .004, ON); O.caja((0, .545, .303), (.34, .018, .012), 'led', bisel=.003)
for i in range(3): O.caja((-.34 + i * .30, .60, -.03 + .04 * (i % 2)), (.17, .19, .28), 'pintura', V2, (0, 8 - i * 9, 0), .012); O.caja((-.34 + i * .30, .785, -.03 + .04 * (i % 2)), (.185, .03, .295), 'pintura', V1, (0, 8 - i * 9, 0), .008)
O.objetos(); bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/mapa/municion.glb'), export_format='GLB', export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True, export_animations=False, export_tangents=True)
