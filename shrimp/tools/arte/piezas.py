"""Piezas para escenarios en Blender. Se trabaja en los ejes de Godot (x, y arriba, z) y se convierte al crear las mallas.
Cada cara lleva: zona (mapa de luz), material, tinte, UV en metros."""
import bpy, math, random
from mathutils import Vector as V, Matrix, noise
ESC = {'muelle': 2.4, 'suelo': 3.2, 'hormigon': 3, 'azulejo': 1.5, 'chapa': 2, 'oxido': 1.8, 'pintura': 2.4, 'madera': 1.6, 'ladrillo': 2.6, 'yeso': 3.4, 'asfalto': 3.4, 'tablas': 2.0, 'red': 1.0, 'persiana': 2.4, 'panel': 2.4, 'papel': .6, 'tela': .8}
class Obra:
    def __init__(s): s.g = {}; s.col = []; s.blanda = []; s.luces = []; s.rng = random.Random(7); s.zona = 'A'; s.puertas = {}; s.puerta = None
    def _b(s, mat):
        k = (s.puerta or s.zona, mat)
        if k not in s.g: s.g[k] = {'v': [], 'f': [], 'uv': [], 'c': [], 's': []}
        return s.g[k]
    def caras(s, vs, fs, mat, tinte=(1, 1, 1), M=None, suave=False, uv=None, mundo=False, esc=None):
        """vs locales; uv por proyección en caja (local si está girado, del mundo si mundo=True)"""
        M = M or Matrix(); b = s._b(mat); n0 = len(b['v']); W = [M @ V(v) for v in vs]; b['v'] += W; e = esc or ESC.get(mat, 1.0)
        off = (0, 0) if mundo else (s.rng.random(), s.rng.random()); P = W if mundo else [V(v) for v in vs]
        var = 1.0 if mundo else s.rng.uniform(.86, 1.08)
        for i, f in enumerate(fs):
            b['f'].append([n0 + k for k in f])
            if uv: q = [uv[i][k] for k in range(len(f))]
            else:
                a, c, d = P[f[0]], P[f[1]], P[f[2]]; n = (c - a).cross(d - a); ax = max(range(3), key=lambda k: abs(n[k]))
                q = [((p.z, p.y) if ax == 0 else (p.x, p.z) if ax == 1 else (p.x, p.y)) for p in (P[k] for k in f)]; q = [(u / e + off[0], w / e + off[1]) for u, w in q]
            b['uv'].append(q); b['c'].append(tuple(t * var for t in tinte)); b['s'].append(suave)
    def caja(s, c, t, mat, tinte=(1, 1, 1), giro=(0, 0, 0), bisel=0.0, col=None, mundo=None, esc=None):
        """c: centro de la base; t: tamaño x,y,z; giro en grados (x, y, z)"""
        x, y, z = t[0] / 2, t[1] / 2, t[2] / 2; M = Matrix.Translation(V(c) + V((0, y, 0))) @ Matrix.Rotation(math.radians(giro[1]), 4, 'Y') @ Matrix.Rotation(math.radians(giro[0]), 4, 'X') @ Matrix.Rotation(math.radians(giro[2]), 4, 'Z')
        if mundo is None: mundo = giro == (0, 0, 0) and max(t) > 3
        if bisel <= 0:
            vs = [(a * x, b * y, d * z) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]
            fs = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        else:
            b = min(bisel, x * .9, y * .9, z * .9); vs = []; ix = {}
            for a in (-1, 1):
                for h in (-1, 1):
                    for d in (-1, 1):
                        ix[a, h, d] = len(vs); vs += [(a * x, h * (y - b), d * (z - b)), (a * (x - b), h * y, d * (z - b)), (a * (x - b), h * (y - b), d * z)]
            I = lambda a, h, d, k: ix[a, h, d] + k; fs = []
            for a in (-1, 1): q = [I(a, -1, -1, 0), I(a, -1, 1, 0), I(a, 1, 1, 0), I(a, 1, -1, 0)]; fs.append(q if a < 0 else q[::-1])
            for h in (-1, 1): q = [I(-1, h, -1, 1), I(1, h, -1, 1), I(1, h, 1, 1), I(-1, h, 1, 1)]; fs.append(q if h < 0 else q[::-1])
            for d in (-1, 1): q = [I(-1, -1, d, 2), I(-1, 1, d, 2), I(1, 1, d, 2), I(1, -1, d, 2)]; fs.append(q if d < 0 else q[::-1])
            for a in (-1, 1):
                for h in (-1, 1): q = [I(a, h, -1, 0), I(a, h, 1, 0), I(a, h, 1, 1), I(a, h, -1, 1)]; fs.append(q if a * h < 0 else q[::-1])
                for d in (-1, 1): q = [I(a, -1, d, 0), I(a, 1, d, 0), I(a, 1, d, 2), I(a, -1, d, 2)]; fs.append(q if a * d > 0 else q[::-1])
            for h in (-1, 1):
                for d in (-1, 1): q = [I(-1, h, d, 1), I(1, h, d, 1), I(1, h, d, 2), I(-1, h, d, 2)]; fs.append(q if h * d < 0 else q[::-1])
            for a in (-1, 1):
                for h in (-1, 1):
                    for d in (-1, 1): q = [I(a, h, d, 0), I(a, h, d, 1), I(a, h, d, 2)]; fs.append(q if a * h * d > 0 else q[::-1])
        # (caras hacia fuera, sea cual sea el orden)
        F = []
        for f in fs:
            p = [V(vs[k]) for k in f]; n = (p[1] - p[0]).cross(p[2] - p[0]); F.append(f if n.dot(sum(p, V()) / len(p)) >= 0 else tuple(f)[::-1])
        s.caras(vs, F, mat, tinte, M, False, None, mundo, esc)
        if col if col is not None else (t[1] > .25 and max(t) > .5 and min(t[0], t[2]) > .1): s.choca(c, t, giro)
    def choca(s, c, t, giro=(0, 0, 0), blanda=False): (s.blanda if blanda else s.col).append((c, t, giro))
    def tubo(s, pts, r, mat, tinte=(1, 1, 1), n=8, tapas=True, cerrado=False, suave=True):
        pts = [V(p) for p in pts]; R = r if isinstance(r, (list, tuple)) else [r] * len(pts); vs = []; fs = []; uv = []; L = 0; N = len(pts); ref = None; e = ESC.get(mat, 1.0)
        for i, p in enumerate(pts):
            d = ((pts[(i + 1) % N] - pts[i - 1]) if cerrado else (pts[min(i + 1, N - 1)] - pts[max(i - 1, 0)])).normalized()
            if ref is None: ref = d.orthogonal().normalized()
            ref = (ref - d * ref.dot(d)).normalized(); b = d.cross(ref)
            for k in range(n): a = 2 * math.pi * k / n; vs.append(p + (ref * math.cos(a) + b * math.sin(a)) * R[i])
        lon = [0]
        for i in range(1, N): lon.append(lon[-1] + (pts[i] - pts[i - 1]).length)
        for i in range(N if cerrado else N - 1):
            j = (i + 1) % N; la, lb = lon[i], lon[j] if j else lon[-1] + .1
            for k in range(n):
                k2 = (k + 1) % n; fs.append((i * n + k, i * n + k2, j * n + k2, j * n + k)); c = 2 * math.pi * max(R[i], .02) / n; uv.append([(k * c / e, la / e), ((k + 1) * c / e, la / e), ((k + 1) * c / e, lb / e), (k * c / e, lb / e)])
        s.caras(vs, fs, mat, tinte, None, suave, uv)
        if tapas and not cerrado: s.caras(vs[:n], [tuple(range(n))[::-1]], mat, tinte); s.caras(vs[-n:], [tuple(range(n))], mat, tinte)
    def cil(s, c, r, h, mat, tinte=(1, 1, 1), n=16, r2=None, col=False):
        s.tubo([c, (c[0], c[1] + h, c[2])], [r, r if r2 is None else r2], mat, tinte, n)
        if col: s.choca(c, (r * 1.7, h, r * 1.7))
    def torno(s, c, perfil, mat, tinte=(1, 1, 1), n=16, M=None):
        """perfil: [(radio, altura)...]"""
        vs = []; fs = []; uv = []; e = ESC.get(mat, 1.0)
        for r, h in perfil:
            for k in range(n): a = 2 * math.pi * k / n; vs.append((math.cos(a) * r, h, -math.sin(a) * r))
        for i in range(len(perfil) - 1):
            for k in range(n):
                k2 = (k + 1) % n; fs.append((i * n + k, i * n + k2, (i + 1) * n + k2, (i + 1) * n + k)); w = 2 * math.pi * max(perfil[i][0], perfil[i + 1][0]) / n; uv.append([(k * w / e, perfil[i][1] / e), ((k + 1) * w / e, perfil[i][1] / e), ((k + 1) * w / e, perfil[i + 1][1] / e), (k * w / e, perfil[i + 1][1] / e)])
        s.caras(vs, fs, mat, tinte, Matrix.Translation(V(c)) @ (M or Matrix()), True, uv)
    def piso(s, x0, z0, x1, z1, y, mat, tinte=(1, 1, 1), paso=2.0, techo=False, col=True):
        nx = max(1, round((x1 - x0) / paso)); nz = max(1, round((z1 - z0) / paso)); vs = [(x0 + (x1 - x0) * i / nx, y, z0 + (z1 - z0) * k / nz) for k in range(nz + 1) for i in range(nx + 1)]; w = nx + 1
        fs = [(k * w + i, (k + 1) * w + i, (k + 1) * w + i + 1, k * w + i + 1) for k in range(nz) for i in range(nx)]
        if techo: fs = [f[::-1] for f in fs]
        s.caras(vs, fs, mat, tinte, None, False, None, True)
        if col: s.choca(((x0 + x1) / 2, y - .5 if not techo else y, (z0 + z1) / 2), (x1 - x0, .5, z1 - z0))
    def muro(s, a, b, alto, gordo, mat, huecos=(), tinte=(1, 1, 1), y0=0, zocalo=None, bisel=0, col=True):
        """de a=(x,z) a b=(x,z) (recto en x o z). huecos: (centro, ancho, y0, y1). zocalo: (material, alto, tinte) en las dos caras"""
        enx = abs(b[0] - a[0]) > abs(b[1] - a[1]); lo, hi = sorted((a[0], b[0]) if enx else (a[1], b[1])); f = a[1] if enx else a[0]
        def tr(u0, u1, v0, v1):
            if u1 - u0 < .01 or v1 - v0 < .01: return
            c = ((u0 + u1) / 2, v0, f) if enx else (f, v0, (u0 + u1) / 2); t = (u1 - u0, v1 - v0, gordo) if enx else (gordo, v1 - v0, u1 - u0); s.caja(c, t, mat, tinte, bisel=bisel, col=col, mundo=True)
            if zocalo and v0 < zocalo[1]:
                h = min(v1, zocalo[1]) - v0; q = (t[0], h, gordo + .05) if enx else (gordo + .05, h, t[2]); s.caja(c, q, zocalo[0], zocalo[2], col=False, mundo=True)
        u = lo
        for c, w, h0, h1 in sorted(huecos):
            tr(u, c - w / 2, y0, y0 + alto); tr(c - w / 2, c + w / 2, y0, h0); tr(c - w / 2, c + w / 2, h1, y0 + alto); u = c + w / 2
        tr(u, hi, y0, y0 + alto)
    def texto(s, t, c, alto, mat, tinte, giro=0, fondo=.05, fuente=None, inclina=0):
        cu = bpy.data.curves.new('t', 'FONT'); cu.body = t; cu.size = alto * 1.4; cu.extrude = fondo / 2; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.resolution_u = 2
        if fuente: cu.font = bpy.data.fonts.load(fuente)
        o = bpy.data.objects.new('t', cu); me = o.to_mesh(); M = Matrix.Translation(V(c)) @ Matrix.Rotation(math.radians(giro), 4, 'Y') @ Matrix.Rotation(math.radians(inclina), 4, 'Z'); s.caras([tuple(v.co) for v in me.vertices], [tuple(p.vertices) for p in me.polygons], mat, tinte, M); o.to_mesh_clear(); bpy.data.objects.remove(o)
    def luz(s, p, color, w, tipo='POINT', r=.15, godot=None, dirc=None, ang=110, area=None, clave=None):
        """w en vatios de Blender; godot=(alcance, energía) crea además una luz en vivo solo para personajes y armas
        clave=(alcance, bruma): lámpara principal; en Ultra es una luz de verdad, con sombras"""
        s.luces.append(dict(p=p, color=color, w=w, tipo=tipo, r=r, godot=godot, d=dirc, ang=ang, area=area, clave=clave))
    # ---- mallas de Blender
    def objetos(s, prefijo=''):
        out = {}
        for (zona, mat), b in s.g.items():
            me = bpy.data.meshes.new(zona + '__' + mat); me.from_pydata([(p.x, -p.z, p.y) for p in b['v']], [], b['f']); me.update()
            nl = len(me.loops); uu = [0.0] * (nl * 2); cc = [1.0] * (nl * 4)
            for f, q, k in zip(me.polygons, b['uv'], b['c']):
                for j, l in enumerate(f.loop_indices): uu[l * 2], uu[l * 2 + 1] = q[j][0], q[j][1]; cc[l * 4:l * 4 + 3] = [min(1, k[0]), min(1, k[1]), min(1, k[2])]
            me.uv_layers.new(name='UVMap'); me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER'); me.uv_layers['UVMap'].data.foreach_set('uv', uu); me.color_attributes['Col'].data.foreach_set('color_srgb', cc)
            me.polygons.foreach_set('use_smooth', b['s']); o = bpy.data.objects.new(me.name, me); bpy.context.scene.collection.objects.link(o)
            m = bpy.data.materials.get(mat) or bpy.data.materials.new(mat); me.materials.append(m); out[zona, mat] = o
        return out
    def choques(s, lista, nombre):
        vs = []; fs = []
        for c, t, g in lista:
            x, y, z = (k / 2 for k in t); M = Matrix.Translation(V(c) + V((0, y, 0))) @ Matrix.Rotation(math.radians(g[1]), 4, 'Y') @ Matrix.Rotation(math.radians(g[0]), 4, 'X') @ Matrix.Rotation(math.radians(g[2]), 4, 'Z'); n = len(vs)
            for a in (-1, 1):
                for b in (-1, 1):
                    for d in (-1, 1): p = M @ V((a * x, b * y, d * z)); vs.append((p.x, -p.z, p.y))
            fs += [tuple(n + k for k in f) for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
        me = bpy.data.meshes.new(nombre); me.from_pydata(vs, [], fs); o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); return o
