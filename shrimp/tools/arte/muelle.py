"""Mapa «Muelle 17»: blender -b --python muelle.py -> ~/shrimp-arte/muelle.blend + muelle_luces.json. Ejes de Godot; mar hacia +z."""
import sys, os, json, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; from piezas import *; import utileria as U; from utileria import *
bpy.ops.wm.read_factory_settings(use_empty=True); O = Obra(); U.usa(O); R = O.rng; A = os.path.expanduser('~/shrimp-arte/'); O.halo = []; O.bocas = []
FU = U.FU; ON = FU + 'BlackOpsOne.ttf'; OS = FU + 'Oswald.ttf'; BURD, TEJA, MAR, CREMA, OCRE = H('#6e2430'), H('#b0502c'), H('#1f4a63'), H('#c9bd9c'), H('#a8782c')
# ================================================================ P · suelo
O.zona = 'P'
O.piso(-27, -20, 34, 16, 0, 'asfalto', (1.05, 1.05, 1.08), paso=1.5); O.piso(-27, 16, 34, 20.4, 0, 'muelle', paso=1.5); O.choca((3, -.5, 0), (62, .5, 42)); O.piso(-60, 14, -27, 20.4, 0, 'muelle', paso=5, col=False); O.piso(34, 14, 60, 20.4, 0, 'muelle', paso=5, col=False)
for i in range(41): O.caja((-26.25 + i * 1.5, -.33, 20.75), (1.485, .40, .74), 'hormigon', (.85, .85, .83), bisel=.03, col=False, mundo=False)
O.caja((-43.5, -.33, 20.75), (33, .40, .74), 'hormigon', (.85, .85, .83), bisel=.03, col=False, mundo=True); O.caja((0, -4, 20.95), (120, 3.7, .4), 'hormigon', (.42, .46, .42), col=False, mundo=True)
for z in (2.5, 17.2):
    for s in (-.09, .09): O.caja((3, -.02, z + s), (62, .035, .045), 'oxido', H('#8d8a86'), col=False)
    O.caja((3, -.02, z), (62, .026, .13), 'goma', (1, 1, 1), col=False)
def linea(x0, z0, x1, z1, w=.13, t=AMAR): O.caja(((x0 + x1) / 2, -.02, (z0 + z1) / 2), (abs(x1 - x0) + w, .026, abs(z1 - z0) + w), 'raya', t, col=False)
for a in ((-21, -9.6, -1, -9.6), (3, -9.6, 21, -9.6), (-22, 14.7, 22, 14.7)): linea(*a)
for i in range(12): O.caja((-22 + i * 4, -.02, 15.25), (1.5, .026, .13), 'raya', AMAR, (0, 38, 0), col=False)
for x in (-7.6, 7.6): [O.caja((x + k * .75, -.02, -18.4), (.32, .026, 2.4), 'raya', BLANCO, (0, 0, 0), col=False) for k in range(-2, 3)]
O.texto('17', (0, .012, -13.6), 2.6, 'raya', AMAR, 0, .006, ON) if 0 else None
for x, z, g in ((-16.5, -13.2, 0), (15.8, 11.5, 0), (2.5, -15.0, 0), (-20.4, 11.8, 0), (20.5, -4.0, 0)): boquete(x, z)
for i in range(30): x, z = R.uniform(-23, 23), R.uniform(-18, 14); O.caja((x, -.02, z), (R.uniform(.8, 2.6), .024, R.uniform(.7, 1.8)), 'asfalto', (.55, .55, .58), (0, R.uniform(-8, 8), 0), col=False)      # parches de asfalto
for x, z in ((-9, -12), (9.5, -12.4), (0, 9), (-19, 2), (19, 4.6)): O.caja((x, -.02, z), (.9, .03, .5), 'oxido', H('#5a5856'), col=False); [O.caja((x - .36 + k * .09, -.02, z), (.035, .036, .42), 'goma', (.6, .6, .6), col=False) for k in range(9)]    # rejillas
# ================================================================ A · contenedores y trastos
O.zona = 'A'; C = contenedor
# cierre oeste
C(-26, 0, -13.4, MAR, 90, marca='NORDMAR'); C(-26, 0, -.9, BURD, 90, marca='GAMBERSA'); C(-26, 0, 11.6, OCRE, 90, marca='PUNTA ROJA'); C(-26.1, 2.6, -12.8, TEJA, 90, marca='PUNTA ROJA'); C(-26, 2.6, -.4, H('#3b5d4a'), 90, marca='NORDMAR'); C(-26.05, 2.6, 12.0, MAR, 90); C(-26, 5.2, -7.2, CREMA, 90, marca='GAMBERSA'); C(-26, 5.2, 9.4, BURD, 90, marca='NORDMAR'); [C(-28.6, y, 1, t, 90, detalle=False) for y, t in ((0, TEJA), (2.6, MAR), (5.2, OCRE))]; C(-26, 7.8, -6.6, MAR, 90)
# isla 1
C(-11.5, 0, -5.9, BURD, 0, marca='NORDMAR'); C(-10.6, 0, -3.4, H('#31564a'), 0, marca='GAMBERSA'); C(-12.2, 2.6, -5.7, MAR, 1.2, marca='PUNTA ROJA'); C(-8.5, 5.2, -5.75, OCRE, 0, 6.06)
# isla 2
C(9.2, 0, -5.4, MAR, 90, 6.06, marca='NORDMAR'); C(13.8, 0, -7.0, TEJA, 0, 6.06, marca='GAMBERSA'); C(9.4, 2.6, -5.6, CREMA, 88, 6.06, marca='P. ROJA'); C(14.4, 0, -3.6, H('#31564a'), 0, 6.06, abierto=True); C(13.9, 2.6, -6.9, MAR, 0, 6.06, marca='NORDMAR')
# isla 3 y 4 (bajo la grúa)
C(-14.6, 0, 7.4, OCRE, 90, marca='PUNTA ROJA'); C(-12.1, 0, 5.2, MAR, 90, 6.06, abierto=True); C(-14.5, 2.6, 6.8, BURD, 90, marca='NORDMAR')
C(12.2, 0, 7.0, BURD, 90, 6.06, marca='GAMBERSA'); C(12.1, 0, 13.2, H('#31564a'), 90, 6.06, abierto=True); C(12.3, 2.6, 7.4, OCRE, 90, 6.06, marca='P. ROJA')
# tráiler con contenedor
tx, tz = 1.6, -5.9
O.caja((tx, .95, tz), (1.0, .28, 12.6), 'pintura', NEGRO, bisel=.02, col=False); [O.caja((tx, 1.13, tz + k), (2.4, .13, .12), 'pintura', NEGRO, bisel=.01, col=False) for k in (-5.6, -3.4, -1.6, .4, 2.6, 5.2)]; [O.caja((tx + s * 1.05, .8, tz + k), (.05, .4, .06), 'pintura', NEGRO, col=False) for s in (-1, 1) for k in (-1.6, .4)]; [O.caja((tx + s * .9, .55, .30), (.07, .74, .08), 'pintura', NEGRO, col=False) for s in (-1, 1)]; O.caja((tx, 1.2, .24), (2.2, .08, .14), 'pintura', NEGRO, col=False); C(tx, 1.25, tz, CREMA, 90, marca='GAMBERSA', choca=False); O.choca((tx, 0, tz), (2.45, 3.8, 12.4))
def rueda(x, y, z, r=.5, w=.30): 
    s = 1 if x > tx else -1; O.torno((x, y, z), [(0, -w / 2), (r * .6, -w / 2), (r * .64, -w * .35), (r * .94, -w * .5), (r, -w * .36), (r, w * .36), (r * .94, w * .5), (r * .64, w * .4), (r * .58, w * .25), (r * .3, w * .2), (r * .25, w * .42), (0, w * .42)], 'goma', (1.25, 1.25, 1.25), 20, Matrix.Rotation(-s * math.pi / 2, 4, 'Z')); O.torno((x, y, z), [(0, w * .44), (r * .24, w * .44), (r * .28, w * .24), (r * .55, w * .27)], 'oxido', GRIS, 14, Matrix.Rotation(-s * math.pi / 2, 4, 'Z'))
for z in (-1.0, -2.2, -3.4):
    O.tubo([(tx - 1.0, .5, z), (tx + 1.0, .5, z)], .07, 'oxido', GRIS, 8); [O.caja((tx + s * .42, .45, z), (.12, .55, .34), 'pintura', NEGRO, bisel=.01, col=False) for s in (-1, 1)]
    for s in (-1, 1): rueda(tx + s * 1.05, .5, z)
for s in (-1, 1): O.caja((tx + s * .7, .0, -9.6), (.16, .98, .16), 'oxido', GRIS, col=False); O.caja((tx + s * .7, 0, -9.6), (.34, .04, .34), 'oxido', GRIS, col=False); O.caja((tx + s * 1.05, .35, -6.4), (.05, .55, 3.0), 'pintura', GRIS, bisel=.01, col=False)
for s in (-1, 1): O.caja((tx + s * .9, .75, .36), (.45, .16, .05), 'led_rojo' if s > 0 else 'pintura', (1, 1, 1), bisel=.01, col=False)
O.caja((tx, .55, .34), (2.3, .16, .08), 'pintura', NEGRO, bisel=.02, col=False); O.luz((tx + .9, .85, .75), (1, .08, .04), 26, 'POINT', .12, (4, .6))
# trastos
carretilla(-4.6, -11.8, 38); bobina(5.4, 5.2, 12); bobina(6.0, 6.8, -20, .6, .7); bobina(-19.6, -4.6, 80); 
for x, z, g in ((-5.0, 8.4, 6), (-5.1, 11.5, -5), (4.4, 12.6, 88), (20.6, -11.4, 90), (20.7, -14.5, 86), (-19.6, 6.9, 40)): jersey(x, z, g)
for x, z, s, g, y in ((-17.4, -7.3, 1.1, 4, 0), (-17.5, -8.5, .95, -6, 0), (-17.4, -7.4, .8, 16, 1.1), (17.6, 1.0, 1.1, 3, 0), (18.8, 1.1, 1.0, -9, 0), (18.0, 1.0, .75, 24, 1.1), (6.7, -11.5, 1.0, 14, 0), (-7.9, 1.0, 1.1, -7, 0), (-6.7, 1.1, .85, 11, 0)): cajon(x, z, s, g, y)
for x, z, t in ((-21.6, -15.8, AZUL), (-22.2, -15.1, AZUL), (-21.4, -14.9, ROJO), (21.8, 9.2, AZUL), (22.3, 8.5, H('#4d6b3a')), (21.6, 8.2, AZUL), (-9.7, 9.0, ROJO), (-9.1, 9.5, AZUL), (7.0, -2.1, H('#4d6b3a')), (7.1, -1.4, ROJO)): bidon(x, z, t)
bidon(-7.6, 13.0, AZUL, True); bidon(18.6, 6.4, ROJO, True)
for x, z in ((9.6, 1.2), (10.9, 1.25)): [pale(x + R.uniform(-.04, .04), z, k * .14, R.uniform(-5, 5), k == 0) for k in range(5 if x < 10 else 3)]; O.choca((x, 0, z), (1.2, .7 if x < 10 else .42, 1))
pale(-2.2, -13.6, 0, 24, True); pale(19.8, 13.4, 0, -12, True)
for x, z, tu in ((-2.4, -8.0, False), (-2.6, -5.5, False), (-2.3, -2.8, True), (5.5, -9.0, False), (4.9, -3.4, False), (3.6, 9.4, True), (-6.2, 6.3, False), (16.4, -12.0, True), (17.8, -10.8, False)): cono(x, z, tu, R.uniform(0, 360))
for x in (-21, -13.5, -6.5, 1.0, 8.5, 16, 22.5): norai(x, 19.4)
for i in range(11): neumatico((-24 + i * 5, -.95, 21.3)); 
cuerda((-14.6, 0, 18.6)); cuerda((2.0, 0, 18.7), .36, 6); cuerda((17.2, 0, 18.5)); boya((-22.4, 0, 18.2), .26); boya((-21.9, 0, 18.6), .2, BLANCO); boya((9.6, 0, 18.8), .24)
# basura menuda: papeles, tablas, latas
for i in range(70): x, z = R.uniform(-23, 23), R.uniform(-19, 18); O.caja((x, .001, z), (R.uniform(.1, .28), .006, R.uniform(.14, .32)), 'papel', (.75, .74, .7), (R.uniform(-4, 4), R.uniform(0, 360), R.uniform(-4, 4)), col=False)
for i in range(26): x, z = R.uniform(-22, 22), R.uniform(-18, 16); O.caja((x, 0, z), (R.uniform(.5, 1.3), .025, .11), 'madera', MAD, (0, R.uniform(0, 360), 0), col=False)
# esquina suroeste: valla, bloques y más contenedores al fondo
valla(-25.0, 17.6, -25.0, 20.3); jersey(-24.5, 19.0, 90, 2.4); C(-31.2, 0, 12.2, TEJA, 90, marca='GAMBERSA', detalle=False); C(-33.8, 0, 12.4, CREMA, 90, detalle=False); C(-31.3, 2.6, 12.2, H('#31564a'), 90, marca='NORDMAR', detalle=False); torre_luz(-37.5, 16.5, 90, 12.5, (1, .70, .38), 3000, viva=False); bobina(-28.0, 18.6, 30)
# valla este y puerto que sigue detrás
valla(24.2, -20, 24.2, 20.3); [jersey(24.75, -18.4 + i * 3.1, 90) for i in range(13)]
C(30.5, 0, -12, TEJA, 90, marca='NORDMAR', detalle=False); C(30.6, 2.6, -12, BURD, 90, detalle=False); C(33.1, 0, -12, MAR, 90, detalle=False); C(30.5, 0, 8.5, CREMA, 90, marca='GAMBERSA', detalle=False); C(33, 0, 8, OCRE, 90, detalle=False); C(33, 2.6, 8.4, MAR, 90, detalle=False)
torre_luz(28.2, -2.0, -90, 12.5, (1, .70, .38), 3800, viva=False)
# torres de luz
torre_luz(-22.6, 14.6, 128, 12.5); torre_luz(21.6, 15.4, -132, 12.5); torre_luz(-21.6, -17.4, 45, 12.0, w=4200)
for x, z in ((-22.6, 14.6), (21.6, 15.4), (-21.6, -17.4)): O.choca((x, 0, z), (.5, 6, .5))
for x, z in ((-21.2, 14.0), (20.4, 15.0)): O.caja((x, 0, z), (.8, 1.35, .5), 'pintura', H('#8f9a92'), (0, 30, 0), .02); O.caja((x, 1.35, z), (.9, .06, .6), 'pintura', H('#8f9a92'), (0, 30, 0), .01, col=False)
# caseta de control con luz
hx, hz = 19.8, -16.9
O.caja((hx, .25, hz), (4.6, 2.75, 3.0), 'panel', (.95, .97, .95), bisel=.04, col=False); O.caja((hx, 0, hz), (4.8, .26, 3.2), 'hormigon', col=False); O.choca((hx, 0, hz), (4.6, 3.1, 3.0)); O.caja((hx, 3.0, hz), (5.0, .16, 3.5), 'chapa', H('#6b7478'), (2, 0, 0), .02, col=False)
O.caja((hx - .9, 1.25, hz + 1.50), (1.9, 1.05, .04), 'ventana', (1, 1, 1), col=False); [O.caja((hx - 1.85 + i * .95, 1.2, hz + 1.52), (.07, 1.15, .06), 'pintura', NEGRO, col=False) for i in range(3)]; [O.caja((hx - .9, y, hz + 1.52), (2.0, .07, .06), 'pintura', NEGRO, col=False) for y in (1.19, 2.28)]
O.caja((hx + 1.35, .27, hz + 1.50), (.95, 2.1, .06), 'pintura', MAR, bisel=.02, col=False); O.caja((hx + 1.0, 1.2, hz + 1.56), (.05, .14, .06), 'laton', col=False); O.caja((hx + 1.35, 0, hz + 1.8), (1.2, .22, .6), 'hormigon', bisel=.02); aplique(hx + 1.35, 2.5, hz + 1.5, 0, w=90); O.luz((hx - .9, 1.8, hz + 1.9), (1, .68, .34), 65, 'AREA', dirc=(0, -.35, 1), area=(1.8, .9), godot=(6, .8)); O.texto('CONTROL', (hx - .9, 2.62, hz + 1.51), .3, 'plastico', NEGRO, 0, .01, ON)
O.torno((hx + 1.7, 3.1, hz - .8), [(.5, 0), (.52, .05), (.1, .22), (0, .22)], 'plastico', BLANCO, 16, Matrix.Rotation(math.radians(50), 4, 'X')); O.tubo([(hx - 1.8, 3.1, hz - 1), (hx - 1.8, 6.2, hz - 1)], .025, 'oxido', GRIS, 6)
# ================================================================ G · grúa pórtico
O.zona = 'G'; GA = H('#c65f24'); gx = 4.6; z0, z1 = 2.5, 17.2
for x in (-gx, gx):
    for z in (z0, z1):
        O.caja((x, 1.25, z), (1.0, 13.8, 1.1), 'pintura', GA, bisel=.05, col=False); O.choca((x, 0, z), (1.2, 8, 1.4)); O.caja((x, .62, z), (.8, .7, 3.4), 'pintura', GA, bisel=.05, col=False); O.choca((x, 0, z), (.8, 1.3, 3.4))
        for d in (-1.25, -.55, .55, 1.25): O.torno((x, .33, z + d), [(0, -.16), (.33, -.16), (.33, -.10), (.28, -.09), (.28, .09), (.33, .10), (.33, .16), (0, .16)], 'oxido', H('#7b7874'), 16, Matrix.Rotation(math.pi / 2, 4, 'Z')); O.caja((x, .30, z + d), (.62, .36, .16), 'pintura', NEGRO, bisel=.02, col=False)
        for i in range(8): O.caja((x, 1.25 + i * .2, z), (1.012, .1, 1.112), 'pintura', AMAR if i % 2 else NEGRO, col=False)
    viga((x, 6.6, z0), (x, 6.6, z1), .8, GA); O.caja((x, 14.6, (z0 + z1) / 2), (1.0, 1.3, 16.5), 'pintura', GA, bisel=.05, col=False); O.tubo([(x, 7.0, z0 + .4), (x, 14.4, (z0 + z1) / 2)], .24, 'pintura', GA, 12); O.tubo([(x, 14.4, (z0 + z1) / 2), (x, 7.0, z1 - .4)], .24, 'pintura', GA, 12)
    # viga del brazo, de tierra al barco
    O.caja((x * .55, 17.0, 18), (.75, 1.35, 62), 'pintura', GA, bisel=.04, col=False)
    for z in (z0, z1): O.tubo([(x, 15.9, z), (x * .55, 17.1, z)], .34, 'pintura', GA, 10); O.tubo([(x * .55, 18.3, z1 - 1), (x * .12, 27, z1 + .6)], .28, 'pintura', GA, 10) if z == z1 else None
    O.tubo([(x * .12, 27, z1 + .6), (x * .55, 18.4, 44)], .07, 'pintura', GA, 8); O.tubo([(x * .12, 27, z1 + .6), (x * .55, 18.4, 32)], .07, 'pintura', GA, 8); O.tubo([(x * .12, 27, z1 + .6), (x * .55, 18.4, -9)], .07, 'pintura', GA, 8)
    # escalera y barandilla
    if x > 0:
        for i in range(44): O.tubo([(x + .56, 1.6 + i * .3, z0 - .25), (x + .56, 1.6 + i * .3, z0 + .25)], .013, 'oxido', GRIS, 4, False)
        for s in (-.25, .25): O.tubo([(x + .56, 1.4, z0 + s), (x + .56, 15.0, z0 + s)], .022, 'oxido', GRIS, 5); [O.tubo([(x + .45, 2 + k * 2.4, z0 + s), (x + .57, 2 + k * 2.4, z0 + s)], .018, 'oxido', GRIS, 5) for k in range(6)]
    for h in (.55, 1.05): O.tubo([(x * 1.0 + .45 * (1 if x > 0 else -1), 15.9 + h, z0 - 1), (x + .45 * (1 if x > 0 else -1), 15.9 + h, z1 + 1)], .02, 'pintura', AMAR, 5)
    for i in range(13): O.tubo([(x + .45 * (1 if x > 0 else -1), 15.9, z0 - 1 + i * 1.39), (x + .45 * (1 if x > 0 else -1), 16.95, z0 - 1 + i * 1.39)], .018, 'pintura', AMAR, 5)
for z in (z0, z1): O.caja((0, 13.6, z), (2 * gx + 1, 1.4, 1.0), 'pintura', GA, bisel=.05, col=False)
for i in range(16): z = -11 + i * 3.9; O.caja((0, 18.0, z), (2 * gx * .55, .28, .28), 'pintura', GA, col=False)
O.caja((0, 18.4, -2.5), (5.4, 3.2, 6.4), 'panel', H('#c9ccc8'), bisel=.08, col=False); O.texto('17', (0, 20, .72), 2.2, 'plastico', GA, 0, .02, ON)
for x, g in ((gx + .52, 90), (-gx - .52, -90)): O.texto('PUNTA ROJA', (x, 15.25, (z0 + z1) / 2), 1.0, 'plastico', BLANCO, g, .02, ON)
# carro, cabina y contenedor colgando
cz = 12.4; O.caja((0, 16.3, cz), (4.4, .5, 3.0), 'pintura', NEGRO, bisel=.04, col=False); O.caja((1.5, 13.9, cz + 2.4), (1.5, 2.0, 1.9), 'panel', BLANCO, bisel=.06, col=False); [O.caja((1.5 + a, 15.8, cz + b), (.12, .9, .12), 'pintura', NEGRO, col=False) for a in (-.5, .5) for b in (1.6, 2.6)]; O.caja((1.5, 16.45, cz + 2.0), (1.3, .2, 1.6), 'pintura', NEGRO, col=False); O.caja((1.5, 14.0, cz + 3.36), (1.3, 1.5, .03), 'ventana', (1, 1, 1), col=False); O.caja((1.5, 13.86, cz + 2.4), (1.3, .03, 1.7), 'ventana', (1, 1, 1), col=False)
hy = 7.9; O.caja((0, hy + 2.62, cz), (11.9, .34, .7), 'pintura', AMAR, bisel=.04, col=False); O.caja((0, hy + 2.95, cz), (2.4, .7, 1.4), 'pintura', AMAR, bisel=.05, col=False); [O.caja((s * 5.9, hy + 2.6, cz), (.35, .3, 2.44), 'pintura', AMAR, bisel=.03, col=False) for s in (-1, 1)]
C(0, hy, cz, H('#2f6b8a'), 0, marca='NORDMAR', choca=False)
for sx in (-1, 1):
    for sz in (-1, 1): O.tubo([(sx * 1.0, hy + 3.6, cz + sz * .5), (sx * 1.6, 16.4, cz + sz * .9)], .024, 'goma', (1, 1, 1), 5)
for x, z, y in ((gx, z0, 13.4), (-gx, z0, 13.4), (gx, z1, 13.4), (-gx, z1, 13.4)): O.caja((x * .82, y, z + (.62 if z < 9 else -.62)), (.6, .34, .24), 'luz_fria', bisel=.02, col=False); O.luz((x * .8, y - .25, z + (.8 if z < 9 else -.8)), (.72, .88, 1), 1500, 'SPOT', .3, (17, 1.6), (-.12 * (1 if x > 0 else -1), -1, .22 if z < 9 else -.22), 115); O.halo.append(((x * .82, y + .1, z + (.8 if z < 9 else -.8)), (.72, .88, 1), .7))
for p in ((gx * .12, 26.98, z1 + .6), (gx * .55, 18.32, 48.6), (-gx * .55, 18.32, 48.6)): O.torno(p, [(.16, 0), (.16, .22), (0, .3)], 'led_rojo', (1, 1, 1), 10); O.halo.append((p, (1, .08, .05), .8))
# ================================================================ B · buque atracado
O.zona = 'B'; bz = 23.4; HL = 9.4   # el costado queda en z = bz
def costado(x): t = max(0, (x - 26) / 22) ** 2; return bz + t * 7
NX = 60; xs = [-60 + i * (108 / NX) for i in range(NX + 1)]; hs = [-3, 1.6, 1.61, 5.6, HL, HL + 1.1]
def tira(k0, k1, mat, t):
    vs = [(x + .16 * max(0, h) * max(0, (x - 26) / 22), h + 2.2 * max(0, (x - 20) / 28) ** 2 * (h > 3), costado(x) + (-.35 * max(0, (x - 26) / 22) * h / 9)) for h in (hs[k0], hs[k1]) for x in xs]; m = NX + 1; O.caras(vs, [(i + 1, i, m + i, m + i + 1) for i in range(NX)], mat, t, None, True, mundo=True)
tira(0, 1, 'pintura', H('#8a2f26')); tira(2, 3, 'pintura', H('#232a33')); tira(3, 4, 'pintura', H('#232a33')); tira(4, 5, 'pintura', H('#c9ccc6'))
for q, r in ((4, .10), (5, .07)): O.tubo([(x + .16 * hs[q] * max(0, (x - 26) / 22), hs[q] + 2.2 * max(0, (x - 20) / 28) ** 2, costado(x) - .04 - .35 * max(0, (x - 26) / 22) * hs[q] / 9) for x in xs], r, 'pintura', BLANCO, 6)
for i in range(22): x = -58 + i * 3.6; O.caja((x, -1, bz - .03), (.09, HL + .9, .05), 'pintura', H('#2c343e'), col=False)     # costuras de las planchas
for h in (3.4, 6.6): O.caja((-16, h, bz - .02), (88, .07, .04), 'pintura', H('#2c343e'), col=False)
for i in range(14): x = -34 + i * 3.3; O.torno((x, 7.9, bz - .02), [(0, 0), (.22, 0), (.22, .04), (.29, .05), (.30, 0)], 'ventana' if i % 4 in (0, 1) else 'cristal', (1, 1, 1), 14, Matrix.Rotation(-math.pi / 2, 4, 'X'))
O.texto('SANTA GAMBA', (11, 6.9, bz - .05), 1.7, 'plastico', BLANCO, 180, .03, ON); O.texto('PUNTA ROJA', (11, 5.5, bz - .05), .62, 'plastico', BLANCO, 180, .03, ON)
for i in range(7): O.caja((-46 + 0, 2 + i * .8, bz - .03), (.5, .09, .03), 'plastico', BLANCO, col=False)
O.caja((-6, HL, bz + 9), (108, .1, 18), 'pintura', H('#5e3a30'), col=False)
# cubierta: contenedores del barco
for i, (x, n) in enumerate(((-20, 2), (-7.4, 3), (5.2, 3), (17.8, 2), (29.5, 1))):
    for j in range(n):
        for k in range(2): C(x, HL + .3 + j * 2.6, bz + 1.7 + k * 2.5, R.choice([MAR, BURD, OCRE, TEJA, CREMA, H('#31564a')]), 0, marca=R.choice(['NORDMAR', 'GAMBERSA', None]) if k == 0 else None, choca=False, detalle=False) if k == 0 or j == n - 1 else None
# castillo de popa iluminado
sx = -38; O.caja((sx, HL, bz + 6), (13, 3.0, 11), 'pintura', BLANCO, bisel=.05, col=False)
for k in range(4): O.caja((sx, HL + 3 + k * 2.8, bz + 6.4), (12 - k * .8, 2.8, 10 - k * .5), 'pintura', BLANCO, bisel=.05, col=False); O.caja((sx, HL + 5.72 + k * 2.8, bz + 6.1), (13 - k * .8, .12, 11 - k * .5), 'pintura', GRIS, col=False); [O.caja((sx - 4.6 + i * 1.55, HL + 4.1 + k * 2.8, bz + 1.38 + k * .25), (.75, .8, .05), 'ventana' if (i * 7 + k * 3) % 5 < 3 else 'cristal', (1, 1, 1), col=False) for i in range(7)]; [O.tubo([(sx - 6.3 + k * .4, HL + 5.84 + k * 2.8 + h, bz + .7 + k * .25), (sx + 6.3 - k * .4, HL + 5.84 + k * 2.8 + h, bz + .7 + k * .25)], .03, 'pintura', BLANCO, 5) for h in (.5, 1.0)]; [O.tubo([(sx - 6.3 + k * .4 + i * (12.6 - k * .8) / 8, HL + 5.8 + k * 2.8, bz + .7 + k * .25), (sx - 6.3 + k * .4 + i * (12.6 - k * .8) / 8, HL + 6.84 + k * 2.8, bz + .7 + k * .25)], .025, 'pintura', BLANCO, 5) for i in range(9)]
O.caja((sx, HL + 14.2, bz + 6), (13.5, 2.4, 6), 'pintura', BLANCO, bisel=.06, col=False); O.caja((sx, HL + 15.0, bz + 2.96), (12.6, 1.1, .05), 'ventana', (1, 1, 1), col=False); O.torno((sx - 1, HL + 16.5, bz + 9), [(1.3, 0), (1.3, 4.5), (1.4, 4.5), (1.4, 5.2), (1.1, 5.2)], 'pintura', BURD, 20); O.tubo([(sx + 2, HL + 16.6, bz + 5), (sx + 2, HL + 24, bz + 5)], [.22, .08], 'pintura', BLANCO, 8); O.tubo([(sx + 2, HL + 21, bz + 3), (sx + 2, HL + 21, bz + 7)], .06, 'pintura', BLANCO, 6)
for x in (-30, -12, 6, 24): O.luz((x, HL + 2.6, bz - .4), (1, .80, .55), 520, 'SPOT', .3, dirc=(0, -1, -.12), ang=120); O.caja((x, HL + 1.08, bz - .14), (.5, .28, .3), 'luz_calida', bisel=.02, col=False); O.halo.append(((x, HL + 1.4, bz - .5), (1, .78, .5), .6))
for a, b in (((22, HL, bz - .1), (22.5, .4, 19.5)), ((24, HL, bz - .1), (16, .4, 19.5)), ((-19, HL, bz - .1), (-21, .4, 19.5)), ((-10, HL, bz - .1), (-13.5, .4, 19.5)), ((-1, HL, bz - .1), (1, .4, 19.5))): cable(a, b, .5, .04, 10, 'cuerda', H('#c0a878'))
# escala real
for s in (-.45, .45): O.tubo([(-9.2, .55, 21.9 + s), (-19.0, HL + .1, 22.7 + s)], .05, 'pintura', BLANCO, 6); O.tubo([(-9.2, 1.5, 21.9 + s), (-19.0, HL + 1.05, 22.7 + s)], .025, 'pintura', BLANCO, 5); [O.tubo([(-9.2 - 9.8 * t, .55 + (HL - .45) * t, 21.9 + .8 * t + s), (-9.2 - 9.8 * t, 1.5 + (HL - .45) * t, 21.9 + .8 * t + s)], .018, 'pintura', BLANCO, 5) for t in [k / 8 for k in range(9)]]
O.caja((-19.6, HL - .05, 23.0), (1.6, .08, 1.4), 'oxido', GRIS, col=False); O.caja((-8.7, .42, 21.6), (1.3, .08, 1.5), 'oxido', GRIS, col=False)
for i in range(27): t = i / 26; O.caja((-9.2 - 9.8 * t, .5 + (HL - .4) * t, 21.9 + .8 * t), (.34, .03, .9), 'oxido', GRIS, col=False)
O.choca((-6, -3, 21.6), (70, 12, .4))
# ================================================================ N · almacén
O.zona = 'N'; nz = -20.0; AL = 7.6
hu = [(-7.6, 4.6, 0, 4.4), (7.6, 4.6, 0, 4.4)]
O.muro((-27, nz), (27, nz), AL, .45, 'chapa', hu, H('#6f8792'), zocalo=('hormigon', 1.1, (.8, .8, .78)))
O.choca((0, 0, nz), (10.6, 8, .45))
for x in (-24, -18, -12, -3.6, 3.6, 12, 18, 24): viga((x, 0, nz + .34), (x, AL, nz + .34), .26, H('#4a5a62'))
O.caja((0, AL, nz + .1), (54.4, .5, .9), 'chapa', H('#4a5a62'), bisel=.03, col=False); O.tubo([(-27, AL - .15, nz + .6), (27, AL - .15, nz + .6)], .09, 'oxido', GRIS, 8)
for x in (-15, 0, 15): O.tubo([(x + 2.4, AL - .2, nz + .55), (x + 2.4, .2, nz + .42)], .06, 'oxido', GRIS, 8)
for x, ab in ((-7.6, 0), (7.6, 0)):
    for s in (-1, 1): O.caja((x + s * 2.42, 0, nz + .26), (.26, 4.6, .2), 'pintura', AMAR, bisel=.02, col=False); O.caja((x + s * 2.75, 0, nz + .9), (.18, 1.0, .18), 'pintura', AMAR, bisel=.03)
    O.caja((x, 4.4, nz + .32), (5.3, .75, .5), 'chapa', H('#4a5a62'), bisel=.03, col=False); n = 9
    for i in range(n): O.caja((x, 3.45 + i * .11, nz + .05), (4.6, .1, .05), 'persiana', H('#8b9aa0'), (14, 0, 0), col=False, mundo=True)
    O.caja((x, 3.38, nz + .05), (4.6, .09, .09), 'oxido', GRIS, col=False); O.texto('A' if x < 0 else 'B', (x - 3.5, 3.2, nz + .232), 1.3, 'plastico', BLANCO, 0, .012, ON); aplique(x - 1.6, 5.3, nz + .225, 0, w=170); aplique(x + 1.6, 5.3, nz + .225, 0, w=170)
for x in (-19, 19): O.caja((x, 0, nz + .26), (1.1, 2.3, .08), 'pintura', H('#7c3a2c'), bisel=.02, col=False); aplique(x, 2.7, nz + .225, 0, w=110)
O.texto('MUELLE 17', (0, 6.25, nz + .505), 1.35, 'neon_rojo', (1, 1, 1), 0, .14, ON); [O.caja((-4.4 + i * 1.47, 5.3, nz + .36), (.05, 1.9, .05), 'oxido', GRIS, col=False) for i in range(7)]; [O.caja((0, y, nz + .42), (9.4, .05, .05), 'oxido', GRIS, col=False) for y in (6.02, 6.55)]; [O.caja((-4.4 + i * 1.47, y, nz + .28), (.05, .05, .18), 'oxido', GRIS, col=False) for i in range(7) for y in (5.4, 7.05)]
for x in (-2.6, 2.6): O.luz((x, 6.2, nz + 1.5), (1, .12, .07), 120, 'AREA', dirc=(0, -.6, 1), area=(4.6, 1.1), godot=(13, .8))
O.halo.append(((0, 6.3, nz + 1.0), (1, .10, .06), 1.5))
for i in range(9): O.caja((-.2 + i * .5 - 2, 1.2 + R.uniform(-.1, .3), nz + .25), (.42, .6, .012), 'papel', R.choice([AMAR, ROJO, BLANCO, H('#5a8aa8'), CREMA]), (0, 0, R.uniform(-3, 3)), col=False)
O.zona = 'I'   # interior
O.piso(-14, -36, 14, nz, 0, 'suelo', (1.05, 1.05, 1.05), paso=1.6)
for a, b in (((-14, -36), (-14, nz)), ((14, -36), (14, nz)), ((-14, -36), (14, -36))): O.muro(a, b, AL + .6, .4, 'chapa', (), H('#a9b3b4'), zocalo=('hormigon', 1.3, (.85, .85, .83)))
O.piso(-14, -36, 14, nz, AL + .55, 'chapa', H('#7e888c'), paso=3, techo=True, col=False)
for x in (-7, 0, 7):
    for z in (-24.6, -30.4): O.caja((x, 0, z), (.42, AL + .5, .42), 'pintura', H('#3f5661'), bisel=.02) if x == 0 or 1 else None; [O.caja((x, k * .22, z), (.44, .11, .44), 'pintura', AMAR if k % 2 else NEGRO, col=False) for k in range(6)]
for z in (-24.6, -30.4):   # cerchas
    for h in (AL + .3, AL - .6): O.tubo([(-14, h, z), (14, h, z)], .06, 'pintura', H('#3f5661'), 6)
    for i in range(20): O.tubo([(-14 + i * 1.4, AL - .6 if i % 2 else AL + .3, z), (-12.6 + i * 1.4, AL + .3 if i % 2 else AL - .6, z)], .035, 'pintura', H('#3f5661'), 5, False)
def estanteria(x, z, n, g=0):
    L = 2.6
    for i in range(n + 1):
        for d in (-.5, .5): a = (x + (i - n / 2) * L, z + d) if g == 0 else (x + d, z + (i - n / 2) * L); O.caja((a[0], 0, a[1]), (.09, 4.6, .09), 'pintura', AZUL, bisel=.01, col=False)
    for h in (1.55, 3.1, 4.5):
        for d in (-.5, .5): O.caja((x, h, z + d) if g == 0 else (x + d, h, z), (n * L, .11, .05) if g == 0 else (.05, .11, n * L), 'pintura', NARANJA, bisel=.01, col=False)
    for i in range(n):
        for h in (0, 1.66, 3.21):
            if R.random() < .16: continue
            c = (x + (i - n / 2 + .5) * L, z) if g == 0 else (x, z + (i - n / 2 + .5) * L); pale(c[0], c[1], h, g + 90 * 0); q = R.random()
            if q < .5: s = R.uniform(.75, 1.05); O.caja((c[0], h + .14, c[1]), (1.05, s, .95), 'madera', (.95, .8, .6), (0, g + R.uniform(-3, 3), 0), .01, col=False); [O.caja((c[0], h + .14 + s * k, c[1]), (1.07, .06, .97), 'madera', (.7, .58, .42), (0, g, 0), .01, col=False) for k in (.1, .8)]
            elif q < .8:
                for a in (-.28, .28):
                    for b in (-.24, .24): [O.caja((c[0] + a, h + .14 + k * .3, c[1] + b), (.54, .29, .46), 'papel', (.72, .55, .36), (0, R.uniform(-3, 3), 0), .006, col=False) for k in range(R.randint(1, 3))]
            else: [O.torno((c[0] + a, h + .14, c[1] + b), [(.21, 0), (.22, .02), (.22, .55), (.20, .58), (0, .58)], 'plastico', AZUL, 12) for a in (-.28, .28) for b in (-.24, .24)]
    O.choca((x, 0, z), (n * L + .1, 4.7, 1.1) if g == 0 else (1.1, 4.7, n * L + .1))
estanteria(-9.6, -35.1, 3); estanteria(9.6, -35.1, 3); estanteria(-13.1, -28, 4, 90); estanteria(3.5, -28.4, 2, 90); estanteria(-3.5, -29.6, 2, 90)
C(10.6, 0, -28, BURD, 90, 6.06, marca='P. ROJA'); boquete(0, -33.4) ; boquete(-8.6, -30.2); carretilla(8.6, -23.4, 205, H('#c65f24'))
for x, z, s, g, y in ((-10.8, -22.8, 1.1, 5, 0), (-9.6, -22.9, 1.0, -8, 0), (-10.4, -22.8, .8, 12, 1.1), (12.8, -22.0, 1.0, 0, 0), (0, -22.4, 1.1, 12, 0), (1.2, -22.6, .9, -4, 0)): cajon(x, z, s, g, y)
O.tubo([(-14, AL - 1.2, -21), (14, AL - 1.2, -21)], .10, 'oxido', GRIS, 8)
for x in (-7.6, 7.6):
    for z in (-23.2, -28.2, -33):
        O.tubo([(x, AL + .56, z), (x, 5.55, z)], .014, 'goma', (1, 1, 1), 4); O.torno((x, 5.2, z), [(.44, 0), (.42, .03), (.26, .20), (.11, .27), (.09, .40), (0, .42)], 'pintura', H('#3f5661'), 18); enc = (x, z) != (7.6, -33); O.torno((x, 5.18, z), [(0, 0), (.16, .02), (.26, .10)], 'luz_fria' if enc else 'cristal', (1, 1, 1), 14)
        if enc: O.luz((x, 5.05, z), (.80, .94, 1), 620, 'SPOT', .25, (12, 1.7), (0, -1, 0), 150); O.halo.append(((x, 5.12, z), (.8, .94, 1), .6))
O.caja((0, 3.0, -35.76), (1.4, .4, .06), 'neon_azul', col=False) if 0 else O.texto('PROHIBIDO FUMAR', (0, 3.4, -35.795), .5, 'plastico', ROJO, 0, .01, ON)
# ================================================================ guardar
ob = O.objetos(); O.choques(O.col, 'col_solido')
EX = dict(nombre='Muelle 17', zonas='PAGBNI', suelos=['P', 'I'], secas=['I'], costa=True, tapa=True, techos=[[-14.2, -36.2, 14.2, -20.0]], inicio=[-1.5, 11.5, 7], limites=[-25, -36, 25, 21],
    sondas=[[[0, 4, 8], [60, 14, 28], False], [[0, 3, -13], [60, 14, 15], False], [[0, 3, -28], [28, 9, 16], True]], municion=[[16.4, -13.6, 0], [-7.4, 14.2, -28], [4.4, -21.2, 186]],
    armas=[['subfusil', -15.4, 1.42, -19.74, 0], ['escopeta', 0, 1.42, -35.75, 0], ['sg4', -15.86, 1.42, 12.0, -90], ['precision', 17.46, 1.42, -16.9, -90], ['ametralladora', 13.46, 1.42, 4.9, 90], ['buey', 2.83, 1.42, -.8, 90], ['asalto', 13.8, 1.42, -27.2, 270]],
    topes=[[[-26, 0, 0], [2.4, 12, 46]], [[25.3, 0, 0], [2.2, 12, 46]], [[0, 0, 21.6], [56, 12, .8]], [[0, 7.4, -20], [60, 6, .5]]],
    tomas=[[[-6.2, 1.5, 15.6], [-3.4, 1.7, 14.6], [9, 6.2, -6]], [[19.2, 2.0, 11.0], [17.6, 2.3, 12.6], [-9, 5.2, 9]], [[-2.6, 1.4, -10.0], [-1.2, 1.7, -8.6], [-7.4, 3.4, -24]]])
import revisa; revisa.flotantes(O)
import claves; claves.pon(O.luces, 'muelle'); EX['humo'] = EX.get('humo', []) + claves.HUMO['muelle']; json.dump(dict(luces=O.luces, halos=O.halo, bocas=O.bocas, col=O.col, **EX), open(A + 'muelle_luces.json', 'w')); por = {}
for (z, m), o in ob.items(): por[z] = por.get(z, 0) + sum(len(p.vertices) - 2 for p in o.data.polygons)
print('TRIANGULOS', sum(por.values()), por, 'luces', len(O.luces), 'halos', len(O.halo)); print('MATERIALES', sorted({m for _, m in ob})); bpy.ops.wm.save_as_mainfile(filepath=A + 'muelle.blend')
