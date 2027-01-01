"""Modela lo que falta para San Carlos: tres buques de transporte, el helicóptero naval y la lancha de desembarco.
Son tipos de buque y no retratos exactos: no llevan nombre, número ni bandera.
Uso: python generar_desembarco.py <carpeta de texturas> <carpeta de salida>
X = adelante; Z = arriba; en los buques y la lancha, Z = 0 es la línea de flotación."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix
import modelado
from modelado import material, objeto, caja, torno, tubo, exportar

SALIDA = sys.argv[-1]
COLORES = dict(B_Casco_Blanco=(.80, .80, .76), B_Blanco=(.82, .82, .78), B_Casco_Gris=(.30, .33, .35), B_Gris=(.36, .39, .41), B_Casco_Verde=(.045, .075, .065), B_Cubierta=(.13, .15, .14),
               B_Madera=(.36, .27, .17), B_Amarillo=(.78, .52, .12), B_Vidrio=(.012, .018, .022), B_Negro=(.02, .02, .02), B_Bote=(.72, .24, .06), B_Azul=(.030, .045, .070), B_Oliva=(.085, .095, .05),
               B_Barro=(.15, .12, .08), B_Goma=(.018, .018, .018), B_Pala=(.035, .035, .038), B_Luz=(1., .75, .4), B_Lona=(.20, .21, .13))


def empezar():
    bpy.ops.wm.read_factory_settings(use_empty=True); modelado.MATS.clear()
    for n, c in COLORES.items(): material(n, c, .08 if n == 'B_Vidrio' else .6)
    random.seed(1982)


def unir(salida, aparte=()):
    """Una malla para todo, salvo las piezas que se mueven (por nombre: la primera palabra)."""
    bpy.context.view_layer.update(); grupos = {}
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        clave = next((a for a in aparte if o.name.startswith(a)), 'Cuerpo'); grupos.setdefault(clave, []).append(o)
    for clave, lista in grupos.items():
        bpy.ops.object.select_all(action='DESELECT')
        for o in lista: o.select_set(True)
        bpy.context.view_layer.objects.active = lista[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = clave; o.data.name = clave
        eje = EJES.get(clave, (0, 0, 0)); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.data.transform(Matrix.Translation(-Vector(eje))); o.location = eje
    exportar(f'{SALIDA}/{salida}.glb')


EJES = {}


def bloque(x, y, z, l, a, h, mat='B_Gris', bisel=.12, gira=None):
    """Por el medio en x e y, y por la base en z."""
    return caja('b', (x, y, z + h / 2), (l, a, h), mat, bisel, .6, gira, None, 1)


def ventanas(x0, x1, y, z, paso=2.2, ancho=.9, alto=.9, mat='B_Vidrio', salta=0.):
    """Una fila de vidrios en las dos bandas."""
    bm = bmesh.new(); x = x0
    while x < x1:
        if random.random() >= salta:
            for s in (-1, 1):
                v = [bm.verts.new((x + i * ancho, s * (y + .03), z + k * alto)) for i, k in ((0, 0), (1, 0), (1, 1), (0, 1))]; f = bm.faces.new(v if s < 0 else v[::-1])
        x += paso
    me = objeto('v', bm, mat)
    return me


def ventanal(x, a, z, alto=1.1, n=9, mat='B_Vidrio', hacia=1):
    """Los vidrios del puente, de frente."""
    for i in range(n):
        y = -a / 2 + a * (i + .5) / n; caja('v', (x + hacia * .03, y, z), (.06, a / n * .78, alto), mat, 0)


def casco(largo, manga, calado, borda, mat, alza=3., lanza=9., popa=.72, fino=2.2, niveles=(-1., -.8, -.35, 0., .25, .6, 1.), cubierta='B_Cubierta', amura=.9):
    """borda: alto de la cubierta; alza: cuánto sube en la proa; lanza: cuánto se inclina la roda; popa: manga que queda atrás."""
    bm = bmesh.new(); N = 64; lados = {1: [], -1: []}
    def alto(s): return borda + alza * max(0, (s - .55) / .45) ** 2 + .8 * max(0, (.18 - s) / .18) ** 2
    def punto(s, t):
        z = t * calado if t < 0 else t * alto(s)
        k = (t + 1) / 2
        proa = max(0, 1 - max(0, (s - .62) / .38) ** (fino - .5 + 1.1 * k)) ** (.95 - .35 * k)
        atras = popa + (1 - popa) * min(1, s / .22) ** .7 if t > -.2 else (popa * (1 + t) * .9 + (1 - popa * (1 + t) * .9) * min(1, s / .34) ** .8)
        b = manga / 2 * proa * atras * (1 if t > -.5 else .93 if t > -.9 else .12)
        x = -largo / 2 + largo * s + (lanza * (max(t, -.8) * .5 - .5) * max(0, (s - .6) / .4) ** 2) + (-2.2 * max(t, 0) + 1.5 * min(t, 0) * -2) * max(0, (.08 - s) / .08)
        return x, b, z
    for i in range(N + 1):
        s = i / N
        for l in (1, -1): lados[l].append([bm.verts.new((p[0], l * p[1], p[2])) for p in (punto(s, t) for t in niveles)])
    for l in (1, -1):
        for a, b in zip(lados[l], lados[l][1:]):
            for k in range(len(niveles) - 1): bm.faces.new((a[k], b[k], b[k + 1], a[k + 1]) if l > 0 else (a[k + 1], b[k + 1], b[k], a[k]))
    for a, b, c, d in zip(lados[1], lados[1][1:], lados[-1], lados[-1][1:]):
        f = bm.faces.new((a[-1], b[-1], d[-1], c[-1])); f.material_index = 1
        bm.faces.new((a[0], c[0], d[0], b[0]))
    for k in range(len(niveles) - 1): bm.faces.new((lados[1][0][k], lados[1][0][k + 1], lados[-1][0][k + 1], lados[-1][0][k]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002)
    objeto('casco', bm, [mat, cubierta], True, None, None, 40)
    # La amurada de proa
    bm = bmesh.new()
    for l in (1, -1):
        fila = [punto(.8 + .2 * i / 14, 1.) for i in range(15)]
        for p, q in zip(fila, fila[1:]): bm.faces.new([bm.verts.new((v[0] + .2 * d, l * v[1] * (1 + .01 * d), v[2] + d)) for v, d in ((p, 0), (q, 0), (q, amura), (p, amura))])
    objeto('amurada', bm, mat)
    return alto


def baranda(x0, x1, y, z, mat='B_Blanco', alto=1.05, paso=2.4, lados=(-1, 1)):
    for s in lados:
        for h in (alto, alto * .55): caja('r', ((x0 + x1) / 2, s * y, z + h), (x1 - x0, .05, .05), mat, 0)
        for i in range(int((x1 - x0) / paso) + 1): caja('r', (x0 + i * paso, s * y, z + alto / 2), (.05, .05, alto), mat, 0)


def bote(x, y, z, largo=8., mat='B_Bote', arriba='B_Blanco'):
    bm = bmesh.new(); V = []
    for i in range(13):
        u = i / 12 * 2 - 1; b = 1.25 * (1 - abs(u) ** 2.6) ** .6 + .02; V.append([bm.verts.new((u * largo / 2, b * math.cos(a), -1.1 * math.sin(a) * (1 - .35 * u * u))) for a in (math.pi * k / 8 for k in range(9))])
    for p, q in zip(V, V[1:]):
        for k in range(8): bm.faces.new((p[k], q[k], q[k + 1], p[k + 1]))
    bm.faces.new([p[0] for p in V] + [p[-1] for p in V[::-1]])
    o = objeto('bote', bm, arriba, True); o.location = (x, y, z)
    c = caja('toldo', (x, y, z + .32), (largo * .8, 2.0, .7), mat, .3, .6, None, None, 2)
    for dx in (-largo * .32, largo * .32): tubo('pescante', [(x + dx, y * .88, z - 1.8), (x + dx, y * .93, z + 1.6), (x + dx, y * 1.02, z + 1.9)], .11, arriba, 6, None, 3)


def grua(x, y, z, alto, brazo, gira, mat='B_Amarillo'):
    d = Vector((math.cos(gira), math.sin(gira), 0))
    caja('grua', (x, y, z + alto * .25), (1.6, 1.6, alto * .5), mat, .1); tubo('pluma', [(x, y, z + alto * .45), Vector((x, y, z + alto)) + d * brazo], .22, mat, 8, None, 0)
    tubo('mastil', [(x, y, z), (x, y, z + alto)], .3, mat, 8, None, 0); tubo('cable', [(x, y, z + alto), Vector((x, y, z + alto)) + d * brazo], .05, 'B_Negro', 4, None, 0)


def mastil(x, z, alto, mat='B_Gris', cruz=5.):
    for dx, dy in ((-.9, 0), (.9, -.9), (.9, .9)): tubo('pata', [(x + dx * 1.3, dy * 1.3, z), (x + dx * .2, dy * .2, z + alto)], [.17, .1], mat, 6, None, 0)
    for k in range(1, 6):
        h = z + alto * k / 6; r = 1.3 - 1.1 * k / 6
        for a, b in (((-.9, 0), (.9, -.9)), ((.9, -.9), (.9, .9)), ((.9, .9), (-.9, 0))): tubo('cruz', [(x + a[0] * r, a[1] * r, h), (x + b[0] * r, b[1] * r, h)], .06, mat, 4, None, 0)
    for h, w in ((.72, cruz), (.9, cruz * .6)): caja('verga', (x, 0, z + alto * h), (.16, w, .16), mat, 0)
    caja('radar', (x + .5, 0, z + alto * .8), (.35, 3.4, .5), mat, .05); torno('domo', [(0, .9), (.5, .75), (.7, .3), (.6, 0)], (x, 0, z + alto), mat, 12)
    for y in (-cruz * .45, cruz * .45): tubo('latigo', [(x, y, z + alto * .72), (x, y, z + alto * 1.15)], .035, mat, 4, None, 0)


def chimenea(x, y, z, alto, l, a, mat, tope='B_Negro'):
    bm = bmesh.new(); filas = []
    for h, e, c in ((0, 1.06, 0), (.82, .94, -.05), (.82, .97, -.05), (1, .93, -.06)):
        filas.append([bm.verts.new((x + c * alto * 3 + l / 2 * e * math.copysign(abs(math.cos(t)) ** .7, math.cos(t)), y + a / 2 * e * math.copysign(abs(math.sin(t)) ** .7, math.sin(t)), z + h * alto)) for t in (2 * math.pi * k / 28 for k in range(28))])
    for i, (p, q) in enumerate(zip(filas, filas[1:])):
        for k in range(28): f = bm.faces.new((p[k], p[(k + 1) % 28], q[(k + 1) % 28], q[k])); f.material_index = 1 if i == 2 else 0
    f = bm.faces.new(filas[-1]); f.material_index = 1
    objeto('chimenea', bm, [mat, tope], True)
    for k in range(3): caja('aro', (x - .05 * alto * 2, y, z + alto * (.2 + .2 * k)), (l * 1.01, a * 1.01, .12), mat, .05)


def transatlantico():
    """Un barco de pasajeros requisado: blanco, 245 m, con las dos chimeneas amarillas una al lado de la otra, bien atrás."""
    empezar(); L = 245.; M = 31.
    casco(L, M, 9.5, 14.5, 'B_Casco_Blanco', 4.5, 16., .55, 2.0, cubierta='B_Madera')
    for z, x0, x1 in ((3.6, -98, 92), (6.4, -102, 97), (9.2, -104, 100), (12., -104, 101)):
        bm = bmesh.new(); x = x0
        while x < x1:
            s = (x + L / 2) / L; k = .5 + z / 29
            b = M / 2 * max(0, 1 - max(0, (s - .62) / .38) ** (1.5 + 1.1 * k)) ** (.95 - .35 * k) * (.55 + .45 * min(1, s / .22) ** .7)
            for l in (-1, 1):
                f = bm.faces.new([bm.verts.new((x + .32 * math.cos(a) * l, l * (b + .09), z + .32 * math.sin(a))) for a in (2 * math.pi * i / 8 for i in range(8))])
            x += 2.9
        objeto('ojos', bm, 'B_Vidrio')
    pisos = [(-74, 66, 27.5), (-70, 60, 27.), (-64, 55, 25.5), (-58, 50, 23.)]
    z = 14.6
    for i, (x0, x1, a) in enumerate(pisos):
        bloque((x0 + x1) / 2, 0, z, x1 - x0, a, 2.9, 'B_Blanco', .35); ventanas(x0 + 4, x1 - 5, a / 2, z + 1., 2.6, 1.5, 1.1); ventanal(x1, a * .9, z + 1.6, 1.0, 16)
        bloque((x0 + x1) / 2 - 1.5, 0, z + 2.9, x1 - x0 + 5, a + 1.8, .22, 'B_Blanco', .05); baranda(x0 - 1, x1 + .5, a / 2 + .8, z + 3.1); z += 3.1
    # Los botes, metidos en la banda
    for i in range(11):
        for s in (-1, 1): bote(-56 + i * 10.4, s * 14.6, 22.6, 8.6)
    # El puente y las cubiertas de atrás, en escalera
    bloque(42, 0, z, 15, 29, 3.2, 'B_Blanco', .3); ventanal(49.5, 28, z + 1.9, 1.3, 24); ventanas(36, 48, 14.5, z + 1.2, 2.1, 1.4, 1.2); bloque(40, 0, z + 3.2, 20, 22, .3, 'B_Blanco', .05)
    bloque(-5, 0, z, 76, 17, 2.7, 'B_Blanco', .3); ventanas(-40, 30, 8.5, z + .9, 3.1, 1.9, 1.2)
    for k in range(4): bloque(-84 - k * 5, 0, 14.6, 16 - k * 2, 25 - k * 3, 2.6 - .5 * k, 'B_Blanco', .25); baranda(-90 - k * 4, -78 - k * 4, 12 - 1.5 * k, 17.2 - .5 * k)
    for s in (-1, 1): chimenea(-52, s * 5.2, z - 1, 15.5, 9.5, 4.6, 'B_Amarillo')
    mastil(30, z + 3.4, 15, 'B_Blanco', 7)
    for x in (-25, -8, 10): bloque(x, 0, z + 2.7, 6, 8, 1.6, 'B_Blanco', .2); torno('manga', [(.5, 0), (.5, 1.5), (.9, 2.), (.9, 2.6), (.01, 2.7)], (x + 5, 4, z + 2.7), 'B_Blanco', 12)
    # Dos plataformas para helicópteros, puestas para la guerra
    for x, zz in ((75, 16.6), (4, z + 4.4)): bloque(x, 0, zz, 24, 22, .5, 'B_Gris', .05); torno('circulo', [(6.2, .52), (6.7, .52)], (x, 0, zz), 'B_Blanco', 40); [tubo('pata', [(x + i, j, zz - 3.5), (x + i, j, zz)], .2, 'B_Gris', 6, None, 0) for i in (-9, 9) for j in (-8, 8)]
    for x in (88, 97): grua(x, 0, 16.4, 9, 8, math.pi * (.9 if x < 90 else .2), 'B_Blanco')
    for s in (-1, 1): tubo('ancla', [(108, s * 5.2, 12.5), (108.4, s * 5.0, 9.8)], .35, 'B_Negro', 8, None, 0)
    unir('transatlantico')


def asalto():
    """Un buque de asalto anfibio: 158 m, plataforma atrás y el dique con la compuerta en la popa."""
    empezar(); L = 158.; M = 24.5
    casco(L, M, 6.2, 9.5, 'B_Casco_Gris', 3.6, 11., .97, 2.0)
    # La compuerta y el hueco del dique
    caja('dique', (-L / 2 - 1.1, 0, 3.6), (.5, 16, 7.5), 'B_Negro', 0); caja('compuerta', (-L / 2 - 4.2, 0, .6), (7.5, 15.5, .6), 'B_Casco_Gris', .1, .6, Matrix.Rotation(.12, 3, 'Y'))
    ventanas(-50, 48, 12.27, 6.3, 5.3, .7, .7, salta=.15)
    z = 9.6
    for x0, x1, a, h in ((-14, 44, 22.5, 3.), (-10, 40, 20, 2.9), (4, 36, 18, 2.9), (14, 33, 16, 2.8)):
        bloque((x0 + x1) / 2, 0, z, x1 - x0, a, h, 'B_Gris', .2); ventanas(x0 + 3, x1 - 3, a / 2, z + 1.2, 3.7, .8, .8, salta=.2); baranda(x0 - 1, x1 + 1, a / 2 + .5, z + h, 'B_Gris'); bloque((x0 + x1) / 2, 0, z + h, x1 - x0 + 1.5, a + 1.2, .15, 'B_Cubierta', 0); z += h + .15
    ventanal(33.2, 15.5, z - 1.3, 1.1, 15)
    mastil(20, z, 17, 'B_Gris', 8); mastil(-2, 15.6, 15, 'B_Gris', 5)
    chimenea(4, 6.5, 15.5, 10.5, 6, 3.4, 'B_Gris'); chimenea(-7, -6.5, 15.5, 10.5, 6, 3.4, 'B_Gris')
    bloque(-45, 0, 9.6, 62, 23, .3, 'B_Cubierta', .05)
    for x in (-30, -58): torno('circulo', [(6.2, .32), (6.8, .32)], (x, 0, 9.6), 'B_Blanco', 40); caja('raya', (x, 0, 9.93), (9, .5, .02), 'B_Blanco', 0)
    # Las lanchas colgadas de los pescantes
    for s in (-1, 1):
        for x in (-2, 30):
            caja('lcvp', (x, s * 13.1, 12.6), (12.5, 3.4, 2.1), 'B_Casco_Verde', .25); caja('lcvp', (x - 4, s * 13.1, 14.2), (3, 3, 1.6), 'B_Casco_Verde', .15)
            for d in (-4, 4): tubo('pescante', [(x + d, s * 11, 10), (x + d, s * 11.4, 16.6), (x + d, s * 13.4, 17)], .28, 'B_Gris', 8, None, 3)
    for s in (-1, 1):
        for x in (46, -12): torno('bofors', [(1.6, 0), (1.6, .9), (.5, 1.)], (x, s * 8.5, 12.7 if x > 0 else 15.7), 'B_Gris', 14); tubo('cano', [(x, s * 8.5, 14.2 if x > 0 else 17.2), (x + 3, s * 9.5, 15.6 if x > 0 else 18.6)], .07, 'B_Negro', 6, None, 0)
    for x in (54, 62): bloque(x, 0, 10.6, 4, 4, 1.6, 'B_Gris', .2)
    for i in range(6): bloque(-38 + i * 5.2, (-1) ** i * 7.5, 9.9, 4.2, 2., 1.9, 'B_Oliva', .15)
    baranda(-76, -16, 11.6, 9.8, 'B_Gris')
    unir('asalto')


def logistico():
    """Un buque logístico de desembarco: 126 m, todo el puente atrás y la cubierta larga llena de carga."""
    empezar(); L = 126.; M = 19.6
    casco(L, M, 4.3, 7.4, 'B_Casco_Gris', 2.8, 5., .93, 2.6)
    for x in (58.5,): caja('puerta', (x, 0, 8.6), (.3, 6, 3.5), 'B_Gris', .1)
    z = 7.5
    for x0, x1, a, h in ((-52, -12, 18.6, 3.), (-48, -15, 17, 2.8), (-44, -17, 15.5, 2.8), (-34, -18, 14.5, 2.9)):
        bloque((x0 + x1) / 2, 0, z, x1 - x0, a, h, 'B_Gris', .18); ventanas(x0 + 2, x1 - 2, a / 2, z + 1.1, 2.6, .8, .8, salta=.1); ventanal(x1, a * .8, z + 1.7, .7, 7); baranda(x0 - 1, x1 + .6, a / 2 + .4, z + h, 'B_Gris'); z += h
    ventanal(-17.9, 14, z - 1.2, 1.1, 14)
    chimenea(-40, 0, 16, 8, 6.5, 5, 'B_Gris'); mastil(-27, z, 13, 'B_Gris', 6)
    for s in (-1, 1): bote(-31, s * 9.9, 14.6, 7.5)
    for x, g in ((4, .4), (26, 2.6)): grua(x, 0, 7.6, 12, 14, g, 'B_Gris')
    cols = ['B_Oliva', 'B_Oliva', 'B_Lona', 'B_Gris', 'B_Casco_Verde', 'B_Amarillo']
    for i in range(9):
        for s in (-1, 1):
            if random.random() < .85: bloque(-5 + i * 6.4 + random.uniform(-.3, .3), s * 5.3 * (1 - .03 * i), 7.6, 5.6, 2.4, random.choice((1.6, 2.4, 2.4, 2.9)), random.choice(cols), .12)
    for x in (-58,): torno('circulo', [(3.5, .05), (3.9, .05)], (x + 1, 0, 8.3), 'B_Blanco', 30)
    baranda(-10, 52, 9.2, 7.6, 'B_Gris')
    unir('logistico')


def seccion(nombre, tabla, mat, n=28, pasos=60):
    """tabla: x, medio ancho, arriba, abajo, exponente (2 = elipse), de adelante para atrás."""
    bm = bmesh.new(); V = []
    def en(x):
        for i in range(len(tabla) - 1):
            p, q = tabla[i], tabla[i + 1]
            if x >= q[0]:
                t = (p[0] - x) / (p[0] - q[0]); o, r = tabla[max(i - 1, 0)], tabla[min(i + 2, len(tabla) - 1)]; s = []
                for k in range(1, 5):
                    m0 = (q[k] - o[k]) / max(o[0] - q[0], 1e-6) * (p[0] - q[0]); m1 = (r[k] - p[k]) / max(p[0] - r[0], 1e-6) * (p[0] - q[0])
                    s.append((2*t**3 - 3*t*t + 1) * p[k] + (t**3 - 2*t*t + t) * m0 + (-2*t**3 + 3*t*t) * q[k] + (t**3 - t*t) * m1)
                return s
        return tabla[-1][1:]
    for i in range(pasos + 1):
        u = i / pasos; x = tabla[0][0] + (tabla[-1][0] - tabla[0][0]) * u; a, s, b, e = en(x); m, h = (s + b) / 2, max((s - b) / 2, .01); a = max(a, .01)
        V.append([bm.verts.new((x, math.copysign(abs(math.cos(t)) ** (2 / e), math.cos(t)) * a, m + math.copysign(abs(math.sin(t)) ** (2 / e), math.sin(t)) * h)) for t in (2 * math.pi * (k + .5) / n for k in range(n))])
    for p, q in zip(V, V[1:]):
        for k in range(n): bm.faces.new((p[k], q[k], q[(k + 1) % n], p[(k + 1) % n]))
    bm.faces.new(V[0]); bm.faces.new(V[-1][::-1])
    return objeto(nombre, bm, mat, True, None, None, 40), en


def helicoptero():
    """El helicóptero naval grande: casco de bote, flotadores con ruedas, cinco palas. El origen, en el medio de la cabina."""
    empezar()
    _, en = seccion('fuselaje', [(5.35, .25, -.05, -.55, 2.), (5.0, .72, .28, -.95, 2.2), (4.2, 1.0, .62, -1.25, 2.6), (3.2, 1.10, 1.02, -1.38, 3.2), (1., 1.12, 1.06, -1.42, 3.6), (-2.6, 1.12, 1.06, -1.38, 3.6), (-4.6, 1.0, 1.05, -1.02, 3.), (-6.5, .62, 1.0, -.25, 2.4), (-9.2, .36, .98, .26, 2.2), (-10.9, .24, 1.0, .46, 2.)], 'B_Azul', 32, 90)
    seccion('motores', [(3.0, .30, 1.45, 1.0, 2.4), (2.6, .72, 1.78, .95, 2.8), (1.2, .80, 1.95, .9, 3.), (-1.2, .78, 2.05, .9, 3.), (-3.4, .52, 1.75, .9, 2.6), (-5.2, .16, 1.15, .85, 2.)], 'B_Azul', 24, 40)
    for s in (-1, 1):
        torno('toma', [(.01, 0), (.24, 0), (.27, .12), (.27, .5)], (0, 0, 0), 'B_Negro', 16).matrix_world = Matrix.Translation((3.25, s * .36, 1.38)) @ Matrix.Rotation(-math.pi / 2, 4, 'Y')
        # Los flotadores, con la rueda que asoma
        f, _ = seccion('flotador', [(1.9, .08, -.95, -1.15, 2.), (1.4, .36, -.72, -1.32, 2.4), (-.4, .40, -.70, -1.36, 2.6), (-1.5, .12, -.85, -1.2, 2.)], 'B_Azul', 18, 20); f.location = (0, s * 1.72, 0)
        caja('brazo', (.4, s * 1.25, -.95), (1.2, .8, .16), 'B_Azul', .05); tubo('tirante', [(.4, s * 1.05, .2), (.4, s * 1.7, -.75)], .05, 'B_Azul', 6, None, 0)
        for y in (.0, .24): torno('rueda', [(.01, -.1), (.2, -.1), (.33, -.07), (.33, .07), (.2, .1), (.01, .1)], (0, 0, 0), 'B_Goma', 18).matrix_world = Matrix.Translation((.5, s * (1.62 + y), -1.52)) @ Matrix.Rotation(math.pi / 2, 4, 'X')
        # Ventanas: las de la cabina y las del costado
        for x in (2.1, .9, -.3, -1.5, -2.7): torno('ojo', [(.01, 0), (.25, 0), (.27, -.03)], (0, 0, 0), 'B_Vidrio', 18).matrix_world = Matrix.Translation((x, s * 1.135, .25)) @ Matrix.Rotation(-s * math.pi / 2, 4, 'X')
        bm = bmesh.new(); bm.faces.new([bm.verts.new((x, s * y, z)) for x, y, z in ((4.55, .95, .30), (3.25, 1.135, .30), (3.25, 1.10, .86), (3.95, .98, .70))]); objeto('costado', bm, 'B_Vidrio')
    caja('puerta', (-1.2, -1.15, -.05), (1.9, .06, 1.9), 'B_Negro', .05); caja('riel', (-1.6, -1.19, .96), (4.2, .07, .07), 'B_Azul', 0); caja('hoja', (-3.2, -1.18, -.05), (1.8, .07, 1.9), 'B_Azul', .03)
    for i, (y, w) in enumerate(((-.52, .46), (0, .5), (.52, .46))):
        bm = bmesh.new(); bm.faces.new([bm.verts.new(p) for p in ((4.93, (y - w / 2) * .86, .36), (4.93, (y + w / 2) * .86, .36), (4.02, (y + w / 2) * 1.06, .80), (4.02, (y - w / 2) * 1.06, .80))]); o = objeto('parabrisas', bm, 'B_Vidrio'); o.location = (.04, 0, .05)
    torno('morro', [(.01, .2), (.22, .17), (.3, .05), (.3, 0)], (0, 0, 0), 'B_Negro', 16).matrix_world = Matrix.Translation((5.22, 0, -.3)) @ Matrix.Rotation(math.pi / 2, 4, 'Y')
    torno('domo', [(0.01, .62), (.45, .55), (.62, .3), (.6, 0)], (-3.1, 0, 1.55), 'B_Gris', 20)
    # La cola: deriva inclinada, estabilizador y patín
    bm = bmesh.new()
    for y in (-.11, .11): bm.faces.new([bm.verts.new((x, y, z)) for x, z in ((-9.7, .95), (-11.2, .5), (-12.3, 3.05), (-11.35, 3.15))])
    a, b = list(bm.faces); va, vb = list(a.verts), list(b.verts)
    for k in range(4): bm.faces.new((va[k], va[(k + 1) % 4], vb[(k + 1) % 4], vb[k]))
    objeto('deriva', bm, 'B_Azul'); caja('estabilizador', (-11.9, 1.05, 2.75), (.95, 2.0, .1), 'B_Azul', .04); torno('reductor', [(.01, .4), (.25, .35), (.28, 0), (.01, -.1)], (-11.85, 0, 3.1), 'B_Azul', 14)
    tubo('patin', [(-8.6, 0, .3), (-8.9, 0, -.55)], .07, 'B_Azul', 6, None, 0); torno('ruedita', [(.01, -.07), (.17, -.06), (.17, .06), (.01, .07)], (0, 0, 0), 'B_Goma', 12).matrix_world = Matrix.Translation((-8.95, 0, -.65)) @ Matrix.Rotation(math.pi / 2, 4, 'X')
    torno('mastil', [(.3, 0), (.22, .5), (.34, .55), (.4, .75), (.2, .9), (.01, .92)], (.2, 0, 1.95), 'B_Pala', 16)
    for i in range(5):
        a = 2 * math.pi * i / 5; r = Matrix.Translation((.2, 0, 2.68)) @ Matrix.Rotation(a, 4, 'Z')
        caja('Rotor', (0, 0, 0), (9., .44, .05), 'B_Pala', .015).matrix_world = r @ Matrix.Translation((4.9, 0, .0)) @ Matrix.Rotation(-.035, 4, 'Y'); caja('Rotor', (0, 0, 0), (.9, .16, .14), 'B_Pala', .02).matrix_world = r @ Matrix.Translation((.45, 0, 0))
    for i in range(5): caja('Cola', (0, 0, 0), (1.5, .03, .18), 'B_Pala', .01).matrix_world = Matrix.Translation((-11.95, -.42, 3.0)) @ Matrix.Rotation(2 * math.pi * i / 5, 4, 'Y') @ Matrix.Translation((.8, 0, 0))
    EJES['Rotor'] = (.2, 0, 2.68); EJES['Cola'] = (-11.95, -.42, 3.0)
    unir('helicoptero', ('Rotor', 'Cola'))


def lancha():
    """Una lancha de desembarco de 13 m, abierta, con la rampa en la proa."""
    empezar(); L = 13.; M = 4.2; bm = bmesh.new(); N = 20
    def perfil(s): return -.65 + .95 * max(0, (s - .62) / .38) ** 2   # el fondo sube hacia la rampa
    for l in (-1, 1):
        V = []
        for i in range(N + 1):
            s = i / N; x = -L / 2 + L * s; f = perfil(s); b = M / 2; top = 1.55 + .25 * max(0, (s - .5) * 2) ** 2
            V.append([bm.verts.new(p) for p in ((x, 0, f - .1), (x, l * (b - .35), f), (x, l * b, f + .5), (x, l * (b + .08), top - .25), (x, l * (b + .08), top), (x, l * (b - .38), top), (x, l * (b - .42), .0), (x, 0, .0))])
        for p, q in zip(V, V[1:]):
            for k in range(7): f = bm.faces.new((p[k], q[k], q[k + 1], p[k + 1])); f.material_index = 1 if k >= 5 else 0
        for e in (V[0], V[-1]): bm.faces.new(e)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.001); objeto('casco', bm, ['B_Casco_Verde', 'B_Barro'], True, None, None, 30)
    for s in (-1, 1):
        for i in range(9): caja('costilla', (-5.4 + i * 1.35, s * 1.66, .8), (.09, .1, 1.5), 'B_Casco_Verde', .02)
        tubo('defensa', [(-6.4, s * 2.24, 1.1), (6.2, s * 2.24, 1.15)], .09, 'B_Goma', 8, None, 0)
        for x in (-4, -1, 2): torno('goma', [(.2, -.12), (.4, -.14), (.44, 0), (.4, .14), (.2, .12)], (0, 0, 0), 'B_Goma', 16).matrix_world = Matrix.Translation((x, s * 2.36, .75)) @ Matrix.Rotation(math.pi / 2, 4, 'X')
        baranda(-6.3, -4.2, 2.0, 1.55, 'B_Casco_Verde', .9, .7, (s,))
    bloque(-5.3, 0, 0, 2.3, 3.4, 1.55, 'B_Casco_Verde', .06); bloque(-5.0, .95, 1.55, 1.5, 1.35, 1.35, 'B_Casco_Verde', .08); ventanal(-4.25, 1.25, 2.55, .42, 3)
    tubo('antena', [(-5.6, .4, 2.9), (-5.7, .4, 5.6)], .025, 'B_Negro', 5, None, 0); tubo('mastil', [(-5.9, -.9, 1.5), (-5.9, -.9, 3.9)], .045, 'B_Casco_Verde', 6, None, 0); torno('luz', [(.01, .2), (.09, .16), (.09, 0)], (-5.9, -.9, 3.9), 'B_Gris', 10)
    tubo('escape', [(-6.45, -1.3, 1.2), (-6.7, -1.3, 1.5), (-6.7, -1.3, 2.2)], .08, 'B_Negro', 8, None, 4)
    bm = bmesh.new()
    caja('Rampa', (6.55, 0, .98), (.16, 3.9, 2.05), 'B_Casco_Verde', .03)
    for k in range(5): caja('Rampa', (6.45, 0, .2 + k * .4), (.1, 3.5, .07), 'B_Barro', .01)
    EJES['Rampa'] = (6.5, 0, -.05)
    unir('lancha', ('Rampa',))


def playa():
    """Lo que se va juntando en la orilla: pilas de cajones, bidones, mochilas, una carpa con red y un vehículo chico con remolque."""
    empezar()
    for px, py, filas in ((0, 0, 4), (4.2, 1.1, 3), (1.4, 4.0, 2)):
        for i in range(filas):
            for j in range(3):
                for k in range(random.randint(1, 3)): caja('Cajones', (px + i * .98 + random.uniform(-.05, .05), py + j * .62, .17 + k * .34), (.92, .5, .32), random.choice(('B_Oliva', 'B_Lona', 'B_Madera')), .015, .6, Matrix.Rotation(random.uniform(-.06, .06), 3, 'Z'), None, 1)
    for i in range(16): torno('Cajones', [(.01, 0), (.12, 0), (.13, .05), (.13, .42), (.05, .48), (.05, .52), (.01, .52)], (-2.2 + (i % 4) * .33, .5 + (i // 4) * .33, 0), 'B_Oliva', 10)
    for i in range(6): torno('Cajones', [(.01, 0), (.29, 0), (.3, .28), (.31, .3), (.3, .32), (.3, .58), (.31, .6), (.3, .62), (.29, .88), (.01, .88)], (6.9 + (i % 3) * .66, 3.9 + (i // 3) * .66, 0), 'B_Casco_Verde', 20)
    for i in range(9):
        o, _ = seccion('Cajones', [(.28, .12, .5, .05, 3.), (.2, .19, .58, 0, 3.), (-.1, .2, .6, 0, 3.), (-.24, .1, .5, .08, 2.6)], random.choice(('B_Lona', 'B_Oliva')), 12, 8); o.location = (-4 + (i % 5) * .6 + random.uniform(-.1, .1), 3.4 + (i // 5) * .7, 0); o.rotation_euler.z = random.uniform(-1, 1)
    # La carpa
    def f(u, v):
        x = (u - .5) * 5.2; y = (v - .5) * 4.4; z = 2.05 - abs(y) * .86 - .10 * math.sin(u * math.pi) + .05 * math.sin(u * 17) * abs(y) / 2
        return (x, y, max(z, .02)), (x, y)
    modelado.tela('Carpa', 20, 20, f, 'B_Lona', 1., .02)
    for x in (-2.6, 2.6): tubo('Carpa', [(x, 0, 0), (x, 0, 2.15)], .035, 'B_Madera', 6, None, 0); [tubo('Carpa', [(x, 0, 2.1), (x * 1.7, y, 0)], .012, 'B_Negro', 4, None, 0) for y in (-1, 1)]
    # Un todoterreno corto con lona
    bloque(0, 0, .62, 3.5, 1.55, .5, 'B_Oliva', .06); bloque(1.15, 0, 1.1, 1.2, 1.2, .18, 'B_Oliva', .05); bloque(-.75, 0, 1.1, 2., 1.5, .85, 'B_Lona', .12); caja('Coche', (.52, 0, 1.42), (.05, 1.4, .5), 'B_Vidrio', .01)
    for x in (1.15, -1.1):
        for s in (-1, 1): torno('Coche', [(.01, -.09), (.22, -.09), (.38, -.1), (.4, 0), (.38, .1), (.22, .09), (.01, .09)], (0, 0, 0), 'B_Goma', 20).matrix_world = Matrix.Translation((x, s * .68, .4)) @ Matrix.Rotation(math.pi / 2, 4, 'X')
    for o in bpy.data.objects:
        if o.name.startswith('b'): o.name = 'Coche_' + o.name
    for s in (-1, 1): torno('Coche', [(.01, .03), (.1, .02), (.11, 0)], (0, 0, 0), 'B_Luz', 12).matrix_world = Matrix.Translation((1.77, s * .5, .9)) @ Matrix.Rotation(math.pi / 2, 4, 'Y')
    unir('playa', ('Cajones', 'Carpa', 'Coche'))


for f in (transatlantico, asalto, logistico, helicoptero, lancha, playa): EJES.clear(); print(f.__name__); f()
