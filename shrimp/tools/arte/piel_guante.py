"""Detalle fino de los guantes y la manga (poro, tejido, costuras, roce) sobre ~/shrimp-arte/brazo_{c,n,orm}.png y lo mete en los dos brazos: piel_guante.py"""
import numpy as np, io, json, struct, os
from PIL import Image
from scipy.ndimage import gaussian_filter as G, map_coordinates
from scipy.spatial import cKDTree
A = os.path.expanduser('~/shrimp-arte/'); D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/armas/')
L = lambda n: np.asarray(Image.open(A + f'brazo_{n}.png').convert('RGB')).astype('f4') / 255
c, n, o = L('c'), L('n'), L('orm'); T = c.shape[0]; r = np.random.default_rng(7)
ru = lambda s: (lambda x: x / x.std())(G(r.normal(size=(T, T)).astype('f4'), s, mode='wrap'))
# poro del cuero: celdas con el surco hundido, estiradas por zonas
def celdas(paso):
    k = T // paso; p = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + r.random((k * k, 2))) * paso; g = np.stack(np.meshgrid(np.arange(T), np.arange(T)), -1).reshape(-1, 2).astype('f4'); w = 2.2 * np.stack([ru(9), ru(9)], -1).reshape(-1, 2)
    d, _ = cKDTree(p).query(g + w, k=2, workers=2); return ((d[:, 1] - d[:, 0]) / paso).reshape(T, T).astype('f4')
poro = np.clip(celdas(6) * 2.6, 0, 1); poro2 = np.clip(celdas(15) * 5, 0, 1); y, x = np.mgrid[:T, :T].astype('f4')
punto = np.sin(x * 2 * np.pi / 6 + ru(14) * .5) * np.sin(y * 2 * np.pi / 6 + ru(14) * .5); raya = np.abs(ru(5)); arru = np.clip(1 - np.abs(ru(7) * .8 + ru(3) * .4) * 3.2, 0, 1)
mx, mn = c.max(-1), c.min(-1); cal = G(np.clip((c[..., 0] - c[..., 2] - .035) * 14, 0, 1), 1.2); verde = G(np.clip((c[..., 1] - c[..., 0] - .012) * 40, 0, 1), 2) * (1 - cal); tej = np.clip(1 - cal - verde, 0, 1); rojo = G(np.clip((c[..., 0] - c[..., 1] - .30) * 9, 0, 1), 1)
cue = cal * (1 - rojo)
h = cue * (poro * .42 + poro2 * .28 - arru * .55 + ru(1.1) * .10) + tej * (punto * .16 - arru * .3) + verde * (np.sin(x * 2 * np.pi / 4) * np.sin(y * 2 * np.pi / 4) * .05 + ru(1.2) * .16 - arru * .15)
gx = np.roll(h, -1, 1) - np.roll(h, 1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0); n[..., 0] -= gx * .17; n[..., 1] += gy * .17
v = n * 2 - 1; v[..., 2] = np.maximum(v[..., 2], .2); v /= np.linalg.norm(v, axis=-1, keepdims=True); n = v * .5 + .5
gr = c @ np.array([.3, .59, .11], 'f4'); k = c.copy(); q = cue[..., None] * .55; k = k * (1 - q) + gr[..., None] * np.array([1.10, .98, .82], 'f4') * q
roce = np.clip(ru(26) * .5 + ru(6) * .35 - .25, 0, 1) * cue; k *= (1 - cue * .22)[..., None]; k *= (1 - cue * (1 - poro) * .15 - cue * (1 - poro2) * .07 - cue * arru * .16 - tej * (1 - punto) * .06 - tej * arru * .2 - verde * arru * .08)[..., None]
k += (roce * poro * .13)[..., None] * np.array([1, .9, .74], 'f4'); sucio = np.clip(ru(40) * .5 + ru(9) * .3 - .2, 0, 1); k *= (1 - sucio * .38)[..., None]; k += (tej * np.clip(ru(1.0) - 2.1, 0, 1) * .12)[..., None]
o[..., 1] = np.clip(o[..., 1] + cue * (.10 + (1 - poro) * .16 + roce * .1 - .05) + tej * .06 + sucio * .10, 0, 1)
# el cuero pasa de marrón a negro gastado, con el canto claro donde roza, y costuras dobles
canto = np.clip((gr - G(gr, 22)) * 5.0, 0, 1) * cue; ne = gr[..., None] * np.array([.50, .47, .43], 'f4') + (canto * .20 + roce * .05)[..., None] * np.array([1, .84, .64], 'f4'); k = k * (1 - cue[..., None]) + ne * cue[..., None]
bor = np.clip(1 - np.abs(cal - .5) * 5, 0, 1) * (1 - rojo); hilo = bor * (np.sin((x + y) * 2 * np.pi / 9) > -.2); k = k * (1 - bor[..., None] * .55) + hilo[..., None] * np.array([.20, .17, .12], 'f4') * .6; o[..., 1] = np.clip(o[..., 1] + cue * .06 - canto * .10, .50, 1)
def b(a): f = io.BytesIO(); Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype('u1')).save(f, 'JPEG', quality=92, subsampling=0); return f.getvalue()
N = {'c': b(k), 'n': b(n), 'orm': b(o)}
for l in 'di':
    f = D + f'brazo_{l}.glb'; R = open(f, 'rb').read(); m = struct.unpack('<I', R[12:16])[0]; J = json.loads(R[20:20 + m]); B = R[28 + m:]; quien = {im['bufferView']: im['name'].split('_')[-1] for im in J['images']}; print(quien); out = b''
    for i, w in enumerate(J['bufferViews']):
        z = B[w.get('byteOffset', 0):w.get('byteOffset', 0) + w['byteLength']]; z = N[quien[i]] if i in quien else z; w['byteOffset'] = len(out); w['byteLength'] = len(z); out += z + b'\0' * (-len(z) % 4)
    J['buffers'][0]['byteLength'] = len(out); s = json.dumps(J).encode(); s += b' ' * (-len(s) % 4); open(f, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(s) + len(out)) + struct.pack('<I4s', len(s), b'JSON') + s + struct.pack('<I4s', len(out), b'BIN\0') + out)
Image.fromarray((np.clip(np.hstack([k[600:1200, 600:1200], n[600:1200, 600:1200]]), 0, 1) * 255).astype('u1')).save(os.environ.get('VER', '/dev/null') or 'x', 'JPEG')
