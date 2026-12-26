"""Modela el camino del repliegue: la huella que baja de Longdon, las piedras donde cubrirse, los cráteres, lo que fueron dejando y, al fondo, el pueblo y la bahía.
Uso: python generar_huella.py <carpeta de texturas> <huella.glb>
Y = hacia adelante, hacia el pueblo; Z = arriba. La huella pasa por x = medio(y): la misma cuenta está en repliegue.gd. Lo que termina en -col choca.
Sin texturas: el suelo y las rocas escaneadas los pone el juego, los mismos del monte. Las rocas salen en huella_rocas.json; el modelo solo trae sus choques."""
import sys, math, random
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import material, objeto, caja, torno, juntar, exportar
import rocas_escaneadas
from rocas_escaneadas import roca

SALIDA = Path(sys.argv[-1]); random.seed(1406); rocas_escaneadas.cargar(SALIDA.parent.parent / 'escaneados')
for args in (dict(nombre='suelo', color=(.1, .1, .07), rug=1.), dict(nombre='roca', color=(.3, .3, .29), rug=.95), dict(nombre='lejos', color=(.05, .055, .062), rug=1.), dict(nombre='tabla', color=(.17, .14, .10), rug=.95),
             dict(nombre='verde', color=(.07, .08, .04), rug=.6), dict(nombre='lona', color=(.10, .11, .06), rug=1.), dict(nombre='pared', color=(.42, .42, .41), rug=.9), dict(nombre='pared_2', color=(.25, .27, .27), rug=.9),
             dict(nombre='techo_rojo', color=(.22, .05, .035), rug=.7), dict(nombre='techo_verde', color=(.045, .10, .07), rug=.7), dict(nombre='techo_gris', color=(.14, .15, .16), rug=.7)):
    material(**args)

suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))
ruido = lambda x, y, f, s: noise.noise(Vector((x * f, y * f, s)))
medio = lambda y: 5 * math.sin(y / 23) + 2.2 * math.sin(y / 11)
LOMA = 146          # desde acá se ve el pueblo
# Cráteres: x respecto de la huella, y, radio
CRATERES = [(3.4, 14, 1.5), (-4.6, 24, 2.1), (5.6, 33, 1.7), (-2.6, 56, 1.3), (6.8, 61, 2.4), (-6.2, 68, 1.8), (3.0, 92, 1.4), (-5.0, 99, 2.2), (7.5, 105, 1.9), (-3.4, 128, 1.6), (5.0, 134, 2.0), (-9, 44, 2.3), (10, 84, 2.2), (-11, 118, 2.4)]


# Los pozos del campamento, a los costados de la huella: x respecto de la huella, y, radio. Los usa primera_parte.gd
POZOS = [(-5.2, 50.5, 1.25), (5.0, 48.0, 1.25)]


def base(x, y):
    baja = -.085 * max(0, min(y, 120)) + 3.0 * suave((y - 122) / (LOMA - 122)) - 23 * suave((y - LOMA - 2) / 120)
    lado = x - medio(max(-20, min(y, 170))); orilla = suave((abs(lado) - 1.2) / 5)
    n = ruido(x, y, .04, 3) * 1.7 + ruido(x, y, .14, 7) * .5 + ruido(x, y, .5, 9) * .09
    lados = 4.5 * suave((abs(lado) - 20) / 22) * (1 - suave((y - 120) / 40)) + 5 * suave((-y - 8) / 14)
    return baja + n * orilla * (1 - .7 * suave((y - 170) / 40)) + lados + .035 * ruido(x, y, .9, 2) - .07 * math.exp(-((abs(lado) - .55) / .22) ** 2)


def altura(x, y):
    h = base(x, y)
    for cx, cy, r in CRATERES:
        d = math.hypot(x - medio(cy) - cx, y - cy) / r
        if d < 2: h += (-.42 * r * (1 - suave(d / .95)) + .16 * r * math.exp(-((d - 1.1) / .25) ** 2)) * (1 + .5 * ruido(x, y, 1.6, 5))
    for cx, cy, r in POZOS:
        d = math.hypot(x - medio(cy) - cx, y - cy)
        h += -.75 * (1 - suave((d - r + .35) / .6)) + .2 * math.exp(-((d - r - .65) / .4) ** 2)
    return h


def tramo(a, b, n, k):
    """Puntos entre a y b, apretados cerca de cero."""
    f = lambda u: math.sinh(k * u) / math.sinh(k)
    return [a * f(1 - i / (n * .35)) if i < n * .35 else b * f((i - n * .35) / (n - n * .35)) for i in range(n + 1)]


X = [90 * math.sinh(2.6 * u) / math.sinh(2.6) for u in ((i / 75 - 1) for i in range(151))]
Y = sorted([-24 + i * .75 for i in range(264)] + [45.375 + i * .375 for i in range(22) if i % 2 == 0])      # más fino donde están los pozos
bm = bmesh.new(); V = [[bm.verts.new((x + medio(max(-20, min(y, 170))) * math.exp(-(x / 40) ** 2), y, 0)) for x in X] for y in Y]
for f in V:
    for v in f: v.co.z = altura(v.co.x, v.co.y)
for j in range(len(Y) - 1):
    for i in range(len(X) - 1): bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]))
objeto('Suelo-col', bm, 'suelo', True, 1., None, 180)
# De ahí al agua, más grueso
bm = bmesh.new(); V = [[bm.verts.new((x * 9 - 40, 172 + j * 12, base(x * 9 - 40, 172 + j * 12) - .25)) for x in range(-45, 54)] for j in range(27)]
for j in range(26):
    for i in range(98): bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]))
lejos = objeto('SueloLejos', bm, 'suelo', True, 1., None, 180)
if lejos.data.polygons[0].normal.z < 0: lejos.data.flip_normals()


def poner_roca(x, y, medida, semilla, giro=None, hundida=.35, inclina=.2, nombre='Roca'):
    if nombre != 'Parapeto' and any(math.hypot(x - medio(cy) - cx, y - cy) < r + .5 + medida[0] for cx, cy, r in POZOS): return
    r = random.Random(semilla * 7 + 1)
    M = Matrix.Translation((x, y, base(x, y) + medida[2] * (1 - hundida * 2))) @ Matrix.Rotation(giro if giro is not None else r.uniform(0, 6.3), 4, 'Z') @ Matrix.Rotation(r.uniform(-inclina, inclina), 4, 'X') @ Matrix.Rotation(r.uniform(-inclina, inclina), 4, 'Y')
    bm = roca(medida, semilla, M)
    if nombre != 'Roca': bm.free(); return      # las chicas no frenan a nadie
    return objeto(nombre, bm, 'roca')


n = 0
# Donde cubrirse: tres pares de piedras grandes, un poco después de cada tramo descubierto
for y in (40, 80, 114):
    for lado, a, b, c in ((-2.9, 1.5, .8, 1.15), (3.1, 1.3, .8, 1.05)): n += 1; poner_roca(medio(y) + lado, y, (a, b, c), n + 300, giro=random.uniform(-.3, .3), hundida=.24, inclina=.1)
# El final del afloramiento de Longdon, atrás y a los costados de la salida: lajas grandes, volcadas todas para el mismo lado, más altas en el medio de cada mogote, con piedra caída al pie
az = random.Random(77)
for cx, cy, largo, rumbo, alto in ((-16, -6, 22, .35, 3.0), (17, -4, 22, 2.8, 3.4), (0, -20, 34, .05, 4.2), (-24, 22, 20, 1.3, 2.4), (26, 34, 22, 1.8, 2.6), (-27, 74, 18, 1.5, 2.0)):
    mogotes = [(az.uniform(-.5, .5) * largo, az.uniform(.55, 1.15)) for _ in range(int(largo / 7) + 1)]; vuelco = az.uniform(.28, .5) * az.choice((-1, 1))
    for m, fuerza in mogotes:
        for k in range(7):
            t = m + az.gauss(0, 1.9); f = math.exp(-((t - m) / 2.6) ** 2); lado = az.gauss(0, 1.3); n += 1
            medida = (az.uniform(1.5, 2.9), az.uniform(.8, 1.6), alto * fuerza * (.28 + .5 * f) * az.uniform(.7, 1.15))
            x, y = cx + math.cos(rumbo) * t - math.sin(rumbo) * lado, cy + math.sin(rumbo) * t + math.cos(rumbo) * lado
            M = Matrix.Translation((x, y, base(x, y) + medida[2] * .22)) @ Matrix.Rotation(rumbo + az.gauss(0, .3), 4, 'Z') @ Matrix.Rotation(vuelco + az.gauss(0, .12), 4, 'X') @ Matrix.Rotation(az.gauss(0, .12), 4, 'Y')
            objeto('Roca', roca(medida, n, M), 'roca')
        for k in range(9):
            t = m + az.gauss(0, 3.4); lado = az.gauss(0, 2.8); s = az.uniform(.18, .62); n += 1
            poner_roca(cx + math.cos(rumbo) * t - math.sin(rumbo) * lado, cy + math.sin(rumbo) * t + math.cos(rumbo) * lado, (s * 1.4, s, s * .8), n, hundida=.32, inclina=.4, nombre='Roca' if s > .4 else 'Piedra')
for k in range(110):
    y = random.uniform(-10, 165) ; x = medio(y) + random.choice((-1, 1)) * random.uniform(5.5, 45); s = random.uniform(.3, 1.1) * (1.2 - y / 220)
    n += 1; poner_roca(x, y, (s * random.uniform(.8, 1.4), s * random.uniform(.6, 1), s * random.uniform(.5, .9)), n, inclina=.3)
for k in range(260):
    y = random.uniform(-12, 165); x = medio(y) + random.choice((-1, 1)) * random.uniform(1.1, 16); s = random.uniform(.05, .18)
    n += 1; poner_roca(x, y, (s * 1.3, s, s * .8), n, hundida=.25, nombre='Piedra')
for cx, cy, r in CRATERES:
    for k in range(14):
        a = random.uniform(0, 6.283); d = r * random.uniform(.9, 2.1); x, y = medio(cy) + cx + math.cos(a) * d, cy + math.sin(a) * d; s = random.uniform(.04, .13); n += 1
        if abs(x - medio(y)) > .9: poner_roca(x, y, (s, s, s * .7), n, hundida=.2, nombre='Terron')


# El parapeto de cada pozo, abierto del lado de la huella, y un paño de carpa que lo tapa a medias
for cx, cy, r in POZOS:
    x0 = medio(cy) + cx; afuera = math.pi if cx < 0 else 0; r2 = random.Random(int(cy * 10))
    for k in range(11):
        a = afuera + (k - 5) * .42; s = r2.uniform(.2, .34); n += 1
        poner_roca(x0 + math.cos(a) * (r + .5), cy + math.sin(a) * (r + .5), (s * 1.3, s, s * .8), n, hundida=.12, inclina=.25, nombre='Parapeto')
    bm = bmesh.new(); m = 9; G = []
    for i in range(m):
        for j in range(m):
            u, v = i / (m - 1) * 2 - 1, j / (m - 1) * 2 - 1; x, y = x0 + math.cos(afuera) * (.55 + u * 1.25), cy + v * 1.75
            borde = altura(x0 + math.cos(afuera) * (r + .6), cy) + .3
            G.append(bm.verts.new((x, y, borde + .62 * (1 - v * v * .8) - .30 * (u + 1) / 2 - .10 * math.cos(u * 5) * (1 - abs(v)) + .03 * noise.noise(Vector((x * 3, y * 3, 1))))))
    for i in range(m - 1):
        for j in range(m - 1): bm.faces.new((G[i * m + j], G[i * m + j + 1], G[(i + 1) * m + j + 1], G[(i + 1) * m + j]))
    q = objeto('Carpa', bm, 'lona', True); q.modifiers.new('g', 'SOLIDIFY').thickness = .012
    for v in (-1.72, 1.72):
        z = altura(x0 - math.cos(afuera) * .7, cy + v); o = caja('Palo', (x0 - math.cos(afuera) * .68, cy + v, z + .3), (.05, .05, .75), 'tabla', .006)


# Lo que fueron dejando los que pasaron antes. De los cajones va solo el choque: los cajones y las mochilas que se ven los pone paisaje_huella.gd
def casco(x, y, giro):
    perfil = [(0, .155), (.05, .151), (.09, .132), (.118, .10), (.132, .055), (.138, .0), (.142, -.012), (.134, -.01), (.126, .05), (.10, .108), (.05, .142), (0, .146)]
    o = torno('Casco', perfil, (x, y, altura(x, y) + .06), 'verde', 24); o.rotation_euler = (random.uniform(2.3, 3.6), random.uniform(-.4, .4), giro)
def cajon(x, y, g, echado=0.):
    o = caja('Cajon', (x, y, altura(x, y) + (.16 if not echado else .2)), (.72, .36, .30), 'verde', .008); o.rotation_euler = (echado, 0, g)
for lado, y in ((1.5, 9), (-1.8, 27), (1.9, 47), (-1.4, 63), (2.2, 87), (-2.0, 107), (1.6, 126), (-1.7, 138)): casco(medio(y) + lado, y, random.uniform(0, 6))
for lado, y, g, e in ((-2.4, 18, .4, 0), (-2.9, 19, 1.3, 1.5), (2.6, 53, .9, 0), (-2.6, 90, .2, 1.4), (3.2, 121, 1.1, 0)): cajon(medio(y) + lado, y, g, e)
# El alambrado que acompaña el último tramo
for k in range(13):
    y = 100 + k * 4.2; x = medio(y) + 6.5; o = caja('Poste', (x, y, altura(x, y) + .5), (.09, .09, 1.2), 'tabla', .008); o.rotation_euler = (random.uniform(-.12, .12), random.uniform(-.12, .12), 0)

# El pueblo, a trescientos metros: cajas con techo a dos aguas, en filas que bajan hacia el agua
random.seed(33)
def casa(x, y, a, b, h, g, pared, techo):
    z = base(x, y) - .6; bm = bmesh.new(); P = [(-a, -b), (a, -b), (a, b), (-a, b)]; M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(g, 4, 'Z'); q = lambda *p: bm.verts.new(M @ Vector(p))
    ab, ar = [q(*p, 0) for p in P], [q(*p, h) for p in P]
    for i in range(4): bm.faces.new((ab[i], ab[(i + 1) % 4], ar[(i + 1) % 4], ar[i]))
    c1, c2 = q(-a, 0, h + b * .75), q(a, 0, h + b * .75); bm.faces.new((ar[3], ar[0], c1)); bm.faces.new((ar[1], ar[2], c2)); objeto('Pared', bm, pared, False)
    bm = bmesh.new(); s = .35; c1, c2 = q(-a - s, 0, h + b * .75 + .05), q(a + s, 0, h + b * .75 + .05)
    for l in (-1, 1): bm.faces.new((q(-a - s, l * (b + s), h - .2), q(a + s, l * (b + s), h - .2), c2, c1))
    objeto('Techo', bm, techo, False)
for fila in range(8):
    y = 318 + fila * 19
    for k in range(-13, 17):
        if random.random() < .22: continue
        casa(k * 15 + random.uniform(-3, 3) - 20, y + random.uniform(-3, 3), random.uniform(3.2, 5.5), random.uniform(2.6, 3.6), random.uniform(2.6, 3.4) + (2 if random.random() < .12 else 0), random.choice((0, math.pi / 2)) + random.uniform(-.06, .06), random.choice(('pared', 'pared', 'pared_2')), random.choice(('techo_rojo', 'techo_verde', 'techo_gris', 'techo_gris')))

# Los cerros: a los costados, y del otro lado de la bahía
bm = bmesh.new(); f = []
for i in range(181):
    a = 2 * math.pi * i / 180; r = 900; cerca = lambda f, z: noise.noise(Vector((math.cos(a) * f, math.sin(a) * f, z))); al_pueblo = suave((math.sin(a) - .55) / .3)
    h = (-8 + 95 * suave(.5 + 1.0 * cerca(1.7, 0)) + 22 * (1 - min(1, 3 * abs(cerca(4.5, 4)))) ** 2) * (1 - .62 * al_pueblo) + 6 * cerca(16, 2) + 2 * cerca(40, 2)
    f.append((bm.verts.new((math.cos(a) * r, 60 + math.sin(a) * r, -90)), bm.verts.new((math.cos(a) * r, 60 + math.sin(a) * r, h))))
for a, b in zip(f, f[1:]): bm.faces.new((a[0], a[1], b[1], b[0]))
objeto('Lejos', bm, 'lejos', True)

nombre = lambda o: o.name.split('.')[0]
juntar(('Suelo-col', 'SueloLejos', 'Lejos'), lambda o: {'Roca': 'Rocas-colonly', 'Pared': 'Pueblo', 'Techo': 'Pueblo', 'Cajon': 'Dejado-colonly'}.get(nombre(o), 'Resto'))
print('alturas', [round(altura(medio(y), y), 2) for y in (0, 40, 80, 114, 146, 170)], 'agua', base(0, 480))
exportar(str(SALIDA))
rocas_escaneadas.escribir(SALIDA.with_name('huella_rocas.json'), [[medio(y) + x, -y, r] for x, y, r in CRATERES])
