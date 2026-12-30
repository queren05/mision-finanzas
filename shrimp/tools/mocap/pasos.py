"""Pasos de los infectados -> los mete en clips.json (después de construye.py): pasos.py"""
from zombi import *
J_ = json.load(open(A + 'clips.json')); C = J_['clips']
for n in [k for k in C if k.startswith(('anda_', 'corre_', 'trota_', 'esprinta_'))]: del C[n]
B_ = {}
def de(f, mn, mx, esp=False):
    if f not in B_: B_[f] = bucle(carga('100style/' + f, (12, 20)), mn, mx)
    c, v = B_[f]; c = Clip(c.D.copy(), c.h.copy(), c.fps); return (c.espejo() if esp else c), v
def mete(n, f, mn, mx, esp=False, **k):
    c, v = zombi(*de(f, mn, mx, esp), **k); P = c.fk(); pt = patina(c, v); c.D = c.D; C[n] = dict(fps=c.fps, bucle=True, vel=float(v), q=np.round(cuat(c.D), 4).tolist(), h=np.round(c.h, 4).tolist()); print(f'{n:12s} {(len(c.D) - 1) / c.fps:.2f} s  {v:.2f} m/s  resbala {pt:.0f} cm/s')
# ---- andar pesado (1 a 1,5 m/s)
mete('anda_1', 'BigSteps_FW', 1.2, 1.9, zanc=1.05, tron=24, caido='Left', hombro=11, tuerce=11, busca=('Right',), tiron=6)
mete('anda_2', 'Heavyset_FW', .9, 1.7, zanc=1.28, tron=30, caido='Right', hombro=8, tuerce=13, cuelga=1.3, ladea=16, abre=.02)
mete('anda_3', 'LeanLeft_FW', .8, 1.5, zanc=1.25, tron=22, caido='Left', hombro=16, tuerce=8, ladea=-14, busca=('Right',), tiron=4)
mete('anda_4', 'LimpRight_FW', .9, 1.6, zanc=1.35, tron=28, caido='Right', hombro=12, tuerce=10, ladea=12, tiron=11, vaiven=1.7)
mete('anda_5', 'BentForward_FW', .8, 1.6, zanc=1.25, tron=34, cab=-8, caido='Left', hombro=6, tuerce=9, busca=('Left', 'Right'), tiron=5, baja=.07)
mete('anda_6', 'Neutral_FW', .9, 1.7, esp=True, zanc=1.35, tron=20, cab=2, caido='Right', hombro=7, tuerce=12, ladea=22, cuelga=1.1, tiron=7)
# ---- trote torpe (2 a 2,6 m/s)
mete('trota_1', 'Drunk_FR', .6, 1.1, zanc=1.22, tron=30, caido='Left', hombro=10, tuerce=14, busca=('Right',), tiron=7, corre=True, baja=.06)
mete('trota_2', 'LimpLeft_FR', .6, 1.0, zanc=1.5, tron=34, caido='Left', hombro=13, tuerce=12, tiron=10, corre=True, baja=.06, ladea=14)
mete('trota_3', 'Heavyset_FR', .7, 1.2, zanc=1.4, tron=28, caido='Right', hombro=8, tuerce=15, busca=('Left', 'Right'), tiron=6, corre=True, baja=.06)
mete('trota_4', 'LeanRight_FR', .6, 1.1, zanc=1.65, tron=32, caido='Right', hombro=14, tuerce=12, busca=('Left',), tiron=7, corre=True, baja=.07, ladea=-12)
# ---- a la carrera (3,3 a 4 m/s)
mete('esprinta_1', 'Angry_FR', .5, .9, zanc=1.45, tron=38, cab=-10, caido='Left', hombro=8, tuerce=16, busca=('Left', 'Right'), tiron=5, corre=True, baja=.08)
mete('esprinta_2', 'Rushed_FR', .5, .9, zanc=1.45, tron=36, cab=-8, caido='Right', hombro=11, tuerce=17, busca=('Left',), tiron=6, corre=True, baja=.08, ladea=12)
mete('esprinta_3', 'Roadrunner_FR', .5, .9, zanc=1.7, tron=40, cab=-10, caido='Left', hombro=10, tuerce=15, cuelga=1.3, tiron=7, corre=True, baja=.08)
# ---- el Bruto: pasos enormes y hombros que mandan
mete('anda_bruto', 'BigSteps_FW', 1.2, 1.9, esp=True, zanc=1.15, tron=26, cab=0, caido='Right', hombro=9, tuerce=18, cuelga=.8, tiron=9, abre=.05, baja=.08, ladea=4)
json.dump(J_, open(A + 'clips.json', 'w'))
