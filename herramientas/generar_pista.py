"""Modela la pista de entrenamiento del capítulo cuatro: huella de tierra, barras, alambre de púa sobre el barro, troncos, bolsas de arena, cercos y las cuadras del cuartel de fondo. Lugar inventado.
Uso: python generar_pista.py <carpeta de texturas> <pista.glb>
Y = hacia la llegada, Z = arriba. La largada está en Y = 0. Las medidas de los obstáculos tienen que coincidir con las de capitulo_4_pista.gd. Lo que termina en -col choca."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, objeto, caja, torno, tubo, juntar, exportar

random.seed(81)
REVOQUE = dict(tex='worn_plaster_wall_diff', normal='worn_plaster_wall_nor', trug='worn_plaster_wall_rough')
for args in (dict(nombre='suelo', color=(.1, .12, .05), rug=1.), dict(nombre='tabla', tex='weathered_planks_diff', normal='weathered_planks_nor', trug='weathered_planks_rough'), dict(nombre='tronco', tex='bark_platanus_diff', normal='bark_platanus_nor', trug='bark_platanus_rough', tinte=(.62, .50, .38)),
             dict(nombre='corte', color=(.30, .20, .11), rug=.95), dict(nombre='arpillera', color=(.23, .185, .115), rug=1., normal='lona_normal', fuerza=1.6), dict(nombre='alambre', color=(.16, .13, .11), rug=.6, metal=.7), dict(nombre='cal', color=(.62, .61, .57), rug=.9),
             dict(nombre='cal_vieja', tinte=(.80, .74, .60), **REVOQUE), dict(nombre='zocalo', tinte=(.30, .40, .28), **REVOQUE), dict(nombre='teja', color=(.19, .085, .055), rug=.85), dict(nombre='vidrio_oscuro', color=(.035, .045, .05), rug=.06), dict(nombre='pintura_madera', color=(.055, .085, .05), rug=.5),
             dict(nombre='corteza', color=(.16, .13, .10), rug=1.), dict(nombre='hojas', color=(.045, .075, .035), rug=.9), dict(nombre='monte', color=(.030, .042, .022), rug=1.)): material(**args)

# El exportador solo guarda los colores de vértice si el material los usa
nt = MATS['suelo'].node_tree; c = nt.nodes.new('ShaderNodeVertexColor'); c.layer_name = 'Color'; nt.links.new(c.outputs[0], next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Base Color'])

ANCHO = 3.2           # de la mitad de la pista al costado
BARRAS, ALTO_BARRA = (22.5, 24.0, 25.5), 1.30
ALAMBRE, ALTO_ALAMBRE = (33.0, 38.0), .64
TRONCOS, RADIO_TRONCO = (47.0, 51.0), .20
BOLSAS, LLEGADA = 55.0, 66.0
suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))
ruido = lambda x, y, z, e: noise.noise(Vector((x * e, y * e, z)))


def barro(x, y): return suave((ANCHO + .3 - abs(x) + .5 * ruido(x, y, 9, .9)) / .5) * suave((y - ALAMBRE[0] + .9 + .4 * ruido(x, y, 2, .8)) / .8) * suave((ALAMBRE[1] + .9 - y + .4 * ruido(x, y, 6, .8)) / .8)
def huella(x, y): return suave((ANCHO + .5 - abs(x) + 1.1 * ruido(x, y, 4, .45)) / 1.5) * suave((y + 7 + ruido(x, y, 5, .5)) / 2.5) * suave((LLEGADA + 9 - y + ruido(x, y, 8, .5)) / 3)


def altura(x, y):
    """Plano en la pista, con el barro apenas hundido; ondulado afuera."""
    llano = suave((max(abs(x) - 5, -y - 8, y - LLEGADA - 10) + 1) / 9)
    return (ruido(x, y, 3, .05) * .7 + ruido(x, y, 7, .19) * .12) * llano + .012 * ruido(x, y, 1, 1.3) * (1 - llano) - .05 * barro(x, y) * (1 + .5 * ruido(x, y, 5, 1.6))


# --- Terreno: más fino cerca de la pista. En el color de vértice: rojo, tierra; verde, barro
xs = sorted({*[round(-6 + .30 * i, 3) for i in range(41)], *[s * (6 + 1.2 * i + .10 * i * i) for i in range(1, 19) for s in (-1, 1)]}); ys = [-45 + 3 * i for i in range(11)] + [-12 + .36 * i for i in range(244)] + [76 + 3.2 * i for i in range(20)]
bm = bmesh.new(); capa = bm.verts.layers.float_color.new('Color'); V = []
for y in ys:
    fila = []
    for x in xs: v = bm.verts.new((x, y, altura(x, y))); v[capa] = (huella(x, y), barro(x, y), 0, 1); fila.append(v)
    V.append(fila)
for a, b in zip(V, V[1:]):
    for i in range(len(xs) - 1): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
s = objeto('Suelo-col', bm, 'suelo', True, 1., None, 180); s.data.color_attributes.active_color = s.data.color_attributes['Color']; s.data.color_attributes.render_color_index = 0
bm = bmesh.new(); f = []
for i in range(241):
    a = 2 * math.pi * i / 240; r = 210; h = 9 + 5 * noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, 0))) + 3.5 * abs(noise.noise(Vector((math.cos(a) * 60, math.sin(a) * 60, 4)))); f.append((bm.verts.new((math.cos(a) * r, 35 + math.sin(a) * r, -4)), bm.verts.new((math.cos(a) * r, 35 + math.sin(a) * r, h))))
for p, q in zip(f, f[1:]): bm.faces.new((p[0], p[1], q[1], q[0]))
objeto('Monte', bm, 'monte', True, 6.)


def rollo(nombre, a, b, r, mat='tronco', nudos=6):
    """Palo redondo, un poco torcido y más fino en una punta, con los cortes a la vista."""
    a, b = Vector(a), Vector(b); d = b - a; n = d.normalized(); u = n.orthogonal().normalized(); w = n.cross(u); L = 20; bm = bmesh.new(); uv = bm.loops.layers.uv.verify(); F = []; z0 = random.uniform(0, 50)
    for k in range(nudos + 1):
        t = k / nudos; c = a + d * t + (u * noise.noise(Vector((z0, t * 2, 0))) + w * noise.noise(Vector((z0, t * 2, 5)))) * r * .22 * math.sin(math.pi * t); F.append([bm.verts.new(c + (u * math.cos(g) + w * math.sin(g)) * r * (1 - .10 * t) * (1 + .06 * noise.noise(Vector((math.cos(g) * 2 + z0, math.sin(g) * 2, t * 5))))) for g in (2 * math.pi * j / L for j in range(L))])
    for k in range(nudos):
        for j in range(L):
            f = bm.faces.new((F[k][j], F[k][(j + 1) % L], F[k + 1][(j + 1) % L], F[k + 1][j]))
            for l, (p, q) in zip(f.loops, ((j, k), (j + 1, k), (j + 1, k + 1), (j, k + 1))): l[uv].uv = p / L * max(1, round(r * 9)), q / nudos * d.length / 1.1
    for k in (0, -1): f = bm.faces.new(F[k]); f.material_index = 1
    bm.normal_update(); return objeto(nombre, bm, [mat, 'corte'], True, None, None, 50)


# --- Correr y agacharse: barras
for y in BARRAS:
    for s in (-1, 1): rollo('Poste', (s * ANCHO, y, -.2), (s * ANCHO + random.uniform(-.03, .03), y, 1.62), .075)
    rollo('Barra', (-ANCHO - .3, y - .10, ALTO_BARRA + .055), (ANCHO + .3, y - .10, ALTO_BARRA + .055), .055)
    for s in (-1, 1): tubo('Atadura', [(s * ANCHO + .085 * math.cos(a), y - .05 + .15 * math.sin(a), ALTO_BARRA + .055 + .012 * a) for a in (k * .6 for k in range(22))], .008, 'arpillera', 6, suavizar=0)


# --- Cuerpo a tierra: alambre de púa tejido sobre estacas
def pua(a, b, cae=.03):
    a, b = Vector(a), Vector(b); n = max(4, int((b - a).length / .28)); P = [a.lerp(b, i / n) - Vector((0, 0, 4 * cae * (i / n) * (1 - i / n))) for i in range(n + 1)]; tubo('Alambre', P, .0032, 'alambre', 5, suavizar=2)
    L = (b - a).length; d = (b - a).normalized()
    for i in range(1, int(L / .16)):
        t = i * .16 / L; p = a.lerp(b, t) - Vector((0, 0, 4 * cae * t * (1 - t))); u = Matrix.Rotation(random.uniform(0, 6.3), 3, d) @ d.orthogonal().normalized(); w = d.cross(u)
        for v in (u + d * .3, w - d * .3): tubo('Pua', [p - v.normalized() * .017, p + v.normalized() * .017], [.0018, .0012], 'alambre', 4, suavizar=0)


hileras = [ALAMBRE[0] + k * 1.25 for k in range(5)]; columnas = (-ANCHO, -1.07, 1.07, ANCHO)
for j, y in enumerate(hileras):
    for x in columnas: rollo('Estaca', (x, y, -.15), (x + random.uniform(-.03, .03), y + random.uniform(-.03, .03), ALTO_ALAMBRE + .09), .032, nudos=2)
    for a, b in zip(columnas, columnas[1:]): pua((a, y, ALTO_ALAMBRE), (b, y, ALTO_ALAMBRE))
for y0, y1 in zip(hileras, hileras[1:]):
    for x in columnas: pua((x, y0, ALTO_ALAMBRE + .02), (x, y1, ALTO_ALAMBRE + .02))
    for a, b in zip(columnas, columnas[1:]): pua((a, y0, ALTO_ALAMBRE + .03), (b, y1, ALTO_ALAMBRE + .03)); pua((b, y0, ALTO_ALAMBRE + .01), (a, y1, ALTO_ALAMBRE + .01))
# --- Saltar: dos troncos y una pared de bolsas
for y in TRONCOS:
    rollo('Tronco', (-ANCHO - .4, y + random.uniform(-.06, .06), RADIO_TRONCO - .01), (ANCHO + .4, y + random.uniform(-.06, .06), RADIO_TRONCO + .01), RADIO_TRONCO, nudos=12)
    for x in (-2.9, 2.9):
        for d in (-1, 1): rollo('Cuna', (x, y + d * .27, -.1), (x, y + d * .25, .20), .04, nudos=1)
for k in range(3):
    for i in range(14 - k % 2):
        x = -ANCHO - .05 + (i + .25 + (k % 2) * .5) * .49; o = caja('Bolsa', (x, BOLSAS, .075 + k * .135), (.52, .32, .165), 'arpillera', .072, .35, seg=5); o.rotation_euler = random.uniform(-.05, .05), 0, random.uniform(-.07, .07); o.scale = (random.uniform(.95, 1.04),) * 3
# --- Largada, llegada y cercos bajos de los costados
bm = bmesh.new()
for y in (0, LLEGADA):
    for i in range(26):
        x = -ANCHO + i * ANCHO * 2 / 26; m = [bm.verts.new((X, y + d * (.055 + random.uniform(-.018, .018)), altura(X, y) + .008)) for X, d in ((x, -1), (x + .24, -1), (x + .24, 1), (x, 1))]; bm.faces.new(m)
objeto('Raya', bm, 'cal')
for s in (-1, 1):
    x = s * (ANCHO + .45)
    for y in range(-4, 71, 3):
        if y not in range(33, 39): rollo('Estaca', (x, y, -.2), (x + random.uniform(-.03, .03), y, .72), .035, nudos=2)
    for y in range(-4, 68, 3): tubo('Soga', [(x, y, .64), (x, y + 1.5, .53), (x, y + 3, .64)], .010, 'arpillera', 6)
    for y in (0, LLEGADA): rollo('Poste', (x, y, -.3), (x, y, 2.5), .06); caja('Blanco', (x, y, 1.7), (.135, .135, .5), 'cal', .02)
# Tablón de la largada, donde se apoyan los que esperan
caja('Banco', (-5.6, -2.4, .44), (.30, 2.6, .05), 'tabla', .006, .9); [caja('Pata', (-5.6, y, .2), (.26, .06, .42), 'tabla', .005, .5) for y in (-3.4, -1.4)]


# --- Cuadras del cuartel, a la izquierda y al fondo
def cuadra(x, y, largo, giro):
    piezas = set(bpy.data.objects); W = 7.0
    caja('Pared', (0, 0, 1.75), (largo, W, 3.5), 'cal_vieja', 0, 2.2); caja('Zocalo', (0, 0, .35), (largo + .04, W + .04, .9), 'zocalo', 0, 2.2)
    for s in (-1, 1): t = caja('Techo', (0, s * (W / 4 + .15), 4.28), (largo + .8, W / 2 + .95, .12), 'teja', .01, .6); t.rotation_euler.x = -s * .42
    for i in range(int(largo / .5)):
        for s in (-1, 1): c = caja('Canaleta', (-largo / 2 + i * .5 + .2, s * (W / 4 + .15), 4.35), (.17, W / 2 + .95, .08), 'teja', .03, .6, seg=2); c.rotation_euler.x = -s * .42
    bm = bmesh.new()
    for e in (-1, 1): bm.faces.new([bm.verts.new((e * largo / 2, y_, z)) for y_, z in ((-W / 2, 3.5), (W / 2, 3.5), (0, 5.05))])
    objeto('Timpano', bm, 'cal_vieja', False, 2.2)
    for s in (-1, 1):
        for i in range(int(largo / 3)):
            X = -largo / 2 + 1.6 + i * 3
            if i == 2: caja('Puerta', (X, s * W / 2, 1.1), (1.1, .10, 2.2), 'pintura_madera', .01); continue
            caja('Vidrio', (X, s * W / 2, 2.05), (1.2, .06, 1.1), 'vidrio_oscuro', 0)
            for dx, dz, mx, mz in ((0, .58, 1.34, .07), (0, -.58, 1.34, .07), (.63, 0, .07, 1.2), (-.63, 0, .07, 1.2), (0, 0, .05, 1.1), (0, .1, 1.2, .04)): caja('Marco', (X + dx, s * (W / 2 + .03), 2.05 + dz), (mx, .08, mz), 'pintura_madera', .005)
    M = Matrix.Translation((x, y, altura(x, y) - .1)) @ Matrix.Rotation(giro, 4, 'Z')
    for o in set(bpy.data.objects) - piezas: o.matrix_world = M @ Matrix.LocRotScale(o.location, o.rotation_euler, o.scale)


cuadra(-19, 14, 24, math.pi / 2 - .04); cuadra(-20, 46, 24, math.pi / 2 + .03); cuadra(6, 98, 30, .05)


def eucalipto(x, y, h):
    """Tronco alto y claro, con la copa en manojos."""
    z = altura(x, y); c = [Vector((x, y, z - .2)), Vector((x + random.uniform(-.3, .3), y, z + h * .35)), Vector((x + random.uniform(-.6, .6), y + random.uniform(-.5, .5), z + h * .72))]; tubo('Fuste', c, [.26, .19, .10], 'corteza', 10); bm = bmesh.new()
    for k in range(9):
        t = random.uniform(.42, 1); a = random.uniform(0, 6.3); d = Vector((math.cos(a), math.sin(a), 0)); base = c[1].lerp(c[2], min(1, (t - .3) / .5)); p = Vector((x, y, z + h * t)) + d * random.uniform(.4, 1) * h * .17 * (1.3 - t * .7); tubo('Gajo', [base, (base + p) / 2 + Vector((0, 0, .2)), p], [.06, .04, .02], 'corteza', 6)
        for i in range(150):
            q = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, .8))); q = p + q.normalized() * random.random() ** .4 * h * .105; e = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, .5))).normalized(); u = (Vector((0, 0, -1)) + e * .8).normalized(); w = u.cross(e).normalized() if abs(u.dot(e)) < .99 else u.orthogonal(); l = random.uniform(.22, .42)
            bm.faces.new([bm.verts.new(q + u * a_ * l + w * b_ * l * .24) for a_, b_ in ((0, -.4), (.5, -1), (1, 0), (.5, 1), (0, .4))])
    objeto('Follaje', bm, 'hojas')


for x, y, h in ((11, 6, 13), (13, 17, 15), (11.5, 27, 12), (14, 38, 16), (12, 49, 13), (13.5, 60, 15), (12, 72, 14), (-12, 73, 14), (-9, 84, 12), (-13, -9, 13), (9.5, -10, 12)): eucalipto(x, y, h)

base = lambda o: o.name.split('.')[0]
MADERA = {'Poste', 'Barra', 'Estaca', 'Tronco', 'Cuna', 'Banco', 'Pata', 'Atadura', 'Soga', 'Blanco', 'Bolsa'}
juntar(('Suelo-col', 'Monte'), lambda o: 'Alambrada' if base(o) in ('Alambre', 'Pua') else 'Obstaculos' if base(o) in MADERA else 'Arboles' if base(o) in ('Fuste', 'Gajo', 'Follaje') else 'Raya' if base(o) == 'Raya' else 'Cuadras')
exportar(sys.argv[-1])
