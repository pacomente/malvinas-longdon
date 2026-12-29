"""Modela el Longdon de "Los que quedan": la ladera, la trinchera en zigzag que une los puestos de los cuatro, el refugio, las crestas y todo lo que fueron juntando.
Uso: python generar_trinchera.py <carpeta de texturas> <monte_trinchera.glb>
Las rocas son escaneadas (preparar_rocas_longdon.py): acá se decide dónde va cada una y salen en monte_trinchera_rocas.json; el modelo solo trae sus choques.
Y = hacia abajo de la ladera, por donde vienen; Z = arriba. El puesto de Martín está en el origen. Lo que termina en -col choca."""
import sys, math, random, json
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, objeto, caja, torno, tubo, tela, juntar

SALIDA = Path(sys.argv[-1]); ESCANEADOS = SALIDA.parent.parent / 'escaneados'; random.seed(1982)
for args in (dict(nombre='suelo', color=(.1, .1, .07), rug=1.), dict(nombre='pared', color=(.12, .09, .06), rug=1.), dict(nombre='roca', color=(.3, .3, .29), rug=.95), dict(nombre='lejos', color=(.02, .025, .035), rug=1.),
             dict(nombre='tabla', tex='weathered_planks_diff', normal='weathered_planks_nor', trug='weathered_planks_rough', tinte=(.36, .34, .31)), dict(nombre='arpillera', tex='hessian_230_diff', normal='hessian_230_nor', trug='hessian_230_rough', tinte=(.21, .19, .145), fuerza=1.8),
             dict(nombre='chapa', tex='corrugated_iron_02_diff', normal='corrugated_iron_02_nor', trug='corrugated_iron_02_rough', tinte=(.34, .345, .33), metal=.35),
             dict(nombre='tambor', tex='worn_corrugated_iron_diff', trug='worn_corrugated_iron_rough', tinte=(.55, .62, .5), metal=.4), dict(nombre='lata', color=(.78, .77, .72), rug=.4, metal=.35), dict(nombre='alambre', color=(.2, .19, .18), rug=.5, metal=.8),
             dict(nombre='verde_caja', color=(.07, .08, .04), rug=.7), dict(nombre='lona', color=(.038, .043, .024), rug=.95, normal='lona_normal'), dict(nombre='frazada', color=(.05, .044, .037), rug=1., normal='lona_normal', fuerza=1.4),
             dict(nombre='racion', color=(.13, .135, .10), rug=.5, metal=.3), dict(nombre='laton', color=(.62, .42, .16), rug=.35, metal=.9), dict(nombre='enlozado', color=(.12, .14, .12), rug=.35)):
    material(**args)

suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))
ruido = lambda x, y, f, s: noise.noise(Vector((x * f, y * f, s)))
# Lo que dejó la artillería: x, y, radio
CRATERES = [(-6.5, 14.5, 1.7), (5.2, 17.5, 2.1), (-3.2, 21.0, 1.5), (13.5, 25.5, 2.4), (-15.5, 28.5, 2.2), (4.5, 36.0, 2.3), (-7.5, 40.5, 2.6), (17, 47, 2.4), (-21, 13.0, 1.8), (-2, 51, 2.5), (9.5, 9.0, 1.2), (-1.8, 8.6, 1.0), (13.5, -4.5, 1.5)]

# La trinchera: x, y, medio ancho y hondo de cada punto. En zigzag, para que una explosión no la barra entera
FRENTE = [(-15.4, .2, .6, 0.), (-13.6, 1.3, .68, .82), (-12.0, 2.5, 1.02, .86), (-9.9, 2.3, .68, .86), (-8.2, 3.7, .68, .86), (-6.0, 3.2, 1.02, .86), (-4.3, 2.2, .68, .86), (-3.0, .6, .68, .86), (-1.4, .1, .72, .86), (0, 0, 1.12, .86),
          (1.7, -.2, .70, .86), (3.3, 1.3, .68, .86), (5.3, 1.3, .68, .86), (6.5, 2.8, .68, .86), (8.3, 3.6, 1.02, .86), (10.1, 2.6, .68, .82), (12.0, .9, .6, 0.)]
ATRAS = [(-3.0, .6, .68, .86), (-3.3, -1.2, .66, .92), (-4.8, -2.6, .66, 1.02), (-5.2, -4.0, .68, 1.12)]
REFUGIO = [(-5.2, -4.0, .68, 1.12), (-5.3, -5.0, 1.12, 1.18), (-5.3, -6.5, 1.08, 1.18)]
SUBIDA = [(0, 0, .66, .86), (0, -.8, .70, .86), (0, -1.9, .72, .40), (0, -3.0, .85, 0.)]
TRAMOS = [t for L in (FRENTE, ATRAS, REFUGIO, SUBIDA) for t in zip(L, L[1:])]
PUESTOS = [(-12.0, 2.5), (-6.0, 3.2), (0, 0), (8.3, 3.6)]


def base(x, y):
    # Baja fuerte al principio y después se aplana: desde el pozo se domina todo lo que sube
    baja = -5.3 * (1 - math.exp(-max(0, y - 2) / 22)) - 2.2 * suave((y - 62) / 14) + .10 * max(0, -y) + 5.5 * suave((-y - 11) / 14)
    lados = 7 * suave((abs(x + 3 * ruido(x, y, .03, 1)) - 36) / 20)
    n = ruido(x, y, .055, 3) * 1.3 + ruido(x, y, .17, 7) * .38 + ruido(x, y, .6, 9) * .07
    n *= 1 - .75 * suave((28 - abs(x)) / 8) * suave((58 - y) / 10) * (1 if y > 0 else 0)      # sin lomas en el medio que los tapen
    return baja + lados + n * suave((math.hypot(x, y) - 2) / 9) * (.35 + .65 * suave((max(abs(x) / 1.5, abs(y)) - 7) / 6))


def zanja(x, y):
    """Cuánto falta para el borde (negativo adentro), y a qué altura queda el piso ahí."""
    if not (-18 < x < 15 and -10 < y < 8): return 9., 0., 0.
    mejor = None
    for (ax, ay, ar, ah), (bx, by, br, bh) in TRAMOS:
        dx, dy = bx - ax, by - ay; t = max(0., min(1., ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        cx, cy = ax + dx * t, ay + dy * t; d = math.hypot(x - cx, y - cy) - (ar + (br - ar) * t)
        if not mejor or d < mejor[0]: mejor = (d, ah + (bh - ah) * t, cx, cy)
    d, hondo, cx, cy = mejor
    return d + .07 * ruido(x, y, 1.9, 41) + .03 * ruido(x, y, 5.5, 43), hondo, base(cx, cy) - hondo


def sin_zanja(x, y, F, hondo):
    """El terreno con la tierra que sacaron de la trinchera, sin contar el hueco."""
    h = base(x, y)
    if F < 3:
        # La tierra sacada va adelante, y un poco atrás
        _, _, _ = F, hondo, h; adelante = suave((zanja(x, y - .5)[0] - zanja(x, y + .5)[0]) * -.5 + .5) if F > -.3 else .5
        h += (hondo / .86) * (.09 + .13 * adelante) * math.exp(-((F - .42) / .36) ** 2) * (1 + .5 * ruido(x, y, 1.6, 51))
        h += (hondo / .86) * .05 * abs(ruido(x, y, 4.2, 53)) * suave(F / .1) * suave((1.4 - F) / .7)
    for cx, cy, cr in CRATERES:
        d = math.hypot(x - cx, y - cy) / cr + .12 * ruido(x, y, .9, 21)
        if d < 1.7: h += -.36 * cr * .55 * (1 - suave(d / .95)) + .15 * math.exp(-((d - 1.08) / .22) ** 2)
    # Pisadas y terrones: nada queda liso
    return h + .035 * ruido(x, y, 1.7, 31) + .012 * ruido(x, y, 5, 33)


def altura(x, y):
    F, hondo, piso = zanja(x, y); h = sin_zanja(x, y, F, hondo)
    if F < .15:
        k = 1 - suave((F + .06) / .13); h = h * (1 - k) + (piso + .022 * ruido(x, y, 2.6, 61) + .012 * ruido(x, y, 8, 63)) * k
    return h


arriba = lambda x, y: sin_zanja(x, y, *zanja(x, y)[:2])


def activar(me):
    """Sin esto el .glb sale sin los colores."""
    me.color_attributes.active_color_index = 0; me.color_attributes.render_color_index = 0


def pintar(o, color):
    """Un color por vértice: el juego lo usa para saber qué es barro, qué es tierra sacada y cuán abajo está."""
    c = o.data.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT')
    for i, v in enumerate(o.data.vertices): c.data[i].color = (*color(v), 1)
    activar(o.data)


# --- El suelo: una grilla fina donde está la trinchera, que se abre hacia afuera
def eje(desde, hasta, fino, a, b, crece):
    P = [a + fino * i for i in range(int((b - a) / fino) + 1)]
    for signo, fin in ((-1, desde), (1, hasta)):
        paso, p = fino, P[0] if signo < 0 else P[-1]
        while (p - fin) * signo < 0:
            paso = min(paso * crece, 4.5); p += signo * paso; P = [p] + P if signo < 0 else P + [p]
    return P


X, Y = eje(-62, 62, .11, -16, 12.6, 1.075), eje(-38, 150, .11, -8, 5.6, 1.06)
bm = bmesh.new(); datos = []; V = []
for y in Y:
    V.append([bm.verts.new((x, y, altura(x, y))) for x in X])
for j in range(len(Y) - 1):
    for i in range(len(X) - 1): bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]))
suelo = objeto('Suelo-col', bm, 'suelo', True, 1., None, 180)


def color_suelo(v):
    F, hondo, _ = zanja(v.co.x, v.co.y); k = min(1, hondo / .4)
    pisoteado = max(1 - suave((math.hypot(v.co.x - 1.6, v.co.y + 4.1) - 1.6) / 1.6), 1 - suave((F - .05) / (.5 + .7 * abs(ruido(v.co.x, v.co.y, .7, 71)))) * 1)
    return pisoteado, suave((-F - .1) / .3) * k, math.exp(-((F - .4) / .4) ** 2) * k


pintar(suelo, color_suelo)


# --- Las paredes: cinta con bultos, cortes de pala y el borde de pasto que cuelga
def contornos(F, x0, y0, paso, nx, ny):
    """Líneas donde F vale cero (cuadrados en marcha), como listas de puntos cerradas."""
    G = [[F(x0 + i * paso, y0 + j * paso) for i in range(nx)] for j in range(ny)]; sigue = {}; punto = {}

    def corte(a, b):
        k = (min(a, b), max(a, b))
        if k not in punto:
            (i, j), (m, n) = k; u, v = G[j][i], G[n][m]; t = u / (u - v); punto[k] = (x0 + (i + (m - i) * t) * paso, y0 + (j + (n - j) * t) * paso)
        return k
    for j in range(ny - 1):
        for i in range(nx - 1):
            e = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; s = [G[b][a] < 0 for a, b in e]; sale, entra = [], []
            for k in range(4):
                if s[k] != s[(k + 1) % 4]: (sale if s[k] else entra).append(corte(e[k], e[(k + 1) % 4]))
            for a, b in zip(sale, entra): sigue[a] = b
    lineas = []
    while sigue:
        a = next(iter(sigue)); L = [a]
        while a in sigue: a = sigue.pop(a); L.append(a)
        lineas.append([punto[k] for k in L])
    return lineas


def parejo(L, paso):
    """Reparte los puntos a la misma distancia."""
    largo = sum(math.dist(a, b) for a, b in zip(L, L[1:])); n = max(8, int(largo / paso)); falta, S, quiere = 0., [], 0.
    for a, b in zip(L, L[1:]):
        d = math.dist(a, b)
        while quiere <= falta + d and d > 0: t = (quiere - falta) / d; S.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)); quiere += largo / n
        falta += d
    return S[:n]


def afuera(x, y, e=.05):
    dx, dy = zanja(x + e, y)[0] - zanja(x - e, y)[0], zanja(x, y + e)[0] - zanja(x, y - e)[0]; k = math.hypot(dx, dy) or 1; return dx / k, dy / k


BORDES = [parejo(L, .065) for L in contornos(lambda x, y: zanja(x, y)[0], -17, -9.5, .12, 260, 145) if len(L) > 40]
print('bordes', [len(b) for b in BORDES])
FILAS = 15; bm = bmesh.new(); capa = bm.verts.layers.float_color.new('Color')
for L in BORDES:
    cols = []
    for k, (x, y) in enumerate(L):
        nx, ny = afuera(x, y); F, hondo, piso = zanja(x, y); techo = arriba(x + nx * .1, y + ny * .1); alto = techo - piso; col = []
        if alto < .12: cols.append(None); continue
        for f in range(FILAS):
            t = f / (FILAS - 1); z = piso - .05 + (alto + .05) * t; p = Vector((x * 1.0, y * 1.0, z))
            # La turba de arriba sobresale; abajo, la arcilla se comió un poco y se ensancha contra el piso
            sale = .055 + .10 * (1 - t) ** 2 + .035 * suave((t - .68) / .12)
            sale += .075 * noise.noise(p * 2.3) + .050 * noise.noise(p * 5.7 + Vector((3, 1, 7))) + .022 * noise.noise(p * 14)
            # Cortes de pala: tajos verticales, cada uno a su profundidad
            pala = math.floor(k * .065 / .21 + .4 * math.sin(k * .05)); sale += .026 * math.sin(pala * 12.9898 + math.floor(t * 3.2) * 4.1)
            v = bm.verts.new((x - nx * sale, y - ny * sale, z)); v[capa] = (t, 0, noise.noise(p * 2.3) * .5 + .5, 1); col.append(v)
        # El borde: champas que se doblan sobre el pozo
        gordo = .045 + .05 * max(0, noise.noise(Vector((x * 2.1, y * 2.1, 5)))); cae = .075 + .06 * noise.noise(Vector((x * 3.3, y * 3.3, 9)))
        for afuera_, sube, verde in ((-cae, -.01, .8), (-cae - .012, gordo * .6, 1), (-cae * .3, gordo, 1), (.10, gordo * .9, 1), (.24, gordo * .35, 1), (.36, -.05, 1)):
            px, py = x + nx * afuera_, y + ny * afuera_; v = bm.verts.new((px, py, (techo if afuera_ < .08 else arriba(px, py)) + sube + .012 * ruido(px, py, 9, 3))); v[capa] = (1, verde, .5 + .6 * noise.noise(Vector((px * 1.7, py * 1.7, 20))) + .45 * noise.noise(Vector((px * 5.3, py * 5.3, 27))), 1); col.append(v)
        cols.append(col)
    for a, b in zip(cols, cols[1:] + cols[:1]):
        if a and b:
            for i in range(len(a) - 1): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
me = bpy.data.meshes.new('Pared'); bm.normal_update()
# Las normales miran hacia adentro del pozo
bm.faces.ensure_lookup_table(); f = bm.faces[len(bm.faces) // 3]; c = f.calc_center_median(); nx, ny = afuera(c.x, c.y)
if f.normal.x * nx + f.normal.y * ny > 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
bm.to_mesh(me); bm.free(); activar(me); me.materials.append(MATS['pared']); me.shade_smooth(); pared = bpy.data.objects.new('Pared', me); bpy.context.scene.collection.objects.link(pared)

# --- Rocas
ROCAS = json.loads((ESCANEADOS / 'rocas_longdon.json').read_text()); PUESTAS = []


def escaneo(nombre, M, choca=True, a='roca'):
    PUESTAS.append((nombre, M.copy()))
    if not choca: return
    bm = bmesh.new(); V = [bm.verts.new(M @ Vector(p)) for p in ROCAS[nombre]['puntos']]
    for c in ROCAS[nombre]['caras']:
        try: bm.faces.new([V[i] for i in c])
        except ValueError: pass
    objeto('Roca', bm, 'roca')


def pararla(nombre, x, y, escala, giro=0., hunde=.12, inclina=.05, choca=True, piso=None):
    """Apoya la roca donde el terreno está más bajo de toda su planta, así no queda en el aire. Sin giro, la cara buena mira cuesta arriba."""
    mx, my, mz = (m * escala for m in ROCAS[nombre]['mide']); piso = piso or base; c, s = math.cos(giro), math.sin(giro)
    z = min(piso(x + c * u * mx - s * v * my, y + s * u * mx + c * v * my) for u in (-.4, 0, .4) for v in (-.4, 0, .4))
    escaneo(nombre, Matrix.Translation((x, y, z - hunde * mz)) @ Matrix.Rotation(giro, 4, 'Z') @ Matrix.Rotation(random.uniform(-inclina, inclina), 4, 'X') @ Matrix.Rotation(random.uniform(-inclina, inclina), 4, 'Y') @ Matrix.Scale(escala, 4), choca)


G = math.radians
# Las crestas que encierran la posición: nombre, x, y, escala, para dónde mira. El Colmillo va de costado: de frente su escaneo parece un paredón de ladrillos
for n, x, y, e, g in (('Cresta', -26, 9, .82, 82), ('Cresta', 25, 8, .85, -80), ('Cresta', 4, -19.5, .95, 178), ('Cresta', -21, -14, .7, 140), ('Cresta', 25, -13, .7, 218), ('Cresta', -28, 37, .95, 60), ('Cresta', 29, 41, 1.0, -65), ('Cresta', -14, 60, .6, 12), ('Cresta', 16, 64, .7, -18), ('Cresta', -34, 72, 1.1, 40), ('Cresta', 35, 76, 1.1, -45), ('Cresta', 1, 88, .7, 4),
                      ('Farallon', -18.6, 2.6, .55, 78), ('Farallon', 16.0, 3.4, .60, -76), ('Farallon', -11.5, -9.5, .62, 165), ('Farallon', 11, -8.6, .66, 200), ('Farallon', -20, 23, .8, 70), ('Farallon', 21, 24, .85, -62), ('Farallon', -21, 50, .8, 35), ('Farallon', 23, 55, .8, -40),
                      ('Estratos', 4.95, -4.1, .52, -92), ('Estratos', 8.2, -5.6, .72, 172), ('Colmillo', -9.2, -4.6, 1.1, 200), ('Farallon', 18.5, 14, .62, -58), ('Farallon', -17.5, 14.5, .60, 64), ('Estratos', -13, 34, .9, 30), ('Estratos', 12, 38, .9, -28),
                      ('Colmillo', -14.8, -3.2, 1.0, 200), ('Colmillo', 11.2, -2.4, .9, 165), ('Colmillo', 2.2, -9.4, 1.1, 110), ('Colmillo', 15.5, 19.5, 1.2, -120), ('Colmillo', -14.5, 20, 1.2, 140)):
    pararla(n, x, y, e, G(g), .10)
# Detrás de esto se cubren los que suben
for n, x, y, e, g in (('Bloque', -11.8, 11.5, .95, 20), ('Penasco', 9.6, 11.0, .85, 200), ('Grupo', .6, 13.0, 1.15, 175), ('Bloque', 11.8, 17, 1.05, 130), ('Penasco', -9.8, 18, .8, 70), ('Grupo', 7.6, 21, 1.1, 10), ('Canto', -6.2, 24.8, 1.1, 0), ('Penasco', 1.4, 30.5, .8, 100),
                      ('Bloque', -10, 28, .8, 200), ('Grupo', 9.5, 32, 1.2, 0), ('Bloque', -16.5, 8.2, .8, 60), ('Penasco', 14.6, 9.0, .75, 10), ('Grupo', -4.8, 10.8, .8, 0), ('Laja', 4.6, 9.6, 1.15, 0)):
    pararla(n, x, y, e, G(g), .16)
FIJAS = [(M.translation.x, M.translation.y, max(ROCAS[n]['mide'][:2]) * M.to_scale().x * .5) for n, M in PUESTAS]
libre = lambda x, y, r: all(math.hypot(x - a, y - b) > c * .8 + r for a, b, c in FIJAS)
# Lajas paradas y bloques al pie de las crestas, más apretados que en el medio
SUELTAS = ['Bloque', 'Penasco', 'Grupo', 'Canto', 'Laja', 'Cuna', 'Canto', 'Laja']; n = 0
while n < 210:
    x, y = random.uniform(-42, 42), random.uniform(-15, 120); e = random.uniform(.35, 1.15)
    if zanja(x, y)[0] < 1.1 + e or abs(x) < 3 + 9 * y / 24 and -9 < y < 31 or not libre(x, y, e * .5) or random.random() > .25 + abs(x) / 30: continue
    n += 1; pararla(random.choice(SUELTAS), x, y, e, random.uniform(0, 6.3), random.uniform(.12, .32), .28)
# Pedregal: no frena a nadie
PIEDRITAS = ['PiedraA', 'PiedraB', 'PiedraC', 'PiedraD', 'Cascote', 'Astilla']


def piedrita(x, y, e, hunde=.3, piso=None, n=None):
    n = n or random.choice(PIEDRITAS); e *= 1 if n[0] == 'P' else .17
    escaneo(n, Matrix.Translation((x, y, (piso or altura)(x, y) - hunde * ROCAS[n]['mide'][2] * e)) @ Matrix.Rotation(random.uniform(0, 6.3), 4, 'Z') @ Matrix.Rotation(random.uniform(-.35, .35), 4, 'X') @ Matrix.Scale(e, 4), False)


for k in range(900):
    a, d = random.uniform(0, 6.283), 1.6 + random.random() ** .7 * 30; x, y = math.cos(a) * d * 1.25, math.sin(a) * d
    if -.05 < zanja(x, y)[0] < .25: continue
    piedrita(x, y, random.uniform(.35, 1.7) * (.45 if zanja(x, y)[0] < 0 else 1))
# Y sobre el borde de la trinchera, lo que salió al cavar
for L in BORDES:
    for x, y in L[::2]:
        if zanja(x, y)[1] < .3 or random.random() < .25: continue
        nx, ny = afuera(x, y); r = random.uniform(.02, .75); piedrita(x + nx * r, y + ny * r, random.uniform(.25, .95), .25, lambda a, b: arriba(a, b) + .055 * (r < .3))
# Al pie de cada roca grande siempre hay pedazos caídos
for a, b, c in FIJAS:
    for k in range(int(5 + c * 5)):
        t = random.uniform(0, 6.283); r = c * random.uniform(.7, 1.25); piedrita(a + math.cos(t) * r, b + math.sin(t) * r, random.uniform(.8, 3.4), .35)

# --- El parapeto: piedras apiladas en U alrededor de cada puesto, champas de turba y bolsas
bm_t = bmesh.new(); capa_t = bm_t.verts.layers.float_color.new('Color')


def champa(x, y, z, giro, m=(.34, .22, .13), acostada=0.):
    """Un pan de turba cortado con la pala: el pasto arriba y las raíces abajo."""
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1); bmesh.ops.subdivide_edges(b, edges=b.edges[:], cuts=2, use_grid_fill=True); s = random.uniform(0, 99)
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(giro, 4, 'Z') @ Matrix.Rotation(acostada, 4, 'X'); viejos = {}
    for v in b.verts:
        p = Vector(v.co); redondo = 1 - .22 * (p.length / .866) ** 6; q = Vector((p.x * m[0] * redondo, p.y * m[1] * redondo, p.z * m[2] * redondo)); q += Vector((noise.noise(q * 9 + Vector((s, 0, 0))), noise.noise(q * 9 + Vector((0, s, 0))), noise.noise(q * 9 + Vector((0, 0, s))))) * .028
        w = bm_t.verts.new(M @ q); w[capa_t] = (.55 + .4 * (p.z + .5), 1 if p.z > .4 else 0, random.uniform(.3, .7), 1); viejos[v] = w
    for f in b.faces: bm_t.faces.new([viejos[v] for v in f.verts])
    b.free()


def apilada(x, y, z, e, giro, n=None):
    n = n or random.choice(['Laja', 'Laja', 'Cuna', 'Canto', 'Grupo']); k = e / max(ROCAS[n]['mide'][:2])
    escaneo(n, Matrix.Translation((x, y, z)) @ Matrix.Rotation(giro, 4, 'Z') @ Matrix.Rotation(random.uniform(-.14, .14), 4, 'X') @ Matrix.Rotation(random.uniform(-.14, .14), 4, 'Y') @ Matrix.Scale(k, 4))


cerca_de = lambda x, y: min((math.hypot(x - a, y - b), a, b) for a, b in PUESTOS)
for L in BORDES:
    k = 0
    while k < len(L):
        x, y = L[k]; nx, ny = afuera(x, y); hondo = zanja(x, y)[1]; d, px, py = cerca_de(x, y); g = math.atan2(ny, nx) + math.pi / 2
        if hondo < .5 or zanja(x + nx * .6, y + ny * .6)[0] < .3: k += 4; continue
        frente = ny > .15; tira = abs(x - px) < (.95 if px == 0 else .45) and y > py and d < 1.7; en_puesto = d < 1.75 and y > py - .7
        if en_puesto and not tira:
            # Dos o tres hiladas de piedra, trabadas
            alto = 3 if frente and random.random() < .5 else 2; z = arriba(x + nx * .42, y + ny * .42) - .05
            for f in range(alto):
                e = random.uniform(.34, .50) * (1 - .12 * f); r = .40 + .05 * f + random.uniform(-.03, .05); apilada(x + nx * r, y + ny * r, z, e, g + random.uniform(-.25, .25)); z += e * .30
            if random.random() < .45: champa(x + nx * .42, y + ny * .42, z + .03, g + random.uniform(-.3, .3), acostada=random.uniform(-.1, .1))
            k += random.randint(5, 6)
        elif tira:
            apilada(x + nx * .46, y + ny * .46, arriba(x + nx * .46, y + ny * .46) - .10, random.uniform(.26, .34), g + random.uniform(-.2, .2), 'Laja'); k += 5
        elif frente:
            z = arriba(x + nx * .36, y + ny * .36)
            if random.random() < .55:
                for f in range(random.choice((1, 2, 2))): champa(x + nx * (.36 + .03 * f), y + ny * (.36 + .03 * f), z + .04 + .11 * f, g + random.uniform(-.2, .2), acostada=random.uniform(-.1, .1))
            else: apilada(x + nx * .42, y + ny * .42, z - .05, random.uniform(.26, .42), g + random.uniform(-.3, .3))
            k += random.randint(5, 7)
        else:
            if random.random() < .4: champa(x + nx * .4, y + ny * .4, arriba(x + nx * .4, y + ny * .4) + .03, random.uniform(0, 3), acostada=random.uniform(-.25, .25))
            elif random.random() < .3: apilada(x + nx * .45, y + ny * .45, arriba(x + nx * .45, y + ny * .45) - .06, random.uniform(.2, .36), random.uniform(0, 6))
            k += random.randint(6, 10)
# Piedras que asoman de la pared
for L in BORDES:
    for k in range(3, len(L), 9):
        x, y = L[k]; F, hondo, piso = zanja(x, y)
        if hondo < .5 or random.random() < .35: continue
        nx, ny = afuera(x, y); n = random.choice(PIEDRITAS); e = random.uniform(.6, 1.5) * (1 if n[0] == 'P' else .16)
        escaneo(n, Matrix.Translation((x - nx * .07, y - ny * .07, piso + random.uniform(.03, .5) * hondo)) @ Matrix.Rotation(random.uniform(0, 6.3), 4, 'Z') @ Matrix.Rotation(random.uniform(-1, 1), 4, 'X') @ Matrix.Scale(e, 4), False)


def bolsa(x, y, z, giro, m=(.45, .29, .20), cae=0.):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=7, use_grid_fill=True); s = random.uniform(0, 50)
    for v in bm.verts:
        p = v.co * 2; q = Vector((p.x * math.sqrt(max(0, 1 - p.y ** 2 * .14 - p.z ** 2 * .22)), p.y * math.sqrt(max(0, 1 - p.x ** 2 * .16 - p.z ** 2 * .30)), p.z * math.sqrt(max(0, 1 - p.x ** 2 * .34 - p.y ** 2 * .34))))
        q = Vector((q.x * m[0] / 2, q.y * m[1] / 2, q.z * m[2] / 2)); q += v.co.normalized() * .016 * noise.noise(q * 11 + Vector((s, s, 0))); q.z -= .02 * (1 - (2 * abs(v.co.x)) ** 2); v.co = q
    o = objeto('Bolsa', bm, 'arpillera', True, .45, None, 80); o.location = (x, y, z); o.rotation_euler = (random.uniform(-.08, .08), cae, giro)


# Bolsas al borde de la trinchera: arrancan en ese punto del borde y lo siguen
for x0, y0, largo, filas in ((-1.62, .55, 3, 2), (1.5, .8, 3, 2), (9.7, 3.6, 3, 2), (7.0, 4.1, 3, 2), (-4.5, -3.9, 3, 3), (-5.95, -3.7, 3, 3), (-13.2, 2.4, 3, 2), (-7.2, 4.6, 2, 2)):
    L, k0 = min(((L, min(range(len(L)), key=lambda k: math.dist(L[k], (x0, y0)))) for L in BORDES), key=lambda c: math.dist(c[0][c[1]], (x0, y0)))
    for f in range(filas):
        for k in range(largo - (f % 2)):
            x, y = L[int(k0 + (k - (largo - 1 - (f % 2)) / 2) * .47 / .065) % len(L)]; nx, ny = afuera(x, y, .2); x += nx * .30; y += ny * .30; bolsa(x, y, arriba(x, y) + .08 + f * .165, math.atan2(ny, nx) + math.pi / 2 + random.uniform(-.09, .09))
me = bpy.data.meshes.new('Tepes-col'); bm_t.to_mesh(me); bm_t.free(); activar(me); me.materials.append(MATS['pared']); me.shade_smooth(); me.set_sharp_from_angle(angle=1.1); o = bpy.data.objects.new('Tepes-col', me); bpy.context.scene.collection.objects.link(o)


# --- El refugio: palos cruzados, chapas, turba y piedras encima
def chapa(nombre, M, ancho, largo, dobla=0.):
    onda = .076; n = int(ancho / onda * 6)
    def f(u, v):
        x, y = (u - .5) * ancho, (v - .5) * largo; z = .011 * math.sin(2 * math.pi * x / onda) + dobla * (x / ancho) ** 2 + .02 * noise.noise(Vector((x * 1.5, y * 1.5, 3)))
        return M @ Vector((x, y, z)), (x, y)
    return tela(nombre, n, 8, f, 'chapa', 1.1, .0025)


tc = arriba(-5.3, -5.7) + .16
for k in range(6): caja('Palo', (-5.3 + random.uniform(-.05, .05), -4.55 - k * .44, tc + .03), (3.0, .11, .09), 'tabla', .01, .7, rot=Matrix.Rotation(random.uniform(-.05, .05), 3, 'Z'))
for k, (dx, dy, g) in enumerate(((-.72, -5.0, .03), (.12, -5.05, -.02), (.95, -4.95, .05), (-.55, -6.35, -.04), (.45, -6.3, .02))):
    chapa('Chapa', Matrix.Translation((-5.3 + dx, dy, tc + .10 + .012 * k)) @ Matrix.Rotation(g, 4, 'Z') @ Matrix.Rotation(random.uniform(-.02, .02), 4, 'Y'), .92, 1.75)
for y in [-4.62 - .235 * i for i in range(11)]:
    for x in [-6.65 + .345 * i for i in range(9)]:
        borde = min(x + 6.8, -3.75 - x, y + 7.2) < .3
        if y > -4.75 and random.random() < .45: continue
        for f in range(1 if borde or y > -5 else 2):
            M_t = (x + random.uniform(-.05, .05), y + random.uniform(-.04, .04), tc + .19 + .11 * f, random.uniform(-.15, .15))
            champas = globals().setdefault('TECHO', []); champas.append(M_t)
bm_t = bmesh.new(); capa_t = bm_t.verts.layers.float_color.new('Color')
for x, y, z, g in TECHO: champa(x, y, z, g, (.36, .25, .14), random.uniform(-.08, .08))
me = bpy.data.meshes.new('Techo'); bm_t.to_mesh(me); bm_t.free(); activar(me); me.materials.append(MATS['pared']); me.shade_smooth(); me.set_sharp_from_angle(angle=1.1); o = bpy.data.objects.new('Techo', me); bpy.context.scene.collection.objects.link(o)
for k in range(16): apilada(-5.3 + random.uniform(-1.4, 1.4), random.uniform(-6.9, -4.9), tc + .30, random.uniform(.24, .46), random.uniform(0, 6))
caja('MaderaTecho-colonly', (-5.3, -5.7, tc + .17), (3.1, 2.6, .34), 'tabla', 0, None)
# El poncho que tapa la boca, corrido a un costado
def poncho(u, v):
    x = -5.95 + .62 * u; z = tc + .02 - 1.12 * v; arruga = .05 * math.sin(u * 17 + v * 2) * (.4 + v * .6)
    return (x + .05 * v * math.sin(u * 5), -4.42 + arruga + .06 * v, z), (u * .62, v * 1.1)
tela('Poncho', 40, 24, poncho, 'lona', .5, .004)


# --- Lo que fueron juntando
def traer(archivo, nombres):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(archivo)); salida = {}
    for o in [o for o in bpy.data.objects if o not in antes]:
        if o.name.split('.')[0] in nombres and o.type == 'MESH':
            o.data = o.data.copy(); o.parent = None; o.matrix_world = Matrix(); salida[o.name.split('.')[0]] = o
        else: bpy.data.objects.remove(o)
    for m in {m for o in salida.values() for m in o.data.materials}:
        # Vienen limpias y claras: acá están embarradas
        nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); entra = b.inputs['Base Color'].links[0].from_socket
        x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; x.inputs[7].default_value = (.36, .34, .29, 1); nt.links.new(entra, x.inputs[6]); nt.links.new(x.outputs[2], b.inputs['Base Color'])
    return salida


ESC = {**traer(Path(__file__).parent / 'texturas_base/trastos.glb', ('Pala', 'Bidon')), **traer(ESCANEADOS / 'cajones.glb', ('Cajon', 'CajonAbierto', 'Lata'))}


def cosa(cual, x, y, z, giro, rx=0., ry=0., nombre=None):
    o = ESC[cual].copy(); bpy.context.scene.collection.objects.link(o); o.name = nombre or 'Trasto'; o.rotation_mode = 'XYZ'; o.location = (x, y, z); o.rotation_euler = (rx, ry, giro)
    return o


piso = altura
cosa('Lata', -.62, .52, piso(-.62, .52), .5); cosa('Lata', -.50, .62, piso(-.5, .62), .8)
cosa('CajonAbierto', -6.3, 1.45, arriba(-6.3, 1.45), .25); cosa('Lata', -5.22, 3.25, piso(-5.3, 3.2), 1.7); cosa('Cajon', -5.75, -6.25, piso(-5.75, -6.25), .1); cosa('Cajon', -5.72, -6.27, piso(-5.72, -6.27) + .30, .25)
cosa('Lata', -12.62, 2.95, piso(-12.62, 2.95), .9); cosa('Lata', 8.98, 3.05, piso(8.98, 3.05), .4); cosa('Lata', 9.06, 3.24, piso(9.06, 3.24), .6)
cosa('Bidon', -3.86, -.75, piso(-3.7, -.75), 1.5, .08); cosa('Bidon', 2.95, 2.55, arriba(2.95, 2.55), .5)
cosa('Pala', 2.28, -.72, piso(2.2, -.55) + .02, .9, -.28, .1); cosa('Pala', -9.1, 4.05, arriba(-9.1, 4.05) - .18, .4, .22, -.12)
# Tablas en el piso, donde más barro hay
for ax, ay, bx, by in ((-3.55, 1.45, -3.05, .55), (-2.6, .5, -1.5, .12), (1.55, -.15, 2.6, .7), (3.9, 1.3, 5.0, 1.3), (-10.9, 2.35, -9.9, 2.3), (-7.9, 3.55, -7.0, 3.4), (-3.2, -.8, -3.7, -1.6), (6.0, 2.2, 6.7, 2.95)):
    d = math.hypot(bx - ax, by - ay); g = math.atan2(by - ay, bx - ax); m = ((ax + bx) / 2, (ay + by) / 2)
    for lado in (-.22, .22): x, y = m[0] - math.sin(g) * lado, m[1] + math.cos(g) * lado; caja('Tabla', (x, y, piso(x, y) + .015), (d, .07, .05), 'tabla', .006, .7, rot=Matrix.Rotation(g, 3, 'Z'))
    for k in range(int(d / .15)):
        t = (k + .5) * .15 - d / 2; x, y = m[0] + math.cos(g) * t, m[1] + math.sin(g) * t; caja('Tabla', (x, y, piso(*m) + .055 + random.uniform(-.006, .01)), (.105, random.uniform(.56, .68), .022), 'tabla', .004, .7, rot=Matrix.Rotation(g + random.uniform(-.06, .06), 3, 'Z'))


def contra_la_pared(x, y, ancho, alto):
    """Una chapa sostenida por dos estacas, donde la pared se desmoronaba."""
    while zanja(x, y)[0] < -.20: nx, ny = afuera(x, y); x += nx * .02; y += ny * .02
    nx, ny = afuera(x, y); z = zanja(x, y)[2]; g = math.atan2(ny, nx) - math.pi / 2; D = Matrix.Translation((x, y, z + alto / 2 - .06)) @ Matrix.Rotation(g, 4, 'Z') @ Matrix.Rotation(math.pi / 2 - .10, 4, 'X')
    chapa('Chapa', D, ancho, alto)
    for lado in (-.36, .33):
        o = tubo('Palo', [(x + math.cos(g) * lado * ancho - nx * .05, y + math.sin(g) * lado * ancho - ny * .05, z - .1), (x + math.cos(g) * lado * ancho - nx * .0, y + math.sin(g) * lado * ancho, z + alto + .16)], [.035, .028], 'tabla', 9, suavizar=0)


contra_la_pared(4.4, 1.0, 1.7, .82); contra_la_pared(-9.0, 2.7, 1.5, .84); contra_la_pared(-3.6, -.3, 1.4, .86); contra_la_pared(-2.2, .0, 1.3, .80)


def frazada(x, y, g, largo=.62, r=.12, mat='frazada'):
    """Enrollada y atada."""
    P = []
    bm = bmesh.new(); filas = []; s = random.uniform(0, 30)
    for i in range(25):
        u = i / 24; anillo = []
        for k in range(26):
            a = 2 * math.pi * k / 26; ata = 1 - .20 * (math.exp(-((u - .25) / .02) ** 2) + math.exp(-((u - .75) / .02) ** 2)); rr = r * ata * (1 + .10 * noise.noise(Vector((u * 5, math.cos(a) * 1.4, math.sin(a) * 1.4 + s)))) * (1 if 0 < i < 24 else .8)
            anillo.append(bm.verts.new(((u - .5) * largo, math.cos(a) * rr * 1.12, math.sin(a) * rr * .88)))
        filas.append(anillo)
    for a, b in zip(filas, filas[1:]):
        for k in range(26): bm.faces.new((a[k], a[(k + 1) % 26], b[(k + 1) % 26], b[k]))
    bm.faces.new(filas[0]); bm.faces.new(filas[-1]); o = objeto('Frazada', bm, mat, True, .5, None, 60); o.location = (x, y, piso(x, y) + r * .84); o.rotation_euler.z = g


frazada(.62, -.62, .5); frazada(-12.45, 1.75, 2.6); frazada(-5.28, 3.62, 2.2, mat='lona'); frazada(7.75, 2.88, 2.4); frazada(-4.62, -5.4, 1.5); frazada(-4.60, -6.1, 1.6, mat='lona')


# Jarros, latas de comida y vainas
JARRO = [(0, 0), (.038, 0), (.042, .004), (.042, .075), (.045, .078), (.040, .077), (.039, .006), (0, .006)]
RACION = [(0, 0), (.036, 0), (.037, .003), (.036, .05), (.037, .098), (.034, .097), (.033, .006), (0, .006)]
for px, py in PUESTOS + [(-5.0, -5.2)]:
    for k in range(4):
        a = random.uniform(2.6, 6.8); r = random.uniform(.62, .84); x, y = px + math.cos(a) * r, py + math.sin(a) * r; echada = random.random() < .5
        if zanja(x, y)[0] > -.16: continue
        o = torno('Resto', RACION if k else JARRO, (x, y, piso(x, y) + (.036 if echada else 0)), 'racion' if k else 'enlozado', 20); o.rotation_euler = (math.pi / 2 if echada else 0, 0, random.uniform(0, 6))
    for k in range(26):
        x, y = px + random.gauss(.45, .28), py + random.gauss(.25, .3)
        if zanja(x, y)[0] > -.15: continue
        o = torno('Vaina', [(0, 0), (.0059, 0), (.0059, .038), (.0043, .043), (.0043, .051), (.0036, .051), (.0036, .01), (0, .01)], (x, y, piso(x, y) + .006), 'laton', 8); o.rotation_euler = (math.pi / 2 + random.uniform(-.2, .2), 0, random.uniform(0, 6))
# Munición: el cajón de Martín y la manta de al lado. El juego les cambia el modelo por el escaneado
o = caja('CajonPozo', (.62, .66, piso(.6, .6) + .13), (.52, .30, .24), 'verde_caja', .008, .4); o.rotation_euler.z = 2.35

# Alambre con latas: si alguien lo toca de noche, suena
for hilera, postes in enumerate(([(-13.5, 23.2), (-10.5, 24.0), (-7.5, 24.2), (-4.4, 23.4), (-1.2, 23.9), (2.2, 23.3), (6.0, 24.0), (9.4, 23.4), (12.6, 24.3)], [(-12.0, 25.4), (-7.0, 25.8), (-2.5, 25.3), (3.0, 25.6), (8.0, 25.5)])):
    for x, y in postes: o = caja('Poste', (x, y, base(x, y) + .5), (.07, .07, 1.15), 'tabla', .006, .5); o.rotation_euler = (random.uniform(-.14, .14), random.uniform(-.1, .1), random.uniform(0, 1))
    latas = 0
    for (a, b), (c, d) in zip(postes, postes[1:]):
        for alto in (.95, .55):
            P = [(a + (c - a) * t, b + (d - b) * t, base(a, b) * (1 - t) + base(c, d) * t + alto - .13 * math.sin(math.pi * t)) for t in (0, .25, .5, .75, 1)]; tubo('Alambre', P, .004, 'alambre', 5)
            # Púas
            for t in [(k + .5) / 22 for k in range(22)]:
                p = Vector((a + (c - a) * t, b + (d - b) * t, base(a, b) * (1 - t) + base(c, d) * t + alto - .13 * math.sin(math.pi * t))); q = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))).normalized() * .028; tubo('Alambre', [p - q, p + q], .0022, 'alambre', 3, suavizar=0)
        if hilera == 0:
            for t in (.25, .75):
                x, y = a + (c - a) * t, b + (d - b) * t; z = base(a, b) * (1 - t) + base(c, d) * t + .95 - .13 * math.sin(math.pi * t)
                o = torno('Lata', [(r * 1.9, h * 1.9) for r, h in [(0, -.055), (.037, -.055), (.038, -.05), (.036, 0), (.038, .05), (.037, .055), (.034, .053), (.034, -.04), (0, -.045)]], (x, y, z - .20), 'lata', 18); o.rotation_euler = (random.uniform(-.15, .15), 0, random.uniform(0, 6))
                tubo('Alambre', [(x, y, z), (x, y, z - .09)], .002, 'alambre', 4, suavizar=0)


def tambor(x, y, echado=0., giro=0.):
    perfil = [(0, -.44), (.27, -.44), (.29, -.425), (.285, -.41), (.283, -.16), (.295, -.145), (.283, -.13), (.283, .13), (.295, .145), (.283, .16), (.285, .41), (.29, .425), (.27, .44), (.265, .42), (0, .42)]
    o = torno('Tambor', perfil, (x, y, base(x, y) + (.29 if echado else .42)), 'tambor', 28, uv=.8); o.rotation_euler = (echado, 0, giro)


for a in ((6.9, 27.5), (7.55, 27.9), (-6.2, 34), (-5.6, 34.5), (15, 44), (3.5, 47)): tambor(*a)
tambor(-2.9, 27.8, math.pi / 2, .7); tambor(8.8, 46, math.pi / 2, 2.)

# Los cerros de enfrente
bm = bmesh.new(); f = []
for i in range(181):
    # Lomas con picos de roca, como las que rodean al Longdon por el oeste
    a = 2 * math.pi * i / 180; r = 420; cerca = lambda f, z: noise.noise(Vector((math.cos(a) * f, math.sin(a) * f, z)))
    h = -6 + 62 * suave(.5 + 1.1 * cerca(1.7, 0)) + 16 * (1 - min(1, 3 * abs(cerca(4.5, 4)))) ** 2 + 5 * cerca(16, 2) + 2 * cerca(40, 2)
    f.append((bm.verts.new((math.cos(a) * r, 40 + math.sin(a) * r, -60)), bm.verts.new((math.cos(a) * r, 40 + math.sin(a) * r, h))))
for a, b in zip(f, f[1:]): bm.faces.new((a[0], a[1], b[1], b[0]))
objeto('Lejos', bm, 'lejos', True, 6.)

for o in ESC.values(): bpy.data.objects.remove(o)
nombre = lambda o: o.name.split('.')[0]
ZONAS = {'Vaina': 'Menudo', 'Alambre': 'Menudo', 'Roca': 'Rocas-colonly', 'Poste': 'Madera-col', 'Bolsa': 'Bolsas-col'}
juntar(('Suelo-col', 'Pared', 'Tepes-col', 'Techo.', 'Lejos') + tuple(o.name for o in bpy.data.objects if nombre(o) in ('Lata', 'Tambor', 'Techo', 'CajonPozo', 'MaderaTecho-colonly')), lambda o: ZONAS.get(nombre(o), 'Resto'))
print('triángulos', sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons), {o.name: len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH' and len(o.data.polygons) > 3000}, 'fondo del pozo', altura(0, 0))
bpy.ops.export_scene.gltf(filepath=str(SALIDA), export_format='GLB', export_yup=True, export_apply=True, export_tangents=True, export_image_format='JPEG', export_jpeg_quality=90, export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=True)

# De Blender (Z arriba) a Godot (Y arriba): cada roca con sus doce números, base por columnas y lugar
A = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))); salida = {}
for n, T in PUESTAS:
    M = A @ T @ A.inverted(); salida.setdefault(n, []).append([round(M[i][j], 4) for j in range(4) for i in range(3)])
SALIDA.with_name('monte_trinchera_rocas.json').write_text(json.dumps({'rocas': salida, 'crateres': [[x, -y, r] for x, y, r in CRATERES], 'trinchera': [[a[0], -a[1], a[2], b[0], -b[1], b[2]] for a, b in TRAMOS]})); print('rocas', {k: len(v) for k, v in salida.items()})
