"""Modela el pueblo del capítulo siete: una calle mojada en bajada, casas de madera con techos de chapa, cercos, postes y la bahía. Sigue los cuadros del video que mandó el autor, sin copiar carteles ni marcas.
Uso: python generar_pueblo.py <carpeta de texturas> <pueblo.glb>
Y = hacia donde marcha la columna, X = a la derecha, Z = arriba. alto(y) está repetida en scripts/pueblo.gd."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, exportar

random.seed(1982)
TABLA = dict(tex='tabla_pintada_color', normal='tabla_pintada_normal', trug='tabla_pintada_rugosidad'); CHAPA = dict(tex='chapa_techo_color', normal='chapa_techo_normal', trug='chapa_techo_rugosidad')
REVOQUE = dict(tex='painted_plaster_wall_diff', normal='painted_plaster_wall_nor', trug='painted_plaster_wall_rough')
for args in (
    dict(nombre='tabla_blanca', tinte=(1., 1., 1.), **TABLA), dict(nombre='tabla_crema', tinte=(.98, .90, .72), **TABLA), dict(nombre='tabla_verde', tinte=(.22, .36, .28), **TABLA), dict(nombre='tabla_bordo', tinte=(.34, .085, .075), **TABLA),
    dict(nombre='techo_rojo', tinte=(.50, .115, .095), **CHAPA), dict(nombre='techo_gris', tinte=(.42, .45, .47), **CHAPA), dict(nombre='techo_verde', tinte=(.17, .29, .23), **CHAPA), dict(nombre='techo_negro', tinte=(.12, .125, .13), **CHAPA), dict(nombre='cerco_chapa', tinte=(.92, .86, .74), **CHAPA),
    dict(nombre='revoque_blanco', tinte=(1.35, 1.34, 1.30), **REVOQUE), dict(nombre='revoque_gris', tinte=(.60, .59, .56), **REVOQUE), dict(nombre='ladrillo', tex='brick_wall_006_diff', normal='brick_wall_006_nor', trug='brick_wall_006_rough', tinte=(.80, .62, .55)),
    dict(nombre='calle', color=(.1, .1, .1), rug=.3), dict(nombre='vereda', tex='asphalt_04_diff', normal='asphalt_04_nor', trug='asphalt_04_rough', tinte=(.62, .61, .62)), dict(nombre='cordon', color=(.115, .112, .110), rug=.42), dict(nombre='pasto', color=(.1, .1, .05), rug=.9),
    dict(nombre='blanco', color=(.62, .62, .60), rug=.42), dict(nombre='verde', color=(.030, .085, .055), rug=.38), dict(nombre='marron', color=(.115, .060, .035), rug=.5), dict(nombre='gris', color=(.17, .18, .185), rug=.5), dict(nombre='vidrio', color=(.020, .024, .028), rug=.07), dict(nombre='cortina', color=(.50, .48, .44), rug=.95),
    dict(nombre='poste', tex='weathered_planks_diff', normal='weathered_planks_nor', trug='weathered_planks_rough', tinte=(.62, .60, .58)), dict(nombre='hierro', color=(.030, .032, .034), rug=.5, metal=.4), dict(nombre='mata', color=(.022, .030, .014), rug=.95), dict(nombre='farol', color=(.62, .64, .62), rug=.25),
    dict(nombre='amarillo', color=(.62, .36, .03), rug=.45), dict(nombre='buzon', color=(.42, .03, .03), rug=.35), dict(nombre='jeep', color=(.155, .165, .165), rug=.35), dict(nombre='goma', color=(.012, .012, .012), rug=.85), dict(nombre='cerro', color=(.115, .115, .105), rug=1.), dict(nombre='piedra', color=(.16, .155, .15), rug=.9)):
    material(**args)

MEDIA, VER = 3.6, 1.75                    # media calzada y ancho de la vereda
suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))
def alto(y): return 7.5 * (1 - suave((y + 20) / 150))
AGUA = -1.6
def orilla(y): return 48 - 31 * suave((y - 55) / 60)      # a qué distancia de la calle empieza el agua, a la derecha
def suelo(x, y):
    """Altura del terreno a los costados de la calle."""
    h = alto(y); n = noise.noise(Vector((x * .07, y * .07, 0)))
    if x > 0:
        d = max(0, x - MEDIA - VER); o = orilla(y) - MEDIA - VER; base = h + .10 - .10 * suave(d / 2); return base + (AGUA - 1.4 - base) * suave((d - 2.5) / (o + 3)) + .25 * n * suave(d / 8) * (1 - suave((d - o * .6) / (o * .4)))
    d = max(0, -x - MEDIA - VER); return h + .10 + 1.5 * suave((d - .5) / 5) * (1 - suave((y - 118) / 25)) + 9 * suave((d - 6) / 90) * (1 - .55 * suave((y - 110) / 60)) + .5 * n * suave(d / 12)


class Lote:
    """Junta piezas simples en una sola malla. M ubica lo que se agrega: U a lo ancho del frente, V hacia el fondo, Z arriba."""

    def __init__(self, nombre): self.nombre, self.C, self.M = nombre, [], Matrix()

    def cara(self, mat, pts, uv=None): self.C.append((mat, [self.M @ Vector(p) for p in pts], uv))

    def caja(self, mat, a0, a1, b0, b1, z0, z1, fondo=False):
        P = [(u, v, z) for z in (z0, z1) for u, v in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]
        for c in [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)] + ([(3, 2, 1, 0)] if fondo else []): self.cara(mat, [P[i] for i in c])

    def barra(self, mat, p, q, r, lados=6, r2=None):
        p, q = Vector(p), Vector(q); e = (q - p).normalized(); u = e.orthogonal().normalized(); w = e.cross(u); A = [(math.cos(2 * math.pi * k / lados), math.sin(2 * math.pi * k / lados)) for k in range(lados)]; r2 = r if r2 is None else r2
        a = [p + (u * c + w * s) * r for c, s in A]; b = [q + (u * c + w * s) * r2 for c, s in A]
        for k in range(lados): self.cara(mat, [a[k], a[(k + 1) % lados], b[(k + 1) % lados], b[k]])
        self.cara(mat, b); self.cara(mat, a[::-1])

    def cerrar(self, angulo=30):
        bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); mats = []; V = {}
        def v(p):
            k = (round(p.x, 4), round(p.y, 4), round(p.z, 4))
            if k not in V: V[k] = bm.verts.new(p)
            return V[k]
        for mat, pts, uv in self.C:
            if mat not in mats: mats.append(mat)
            vs = [v(p) for p in pts]
            if len(set(vs)) < 3: continue
            try: f = bm.faces.new(vs)
            except ValueError: continue
            f.material_index = mats.index(mat); f.smooth = True; f.normal_update(); n = f.normal; e = max(range(3), key=lambda k: abs(n[k])); m = ESCALA.get(mat, 1.6)
            for l, t in zip(f.loops, uv or [None] * len(pts)):
                p = l.vert.co; l[capa].uv = t if t else (((p.y, p.z), (p.x, p.z), (p.x, p.y))[e][0] / m, ((p.y, p.z), (p.x, p.z), (p.x, p.y))[e][1] / m)
        me = bpy.data.meshes.new(self.nombre); bm.to_mesh(me); bm.free()
        for m in mats: me.materials.append(MATS[m])
        me.set_sharp_from_angle(angle=math.radians(angulo)); o = bpy.data.objects.new(self.nombre, me); bpy.context.scene.collection.objects.link(o); return o


ESCALA = {'tabla_blanca': 1.28, 'tabla_crema': 1.28, 'tabla_verde': 1.28, 'tabla_bordo': 1.28, 'vereda': 2.4, 'cerco_chapa': 1.22, 'revoque_blanco': 3., 'ladrillo': 1.2, 'poste': 1.1}


def lugar(x, y, giro=0., z=None): return Matrix.Translation((x, y, alto(y) if z is None else z)) @ Matrix.Rotation(math.radians(giro), 4, 'Z')


# ---------- Partes de una casa. El frente mira a -V; W es el ancho y F el fondo

def ventana(L, u, z, w, h, marco, v=0., cortina=True, partes=(2, 2), eje='v', signo=-1):
    """Ventana de madera saliente. eje 'v': en el frente o el fondo; 'u': en un costado, y ahí u es la posición a lo largo del fondo."""
    M0 = L.M
    if eje == 'u': L.M = M0 @ Matrix.Translation((v, 0, 0)) @ Matrix.Rotation(math.pi / 2 * -signo, 4, 'Z'); u = u * -signo; v = 0; s = -1
    else: s = signo
    def c(mat, a0, a1, d0, d1, z0, z1): b = sorted((v + s * d0, v + s * d1)); L.caja(mat, a0, a1, b[0], b[1], z0, z1, True)
    g = .10; c(marco, u - w / 2 - g, u - w / 2, 0, .065, z - .02, z + h + g); c(marco, u + w / 2, u + w / 2 + g, 0, .065, z - .02, z + h + g); c(marco, u - w / 2, u + w / 2, 0, .065, z + h, z + h + g); c(marco, u - w / 2 - g - .04, u + w / 2 + g + .04, 0, .12, z - .09, z - .02)
    p = v + s * .012; P = [(u - w / 2, p, z - .02), (u + w / 2, p, z - .02), (u + w / 2, p, z + h), (u - w / 2, p, z + h)]; L.cara('vidrio', P if s < 0 else P[::-1])
    if cortina:
        for a in (-1, 1):
            q = v + s * .016; b = sorted((u + a * w / 2, u + a * w * random.uniform(.18, .34))); P = [(b[0], q, z), (b[1], q, z), (b[1], q, z + h), (b[0], q, z + h)]; L.cara('cortina', P if s < 0 else P[::-1])
    for k in range(1, partes[0]): x = u - w / 2 + w * k / partes[0]; c('blanco', x - .016, x + .016, .012, .040, z, z + h)
    for k in range(1, partes[1]): y = z + h * k / partes[1]; c('blanco', u - w / 2, u + w / 2, .012, .046 if k * 2 == partes[1] else .036, y - .020, y + .020)
    L.M = M0


def puerta(L, u, z, mat, marco, w=.92, h=2.02, v=0.):
    for a, b, c, d in ((u - w / 2 - .11, u - w / 2, z, z + h + .11), (u + w / 2, u + w / 2 + .11, z, z + h + .11), (u - w / 2, u + w / 2, z + h, z + h + .11)): L.caja(marco, a, b, v - .07, v, c, d, True)
    L.caja(mat, u - w / 2, u + w / 2, v - .025, v, z, z + h)
    for zz, hh in ((.16, .62), (.92, .92)):
        for s in (-1, 1): L.caja(mat, u + s * w * .23 - w * .17, u + s * w * .23 + w * .17, v - .042, v, z + zz, z + zz + hh)
    L.caja('hierro', u + w * .36, u + w * .42, v - .085, v, z + 1.0, z + 1.05); L.caja('piedra', u - w / 2 - .2, u + w / 2 + .2, v - .42, v, z - 1.2, z - .03)


def casa(L, W, F, H, pared, techo, orla, cumbre='u', alza=.62, z0=.35, vuelo=.28, frente=(), fondo=(), izq=(), der=(), puertas=(), chimeneas=(), hojas='blanco', cortinas=True):
    """Casa con zócalo, techo a dos aguas y orlas. cumbre 'u': el alero da al frente; 'v': el mojinete da al frente. alza: pendiente.
    frente, fondo, izq, der: ventanas (posición, altura, ancho, alto). puertas: (posición, color)."""
    L.caja('piedra', .06, W - .06, .06, F - .06, -2.6, z0); Z, T = z0, z0 + H
    L.cara(pared, [(0, 0, Z), (W, 0, Z), (W, 0, T), (0, 0, T)]); L.cara(pared, [(W, F, Z), (0, F, Z), (0, F, T), (W, F, T)]); L.cara(pared, [(W, 0, Z), (W, F, Z), (W, F, T), (W, 0, T)]); L.cara(pared, [(0, F, Z), (0, 0, Z), (0, 0, T), (0, F, T)])
    luz = F if cumbre == 'u' else W; C = T + luz / 2 * alza; g = .055
    if cumbre == 'u': L.cara(pared, [(W, 0, T), (W, F, T), (W, F / 2, C)]); L.cara(pared, [(0, F, T), (0, 0, T), (0, F / 2, C)])
    else: L.cara(pared, [(0, 0, T), (W, 0, T), (W / 2, 0, C)]); L.cara(pared, [(W, F, T), (0, F, T), (W / 2, F, C)])
    # Faldones con espesor, apoyados un poco arriba de la pared; las ondas bajan por la pendiente
    largo = (W if cumbre == 'u' else F) + 2 * vuelo; paso = math.hypot(luz / 2 + vuelo, (luz / 2 + vuelo) * alza)
    for s in (-1, 1):
        def P(a, b, d=0.):      # a: a lo largo de la cumbre; b: de la cumbre (0) al alero (1); d: espesor
            t = s * b * (luz / 2 + vuelo); z = C - abs(t) * alza + d; return (a - vuelo, F / 2 + t, z) if cumbre == 'u' else (W / 2 + t, a - vuelo, z)
        U = [(0, 0), (largo / 1.22, 0), (largo / 1.22, paso / 1.22), (0, paso / 1.22)]; q = [P(0, 0, g), P(largo, 0, g), P(largo, 1, g), P(0, 1, g)]; ab = [P(0, 0), P(largo, 0), P(largo, 1), P(0, 1)]; gira = (s > 0) == (cumbre == 'u')
        L.cara(techo, q[::-1] if gira else q, U[::-1] if gira else U); L.cara(orla, ab if gira else ab[::-1])
        for i, j in ((0, 1), (1, 2), (2, 3), (3, 0)): L.cara(techo if i == 0 else orla, [ab[i], ab[j], q[j], q[i]] if gira else [ab[j], ab[i], q[i], q[j]])
        # Tabla del mojinete y canaleta
        for a in (0, largo): A, B = P(a, 0, -.02), P(a, 1, -.02); d = Vector((0, 0, .17)); e = Vector(((1 if a else -1) * .025, 0, 0) if cumbre == 'u' else (0, (1 if a else -1) * .025, 0)); A, B = Vector(A), Vector(B); X = [A - d, B - d, B + d * .45, A + d * .45]; Y = [p + e for p in X]; L.cara(orla, Y); L.cara(orla, X[::-1]); [L.cara(orla, [X[i], X[(i + 1) % 4], Y[(i + 1) % 4], Y[i]]) for i in range(4)]
        A, B = Vector(P(.02, 1, -.03)), Vector(P(largo - .02, 1, -.03)); L.barra(orla, A, B, .055, 6)
    # Cumbrera y esquineros
    A, B = ((-vuelo, F / 2, C + g), (W + vuelo, F / 2, C + g)) if cumbre == 'u' else ((W / 2, -vuelo, C + g), (W / 2, F + vuelo, C + g)); L.barra(techo, A, B, .07, 6)
    for u, v in ((0, 0), (W, 0), (0, F), (W, F)): L.caja(orla, u - .07 if u == 0 else u - .06, u + .06 if u == 0 else u + .07, v - .07 if v == 0 else v - .06, v + .06 if v == 0 else v + .07, Z, T)
    L.barra(orla, (.16, -.09, Z), (.16, -.09, T - .1), .035)      # bajada de agua
    for v_, lista, eje, sg in ((0, frente, 'v', -1), (F, fondo, 'v', 1), (0, izq, 'u', -1), (W, der, 'u', 1)):
        for u, z, w, h in lista: ventana(L, u, Z + z, w, h, orla if orla != 'blanco' else hojas, v_, cortinas, (3 if w > 1.2 else 2, 4 if h > 1.2 else 2), eje, sg)
    for u, c in puertas: puerta(L, u, Z, c, orla)
    for u, v in chimeneas:
        L.caja('ladrillo', u - .32, u + .32, v - .26, v + .26, T, C + .95); L.caja('piedra', u - .38, u + .38, v - .32, v + .32, C + .95, C + 1.05)
        for d in (-.15, .15): L.barra('ladrillo', (u + d, v, C + 1.05), (u + d, v, C + 1.38), .10, 8, .08)


# ---------- Calle, veredas y terreno

S = Lote('Calle'); YS = [-60 + 2 * k for k in range(171)]      # hasta y = 280
for a, b in zip(YS, YS[1:]):
    za, zb = alto(a), alto(b); n = 6
    for k in range(n): x0, x1 = -MEDIA + 7.2 * k / n, -MEDIA + 7.2 * (k + 1) / n; lomo = lambda x: -.05 * (x / MEDIA) ** 2; S.cara('calle', [(x0, a, za + lomo(x0)), (x1, a, za + lomo(x1)), (x1, b, zb + lomo(x1)), (x0, b, zb + lomo(x0))], [(k / n, a / 14.4), ((k + 1) / n, a / 14.4), ((k + 1) / n, b / 14.4), (k / n, b / 14.4)])
    for s in (-1, 1):
        if s < 0 and b > 146: ver = False      # a la izquierda la vereda termina en el cruce
        else: ver = True
        x0, x1, x2 = s * MEDIA, s * (MEDIA + .16), s * (MEDIA + VER); c = [(x0, -.12), (x0, .085), (x0 + s * .02, .10), (x1, .10)]
        if not ver: c = [(x0, -.12), (x0, .02), (x0 + s * .02, .03), (x1, .03)]
        for (p, h), (q, i) in zip(c, c[1:]): f = [(p, a, za + h), (q, a, za + i), (q, b, zb + i), (p, b, zb + h)]; S.cara('cordon', f if s > 0 else f[::-1])
        f = [(x1, a, za + .095), (x2, a, za + .11), (x2, b, zb + .11), (x1, b, zb + .095)]
        if ver: S.cara('vereda', f if s > 0 else f[::-1])
S.cerrar(50)

T = Lote('Terreno'); XD = [0, .6, 1.5, 3, 5, 8, 11, 15, 20, 26, 33, 42, 55, 75]
for s in (-1, 1):
    for a, b in zip(YS[::2], YS[2::2]):
        X = [s * (MEDIA + (VER if s > 0 or a < 146 else .16) + d) for d in XD] + ([s * 120, s * 190] if s < 0 else [])
        for p, q in zip(X, X[1:]): f = [(p, a, suelo(p, a)), (q, a, suelo(q, a)), (q, b, suelo(q, b)), (p, b, suelo(p, b))]; T.cara('pasto', f if s > 0 else f[::-1])
T.cerrar(180)

# ---------- Lado derecho
D = Lote('Derecha'); BL = 5.55      # línea de los frentes
def en(y, W, x=BL, giro=90): D.M = lugar(x, y + W, -90)      # el frente (−V) mira a la calle; U corre en contra de la marcha
# Largo, de techo rojo y puerta verde, donde arranca la columna
en(-19, 16); casa(D, 16, 7.5, 2.7, 'tabla_blanca', 'techo_rojo', 'verde', 'u', .60, frente=[(2.2, .85, 1.7, 1.25), (5.0, .85, 1.7, 1.25), (12.8, .85, 1.7, 1.25)], izq=[(2.2, .85, 1., 1.25), (5.2, .85, 1., 1.25)], der=[(3.7, .85, 1.2, 1.25)], puertas=[(8.6, 'verde')], chimeneas=[(4, 3.75), (12, 3.75)])
# El edificio grande, blanco, de dos pisos
en(1.5, 23, BL + .25); W, F, H = 23, 12, 8.2; D.caja('revoque_blanco', 0, W, 0, F, -2.6, H); D.caja('revoque_blanco', -.12, W + .12, -.12, F + .12, H - .55, H + .05); D.caja('gris', -.05, W + .05, -.05, F + .05, -2.6, .45)
for k in range(8):
    u = 1.0 + 3.0 * k
    D.caja('revoque_blanco', u - .24, u + .24, -.22, 0, .3, H - .55)
    if k < 7:
        for z in (1.25, 4.75): ventana(D, u + 1.5, z, 1.5, 2.0, 'gris', 0., k % 3 != 1, (3, 4))
for v in (2.4, 6., 9.6):
    for z in (1.25, 4.75): ventana(D, v, z, 1.3, 2.0, 'gris', 0., True, (3, 4), 'u', -1); ventana(D, v, z, 1.3, 2.0, 'gris', W, True, (3, 4), 'u', 1)
# Una casa crema más atrás, con un patio donde está el camión
D.M = lugar(19, 39.5, -90, suelo(19, 34)); casa(D, 9, 6.5, 2.6, 'tabla_crema', 'techo_verde', 'verde', 'u', .8, frente=[(2, .85, 1.1, 1.3), (7, .85, 1.1, 1.3)], izq=[(3.2, .85, 1., 1.3)], der=[(3.2, .85, 1., 1.3)], puertas=[(4.5, 'marron')], chimeneas=[(2.2, 3.2)])
# Tres casas de madera blanca, con el techo muy inclinado
en(40.5, 9.5); casa(D, 9.5, 8, 2.9, 'tabla_blanca', 'techo_gris', 'gris', 'u', .95, frente=[(1.9, .8, 1.1, 1.4), (7.6, .8, 1.1, 1.4)], izq=[(2.2, .8, 1., 1.4), (5.8, .8, 1., 1.4), (4., 3.9, .9, .8)], der=[(2.2, .8, 1., 1.4), (5.8, .8, 1., 1.4), (4., 3.9, .9, .8)], puertas=[(4.75, 'gris')], chimeneas=[(1.6, 4)])
en(53, 11.5); casa(D, 11.5, 7, 2.6, 'tabla_blanca', 'techo_gris', 'gris', 'u', .72, frente=[(2, .8, 1.3, 1.25), (9.6, .8, 1.3, 1.25)], izq=[(3.5, .8, 1.1, 1.25)], der=[(3.5, .8, 1.1, 1.25)], puertas=[(6, 'marron')], chimeneas=[(9.5, 3.5)])
en(67.5, 8); casa(D, 8, 9, 3.0, 'tabla_blanca', 'techo_rojo', 'marron', 'v', .85, frente=[(1.7, .8, 1.2, 1.4), (6.3, .8, 1.2, 1.4), (4, 3.6, 1., 1.)], izq=[(2.5, .8, 1.1, 1.4), (6.5, .8, 1.1, 1.4)], der=[(2.5, .8, 1.1, 1.4), (6.5, .8, 1.1, 1.4)], puertas=[(4, 'blanco')], chimeneas=[(4, 5)])
# El largo de techo rojo con orlas verdes y su entrada
en(79, 19); casa(D, 19, 7, 2.6, 'tabla_blanca', 'techo_rojo', 'verde', 'u', .62, frente=[(2.3, 1.0, 2.6, 1.0), (6.0, 1.0, 2.6, 1.0), (13.0, 1.0, 2.6, 1.0)], izq=[(3.5, .85, 1.1, 1.25)], der=[(3.5, .85, 1.1, 1.25)], chimeneas=[(10, 3.5)])
D.M = lugar(BL - .55, 79 + 3.6, -90); casa(D, 2.6, 2.6, 2.45, 'tabla_blanca', 'techo_rojo', 'verde', 'v', .85, vuelo=.16, puertas=[(1.3, 'verde')])
# Casita de techo rojo y más techos abajo, cerca del agua
D.M = lugar(13.5, 112, -90, suelo(13, 107)); casa(D, 7.5, 5.5, 2.4, 'tabla_blanca', 'techo_rojo', 'gris', 'u', .8, frente=[(1.8, .8, 1., 1.2), (5.7, .8, 1., 1.2)], der=[(2.7, .8, 1., 1.2)], izq=[(2.7, .8, 1., 1.2)], puertas=[(3.7, 'verde')], chimeneas=[(1.4, 2.7)])
for x, y, W, F, techo, pared in ((26, 12, 9, 6, 'techo_verde', 'tabla_crema'), (27, 62, 8, 6, 'techo_gris', 'tabla_blanca'), (25, 82, 7, 5, 'techo_negro', 'tabla_verde')): D.M = lugar(x, y + W, -90, suelo(x, y + W / 2) + .3); casa(D, W, F, 2.5, pared, techo, 'gris', random.choice('uv'), .75, frente=[(1.6, .8, 1., 1.2), (W - 1.6, .8, 1., 1.2)], izq=[(F / 2, .8, 1., 1.2)], der=[(F / 2, .8, 1., 1.2)], chimeneas=[(W / 2, F / 2)])
# El galpón verde junto al agua, con un tambor arriba
D.M = lugar(6.6, 158, -90); casa(D, 7, 3.6, 2.1, 'tabla_verde', 'techo_verde', 'verde', 'u', .30, z0=.1, puertas=[(5.4, 'verde')]); D.barra('blanco', (2.2, 1.8, 2.9), (2.2, 1.8, 3.6), .30, 14)
D.cerrar()

# ---------- Lado izquierdo: paredón bajo de chapa, galpón bordó y casas en la loma
I = Lote('Izquierda')
def casa_loma(x, y, W, F, giro, **k): I.M = lugar(x, y, giro, suelo(x, y) + .35); casa(I, W, F, **k)
V2 = lambda W: [(1.7, .8, 1.1, 1.3), (W - 1.7, .8, 1.1, 1.3)]
casa_loma(-24, 3, 10, 7, 90, H=2.8, pared='tabla_crema', techo='techo_gris', orla='gris', cumbre='u', alza=.8, frente=V2(10), izq=[(3.5, .8, 1., 1.3)], der=[(3.5, .8, 1., 1.3)], puertas=[(5, 'verde')], chimeneas=[(1.5, 3.5), (8.5, 3.5)])
casa_loma(-33, 24, 12, 7, 84, H=2.7, pared='tabla_blanca', techo='techo_verde', orla='verde', cumbre='u', alza=.7, frente=V2(12), izq=[(3.5, .8, 1., 1.3)], der=[(3.5, .8, 1., 1.3)], puertas=[(6, 'verde')], chimeneas=[(3, 3.5)])
casa_loma(-22, 43, 9, 7, 92, H=3.0, pared='tabla_blanca', techo='techo_negro', orla='gris', cumbre='v', alza=.85, frente=V2(9), izq=[(3.5, .8, 1., 1.3)], der=[(3.5, .8, 1., 1.3)], puertas=[(4.5, 'marron')], chimeneas=[(4.5, 5)])
casa_loma(-46, 52, 11, 7, 96, H=2.7, pared='tabla_crema', techo='techo_rojo', orla='gris', cumbre='u', alza=.75, frente=V2(11), der=[(3.5, .8, 1., 1.3)], puertas=[(5.5, 'gris')], chimeneas=[(9, 3.5)])
casa_loma(-26, 84, 10, 6.5, 88, H=2.6, pared='tabla_blanca', techo='techo_gris', orla='gris', cumbre='u', alza=.8, frente=V2(10), izq=[(3.2, .8, 1., 1.3)], der=[(3.2, .8, 1., 1.3)], puertas=[(5, 'verde')], chimeneas=[(5, 3.2)])
casa_loma(-42, 104, 9, 6.5, 90, H=2.6, pared='tabla_blanca', techo='techo_rojo', orla='blanco', cumbre='v', alza=.8, frente=V2(9), izq=[(3.2, .8, 1., 1.3)], puertas=[(4.5, 'verde')], chimeneas=[(4.5, 4)], hojas='gris')
for k in range(16): x, y = -random.uniform(52, 150), random.uniform(-30, 250); W = random.uniform(8, 11); casa_loma(x, y, W, 6.5, random.uniform(70, 110), H=2.6, pared=random.choice(('tabla_blanca', 'tabla_blanca', 'tabla_crema')), techo=random.choice(('techo_gris', 'techo_verde', 'techo_rojo', 'techo_negro')), orla='gris', cumbre=random.choice('uv'), alza=.75, frente=V2(W), chimeneas=[(W / 2, 3.2)])
I.M = lugar(-6.6, 60, 90, alto(64) + .3); casa(I, 8.5, 4, 2.7, 'tabla_bordo', 'techo_negro', 'marron', 'u', .18, z0=.2, vuelo=.12, frente=[(2, 1.3, .9, .8), (6.4, 1.3, .9, .8)], izq=[(2, 1.3, .9, .8)], puertas=[(4.2, 'marron')])
I.cerrar()

# ---------- Cercos, postes y matas
Q = Lote('Cercos'); X0 = MEDIA + VER + .06
for a in range(-60, 58, 2):      # paredón de chapa clara, con su tapa de madera, escalonado con la bajada
    y0, y1 = a, a + 2; z = alto(a + 1); Q.caja('cerco_chapa', -X0 - .05, -X0, y0, y1, z - .4, z + 1.28); Q.caja('blanco', -X0 - .09, -X0 + .04, y0, y1, z + 1.28, z + 1.34, True); Q.caja('poste', -X0 - .16, -X0 - .05, y0 - .05, y0 + .06, z - .4, z + 1.40)
def tablitas(L, x, y0, y1, lado, alto_=1.05, paso=.155, mat='blanco'):
    """Cerco de tablitas en punta. Las cajas van sin bisel: son muchas."""
    n = int((y1 - y0) / paso)
    for k in range(n):
        y = y0 + k * paso; z = suelo(x, y) if abs(x) > X0 + .5 else alto(y) + .1; h = alto_ + random.uniform(-.015, .015); t = random.uniform(-.012, .012); p = [(y - .040, z + .06), (y + .040, z + .06), (y + .040 + t, z + h - .06), (y + t, z + h), (y - .040 + t, z + h - .06)]; A = [(x, a, b) for a, b in p]; B = [(x + .02, a, b) for a, b in p]
        L.cara(mat, A[::-1]); L.cara(mat, B); [L.cara(mat, [A[i], A[(i + 1) % 5], B[(i + 1) % 5], B[i]]) for i in range(5)]
        if k % 13 == 0: L.caja(mat, x + .02, x + .11, y - .045, y + .045, z - .2, z + h * .97)
    for k in range(int((y1 - y0) / 2)):
        a, b = y0 + 2 * k, min(y1, y0 + 2 * k + 2); f = lambda y: suelo(x, y) if abs(x) > X0 + .5 else alto(y) + .1
        for h in (.30, .80): P = [(x + d, y, f(y) + h + e) for y in (a, b) for d, e in ((.02, 0), (.055, 0), (.055, .07), (.02, .07))]; [L.cara(mat, [P[i], P[(i + 1) % 4], P[4 + (i + 1) % 4], P[4 + i]]) for i in range(4)]
tablitas(Q, X0, 113, 150, 1); tablitas(Q, X0, 25.5, 28.5, 1); tablitas(Q, X0, 36.5, 40, 1); tablitas(Q, X0, 64.8, 67.2, 1); tablitas(Q, -X0 - .1, 124, 143, -1)
for a in range(99, 113, 2): z = alto(a + 1); Q.caja('cerco_chapa', X0, X0 + .05, a, a + 2, z - .4, z + 1.15); Q.caja('blanco', X0 - .04, X0 + .09, a, a + 2, z + 1.15, z + 1.21, True)
for a in range(160, 280, 3):      # baranda baja hacia la bahía
    z = alto(a) + .1; Q.caja('poste', X0 + 5.5, X0 + 5.6, a, a + .1, z - 1.4, z + .55); Q.barra('hierro', (X0 + 5.55, a, z + .5), (X0 + 5.55, a + 3, alto(a + 3) + .6), .012, 4)
# Postes de luz con sus cables
P_ = [(X0 + .25, y) for y in (-24, 26.5, 65.8, 100.5, 152)] + [(X0 + .4, y) for y in (190, 232, 274)]; cima = lambda p: Vector((p[0], p[1], alto(p[1]) + 7.6))
for i, p in enumerate(P_):
    z = alto(p[1]); Q.barra('poste', (p[0], p[1], z - .5), (p[0], p[1], z + 8.1), .14, 8, .10); Q.caja('poste', p[0] - .95, p[0] + .95, p[1] - .16, p[1] - .06, z + 7.45, z + 7.57, True)
    for d in (-.8, -.3, .3, .8): Q.barra('blanco', (p[0] + d, p[1] - .11, z + 7.57), (p[0] + d, p[1] - .11, z + 7.70), .035, 6)
    if i % 2: Q.barra('hierro', (p[0], p[1], z + 5.9), (p[0] - 1.5, p[1], z + 6.35), .025, 6); Q.barra('hierro', (p[0] - 1.5, p[1], z + 6.38), (p[0] - 1.5, p[1], z + 6.22), .05, 10, .20); Q.barra('farol', (p[0] - 1.5, p[1], z + 6.22), (p[0] - 1.5, p[1], z + 6.08), .10, 10, .07)
for a, b in zip(P_, P_[1:]):
    for d in (-.8, -.3, .3, .8):
        A, B = cima(a) + Vector((d, -.11, .10)), cima(b) + Vector((d, -.11, .10)); pts = [A.lerp(B, k / 12) - Vector((0, 0, 1.0 * 4 * (k / 12) * (1 - k / 12))) for k in range(13)]
        for p, q in zip(pts, pts[1:]): Q.barra('hierro', p, q, .009, 3)
for y in (8, 52, 96): Q.barra('poste', (-X0 - 3, y, suelo(-X0 - 3, y) - .5), (-X0 - 3, y, suelo(-X0 - 3, y) + 6.6), .11, 7, .08); Q.caja('poste', -X0 - 3.6, -X0 - 2.4, y - .13, y - .05, suelo(-X0 - 3, y) + 6.1, suelo(-X0 - 3, y) + 6.2, True)
# Muelle de madera en la bahía
for k in range(14):
    x = orilla(176) + 1 + 3 * k; Q.caja('poste', x - 1.5, x + 1.5, 175, 177.4, AGUA + 1.0, AGUA + 1.14, True)
    for y in (175.2, 177.2): Q.barra('poste', (x, y, AGUA - 2), (x, y, AGUA + 1.9), .10, 6)
Q.cerrar()


def mata(L, c, r, semilla, h=1.):
    """Arbusto oscuro y achaparrado por el viento."""
    n, m = 26, 11; F = []
    for i in range(m + 1):
        t = i / m * math.pi * .5; f = []
        for k in range(n): a = 2 * math.pi * k / n; d = Vector((math.cos(a) * math.cos(t), math.sin(a) * math.cos(t), math.sin(t) * h)); q = 1 + .55 * noise.noise(d * 2.3 + Vector((semilla, 0, 0))) + .22 * noise.noise(d * 6 + Vector((0, semilla, 0))); f.append(Vector(c) + d * r * q - Vector((0, 0, .15)))
        F.append(f)
    for a, b in zip(F, F[1:]):
        for k in range(n): L.cara('mata', [a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])
G = Lote('Matas')
for k in range(34): y = 72 + 1.45 * k + random.uniform(-.3, .3); x = -X0 - random.uniform(.9, 1.5); mata(G, (x, y, suelo(x, y)), random.uniform(1.0, 1.5), k, 1.15)
for k in range(46): x, y = -random.uniform(9, 60), random.uniform(-40, 230); mata(G, (x, y, suelo(x, y)), random.uniform(.7, 2.0), 50 + k, .8)
for k in range(10): x, y = random.uniform(6.6, 9), random.uniform(99, 112); mata(G, (x, y, suelo(x, y)), random.uniform(.6, 1.1), 120 + k, 1.)
G.cerrar(180)

# ---------- Una camioneta cerrada estacionada, sin marcas ni patente
J = Lote('Camioneta'); w = .84
def seccion(mat, puntos, a0, a1): n = len(puntos); A = [(a0, u, z) for u, z in puntos]; B = [(a1, u, z) for u, z in puntos]; J.cara(mat, A); J.cara(mat, B[::-1]); [J.cara(mat, [B[i], B[(i + 1) % n], A[(i + 1) % n], A[i]]) for i in range(n)]
seccion('jeep', [(-2.0, .55), (-2.0, 1.12), (-.95, 1.16), (-.92, 1.18), (1.95, 1.18), (1.95, .55)], -w, w); seccion('jeep', [(-.92, 1.18), (-.62, 1.86), (-.50, 1.93), (1.90, 1.93), (1.95, 1.86), (1.95, 1.18)], -w + .03, w - .03)
for s in (-1, 1):
    x = s * (w - .028); o = lambda P: P if s > 0 else P[::-1]
    for a, b in ((-.58, .12), (.24, .98), (1.10, 1.82)): J.cara('vidrio', o([(x + s * .004, a, 1.28), (x + s * .004, b, 1.28), (x + s * .004, b, 1.78), (x + s * .004, a + (.20 if a < -.5 else 0), 1.78)]))
    for y in (-1.40, 1.30): J.barra('goma', (s * (w - .20), y, .39), (s * (w + .02), y, .39), .39, 18); J.barra('gris', (s * (w + .02), y, .39), (s * (w + .03), y, .39), .20, 12); J.caja('jeep', *sorted((s * (w - .1), s * (w + .07))), y - .48, y + .48, .80, .86, True)
    J.barra('farol', (s * .52, -2.0, .92), (s * .52, -2.03, .92), .095, 12); J.caja('hierro', *sorted((s * (w + .02), s * (w + .16))), -.72, -.70, 1.30, 1.50, True)
J.cara('vidrio', [(-.72, -.905, 1.24), (.72, -.905, 1.24), (.70, -.645, 1.80), (-.70, -.645, 1.80)][::-1]); J.cara('vidrio', [(.62, 1.955, 1.30), (-.62, 1.955, 1.30), (-.62, 1.95, 1.76), (.62, 1.95, 1.76)][::-1]); J.caja('hierro', -.38, .38, -2.02, -2.0, .72, 1.02); J.caja('hierro', -w, w, -2.14, -2.02, .50, .62, True); J.caja('hierro', -w, w, 1.95, 2.05, .50, .62, True); J.caja('hierro', -.6, .6, -1.8, 1.8, .35, .56, True); J.barra('goma', (0, 1.96, 1.0), (0, 2.14, 1.0), .34, 16)
J.cerrar(35)

# ---------- Buzón rojo, señal redonda y la máquina amarilla del bajo, sin letras ni marcas
B = Lote('Buzon'); z = alto(38.6) + .1; b = lambda m, r, a, c, r2=None: B.barra(m, (X0 + .75, 38.6, z + a), (X0 + .75, 38.6, z + c), r, 24, r2)
b('hierro', .25, -.1, .16); b('buzon', .23, .16, 1.38); b('buzon', .27, 1.38, 1.45); b('buzon', .27, 1.45, 1.56, .08); B.caja('hierro', X0 + .75 - .245, X0 + .75 - .22, 38.5, 38.7, z + 1.18, z + 1.21, True)
z = alto(39.7) + .1; B.barra('poste', (X0 + .12, 39.7, z - .2), (X0 + .12, 39.7, z + 2.5), .035, 8); B.barra('buzon', (X0 + .12, 39.66, z + 2.4), (X0 + .12, 39.70, z + 2.4), .30, 24); B.cerrar(40)
N = Lote('Maquina'); N.caja('amarillo', -1.0, 1.0, -1.7, 1.3, .75, 1.25, True); N.caja('amarillo', -.55, .55, 1.3, 2.5, .75, 1.55, True)
for x in (-.9, .9):
    for y in (-.5, 1.2): N.barra('amarillo', (x, y, 1.25), (x, y, 2.6), .05, 6)
N.caja('amarillo', -1.0, 1.0, -.6, 1.3, 2.6, 2.7, True); N.caja('vidrio', -.86, .86, -.46, 1.16, 1.3, 2.55)
for x in (-1.05, 1.05):
    for y, r in ((-1.05, .72), (1.9, .48)): N.barra('goma', (x - .2, y, r), (x + .2, y, r), r, 20); N.barra('amarillo', (x - .215, y, r), (x + .215, y, r), r * .5, 14)
for x in (-.6, .6): N.barra('amarillo', (x, 1.0, 1.4), (x, 3.5, .7), .09, 6)
N.caja('hierro', -1.15, 1.15, 3.4, 4.1, .25, .95, True); N.barra('amarillo', (0, -1.7, 1.1), (0, -2.5, 3.6), .13, 6); N.barra('amarillo', (0, -2.5, 3.6), (0, -3.6, 1.7), .10, 6); N.caja('hierro', -.3, .3, -3.95, -3.4, 1.2, 1.8, True); N.cerrar(35)

# ---------- Los cerros del otro lado de la bahía
K = Lote('Cerros')
for r, h, f, s in ((620, 26, 2.2, 0), (900, 58, 3.1, 7), (1300, 95, 4.0, 19)):
    n = 120; A = []
    for i in range(n + 1): a = math.radians(-60 + 285 * i / n); q = h * (.45 + .75 * (.5 + noise.noise(Vector((a * f, s, 0)))) + .16 * noise.noise(Vector((a * f * 5, s, 3)))); d = Vector((math.cos(a) * r, 150 + math.sin(a) * r, 0)); A.append((d + Vector((0, 0, AGUA - 3)), d * 1.06 + Vector((0, 0, max(2, q) * .55)), d * 1.16 + Vector((0, 0, max(3, q)))))
    for a, b in zip(A, A[1:]):
        for k in (0, 1): K.cara('cerro', [b[k], a[k], a[k + 1], b[k + 1]])
K.cerrar(180)
exportar(sys.argv[-1])
