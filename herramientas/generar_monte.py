"""Modela la ladera de Longdon para la misión: terreno, afloramientos de roca, el pozo con su parapeto, el alambre con latas y lo que quedó tirado.
Uso: python generar_monte.py <carpeta de texturas> <monte.glb>
Las rocas son escaneadas (preparar_escaneados.py): acá se decide dónde va cada una y salen en monte_rocas.json; el modelo solo trae sus choques.
Y = hacia abajo de la ladera, por donde vienen; Z = arriba. El pozo está en el origen. Lo que termina en -col choca."""
import sys, math, random, json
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
ROCAS = json.loads((SALIDA.parent.parent / 'escaneados' / 'rocas.json').read_text()); PUESTAS = []
# Lo que dejó la artillería: x, y, radio
CRATERES = [(-6.5, 14.5, 1.7), (5.2, 17.5, 2.1), (-3.2, 21.0, 1.5), (13.5, 25.5, 2.4), (-15.5, 28.5, 2.2), (4.5, 36.0, 2.3), (-7.5, 40.5, 2.6), (17, 47, 2.4), (-21, 13.0, 1.8), (-2, 51, 2.5), (9.5, 7.0, 1.2)]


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
    for cx, cy, cr in CRATERES:
        d = math.hypot(x - cx, y - cy) / cr + .12 * ruido(x, y, .9, 21)
        if d < 1.7: h += -.36 * cr * .55 * (1 - suave(d / .95)) + .15 * math.exp(-((d - 1.08) / .22) ** 2)
    # Pisadas y terrones: nada queda liso
    h += .035 * ruido(x, y, 1.7, 31) * suave((r - 1.6) / 1.5)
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


def roca(medida, semilla, M):
    """Elige la roca escaneada, parada o acostada, que menos hay que estirar para que mida eso. Anota dónde va y deja su choque."""
    r = random.Random(semilla); mejor = None
    for nombre, d in ROCAS.items():
        for vuelta in (Matrix(), Matrix.Rotation(math.pi / 2, 4, 'Z'), Matrix.Rotation(math.pi / 2, 4, 'X'), Matrix.Rotation(math.pi / 2, 4, 'Y'), Matrix.Rotation(math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'X'), Matrix.Rotation(math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'Y')):
            m = [abs(x) for x in vuelta @ Vector(d['media'])]; k = [a / b for a, b in zip(medida, m)]; feo = max(k) / min(k) + r.random() * 1.1
            if not mejor or feo < mejor[0]: mejor = (feo, nombre, vuelta, k)
    _, nombre, vuelta, k = mejor; medio = sorted(k)[1]; k = [max(min(x, medio * 1.5), medio / 1.5) * 1.06 for x in k]
    T = M @ Matrix.Diagonal((*k, 1)) @ vuelta; PUESTAS.append((nombre, T)); bm = bmesh.new(); V = [bm.verts.new(T @ Vector(p)) for p in ROCAS[nombre]['puntos']]
    for c in ROCAS[nombre]['caras']:
        try: bm.faces.new([V[i] for i in c])
        except ValueError: pass
    return bm


def poner_roca(x, y, medida, semilla, giro=None, hundida=.35, inclina=.2, nombre='Roca'):
    r = random.Random(semilla * 7 + 1)
    M = Matrix.Translation((x, y, base(x, y) + medida[2] * (1 - hundida * 2))) @ Matrix.Rotation(giro if giro is not None else r.uniform(0, 6.3), 4, 'Z') @ Matrix.Rotation(r.uniform(-inclina, inclina), 4, 'X') @ Matrix.Rotation(r.uniform(-inclina, inclina), 4, 'Y')
    bm = roca(medida, semilla, M)
    if nombre == 'Piedra': bm.free(); return      # las chicas no frenan a nadie
    return objeto(nombre, bm, 'roca')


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
for k in range(420):
    a, d = random.uniform(0, 6.283), 1.9 + random.random() ** .6 * 28; x, y = math.cos(a) * d, math.sin(a) * d
    if abs(x) < .9 and y < 0: continue
    n += 1; s = random.uniform(.06, .2); poner_roca(x, y, (s * 1.3, s, s * .8), n, hundida=.25, nombre='Piedra')
# Parapeto del pozo: piedras apiladas adelante, más bajo en el medio, y bolsas a un costado
for fila in range(2):
    for k in range(15 - fila * 2):
        a = math.radians(-18 + (216) * (k + .5 * fila) / 14); rr = POZO + .52 + random.uniform(-.05, .06) + fila * .03
        if fila and 62 < math.degrees(a) < 118: continue
        x, y = math.cos(a) * rr, math.sin(a) * rr; n += 1; s = random.uniform(.15, .21) * (.62 if 52 < math.degrees(a) < 128 else 1); M = Matrix.Translation((x, y, altura(x, y) + .07 + fila * .24)) @ Matrix.Rotation(a + math.pi / 2 + random.uniform(-.2, .2), 4, 'Z'); objeto('Roca', roca((s * 1.35, s, s * .8), n, M), 'roca')
for x, y, z, g in ((1.72, -.9, .1, .3), (1.86, -1.35, .1, .2), (1.78, -1.12, .26, .3), (-1.75, -.95, .1, -.35), (-1.9, -1.42, .1, -.2)):
    o = caja('Bolsa', (x, y, altura(x, y) + z), (.52, .30, .17), 'arpillera', .075, .35, seg=4); o.rotation_euler.z = g + 1.2
# Los puestos de Beto, Ramón y Sosa (que tiene dos): piedras apiladas en arco. Si cambian, cambiarlos también en longdon.tscn
azar = random.Random(7)
for px, py in ((-2.95, 3.3), (4.5, 4.7), (-7.6, 2.8), (7.7, 2.4)):
    for fila in range(2):
        for k in range(8 - fila):
            a = math.radians(14 + 152 * (k + .5 * fila) / 7); s = azar.uniform(.19, .25); x, y = px + math.cos(a) * 1.12, py + math.sin(a) * 1.02; M = Matrix.Translation((x, y, altura(x, y) + .10 + fila * .31)) @ Matrix.Rotation(a + math.pi / 2 + azar.uniform(-.2, .2), 4, 'Z'); objeto('Roca', roca((s * 1.35, s, s * .85), 5000 + k + 10 * fila + int(px * 100), M), 'roca')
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
juntar(('Suelo-col', 'Lejos') + tuple(o.name for o in bpy.data.objects if nombre(o) in SUELTOS), lambda o: 'Rocas-colonly' if nombre(o) == 'Roca' else 'Madera-col' if nombre(o) == 'Poste' else 'Bolsas-col' if nombre(o) == 'Bolsa' else 'CajonPozo-col' if nombre(o) == 'CajonPozo' else 'Resto')
print('caras', sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'), 'fondo del pozo', altura(0, 0))
exportar(str(SALIDA))
# De Blender (Z arriba) a Godot (Y arriba): cada roca con sus doce números, base por columnas y lugar
G = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))); salida = {}
for nombre_r, T in PUESTAS:
    M = G @ T @ G.inverted(); salida.setdefault(nombre_r, []).append([round(M[i][j], 4) for j in range(4) for i in range(3)])
SALIDA.with_name('monte_rocas.json').write_text(json.dumps({'rocas': salida, 'crateres': [[x, -y, r] for x, y, r in CRATERES]}))
print('rocas', {k: len(v) for k, v in salida.items()})
