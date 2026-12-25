"""Modela la ladera de Longdon para la misión: terreno, afloramientos de roca, el pozo con su parapeto, el alambre con latas y lo que quedó tirado.
Uso: python generar_monte.py <carpeta de texturas> <monte.glb>
Y = hacia abajo de la ladera, por donde vienen; Z = arriba. El pozo está en el origen. Lo que termina en -col choca."""
import sys, math, random
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import material, objeto, caja, torno, tubo, juntar, exportar

SALIDA = Path(sys.argv[-1]); random.seed(1982)
for args in (dict(nombre='suelo', color=(.1, .1, .07), rug=1.), dict(nombre='roca', color=(.3, .3, .29), rug=.95), dict(nombre='lejos', color=(.02, .025, .035), rug=1.),
             dict(nombre='tabla', tex='weathered_planks_diff', normal='weathered_planks_nor', trug='weathered_planks_rough'), dict(nombre='arpillera', color=(.23, .185, .115), rug=1., normal='lona_normal', fuerza=1.6),
             dict(nombre='tambor', tex='worn_corrugated_iron_diff', trug='worn_corrugated_iron_rough', tinte=(.55, .62, .5), metal=.4), dict(nombre='lata', color=(.78, .77, .72), rug=.4, metal=.35), dict(nombre='alambre', color=(.2, .19, .18), rug=.5, metal=.8),
             dict(nombre='verde_caja', color=(.07, .08, .04), rug=.7), dict(nombre='lona', color=(.09, .1, .055), rug=.95, normal='lona_normal')):
    material(**args)

suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))
ruido = lambda x, y, f, s: noise.noise(Vector((x * f, y * f, s)))
POZO, HONDO = 1.25, .66


def base(x, y):
    # Baja fuerte al principio y después se aplana: desde el pozo se domina todo lo que sube
    baja = -5.3 * (1 - math.exp(-max(0, y - 2) / 22)) - 2.2 * suave((y - 62) / 14) + .10 * max(0, -y) + 5.5 * suave((-y - 9) / 14)
    lados = 7 * suave((abs(x + 3 * ruido(x, y, .03, 1)) - 34) / 20)
    n = ruido(x, y, .055, 3) * 1.3 + ruido(x, y, .17, 7) * .38 + ruido(x, y, .6, 9) * .07
    n *= 1 - .75 * suave((26 - abs(x)) / 8) * suave((58 - y) / 10) * (1 if y > 0 else 0)      # sin lomas en el medio que los tapen
    return baja + lados + n * suave((math.hypot(x, y) - 2) / 9)


def altura(x, y):
    r = math.hypot(x, y); h = base(x, y)
    # El pozo, con el borde levantado y una rampa para salir por atrás
    pozo = -HONDO * (1 - suave((r - POZO + .25) / .45))
    rampa = -HONDO * (1 - suave((-y - .6) / 2.2)) * (1 - suave((abs(x) - .35) / .35)) * (1 if y < 0 else 0)
    borde = .17 * math.exp(-((r - POZO - .55) / .35) ** 2) * (1 if y > -.9 else suave((abs(x) - .5) / .5))
    return h + min(pozo, rampa) + borde


def tramo(a, b, n, k):
    """Puntos entre a y b, apretados cerca de cero."""
    f = lambda u: math.sinh(k * u) / math.sinh(k)
    return [a * f(1 - i / (n * .35)) if i < n * .35 else b * f((i - n * .35) / (n - n * .35)) for i in range(n + 1)]


X = [58 * math.sinh(3 * u) / math.sinh(3) for u in ((i / 60 - 1) for i in range(121))]
Y = [y for y in tramo(-34, 150, 160, 3.2)]
bm = bmesh.new(); V = [[bm.verts.new((x, y, altura(x, y))) for x in X] for y in Y]
for j in range(len(Y) - 1):
    for i in range(len(X) - 1): bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]))
objeto('Suelo-col', bm, 'suelo', True, 1., None, 180)


def roca(medida, semilla, achatada=1.):
    """Un bloque de cuarcita: caras planas, aristas gastadas y una inclinación."""
    r = random.Random(semilla); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2)
    for k in range(9):
        n = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.5, 1))).normalized()
        g = bm.verts[:] + bm.edges[:] + bm.faces[:]
        corte = bmesh.ops.bisect_plane(bm, geom=g, plane_co=n * r.uniform(.72, 1.02), plane_no=n, clear_outer=True)
        bordes = [e for e in corte['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]
        if bordes: bmesh.ops.holes_fill(bm, edges=bordes, sides=0)
    bmesh.ops.scale(bm, vec=medida, verts=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for _ in range(3):
        largas = [e for e in bm.edges if e.calc_length() > max(.28, max(medida) * .30)]
        if largas: bmesh.ops.subdivide_edges(bm, edges=largas, cuts=1); bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    for v in bm.verts: v.co += v.normal * (noise.noise(v.co * 1.7 + Vector((semilla, 0, 0))) * .13 + noise.noise(v.co * 5 + Vector((0, semilla, 0))) * .035) * min(1.5, max(medida))
    return bm


def poner_roca(x, y, medida, semilla, giro=None, hundida=.35, inclina=.2, nombre='Roca'):
    r = random.Random(semilla * 7 + 1); bm = roca(medida, semilla)
    M = Matrix.Translation((x, y, base(x, y) + medida[2] * (1 - hundida * 2))) @ Matrix.Rotation(giro if giro is not None else r.uniform(0, 6.3), 4, 'Z') @ Matrix.Rotation(r.uniform(-inclina, inclina), 4, 'X') @ Matrix.Rotation(r.uniform(-inclina, inclina), 4, 'Y')
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    return objeto(nombre, bm, 'roca', True, 1., None, 32)


n = 0
# Coberturas cerca del pozo, puestas a mano: x, y, medio ancho, medio fondo, medio alto
for x, y, a, b, c in ((3.9, 3.2, 1.0, .6, 1.05), (-4.6, 4.6, 1.3, .7, .75), (6.8, 9.5, 1.5, .9, 1.2), (-8.2, 10.5, 1.1, .8, 1.25), (.6, 12.5, 1.5, .7, .42), (-9.4, 17, 1.0, .7, 1.1), (8.6, 20, 1.2, .9, .8), (11.5, 16, 1.6, 1.2, 1.6),
                      (-13, 19, 1.9, 1.2, 1.7), (-5.2, -2.6, 1.4, 1.0, 1.35), (4.4, -4.0, 1.7, 1.0, 1.5), (-9, 27, 1.4, .9, .9), (1.2, 30, 1.7, .9, 1.0), (9.5, 32, 1.3, .8, 1.1)):
    n += 1; poner_roca(x, y, (a, b, c), n, giro=random.uniform(-.35, .35), hundida=.3, inclina=.14)
# Crestas: lajas paradas en fila, como en Longdon
for cx, cy, largo, rumbo, alto in ((-20, 6, 16, 1.25, 2.6), (21, 4, 18, 1.85, 3.0), (-24, 34, 18, 1.4, 2.8), (24, 38, 20, 1.75, 3.0), (-14, 52, 12, .5, 2.0), (13, 58, 14, 2.7, 2.2), (0, -15, 26, .08, 3.4), (-30, 66, 20, 1.2, 3.2), (30, 72, 22, 1.9, 3.4), (2, 82, 18, .2, 2.0)):
    for k in range(int(largo / 1.5)):
        t = (k / (largo / 1.5) - .5) * largo; n += 1; h = alto * random.uniform(.5, 1.15)
        poner_roca(cx + math.cos(rumbo) * t + random.uniform(-.8, .8), cy + math.sin(rumbo) * t + random.uniform(-.8, .8), (random.uniform(.9, 1.7), random.uniform(.45, .9), h), n, giro=rumbo + random.uniform(-.25, .25), hundida=.27, inclina=.24)
# Bloques sueltos y pedregal
for k in range(90):
    x, y = random.uniform(-40, 40), random.uniform(5, 125); s = random.uniform(.35, 1.3)
    if abs(x) < 1.5 + 8 * y / 24 and y < 29: continue      # la vista del pozo al alambre queda libre
    n += 1; poner_roca(x, y, (s * random.uniform(.8, 1.4), s * random.uniform(.6, 1), s * random.uniform(.5, .9)), n, inclina=.3)
for k in range(170):
    a, d = random.uniform(0, 6.283), 1.9 + random.random() ** .6 * 28; x, y = math.cos(a) * d, math.sin(a) * d
    if abs(x) < .9 and y < 0: continue
    n += 1; s = random.uniform(.06, .2); poner_roca(x, y, (s * 1.3, s, s * .8), n, hundida=.25, nombre='Piedra')
# Parapeto del pozo: piedras apiladas adelante, más bajo en el medio, y bolsas a un costado
for fila in range(2):
    for k in range(15 - fila * 2):
        a = math.radians(-18 + (216) * (k + .5 * fila) / 14); rr = POZO + .52 + random.uniform(-.05, .06) + fila * .03
        if fila and 62 < math.degrees(a) < 118: continue
        x, y = math.cos(a) * rr, math.sin(a) * rr; n += 1; s = random.uniform(.15, .21) * (.62 if 52 < math.degrees(a) < 128 else 1); bm = roca((s * 1.35, s, s * .8), n)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, altura(x, y) + .07 + fila * .24)) @ Matrix.Rotation(a + math.pi / 2 + random.uniform(-.2, .2), 4, 'Z'), verts=bm.verts); objeto('Roca', bm, 'roca', True, 1., None, 32)
for x, y, z, g in ((1.72, -.9, .1, .3), (1.86, -1.35, .1, .2), (1.78, -1.12, .26, .3), (-1.75, -.95, .1, -.35), (-1.9, -1.42, .1, -.2)):
    o = caja('Bolsa', (x, y, altura(x, y) + z), (.52, .30, .17), 'arpillera', .075, .35, seg=4); o.rotation_euler.z = g + 1.2
# Los puestos de Beto, Ramón y Sosa (que tiene dos): piedras apiladas en arco. Si cambian, cambiarlos también en longdon.tscn
azar = random.Random(7)
for px, py in ((-2.95, 3.3), (4.5, 4.7), (-7.6, 2.8), (7.7, 2.4)):
    for fila in range(2):
        for k in range(8 - fila):
            a = math.radians(14 + 152 * (k + .5 * fila) / 7); s = azar.uniform(.19, .25); x, y = px + math.cos(a) * 1.12, py + math.sin(a) * 1.02; bm = roca((s * 1.35, s, s * .85), 5000 + k + 10 * fila + int(px * 100))
            bmesh.ops.transform(bm, matrix=Matrix.Translation((x, y, altura(x, y) + .10 + fila * .31)) @ Matrix.Rotation(a + math.pi / 2 + azar.uniform(-.2, .2), 4, 'Z'), verts=bm.verts); objeto('Roca', bm, 'roca', True, 1., None, 32)
# Adentro del pozo: cajón de munición y una manta
p = altura(0, 0)
o = caja('CajonPozo', (.82, -.28, p + .13), (.52, .30, .24), 'verde_caja', .008, .4); o.rotation_euler.z = 1.25
o = caja('Manta', (-.72, -.35, p + .05), (.55, .75, .12), 'lona', .05, .5, seg=4); o.rotation_euler.z = .3

# Alambre con latas: si alguien lo toca de noche, suena
postes = [(-7.5, 24.2), (-4.4, 23.4), (-1.2, 23.9), (2.2, 23.3), (6.0, 24.0)]
for x, y in postes: o = caja('Poste', (x, y, base(x, y) + .5), (.07, .07, 1.15), 'tabla', .006, .5); o.rotation_euler.x = random.uniform(-.1, .1)
latas = []
for (a, b), (c, d) in zip(postes, postes[1:]):
    P = [(a + (c - a) * t, b + (d - b) * t, base(a, b) * (1 - t) + base(c, d) * t + .95 - .13 * math.sin(math.pi * t)) for t in (0, .25, .5, .75, 1)]
    tubo('Alambre', P, .004, 'alambre', 5); latas += [P[1], P[3]] if len(latas) < 7 else [P[2]]
for x, y, z in latas:
    o = torno('Lata', [(r * 1.9, h * 1.9) for r, h in [(0, -.055), (.037, -.055), (.038, -.05), (.036, 0), (.038, .05), (.037, .055), (.034, .053), (.034, -.04), (0, -.045)]], (x, y, z - .20), 'lata', 18); o.rotation_euler = (random.uniform(-.15, .15), 0, random.uniform(0, 6))
    tubo('Alambre', [(x, y, z), (x, y, z - .09)], .002, 'alambre', 4, suavizar=0)


def tambor(x, y, echado=0., giro=0.):
    perfil = [(0, -.44), (.27, -.44), (.29, -.425), (.285, -.41), (.283, -.16), (.295, -.145), (.283, -.13), (.283, .13), (.295, .145), (.283, .16), (.285, .41), (.29, .425), (.27, .44), (.265, .42), (0, .42)]
    o = torno('Tambor', perfil, (x, y, base(x, y) + (.29 if echado else .42)), 'tambor', 28, uv=.8); o.rotation_euler = (echado, 0, giro)


for a in ((6.9, 27.5), (7.55, 27.9), (-6.2, 34), (-5.6, 34.5), (-6.0, 34.9), (15, 44), (3.5, 47)): tambor(*a)
tambor(-2.9, 26.8, math.pi / 2, .7); tambor(8.8, 46, math.pi / 2, 2.)
for x, y, z, g in ((2.6, 27.2, 0, .3), (3.3, 27.5, 0, -.2), (2.9, 27.3, .42, .1), (-10.5, 31.5, 0, .5), (-10.0, 32.2, 0, 1.), (10.2, 41, 0, .4), (10.4, 40.6, .42, .9)):
    m = (.62, .42, .40); q = base(x, y) + z + .2
    o = caja('Cajon', (x, y, q), m, 'tabla', .008, .7); o.rotation_euler.z = g

# Los cerros de enfrente
bm = bmesh.new(); f = []
for i in range(181):
    # Lomas con picos de roca, como las que rodean al Longdon por el oeste
    a = 2 * math.pi * i / 180; r = 420; cerca = lambda f, z: noise.noise(Vector((math.cos(a) * f, math.sin(a) * f, z)))
    h = -6 + 62 * suave(.5 + 1.1 * cerca(1.7, 0)) + 16 * (1 - min(1, 3 * abs(cerca(4.5, 4)))) ** 2 + 5 * cerca(16, 2) + 2 * cerca(40, 2)
    f.append((bm.verts.new((math.cos(a) * r, 40 + math.sin(a) * r, -60)), bm.verts.new((math.cos(a) * r, 40 + math.sin(a) * r, h))))
for a, b in zip(f, f[1:]): bm.faces.new((a[0], a[1], b[1], b[0]))
objeto('Lejos', bm, 'lejos', True, 6.)

nombre = lambda o: o.name.split('.')[0]
SUELTOS = ('Lata', 'Tambor', 'Cajon')
juntar(('Suelo-col', 'Lejos') + tuple(o.name for o in bpy.data.objects if nombre(o) in SUELTOS), lambda o: 'Rocas-col' if nombre(o) == 'Roca' else 'Piedras' if nombre(o) == 'Piedra' else 'Madera-col' if nombre(o) == 'Poste' else 'Bolsas-col' if nombre(o) == 'Bolsa' else 'CajonPozo-col' if nombre(o) == 'CajonPozo' else 'Resto')
print('caras', sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'), 'fondo del pozo', altura(0, 0))
exportar(str(SALIDA))
