"""Quién es cada infectado: cuerpo, cara, piel, ropa y dónde está roto."""
CARA = {'cheek/*-cheek-volume-decr': .9, 'cheek/*-cheek-bones-incr': .7, 'eyes/*-eye-bag-incr': .8, 'eyes/*-eye-push1-in': .5, 'forehead/forehead-temple-decr': .7, 'neck/neck-double-decr': .6}
GESTO = {'eyebrows-*-down': .55, 'nose-*-elevation': .5, 'mouth-upward-retraction': .55, 'mouth-retraction': .45, 'mouth-open': .35, 'mouth-part-later': .4, 'neck-platysma': .6}
BASE = [('ojo', 'eyes/high-poly'), ('diente', 'teeth/teeth_shape04'), ('lengua', 'tongue/tongue01')]
import numpy as np
def mono(p, n, foto, lum, R, C, mz, un, sua):
    t = mz(un * C('#a8501c'), un * C('#8a4a26'), R(p, 7, 3) + .4) * lum[:, None]; t = np.where(((foto[:, 0] > foto[:, 2] * 1.02) & (abs(p[:, 2] - 1.0) < .07))[:, None], un * C('#2a2119') * lum[:, None], t); return mz(t, un * C('#8f7f66') * lum[:, None], sua(.1, .6, R(p + 2, 5, 3)) * .5)
def bajo(p, z0): return (abs(p[:, 0]) > .30) if z0 > .9 else (p[:, 2] < .4)
muneca = lambda y: (abs(y[:, 0]) > .44)
tobillo = lambda y: (y[:, 2] < .26)
lomo_ = lambda n, g, y: ('Spine2', lambda E, pl, lo, co: (lo(E, n, g, y), co(E, (0, y, 1.36), (.12, .03, .10), 14, 6)))
hombro = lambda s, r, k=1.0, n=3: (('Left' if s > 0 else 'Right') + 'Arm', lambda E, pl, lo, co: (pl(E, (.215 * s, .035, 1.468), r, (.6 * s, 0, -.8), n, k), co(E, (.20 * s, .0, 1.44), (r, .05, r * .9), 11, 4)))
def garra(s, g, q0=1.3):
    return (('Left' if s > 0 else 'Right') + 'ForeArm', lambda E, pl, lo, co: __import__('bichos').pinza(E, s, g, q0))
def ropa_marinero(p, n, foto, lum, R, C, mz, un, sua):
    lum = lum ** .5; r = (np.sin(p[:, 2] * 150) > .15) * 1.0; t = mz(un * C('#a39d8a'), un * C('#26344c'), r); return mz(t, un * C('#23262c'), (p[:, 2] < 1.005) * (abs(p[:, 0]) < .30) * 1.0) * lum[:, None]
def ropa_pescador(p, n, foto, lum, R, C, mz, un, sua):
    az = sua(1.08, 1.25, foto[:, 2] / np.maximum(foto[:, 0], .02)); t = mz(un * C('#8c8474'), mz(un * C('#b98a1e'), un * C('#8a6516'), R(p, 7, 3) + .4), az); return t * lum[:, None]
def ropa_corredor(p, n, foto, lum, R, C, mz, un, sua):
    az = sua(1.05, 1.2, foto[:, 2] / np.maximum(foto[:, 0], .02)); return mz(un * C('#8d8a82'), un * C('#2d3947'), az) * lum[:, None]
def ropa_bruto(p, n, foto, lum, R, C, mz, un, sua): return mz(un * C('#2c3340'), un * C('#22252b'), (p[:, 2] < .98) * 1.0) * lum[:, None]
GR = ['Arm', 'ForeArm', 'UpLeg', 'Leg', 'Spine', 'Spine1', 'Spine2', 'Hips', 'Neck', 'Hand', 'Shoulder']
TIPOS = {
    'recluso': dict(macro=dict(gender=1.0, age=.70, muscle=.42, weight=.22, height=.55, proportions=.45), rasgos={**CARA, 'nose/nose-hump-incr': .6, 'head/head-age-incr': .5}, gesto=GESTO, piel='old_caucasian_male', ropa=mono, es_bajo=bajo, asoma=[muneca, tobillo], antenas=.52, concha=[lomo_(3, .72, .115), hombro(1, .066)], bajos=[(.16, .07), (1.14, .06)], heridas=[((.062, -.055, 1.625), (.024, .05, .035)), ((-.045, -.06, 1.735), (.03, .04, .022))], cosas=BASE + [('pelo', 'hair/short01'), ('tela', 'clothes/male_casualsuit01'), ('bota', 'clothes/shoes04')],
        rotos=[((.10, -.10, 1.30), .055), ((-.13, -.09, 1.17), .045), ((.12, -.08, .62), .05), ((-.33, .04, 1.30), .05), ((.08, .14, 1.32), .07)]),
    'marinero': dict(sem=8, tono=.36, macro=dict(gender=1.0, age=.55, muscle=.55, weight=.35, height=.55, proportions=.6), raza=(0, 1, 0), rasgos={**CARA, 'chin/chin-prominent-incr': .4}, gesto={**GESTO, 'mouth-open': .55}, piel='middleage_african_male', pelo='#15120f', calva=.05, cosas=BASE[:1] + [('diente', 'teeth/teeth_shape02')] + BASE[2:] + [('pelo', 'hair/short04'), ('tela', 'clothes/male_casualsuit02'), ('bota', 'clothes/shoes01')],
        ropa=ropa_marinero, es_bajo=bajo, asoma=[muneca, tobillo], antenas=.5, concha=[lomo_(4, .66, .115)], bajos=[(1.18, .09), (.14, .05)], heridas=[((-.050, -.075, 1.615), (.022, .05, .024)), ((.05, .02, 1.75), (.035, .05, .04))],
        rotos=[((-.07, -.12, 1.24), .075), ((.15, -.02, 1.40), .05), ((-.13, -.06, .74), .055), ((.40, .05, 1.23), .045)]),
    'pescador': dict(sem=13, macro=dict(gender=1.0, age=.80, muscle=.5, weight=.68, height=.5, proportions=.4), rasgos={'nose/nose-volume-incr': .6, 'eyes/*-eye-bag-incr': 1.0, 'head/head-age-incr': .8, 'cheek/*-cheek-trans-down': .5, 'neck/neck-double-incr': .4}, gesto=GESTO, demacrado=.8, piel='middleage_caucasian_male', pelo='#57524a', calva=.10, cosas=BASE + [('pelo', 'hair/short01'), ('tela', 'clothes/male_worksuit01'), ('bota', 'clothes/shoes03')],
        ropa=ropa_pescador, es_bajo=bajo, asoma=[muneca, tobillo], antenas=.6, concha=[lomo_(4, .85, .135), garra(1, 1.1)], sin=lambda y: (y[:, 0] > .43), bajos=[], heridas=[((.050, -.07, 1.60), (.030, .05, .026)), ((-.05, .0, 1.72), (.03, .05, .05))],
        rotos=[((.10, -.14, 1.15), .06), ((.09, -.10, .60), .05), ((-.17, .0, 1.38), .045)]),
    'corredor': dict(sem=21, ulcera=.40, demacrado=.7, macro=dict(gender=1.0, age=.46, muscle=.62, weight=.30, height=.6, proportions=.7), rasgos={'eyes/*-eye-bag-incr': .5, 'cheek/*-cheek-bones-incr': .5, 'eyes/*-eye-height2-incr': .5}, gesto={**GESTO, 'mouth-open': .6, 'eyebrows-*-down': .8}, piel='young_caucasian_male', pelo='#3a2a1a', calva=.06, cosas=BASE[:1] + [('diente', 'teeth/teeth_shape01')] + BASE[2:] + [('pelo', 'hair/short01'), ('tela', 'clothes/male_casualsuit06'), ('bota', 'clothes/shoes05')],
        ropa=ropa_corredor, es_bajo=bajo, asoma=[muneca, tobillo], antenas=.45, concha=[lomo_(3, .6, .115), hombro(-1, .058)], bajos=[(1.05, .10)], heridas=[((-.02, -.05, 1.51), (.045, .05, .035)), ((.30, .03, 1.33), (.05, .05, .05))],
        rotos=[((-.10, -.11, 1.33), .07), ((.09, -.12, 1.12), .06), ((-.12, -.08, .56), .06), ((.02, .14, 1.25), .08)]),
    'bruto': dict(sem=34, tono=.55, demacrado=.6, cabeza=.95, macro=dict(gender=1.0, age=.62, muscle=1.0, weight=.78, height=.7, proportions=.5), grueso={k: 1.28 for k in GR}, rasgos={'chin/chin-width-incr': .8, 'forehead/forehead-nubian-incr': .5, 'neck/neck-scale-horiz-incr': 1.0, 'eyes/*-eye-push1-in': .8}, gesto={**GESTO, 'mouth-open': .5, 'eyebrows-*-down': 1.0}, piel='middleage_caucasian_male', pelo='#191512', calva=-.05, cosas=BASE + [('pelo', 'hair/short01'), ('tela', 'clothes/male_casualsuit05'), ('bota', 'clothes/shoes03')],
        ropa=ropa_bruto, es_bajo=bajo, asoma=[muneca, tobillo], antenas=.9, caras_concha=3600, concha=[lomo_(5, 1.35, .19), hombro(1, .125, 2.2, 3), hombro(-1, .115, 2.0, 3), garra(1, 1.9, 1.3)], sin=lambda y: (y[:, 0] > .43), bajos=[(1.14, .08), (.16, .07)], heridas=[((-.045, -.075, 1.61), (.030, .05, .028)), ((.03, -.06, 1.745), (.045, .05, .025))],
        rotos=[((.10, -.17, 1.25), .10), ((-.14, -.14, 1.10), .08), ((.16, -.10, .66), .08)]),
}
