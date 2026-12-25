"""Modela la plaza de los capítulos cinco y seis: Plaza de Mayo simplificada, con pirámide, palmeras, la fachada de la Casa Rosada y dos calles de salida con zaguanes.
Uso: python generar_plaza.py <carpeta de texturas> <plaza.glb>
Y = hacia la Casa Rosada, X = a la derecha, Z = arriba. Se entra por Y = 0. Son medidas de juego, no las reales. Los zaguanes y las calles están también en plaza.gd."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, objeto, torno, tubo, exportar

random.seed(82)
REVOQUE = dict(tex='painted_plaster_wall_diff', normal='painted_plaster_wall_nor', trug='painted_plaster_wall_rough')
CEMENTO = dict(tex='concrete_pavement_02_diff', normal='concrete_pavement_02_nor', trug='concrete_pavement_02_rough')
for args in (
    dict(nombre='rosado', tinte=(1.0, .56, .46), **REVOQUE), dict(nombre='rosado_claro', tinte=(1.12, .76, .66), **REVOQUE), dict(nombre='rosado_oscuro', tinte=(.80, .42, .34), **REVOQUE), dict(nombre='pizarra', color=(.045, .050, .060), rug=.55),
    dict(nombre='piedra', tinte=(.92, .84, .70), **REVOQUE), dict(nombre='piedra_gris', tinte=(.66, .65, .61), **REVOQUE), dict(nombre='piedra_cantero', tinte=(1.0, .97, .90), **CEMENTO), dict(nombre='crema', tinte=(1.05, .96, .78), **REVOQUE), dict(nombre='ocre', tinte=(.80, .62, .42), **REVOQUE), dict(nombre='zocalo', tinte=(.52, .50, .46), **CEMENTO),
    dict(nombre='cal', tinte=(1.25, 1.24, 1.18), **REVOQUE), dict(nombre='asfalto', tinte=(.60, .60, .62), tex='asphalt_04_diff', normal='asphalt_04_nor', trug='asphalt_04_rough'), dict(nombre='baldosa', tex='vainillas_color', normal='vainillas_normal', trug='vainillas_rugosidad', tinte=(.66, .76, .90)), dict(nombre='losa', tinte=(1.08, 1.0, .88), **CEMENTO), dict(nombre='cordon', tinte=(.85, .84, .80), **CEMENTO),
    dict(nombre='cesped', tex='leafy_grass_diff', normal='leafy_grass_nor', trug='leafy_grass_rough', tinte=(.50, .82, .36)), dict(nombre='tierra', color=(.050, .034, .022), rug=1.), dict(nombre='cerco', color=(.030, .062, .022), rug=.9), dict(nombre='flor', color=(.55, .05, .04), rug=.7),
    dict(nombre='corteza', tex='bark_platanus_diff', normal='bark_platanus_nor', trug='bark_platanus_rough', tinte=(.62, .52, .42)), dict(nombre='palma', color=(.060, .105, .030), rug=.6), dict(nombre='palma_seca', color=(.20, .135, .060), rug=.9),
    dict(nombre='vidrio_oscuro', color=(.030, .038, .044), rug=.16), dict(nombre='marco', color=(.60, .58, .52), rug=.5), dict(nombre='persiana', color=(.085, .13, .095), rug=.55), dict(nombre='cortina', color=(.16, .17, .165), rug=.5, metal=.4), dict(nombre='madera', color=(.085, .040, .020), rug=.45), dict(nombre='hierro', color=(.018, .024, .020), rug=.45),
    dict(nombre='globo', color=(.74, .72, .66), rug=.25), dict(nombre='bronce', color=(.075, .085, .060), rug=.5, metal=.5), dict(nombre='agua', color=(.030, .048, .045), rug=.04), dict(nombre='sombra', color=(.012, .011, .010), rug=1.), dict(nombre='listón', color=(.055, .085, .045), rug=.6)):
    material(**args)


class Lote:
    """Junta muchas piezas simples en una sola malla por material. M ubica lo que se agrega: U a lo largo, V hacia afuera, Z arriba."""

    def __init__(self, nombre): self.nombre, self.bm, self.M = nombre, {}, Matrix()

    def de(self, mat): return self.bm.setdefault(mat, bmesh.new())

    def caras(self, mat, puntos, caras):
        bm = self.de(mat); V = [bm.verts.new(self.M @ Vector(p)) for p in puntos]
        for c in caras: bm.faces.new([V[i] for i in c])

    def caja(self, mat, u0, u1, v0, v1, z0, z1, sin_fondo=False):
        P = [(u, v, z) for z in (z0, z1) for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))]
        C = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)]
        self.caras(mat, P, C[1 if sin_fondo else 0:])

    def corrida(self, mat, perfil, u0, u1, v=0., z=0.):
        """Moldura: perfil (sale, sube) a lo largo de U, con tapas."""
        n = len(perfil); P = [(u, v + s, z + h) for u in (u0, u1) for s, h in perfil]
        self.caras(mat, P, [(k, k + 1, n + k + 1, n + k) for k in range(n - 1)] + [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))])

    def torno(self, mat, perfil, c, lados=10):
        n = len(perfil); P = [(c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + z) for r, z in perfil for a in (2 * math.pi * k / lados for k in range(lados))]
        self.caras(mat, P, [(i * lados + k, i * lados + (k + 1) % lados, (i + 1) * lados + (k + 1) % lados, (i + 1) * lados + k) for i in range(n - 1) for k in range(lados)])

    def arco(self, mat, u0, u1, z0, z1, c, ancho, arranque, fondo=.45, v=0., lados=12, marco=None, fondo_mat=None):
        """Paño de pared con un hueco de medio punto: frente, intradós y, si se pide, archivolta y fondo."""
        r = ancho / 2; A = [(c - r * math.cos(math.pi * k / lados), arranque + r * math.sin(math.pi * k / lados)) for k in range(lados + 1)]
        if c - r - u0 > .001: self.caras(mat, [(u0, v, z0), (c - r, v, z0), (c - r, v, z1), (u0, v, z1)], [(0, 1, 2, 3)])
        if u1 - c - r > .001: self.caras(mat, [(c + r, v, z0), (u1, v, z0), (u1, v, z1), (c + r, v, z1)], [(0, 1, 2, 3)])
        P = [(a, v, z) for a, z in A] + [(a, v, z1) for a, _ in A]; n = lados + 1; self.caras(mat, P, [(k, k + 1, n + k + 1, n + k) for k in range(lados)])
        B = [(c - r, z0)] + A + [(c + r, z0)]; n = len(B); self.caras(mat, [(a, v, z) for a, z in B] + [(a, v - fondo, z) for a, z in B], [(k, k + 1, n + k + 1, n + k) for k in range(n - 1)])
        if fondo_mat: self.caras(fondo_mat, [(a, v - fondo, z) for a, z in B], [tuple(range(n))])
        if marco:
            g = max(.10, ancho * .09); O = [(c - (r + g) * math.cos(math.pi * k / lados), arranque + (r + g) * math.sin(math.pi * k / lados)) for k in range(lados + 1)]; n = lados + 1; s = v + .07
            self.caras(marco, [(a, s, z) for a, z in A] + [(a, s, z) for a, z in O] + [(a, v, z) for a, z in O] + [(a, v, z) for a, z in A], [(k, k + 1, n + k + 1, n + k) for k in range(lados)] + [(n + k, n + k + 1, 2 * n + k + 1, 2 * n + k) for k in range(lados)] + [(k, k + 1, 3 * n + k + 1, 3 * n + k) for k in range(lados)])
            self.caja(marco, c - .13, c + .13, v, v + .13, arranque + r - .02, arranque + r + g + .14)

    def cerrar(self, uv=2.4):
        """Una malla con todos los materiales. Proyección de caja en metros."""
        me = bpy.data.meshes.new(self.nombre); todo = bmesh.new(); mats = []
        for i, (mat, bm) in enumerate(self.bm.items()):
            mats.append(mat); mapa = {v: todo.verts.new(v.co) for v in bm.verts}
            for f in bm.faces: g = todo.faces.new([mapa[v] for v in f.verts]); g.material_index = i; g.smooth = True
            bm.free()
        todo.normal_update(); capa = todo.loops.layers.uv.verify()
        for f in todo.faces:
            n = f.normal; e = max(range(3), key=lambda k: abs(n[k])); m = ESCALA.get(mats[f.material_index], uv)
            for l in f.loops: p = l.vert.co; l[capa].uv = ((p.y, p.z), (p.x, p.z), (p.x, p.y))[e][0] / m, ((p.y, p.z), (p.x, p.z), (p.x, p.y))[e][1] / m
        bmesh.ops.triangulate(todo, faces=[f for f in todo.faces if len(f.verts) > 4]); todo.to_mesh(me); todo.free()
        for m in mats: me.materials.append(MATS[m])
        me.set_sharp_from_angle(angle=math.radians(32)); o = bpy.data.objects.new(self.nombre, me); bpy.context.scene.collection.objects.link(o); return o


ESCALA = {'baldosa': .64, 'losa': 2.0, 'asfalto': 3.4, 'cesped': 2.6, 'cordon': 1.4, 'zocalo': 1.8}
CORNISA = [(0, 0), (.06, .02), (.10, .10), (.10, .20), (.32, .34), (.46, .38), (.50, .56), (.44, .62), (0, .68)]
IMPOSTA = [(0, 0), (.05, .02), (.07, .10), (.16, .15), (.18, .26), (0, .30)]
def escala(perfil, k): return [(a * k, b * k) for a, b in perfil]


def baranda(L, mat, u0, u1, v, z, alto=.95, paso=.28):
    """Balaustrada de material."""
    L.caja(mat, u0, u1, v - .11, v + .11, z, z + .12); L.caja(mat, u0, u1, v - .13, v + .13, z + alto - .13, z + alto); n = max(1, int((u1 - u0) / paso))
    for k in range(n): L.torno(mat, [(.05, .12), (.085, .30), (.04, .58), (.06, alto - .13)], (u0 + (k + .5) * (u1 - u0) / n, v, z), 6)
    m = max(1, round((u1 - u0) / 3.2))
    for k in range(m + 1): u = u0 + (u1 - u0) * k / m; L.caja(mat, max(u0, u - .16), min(u1, u + .16), v - .15, v + .15, z, z + alto + .04)


def vano(L, pared, u0, u1, z0, z1, c, ancho, a0, a1, fondo=.28, marco='marco', cubre=None, orla=None, arco=False, v=0.):
    """Paño de pared con ventana: hueco, vidrio, hojas y, a veces, la persiana cerrada."""
    x0, x1 = c - ancho / 2, c + ancho / 2
    if arco: L.arco(pared, u0, u1, a0, z1, c, ancho, a1 - ancho / 2, fondo, v, 10, orla, 'vidrio_oscuro'); (L.caras(pared, [(u0, v, z0), (u1, v, z0), (u1, v, a0), (u0, v, a0)], [(0, 1, 2, 3)]) if a0 > z0 + .001 else None)
    else:
        for p, q, r, s in ((u0, x0, z0, z1), (x1, u1, z0, z1), (x0, x1, z0, a0), (x0, x1, a1, z1)):
            if q - p > .001 and s - r > .001: L.caras(pared, [(p, v, r), (q, v, r), (q, v, s), (p, v, s)], [(0, 1, 2, 3)])
        w = v - fondo; L.caras(pared, [(x0, v, a0), (x1, v, a0), (x1, v, a1), (x0, v, a1), (x0, w, a0), (x1, w, a0), (x1, w, a1), (x0, w, a1)], [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
        L.caras('vidrio_oscuro' if cubre is None else cubre, [(x0, w, a0), (x1, w, a0), (x1, w, a1), (x0, w, a1)], [(0, 1, 2, 3)])
    w = v - fondo
    if cubre is None:
        g = .055; alto = a1 - a0
        for a, b in ((x0, x0 + g), (c - g / 2 - .01, c + g / 2 + .01), (x1 - g, x1)): L.caja(marco, a, b, w, w + .05, a0, a1 - (ancho * .5 if arco and a != c - g / 2 - .01 else 0))
        for z in (a0, a0 + alto * .66, a1 - g - (ancho * .5 if arco else 0)): L.caja(marco, x0, x1, w, w + .045, z, z + g)
    elif cubre in ('persiana', 'cortina'):
        for k in range(int((a1 - a0) / .16)): L.caja(cubre, x0, x1, w, w + .025, a0 + k * .16, a0 + k * .16 + .11, True)
    if orla and not arco:
        g = .14
        for a, b in ((x0 - g, x0), (x1, x1 + g)): L.caja(orla, a, b, v, v + .06, a0, a1)
        L.caja(orla, x0 - g, x1 + g, v, v + .07, a1, a1 + g); L.corrida(orla, escala(IMPOSTA, .7), x0 - g - .08, x1 + g + .08, v, a1 + g)
    if orla: L.caja(orla, x0 - .2, x1 + .2, v, v + .16, a0 - .12, a0)


# ---------- Suelo: calles, veredas, senderos y canteros
S = Lote('Suelo')
PLAZA = (-33., 33., 6., 88.); PIR = Vector((0, 46, 0)); LINEA = 48.           # interior de la plaza, centro de la pirámide y línea de edificios
S.caja('asfalto', -112, 112, -14, 124, -.35, -.15)
S.caja('baldosa', -37, 37, 2, 92, -.3, 0.); S.caja('cordon', -37.18, 37.18, 1.82, 92.18, -.3, -.005)
for s in (-1, 1): S.caja('baldosa', *sorted((s * 44.2, s * 48.4)), -14, 124, -.3, .0); S.caja('cordon', *sorted((s * 44.02, s * 48)), -14, 124, -.3, -.005)
S.caja('baldosa', -48, 48, -14, -7.4, -.3, 0.); S.caja('cordon', -48, 48, -14, -7.22, -.3, -.005)
S.caja('losa', -44, 44, 104, 116, -.3, .0); S.caja('cordon', -44, 44, 103.82, 116, -.3, -.005)
CANTEROS = [(x0, x1, y0, y1) for x0, x1 in ((-31, -19.5), (-15.5, -4.2), (4.2, 15.5), (19.5, 31)) for y0, y1 in ((9, 30), (62, 85))] + [(s0, s1, 34, 58) for s0, s1 in ((-31, -17.5), (17.5, 31))]


def cantero(x0, x1, y0, y1):
    """Césped con cordón de piedra y las puntas redondeadas."""
    def borde(d):
        r = 2.2 - d; return [(cx + r * math.cos(a), cy + r * math.sin(a)) for cx, cy, g in ((x1 - 2.2, y1 - 2.2, 0), (x0 + 2.2, y1 - 2.2, 90), (x0 + 2.2, y0 + 2.2, 180), (x1 - 2.2, y0 + 2.2, 270)) for a in (math.radians(g + 15 * k) for k in range(7))]
    A, B = borde(0), borde(.22); n = len(A); S.caras('piedra_cantero', [(*p, 0) for p in A] + [(*p, .20) for p in A] + [(*p, .20) for p in B] + [(*p, .08) for p in B], [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)] + [(n + k, n + (k + 1) % n, 2 * n + (k + 1) % n, 2 * n + k) for k in range(n)] + [(2 * n + k, 2 * n + (k + 1) % n, 3 * n + (k + 1) % n, 3 * n + k) for k in range(n)])
    # Lomo de césped, más alto en el medio
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; anillos = [[(cx + (p[0] - cx) * f, cy + (p[1] - cy) * f, .10 + .30 * (1 - f * f) + .02 * noise.noise(Vector((p[0] * f, p[1] * f, 0)))) for p in B] for f in (1, .85, .6, .3)] ; P = [p for a in anillos for p in a] + [(cx, cy, .4)]
    S.caras('cesped', P, [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(3) for k in range(n)] + [(3 * n + k, 3 * n + (k + 1) % n, 4 * n) for k in range(n)])


for c in CANTEROS: cantero(*c)
# Sendero central de losas y rueda alrededor de la pirámide
S.caja('losa', -3.6, 3.6, 2, 92, -.2, .006)
def disco(mat, r, z, r0=0., n=64):
    if r0: S.caras(mat, [(PIR.x + q * math.cos(a), PIR.y + q * math.sin(a), z) for q in (r0, r) for a in (2 * math.pi * k / n for k in range(n))], [(k, n + k, n + (k + 1) % n, (k + 1) % n) for k in range(n)])
    else: S.caras(mat, [(PIR.x + r * math.cos(a), PIR.y + r * math.sin(a), z) for a in (2 * math.pi * k / n for k in range(n))], [tuple(range(n))])
disco('losa', 12.5, .012); disco('piedra_cantero', 12.5, .016, 12.1); disco('piedra_cantero', 8.2, .016, 7.8)
for k in range(16):
    a = 2 * math.pi * k / 16; d = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-d.y, d.x, 0)) * .09; S.caras('piedra_cantero', [PIR + d * 8.2 - t + Vector((0, 0, .015)), PIR + d * 12.1 - t + Vector((0, 0, .015)), PIR + d * 12.1 + t + Vector((0, 0, .015)), PIR + d * 8.2 + t + Vector((0, 0, .015))], [(0, 1, 2, 3)])
# Sendas peatonales
for y0, y1 in ((-7.2, 1.8), (92.2, 103.8)):
    for k in range(9): S.caja('cal', -4 + k * .95, -3.5 + k * .95, y0 + .4, y1 - .4, -.2, -.143)

# ---------- La pirámide
P = Lote('Piramide'); P.M = Matrix.Translation(PIR)
def cuadrado(mat, perfil, giro=0.):
    """Torno de cuatro lados: perfil (medio lado, altura)."""
    n = len(perfil); Q = [(sx * r, sy * r, z) for r, z in perfil for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    P.caras(mat, Q, [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for i in range(n - 1) for k in range(4)] + [tuple(range(4 * n - 4, 4 * n))])
for k in range(3): cuadrado('piedra_cantero', [(3.5 - k * .42, k * .20), (3.5 - k * .42, k * .20 + .20), (3.08 - k * .42, k * .20 + .20)])
cuadrado('cal', [(2.15, .6), (2.15, 1.05), (2.02, 1.15), (1.78, 1.22), (1.78, 1.32), (1.70, 1.38), (1.70, 4.10), (1.78, 4.16), (1.86, 4.30), (2.06, 4.40), (2.08, 4.58), (1.70, 4.68), (1.42, 4.70), (1.42, 5.20), (1.34, 5.28), (1.22, 5.34), (1.20, 5.5), (.80, 12.6), (.84, 12.66), (.98, 12.78), (1.10, 12.86), (1.12, 13.02), (.92, 13.10), (.78, 13.12), (.76, 13.7), (.70, 13.76), (.55, 13.8)])
for k in range(4):
    R = Matrix.Translation(PIR) @ Matrix.Rotation(k * math.pi / 2, 4, 'Z'); P.M = R
    # Tablero hundido entre pilastras, corona de laureles y sol
    for a, b in ((-1.66, -1.30), (1.30, 1.66)): P.caja('cal', a, b, 1.70, 1.78, 1.42, 4.08)
    for z0, z1 in ((1.42, 1.62), (3.86, 4.08)): P.caja('cal', -1.30, 1.30, 1.70, 1.76, z0, z1)
    for j in range(26): a = 2 * math.pi * j / 26; P.torno('cal', [(.02, -.09), (.085, 0), (.02, .09)], (math.cos(a) * .62, 1.76, 2.75 + math.sin(a) * .62), 5)
    for j in range(20):
        a = 2 * math.pi * j / 20; q = .86 if j % 2 else .70; P.caras('cal', [(math.cos(a - .09) * .30, 1.262 - .0563 * 1.4, 6.9 + math.sin(a - .09) * .30), (math.cos(a) * q, 1.262 - .0563 * 1.4, 6.9 + math.sin(a) * q), (math.cos(a + .09) * .30, 1.262 - .0563 * 1.4, 6.9 + math.sin(a + .09) * .30)], [(0, 1, 2)])
P.M = Matrix.Translation(PIR)
# La figura de arriba: túnica con pliegues, gorro, lanza y escudo
L = 28; tun = []
for r, z, f in ((.46, 13.8, .16), (.44, 14.1, .16), (.36, 14.7, .13), (.29, 15.2, .08), (.25, 15.45, .03), (.31, 15.85, .02), (.30, 16.02, 0), (.17, 16.14, 0), (.085, 16.20, 0), (.08, 16.30, 0)): tun += [(math.cos(a) * r * (1 + f * math.sin(a * 9 + z)), math.sin(a) * r * .8 * (1 + f * math.sin(a * 9 + z)), z) for a in (2 * math.pi * k / L for k in range(L))]
P.caras('cal', tun, [(i * L + k, i * L + (k + 1) % L, (i + 1) * L + (k + 1) % L, (i + 1) * L + k) for i in range(9) for k in range(L)])
P.torno('cal', [(.02, 16.24), (.10, 16.29), (.135, 16.40), (.145, 16.48), (.155, 16.52), (.13, 16.64), (.07, 16.74), (.02, 16.76)], (0, 0, 0), 14); P.torno('cal', [(.02, 15.0), (.36, 15.02), (.36, 15.05), (.02, 15.09)], (0, 0, 0), 4)
def palo(mat, a, b, r0, r1, L_=P, lados=7):
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); u = d.orthogonal().normalized(); w = d.cross(u); L_.caras(mat, [p + (u * math.cos(g) + w * math.sin(g)) * r for p, r in ((a, r0), (b, r1)) for g in (2 * math.pi * k / lados for k in range(lados))], [(k, (k + 1) % lados, lados + (k + 1) % lados, lados + k) for k in range(lados)] + [tuple(range(lados, 2 * lados))])
palo('cal', (.28, 0, 15.95), (.50, -.16, 15.55), .09, .07); palo('cal', (.50, -.16, 15.55), (.60, -.36, 15.95), .07, .05); palo('cal', (.60, -.38, 13.8), (.60, -.38, 17.1), .025, .018); palo('cal', (-.28, 0, 15.95), (-.46, -.05, 15.45), .09, .07); palo('cal', (-.46, -.05, 15.45), (-.50, -.25, 15.15), .07, .05)
P.caras('cal', [(-.56 + math.cos(a) * .30, -.30 + s, 14.75 + math.sin(a) * .46) for s in (-.03, .03) for a in (2 * math.pi * k / 18 for k in range(18))], [tuple(range(18)), tuple(range(35, 17, -1))] + [(k, 18 + k, 18 + (k + 1) % 18, (k + 1) % 18) for k in range(18)])
# Reja baja y cantero con flores
for k in range(4):
    P.M = Matrix.Translation(PIR) @ Matrix.Rotation(k * math.pi / 2, 4, 'Z'); q = 5.0
    P.caja('piedra_gris', -q - .12, q + .12, q - .12, q + .12, 0, .22)
    for z in (.42, .92): P.caja('hierro', -q, q, q - .018, q + .018, z, z + .035)
    for j in range(51): u = -q + j * .2; P.caja('hierro', u - .011, u + .011, q - .011, q + .011, .2, 1.0 if j % 5 else 1.12)
    P.caras('tierra', [(-q, q - .1, .10), (q, q - .1, .10), (3.5, 3.5, .10), (-3.5, 3.5, .10)], [(0, 1, 2, 3)])
    for j in range(150):
        u, v = random.uniform(-4.4, 4.4), random.uniform(3.75, 4.7); t = random.uniform(.05, .10); g = random.uniform(0, 3); z = .1 + random.uniform(.10, .26); m = 'flor' if random.random() < .4 else 'cerco'
        for h in (0, 1.05, 2.1): P.caras(m, [(u, v, z - .10), (u + t * math.cos(g + h * 2), v + t * math.sin(g + h * 2), z), (u + t * .5 * math.cos(g + h * 2 + 1), v + t * .5 * math.sin(g + h * 2 + 1), z + t)], [(0, 1, 2)])
P.cerrar()

# ---------- La Casa Rosada: cuerpos con galerías a los costados de un gran arco
K = Lote('CasaRosada'); FRENTE = 114.; K.M = Matrix.Translation((0, FRENTE, 0)) @ Matrix.Rotation(math.pi, 4, 'Z')   # U crece hacia la izquierda del que mira
PISOS = ((.9, 5.9), (5.9, 11.3), (11.3, 16.0)); TECHO = 16.0


def pabellon(u0, u1, sale, n):
    """Cuerpo que avanza: ventanas de orden distinto en cada piso y mansarda de pizarra."""
    A = K.M.copy(); K.M = A @ Matrix.Translation((0, sale, 0)); p = (u1 - u0) / n
    for i in range(n):
        a, b = u0 + i * p, u0 + (i + 1) * p; c = (a + b) / 2
        vano(K, 'rosado_oscuro', a, b, *PISOS[0], c, 1.45, 1.9, 4.9, .45, orla='rosado_claro', arco=True)
        vano(K, 'rosado', a, b, *PISOS[1], c, 1.40, 6.95, 9.9, .35, orla='rosado_claro', arco=i % 2 == n // 2 % 2); vano(K, 'rosado', a, b, *PISOS[2], c, 1.30, 12.3, 14.8, .32, orla='rosado_claro')
    for u in [u0 + i * p for i in range(n + 1)]:
        s = .22 if u in (u0, u1) else .16; q = min(max(u, u0 + s), u1 - s)
        for z0, z1 in ((6.3, 10.9), (11.7, 15.5)): K.caja('rosado_claro', q - s, q + s, 0, .16, z0, z1); K.caja('rosado_claro', q - s - .06, q + s + .06, 0, .22, z1, z1 + .28); K.caja('rosado_claro', q - s - .05, q + s + .05, 0, .21, z0 - .1, z0 + .2)
        for k in range(8): K.caja('rosado_oscuro', q - s - .07, q + s + .07, 0, .15, .95 + k * .60, .95 + k * .60 + .50)
    fondo = -sale - 6
    for u, g in ((u0, 1), (u1, -1)): K.caras('rosado', [(u, 0, 0), (u, fondo, 0), (u, fondo, TECHO), (u, 0, TECHO)], [(0, 1, 2, 3)])
    # Mansarda con buhardillas y crestería
    h0, h1 = TECHO + 1.05, TECHO + 5.2; B = [(u0 + .1, -.35), (u1 - .1, -.35), (u1 - .1, fondo), (u0 + .1, fondo)]; T = [(u0 + 1.3, -1.7), (u1 - 1.3, -1.7), (u1 - 1.3, fondo), (u0 + 1.3, fondo)]; M_ = [(b[0] + (t[0] - b[0]) * .72, b[1] + (t[1] - b[1]) * .72) for b, t in zip(B, T)]
    K.caras('pizarra', [(*q, TECHO) for q in B] + [(*q, h0 + 1.7) for q in M_] + [(*q, h1) for q in T], [(k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4)] + [(4 + k, 4 + (k + 1) % 4, 8 + (k + 1) % 4, 8 + k) for k in range(4)] + [(8, 9, 10, 11)])
    K.corrida('rosado_claro', escala(IMPOSTA, .8), u0 + 1.1, u1 - 1.1, -1.75, h1 - .1)
    for k in range(int((u1 - u0 - 2.6) / .35)): K.torno('hierro', [(.03, 0), (.03, .34), (.07, .42), (.005, .62)], (u0 + 1.45 + k * .35, -1.7, h1 + .1), 5)
    c = (u0 + u1) / 2; K.caja('rosado_claro', c - 1.0, c + 1.0, -1.6, -.18, h0, h0 + 2.35); K.corrida('rosado_claro', escala(CORNISA, .5), c - 1.1, c + 1.1, -.18, h0 + 2.3)
    K.caras('rosado_claro', [(c - 1.1, -.16, h0 + 2.6), (c + 1.1, -.16, h0 + 2.6), (c, -.16, h0 + 3.35), (c - 1.1, -1.7, h0 + 2.6), (c + 1.1, -1.7, h0 + 2.6), (c, -1.7, h0 + 3.35)], [(0, 1, 2), (0, 2, 5, 3), (1, 4, 5, 2)])
    K.caras('vidrio_oscuro', [(c - .5, -.165, h0 + .45), (c + .5, -.165, h0 + .45), (c + .5, -.165, h0 + 2.0), (c - .5, -.165, h0 + 2.0)], [(0, 1, 2, 3)])
    for a, b, z0, z1 in ((c - .55, c - .47, h0 + .4, h0 + 2.05), (c + .47, c + .55, h0 + .4, h0 + 2.05), (c - .03, c + .03, h0 + .4, h0 + 2.05), (c - .55, c + .55, h0 + .38, h0 + .46), (c - .55, c + .55, h0 + 2.0, h0 + 2.08)): K.caja('marco', a, b, -.18, -.13, z0, z1)
    K.M = A


def galeria(u0, u1, n):
    """Tres pisos de arcos abiertos con barandas y, atrás, puertas en sombra."""
    p = (u1 - u0) / n; W = 2.3
    for i in range(n):
        a, b = u0 + i * p, u0 + (i + 1) * p; c = (a + b) / 2
        K.arco('rosado_oscuro', a, b, .9, 5.9, c, p * .64, 3.75, .55, 0, 14, 'rosado_claro'); K.arco('rosado', a, b, 5.9, 11.3, c, p * .70, 9.0, .5, 0, 14, 'rosado_claro'); K.arco('rosado', a, b, 11.3, 16.0, c, p * .68, 13.9, .5, 0, 14, 'rosado_claro')
        for z, h in ((5.95, .98), (11.35, .92)): baranda(K, 'rosado_claro', c - p * .35, c + p * .35, -.22, z, h)
        K.M = K.M @ Matrix.Translation((0, -W, 0)); vano(K, 'rosado_oscuro', a, b, *PISOS[0], c, 1.5, .95, 4.2, .2, orla=None); vano(K, 'rosado', a, b, *PISOS[1], c, 1.5, 5.95, 9.6, .2, orla='rosado_claro'); vano(K, 'rosado', a, b, *PISOS[2], c, 1.4, 11.35, 14.5, .2, orla='rosado_claro'); K.M = K.M @ Matrix.Translation((0, W, 0))
    for z in (.9, 5.85, 11.25): K.caras('rosado_claro', [(u0, -.5, z + .02), (u1, -.5, z + .02), (u1, -W, z + .02), (u0, -W, z + .02), (u0, -.5, z - .3), (u1, -.5, z - .3), (u1, -W, z - .3), (u0, -W, z - .3)], [(0, 1, 2, 3), (7, 6, 5, 4)])
    for i in range(n + 1):
        u = min(max(u0 + i * p, u0 + .2), u1 - .2)
        for z0, z1 in ((6.3, 10.9), (11.7, 15.5)): K.torno('rosado_claro', [(.24, 0), (.24, .16), (.19, .24), (.175, z1 - z0 - .4), (.20, z1 - z0 - .36), (.27, z1 - z0 - .05), (.27, z1 - z0)], (u, .10, z0), 14); K.caja('rosado_claro', u - .28, u + .28, 0, .40, z1, z1 + .2)
        for k in range(8): K.caja('rosado_oscuro', u - .32, u + .32, 0, .10, .95 + k * .60, .95 + k * .60 + .50)
    baranda(K, 'rosado_claro', u0, u1, .1, TECHO + .68, 1.05, .34)
    K.caras('zocalo', [(u0, 0, TECHO + .6), (u1, 0, TECHO + .6), (u1, -8, TECHO + .6), (u0, -8, TECHO + .6)], [(0, 1, 2, 3)])


CUERPOS = ((-42, -33.5, .9, 3), (-15.5, -7.6, .6, 3), (7.6, 14.6, .6, 3), (33.0, 42, .9, 3))
for c in CUERPOS: pabellon(*c)
galeria(-33.5, -15.5, 5); galeria(14.6, 33.0, 5)
for u0, u1, v in [(a, b, s) for a, b, s, _ in CUERPOS] + [(-33.5, -15.5, 0), (14.6, 33.0, 0)]:
    K.corrida('rosado_claro', IMPOSTA, u0 - .05, u1 + .05, v, 5.65); K.corrida('rosado_claro', IMPOSTA, u0 - .05, u1 + .05, v, 11.05); K.corrida('rosado_claro', CORNISA, u0 - .1, u1 + .1, v, TECHO - .05); K.caja('zocalo', u0 - .06, u1 + .06, v - .6, v + .10, 0, .92)
    for k in range(int((u1 - u0) / .45)): K.caja('rosado_claro', u0 + .1 + k * .45, u0 + .28 + k * .45, v, v + .28, TECHO - .02, TECHO + .22)
# El gran arco: tres pisos de alto, bóveda honda y vidriera al fondo
R0 = 4.6; Z = 10.6; ALTO = 18.6; HONDO = 7.
K.arco('rosado', -7.6, 7.6, 0, ALTO, 0, 2 * R0, Z, HONDO, .35, 28, 'rosado_claro')
for s in (-1, 1):
    for a, b, v in ((5.0, 5.75, .62), (6.6, 7.35, .62)):
        K.caja('rosado_claro', *sorted((s * a, s * b)), .35, v, 1.2, 14.6); K.caja('rosado_claro', *sorted((s * (a - .1), s * (b + .1))), .35, v + .1, 14.6, 15.1); K.caja('zocalo', *sorted((s * (a - .12), s * (b + .12))), .35, v + .12, 0, 1.2)
    K.caras('rosado', [(s * 7.6, .35, 0), (s * 7.6, -8, 0), (s * 7.6, -8, ALTO), (s * 7.6, .35, ALTO)], [(0, 1, 2, 3)])
K.corrida('rosado_claro', escala(IMPOSTA, .9), -R0 - .4, -R0 + .05, .35, Z - .25); K.corrida('rosado_claro', escala(IMPOSTA, .9), R0 - .05, R0 + .4, .35, Z - .25); K.corrida('rosado_claro', CORNISA, -7.75, 7.75, .35, 15.4 + .6); K.corrida('rosado_claro', CORNISA, -7.75, 7.75, .35, ALTO - .1)
K.M = K.M @ Matrix.Translation((0, .35 - HONDO + .02, 0))
for i in range(3):
    c = -3.05 + i * 3.05
    for z0, z1, a1 in ((0, 5.4, 4.5), (5.4, 10.6, 9.6)): vano(K, 'rosado', c - 1.525, c + 1.525, z0, z1, c, 1.9, z0 + .1, a1, .3, orla='rosado_claro', arco=True)
K.corrida('rosado_claro', IMPOSTA, -4.6, 4.6, 0, 5.1); K.corrida('rosado_claro', IMPOSTA, -4.6, 4.6, 0, 10.4)
A = [(R0 * math.cos(math.pi * k / 24), 0, Z + R0 * math.sin(math.pi * k / 24)) for k in range(25)]; K.caras('vidrio_oscuro', [(x * .99, y + .01, z) for x, y, z in A], [tuple(range(25))])
for k in range(1, 8): a = math.pi * k / 8; palo('marco', (0, .05, Z), (R0 * math.cos(a), .05, Z + R0 * math.sin(a)), .05, .05, K, 5)
for q in (1.6, 3.2):
    for k in range(20): a, b = math.pi * k / 20, math.pi * (k + 1) / 20; palo('marco', (q * math.cos(a), .05, Z + q * math.sin(a)), (q * math.cos(b), .05, Z + q * math.sin(b)), .05, .05, K, 5)
K.M = Matrix.Translation((0, FRENTE, 0)) @ Matrix.Rotation(math.pi, 4, 'Z')
# Ático con grupo escultórico y mástil
K.caja('rosado_claro', -4.2, 4.2, -1.6, .2, ALTO + .5, ALTO + 1.5); K.corrida('rosado_claro', escala(CORNISA, .5), -4.3, 4.3, .2, ALTO + 1.4); K.caja('rosado_claro', -1.1, 1.1, -1.2, .0, ALTO + 1.6, ALTO + 2.5)
K.torno('rosado_claro', [(.02, 0), (.62, .1), (.80, .6), (.70, 1.2), (.38, 1.6), (.02, 1.75)], (0, -.5, ALTO + 2.5), 16)
for s in (-1, 1):
    b = Vector((s * 1.9, -.4, ALTO + 1.6)); K.torno('rosado_claro', [(.62, 0), (.66, .5), (.48, .95), (.33, 1.15), (.38, 1.5), (.30, 1.78), (.10, 1.88), (.10, 1.96), (.17, 2.06), (.18, 2.2), (.10, 2.34), (.01, 2.38)], b, 14); palo('rosado_claro', b + Vector((-s * .25, .1, 1.65)), b + Vector((-s * .95, .25, 1.35)), .13, .08, K); palo('rosado_claro', b + Vector((s * .1, .2, .75)), b + Vector((s * .95, .55, .55)), .24, .18, K); palo('rosado_claro', b + Vector((s * .95, .55, .55)), b + Vector((s * 1.05, .6, .0)), .17, .12, K)
    K.torno('rosado_claro', [(.28, 0), (.28, .3), (.12, .42), (.32, .75), (.36, 1.0), (.18, 1.1), (.22, 1.25), (.02, 1.45)], (s * 6.8, -.3, ALTO + .55), 12)
palo('cal', (0, -4, ALTO), (0, -4, ALTO + 12.4), .09, .05, K, 10); K.torno('bronce', [(.02, 0), (.13, .1), (.02, .22)], (0, -4, ALTO + 12.4), 10)
K.caras('zocalo', [(-7.6, .3, ALTO + .5), (7.6, .3, ALTO + .5), (7.6, -8, ALTO + .5), (-7.6, -8, ALTO + .5)], [(0, 1, 2, 3)])
for k in range(3): K.caja('piedra_gris', -5.2, 5.2, .35, 2.0 - k * .42, k * .16, k * .16 + .16)
K.cerrar(2.6)

# ---------- Edificios alrededor
SALIDAS = {'izq': (18., 28.), 'der': (66., 76.)}      # calles de salida, en Y
E = None; CHOQUE = []          # cajas de choque: (x0, x1, y0, y1, z0, z1)
PALETA = (('piedra', 'crema'), ('piedra_gris', 'piedra'), ('crema', 'piedra'), ('ocre', 'crema'), ('piedra', 'piedra_gris'))


def edificio(largo, pisos, estilo, zaguanes=(), hondo=8., detalle=True, tapas=(True, True)):
    """Frente de oficinas de principios de siglo: planta baja con locales cerrados, pisos con balcones y remate."""
    pared, orla = PALETA[estilo % len(PALETA)]; n = max(2, round(largo / 3.3)); p = largo / n; PB = 5.2; H = 3.7
    for i in range(n):
        a, b = i * p, (i + 1) * p; c = (a + b) / 2
        if i in zaguanes: zaguan(a, b, c, PB, pared, orla)
        elif (i + estilo) % 4 == 1: vano(E, pared, a, b, .0, PB, c, 1.5, .1, 3.7, .35, cubre='madera', orla=orla); [E.caja('madera', c + s * .37 - .27, c + s * .37 + .27, -.35, -.30, z0, z1) for s in (-1, 1) for z0, z1 in ((.4, 1.3), (1.6, 3.3))]
        else: vano(E, pared, a, b, .0, PB, c, p * .66, .45, 3.9, .30, cubre='cortina' if (i * 7 + estilo) % 3 else None, orla=orla, arco=False)
        for k in range(pisos):
            z = PB + .3 + k * H; ult = k == pisos - 1; cu = 'persiana' if random.random() < .42 else None; ar = estilo % 2 == 0 and ult
            vano(E, pared, a, b, z, z + H, c, 1.25, z + (.12 if k == 0 or (i % 2 == estilo % 2) else .85), z + 2.85, .26, cubre=None if ar else cu, orla=orla, arco=ar)
            if k == 0 or i % 2 == estilo % 2:
                E.caja(orla, c - .95, c + .95, 0, .62, z - .08, z + .06); [E.caja(orla, c + s * .7 - .08, c + s * .7 + .08, 0, .45, z - .42, z - .08) for s in (-1, 1)]
                if detalle:
                    E.caja('hierro', c - .92, c + .92, .56, .59, z + .92, z + .97); [E.caja('hierro', *sorted((c + s * .92, c + s * .89)), 0, .58, z + .92, z + .97) for s in (-1, 1)]
                    for j in range(14): u = c - .9 + j * 1.8 / 13; E.caja('hierro', u - .010, u + .010, .565, .585, z + .06, z + .92, True)
    z = PB + .3 + pisos * H; E.caras(pared, [(0, 0, PB), (largo, 0, PB), (largo, 0, PB + .3), (0, 0, PB + .3)], [(0, 1, 2, 3)]); E.corrida(orla, IMPOSTA, 0, largo, 0, PB); E.corrida(orla, escala(CORNISA, 1.25), 0, largo, 0, z)
    for k in range(int(largo / .7)): E.caja(orla, .2 + k * .7, .45 + k * .7, 0, .38, z - .02, z + .32)
    for u in [u for u, si in zip((0, largo), tapas) if si]: E.caras(pared, [(u, 0, 0), (u, -hondo, 0), (u, -hondo, z + .8), (u, 0, z + .8)], [(0, 1, 2, 3)])
    E.caja('zocalo', 0, .28, 0, .05, 0, .8); E.caja('zocalo', largo - .28, largo, 0, .05, 0, .8)
    if estilo % 3 == 0:   # mansarda
        E.caras('pizarra', [(0, .1, z + .85), (largo, .1, z + .85), (largo, -1.5, z + 4.2), (0, -1.5, z + 4.2), (0, -hondo, z + 4.2), (largo, -hondo, z + 4.2), (0, -hondo, z + .8), (largo, -hondo, z + .8)], [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4, 6), (1, 7, 5, 2)])
        for i in range(n // 2): c = (2 * i + 1) * p; E.caja(orla, c - .75, c + .75, -1.5, .05, z + .85, z + 2.9); E.caras('vidrio_oscuro', [(c - .45, .06, z + 1.2), (c + .45, .06, z + 1.2), (c + .45, .06, z + 2.6), (c - .45, .06, z + 2.6)], [(0, 1, 2, 3)]); E.corrida(orla, escala(CORNISA, .4), c - .85, c + .85, .05, z + 2.85)
    else:
        baranda(E, orla, 0, largo, .08, z + .84, 1.0, .5); E.caras('zocalo', [(0, 0, z + .8), (largo, 0, z + .8), (largo, -hondo, z + .8), (0, -hondo, z + .8)], [(0, 1, 2, 3)])
    # Choque del frente, con el hueco de cada zaguán
    tramos = []; u = 0.
    for i in sorted(zaguanes): c = (i + .5) * p; tramos.append((u, c - .8)); tramos.append((c - .8, c + .8, -4., -1.75)); u = c + .8
    tramos.append((u, largo))
    for t in tramos:
        v0, v1 = t[2:] if len(t) > 2 else (-4., 0.); q = [E.M @ Vector((a, b, 0)) for a, b in ((t[0], v0), (t[1], v1))]; CHOQUE.append((min(q[0].x, q[1].x), max(q[0].x, q[1].x), min(q[0].y, q[1].y), max(q[0].y, q[1].y), -.5, 5.))


def zaguan(a, b, c, alto, pared, orla):
    """Entrada honda de 1,60 por 1,75: alcanza para esconderse."""
    w, h, f = .8, 3.3, 1.75
    vano(E, pared, a, b, 0, alto, c, 2 * w, 0, h, f, cubre='madera', orla=orla)
    E.caja('piedra_gris', c - w, c + w, -f, .0, -.05, .03)
    for s in (-1, 1):
        E.caja('madera', *sorted((c + s * .04, c + s * .74)), -f, -f + .05, .1, 2.5)
        for z0, z1 in ((.3, 1.0), (1.2, 2.35)): E.caja('madera', *sorted((c + s * .14, c + s * .64)), -f, -f + .085, z0, z1)
        E.torno('bronce', [(.005, 0), (.035, .02), (.035, .06), (.005, .08)], (c + s * .11, -f + .09, 1.05), 8); E.caja('cal', *sorted((c + s * w, c + s * (w - .02))), -f, -.05, 0, 1.15)
    E.caja('marco', c - w, c + w, -f, -f + .07, 2.5, 2.58); E.caras('vidrio_oscuro', [(c - w, -f + .03, 2.58), (c + w, -f + .03, 2.58), (c + w, -f + .03, h), (c - w, -f + .03, h)], [(0, 1, 2, 3)])
    m = E.M @ Vector((c, -f / 2, 0)); d = (E.M.to_3x3() @ Vector((0, 1, 0))); print('ZAGUAN', nombre_zona, [round(v, 2) for v in (m.x, -m.y)], 'mira', (round(d.x), -round(d.y)))


def cuadra(nombre, x, y, giro, tramos, detalle=True, esquina=None):
    """Fila de edificios. Mirando el frente, el primero queda a la derecha. esquina: punta (0 o 1) que ya tapa el frente de la otra calle."""
    global E, nombre_zona
    nombre_zona = nombre; E = Lote(nombre); u = 0.
    for i, (largo, pisos, estilo, *z) in enumerate(tramos): E.M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(giro, 4, 'Z') @ Matrix.Translation((u, 0, 0)); edificio(largo, pisos, estilo, z[0] if z else (), detalle=detalle, tapas=(i or esquina != 0, i < len(tramos) - 1 or esquina != 1)); u += largo
    E.cerrar(2.6)


N, O, Q = math.pi / 2, -math.pi / 2, math.pi        # frentes que miran hacia -X, hacia +X y hacia -Y
izq, der = SALIDAS['izq'], SALIDAS['der']; F = 48.4
cuadra('LadoIzquierdo1', -F, izq[0], O, [(14, 5, 0), (18, 6, 3, (3,))], esquina=0); cuadra('LadoIzquierdo2', -F, 124, O, [(16, 5, 1), (20, 6, 2, (2,)), (15, 4, 0), (17, 6, 4), (124 - 68 - izq[1], 5, 3, (3,))], esquina=1)
cuadra('LadoDerecho1', F, der[1], N, [(18, 5, 2, (2,)), (15, 6, 3), (15, 5, 1)], esquina=0); cuadra('LadoDerecho2', F, -14, N, [(17, 6, 4), (16, 5, 0, (2,)), (15, 6, 1), (18, 4, 3, (3,)), (der[0] - 52, 6, 2)], esquina=1)
cuadra('Atras', -F, -14, 0, [(20, 6, 2), (17, 5, 3, (2,)), (22, 7, 0), (18, 5, 1, (2,)), (2 * F - 77, 6, 4)])
# Calles de salida: vereda angosta de cada lado, zaguanes y un frente que las cierra
V = 1.7; LEJOS = 104.
for nombre, s, (y0, y1) in (('Izquierda', -1, izq), ('Derecha', 1, der)):
    x0, x1 = sorted((s * F, s * LEJOS)); S.caja('baldosa', x0, x1, y0, y0 + V, -.3, 0); S.caja('baldosa', x0, x1, y1 - V, y1, -.3, 0); S.caja('cordon', x0, x1, y0, y0 + V + .16, -.3, -.006); S.caja('cordon', x0, x1, y1 - V - .16, y1, -.3, -.006)
    # La vereda de la plaza se corta en la bocacalle
    S.caja('asfalto', *sorted((s * 44.0, s * (F + .02))), y0 + V + .16, y1 - V - .16, -.2, .004)
    lado_a = [(17, 5, 1, (1, 4)), (19, 6, 0, (2,)), (LEJOS - F - 36, 5, 3, (1,))]; lado_b = [(15, 6, 2, (2,)), (20, 5, 4, (1, 4)), (LEJOS - F - 35, 6, 1, (3,))]
    # Lado sur: mira hacia +Y; lado norte: hacia -Y
    if s < 0: cuadra('Calle%sA' % nombre, -LEJOS, y0, 0, lado_a[::-1], esquina=1); cuadra('Calle%sB' % nombre, -F, y1, Q, lado_b, esquina=0)
    else: cuadra('Calle%sA' % nombre, F, y0, 0, lado_a, esquina=0); cuadra('Calle%sB' % nombre, LEJOS, y1, Q, lado_b[::-1], esquina=1)
    if s < 0: cuadra('Fondo' + nombre, -LEJOS - .01, y1 + 4, O, [(y1 - y0 + 8, 6, 2)], False)
    else: cuadra('Fondo' + nombre, LEJOS + .01, y0 - 4, N, [(y1 - y0 + 8, 6, 2)], False)
# Atrás de la Casa Rosada, lo que se ve por los costados
cuadra('Detras', F, 124, Q, [(24, 6, 1), (2 * F - 48, 3, 2), (24, 7, 4)], False)
S.cerrar()


# ---------- Lo que se repite: palmeras, faroles, bancos y cercos. Una malla de cada una, muchas copias
def copias(o, lugares):
    """Deja el original en el primer lugar y copia el resto compartiendo la malla."""
    for i, (x, y, z, g, e) in enumerate(lugares):
        c = o if i == 0 else o.copy()
        if i: bpy.context.scene.collection.objects.link(c)
        c.location = (x, y, z); c.rotation_euler.z = g; c.scale = (e, e, e)


def palmera(nombre, alto, semilla):
    """Tronco anillado, hojas secas que cuelgan y una copa de hojas largas con sus folíolos."""
    random.seed(semilla); T = Lote(nombre); filas = []; L = 14; n = int(alto / .22); lx, ly = random.uniform(-.5, .5), random.uniform(-.5, .5)
    eje = lambda z: Vector((lx * (z / alto) ** 2, ly * (z / alto) ** 2, z))
    for i in range(n + 1):
        z = alto * i / n; r = (.30 + .16 * math.exp(-z * 1.6)) * (1 - .22 * z / alto) * (1.05 if i % 2 else .97)
        filas += [eje(z) + Vector((math.cos(a) * r, math.sin(a) * r, 0)) for a in (2 * math.pi * k / L for k in range(L))]
    T.caras('corteza', filas, [(i * L + k, i * L + (k + 1) % L, (i + 1) * L + (k + 1) % L, (i + 1) * L + k) for i in range(n) for k in range(L)]); punta = eje(alto)
    T.torno('palma_seca', [(.24, -.9), (.40, -.5), (.46, -.1), (.36, .25), (.05, .5)], punta, 12)
    for j in range(58):
        seca = j >= 48; a = j * 2.39996 + random.uniform(-.1, .1); sube = (1.25 - 1.55 * (j / 48) ** .8) if not seca else -1.15; largo = random.uniform(3.0, 3.7) * (.72 if seca else 1); d = Vector((math.cos(a), math.sin(a), 0)); lado = Vector((-d.y, d.x, 0)); p = punta + d * .22 + Vector((0, 0, .1 if not seca else -.25)); m = 'palma_seca' if seca else 'palma'; P_ = [p.copy()]; ang = sube; K_ = 9
        for k in range(K_): p = p + (d * math.cos(ang) + Vector((0, 0, math.sin(ang)))) * largo / K_; P_.append(p.copy()); ang -= (.17 if not seca else .05) * (1 + k * .10)
        for k in range(K_):
            t = P_[k + 1] - P_[k]; arriba = lado.cross(t).normalized(); T.caras(m, [P_[k] - lado * .022, P_[k] + lado * .022, P_[k + 1] + lado * .018, P_[k + 1] - lado * .018], [(0, 1, 2, 3)])
            if k == 0: continue
            for q in range(5):
                c = P_[k] + t * (q / 5); u = (k + q / 5) / K_; f = .62 * math.sin(math.pi * min(1, .12 + u * .88)) ** .6 * (.7 if seca else 1) + .10
                for s in (-1, 1):
                    e = c + (lado * s * .86 + t.normalized() * .55 + arriba * (.22 if not seca else -.4)).normalized() * f + Vector((0, 0, -.10 * f)); w = t.normalized() * .026; T.caras(m, [c - w, c + w, e], [(0, 1, 2)])
    return T.cerrar(1.1)


random.seed(5); borde = [(x, y) for y in (13, 26, 66, 80) for x in (-25.2, -9.8, 9.8, 25.2)] + [(s * 24.2, y) for s in (-1, 1) for y in (39, 53)]
random.shuffle(borde); PALMAS = [(x + random.uniform(-.8, .8), y + random.uniform(-1.2, 1.2), .15, random.uniform(0, 6.3), random.uniform(.92, 1.1)) for x, y in borde]
for i, alto in enumerate((8.6, 10.2, 7.4)): copias(palmera('Palmera%d' % (i + 1), alto, 11 + i), PALMAS[i::3])
for x, y, *_ in PALMAS: CHOQUE.append((x - .32, x + .32, y - .32, y + .32, -.2, 3.))


def farol():
    T = Lote('Farol'); T.torno('hierro', [(.26, 0), (.26, .12), (.20, .18), (.17, .60), (.21, .68), (.10, .82), (.075, 1.2), (.06, 3.2), (.09, 3.28), (.05, 3.4), (.05, 3.75), (.10, 3.8), (.10, 3.86)], (0, 0, 0), 14); esfera = lambda r, z: [(max(.01, r * math.sin(math.pi * k / 11)), z - r * math.cos(math.pi * k / 11)) for k in range(1, 12)]; T.torno('globo', esfera(.24, 4.09), (0, 0, 0), 20)
    for k in range(4):
        a = k * math.pi / 2; d = Vector((math.cos(a), math.sin(a), 0)); Z_ = Vector((0, 0, 1)); G = [Z_ * 3.05 + d * .05, Z_ * 2.98 + d * .28, Z_ * 3.10 + d * .50, Z_ * 3.28 + d * .54]
        for p, q in zip(G, G[1:]): palo('hierro', p, q, .025, .022, T, 6)
        T.torno('hierro', [(.03, 3.26), (.09, 3.30), (.09, 3.34)], d * .54, 10); T.torno('globo', esfera(.19, 3.52), d * .54, 18)
    return T.cerrar(.6)


FAROLES = [(s * x, y, 0, 0, 1) for s in (-1, 1) for x, y in ((3.0, 7.5), (3.0, 20), (3.0, 72), (3.0, 86), (17.5, 32), (17.5, 60), (34.6, 12), (34.6, 46), (34.6, 80))]
copias(farol(), FAROLES)
for x, y, *_ in FAROLES: CHOQUE.append((x - .2, x + .2, y - .2, y + .2, -.2, 3.))


def banco():
    """Banco de plaza: patas de hierro y listones verdes."""
    T = Lote('Banco')
    for s in (-1, 0, 1):
        x = s * .80
        for a, b in (((x, .20, 0), (x, .22, .44)), ((x, -.22, 0), (x, -.20, .44)), ((x, .24, .43), (x, -.20, .43)), ((x, -.20, .43), (x, -.36, .90))): palo('hierro', a, b, .024, .020, T, 6)
    for k in range(5): T.caja('listón', -.95, .95, -.18 + k * .092, -.11 + k * .092, .45, .475)
    for k in range(4): z = .55 + k * .095; v = -.215 - (z - .43) * .34; T.caja('listón', -.95, .95, v, v + .022, z, z + .07)
    return T.cerrar(.6)


BANCOS = [(s * 14.6, y, 0, g, 1) for s in (-1, 1) for y, g in ((40, s * math.pi / 2), (52, s * math.pi / 2))] + [(s * 17.5, y, 0, g, 1) for s in (-1, 1) for y, g in ((14, s * math.pi / 2), (24, s * math.pi / 2), (70, s * math.pi / 2), (79, s * math.pi / 2))] + [(s * 3.05, y, 0, s * math.pi / 2, 1) for s in (-1, 1) for y in (12, 25, 66, 79)]
copias(banco(), BANCOS)
for x, y, *_ in BANCOS: CHOQUE.append((x - .32, x + .32, y - .95, y + .95, -.2, .85))


def fuente():
    """Pileta redonda con dos platos."""
    T = Lote('Fuente'); T.torno('piedra', [(3.3, 0), (3.3, .22), (3.15, .28), (3.12, .62), (3.28, .70), (3.28, .80), (2.90, .80), (2.88, .30)], (0, 0, 0), 40); T.caras('agua', [(2.9 * math.cos(a), 2.9 * math.sin(a), .60) for a in (2 * math.pi * k / 40 for k in range(40))], [tuple(range(40))])
    T.torno('bronce', [(.62, .3), (.62, .75), (.36, .95), (.28, 1.5), (.42, 1.72), (1.25, 1.95), (1.42, 2.08), (1.36, 2.10), (.30, 1.98), (.20, 2.2), (.18, 2.7), (.28, 2.85), (.66, 3.0), (.74, 3.08), (.20, 3.04), (.12, 3.3), (.17, 3.45), (.01, 3.62)], (0, 0, 0), 28)
    return T.cerrar(1.6)


FUENTES = [(s * 24.2, 46, .10, 0, .92) for s in (-1, 1)]
copias(fuente(), FUENTES)
for x, y, *_ in FUENTES: CHOQUE.append((x - 3.05, x + 3.05, y - 3.05, y + 3.05, -.2, 1.2))


# Cercos recortados en los canteros del medio
H = Lote('Cercos'); random.seed(9)
for x0, x1, y0, y1 in CANTEROS:
    for a, b, c, d in ((x0 + 2.4, x1 - 2.4, y0 + .55, y0 + 1.05), (x0 + 2.4, x1 - 2.4, y1 - 1.05, y1 - .55), (x0 + .55, x0 + 1.05, y0 + 2.4, y1 - 2.4), (x1 - 1.05, x1 - .55, y0 + 2.4, y1 - 2.4)):
        H.caja('cerco', a + .06, b - .06, c + .06, d - .06, .05, .50)
        for k in range(int((b - a) * (d - c) * 130 + ((b - a) + (d - c)) * 60)):
            cara = random.random(); p = Vector((random.uniform(a, b), random.uniform(c, d), random.uniform(.10, .56))); 
            if cara < .4: p.z = .55
            elif b - a > d - c: p.y = random.choice((c, d))
            else: p.x = random.choice((a, b))
            e = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized(); f = e.orthogonal().normalized(); t = random.uniform(.03, .06); H.caras('cerco', [p - e * t, p + f * t * .6, p + e * t], [(0, 1, 2)])
    CHOQUE.append((x0 + .5, x1 - .5, y0 + .5, y1 - .5, -.2, 1.1))
H.cerrar()

# ---------- Choques, en cajas
CHOQUE += [(-5.1, 5.1, PIR.y - 5.1, PIR.y + 5.1, -.2, 1.6), (-42, 42, FRENTE - 1.2, FRENTE + 8, -.5, 6), (-200, 200, -20, 140, -.6, -.15)]
# Las veredas bajan a la calle en rampa: el jugador no se traba en el cordón
VEREDAS = [(-37, 37, 2, 92), (-48.4, 48.4, -15.9, -7.4), (-44, 44, 104, 118)] + [(*sorted((s * 44.2, s * 50.3)), a, b) for s, (y0, y1) in ((-1, izq), (1, der)) for a, b in ((-14, y0 + V), (y1 - V, 124))]
for s, (y0, y1) in ((-1, izq), (1, der)): VEREDAS += [(*sorted((s * F, s * LEJOS)), a, b) for a, b in ((y0 - 1.9, y0 + V), (y1 - V, y1 + 1.9))]
C = Lote('Choques-colonly')
for x0, x1, y0, y1, z0, z1 in CHOQUE: C.caja('sombra', x0, x1, y0, y1, z0, z1)
for x0, x1, y0, y1 in VEREDAS:
    P_ = [(a, b, z) for z, e in ((0, 0), (-.16, .55)) for a, b in ((x0 - e, y0 - e), (x1 + e, y0 - e), (x1 + e, y1 + e), (x0 - e, y1 + e))]; C.caras('sombra', P_, [(0, 1, 2, 3)] + [(4 + k, 4 + (k + 1) % 4, (k + 1) % 4, k) for k in range(4)])
C.cerrar()
exportar(sys.argv[-1])
