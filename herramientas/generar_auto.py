"""Modela el auto del capítulo dos: un sedán de los setenta, verde oscuro, sin patente ni marca.
Uso: python generar_auto.py <carpeta de texturas> <auto.glb>
X = a lo largo (el frente mira a +X), Y = ancho, Z = arriba, el piso en Z = 0. Las medidas son las de un Falcon de la época."""
import sys, math
import bpy, bmesh
from mathutils import Vector, Matrix
from modelado import MATS, material, objeto, caja, torno, tubo, vacio, juntar, exportar

SALIDA = sys.argv[-1]
for args in (
    dict(nombre='chapa', color=(.016, .034, .024), rug=.22, metal=.25), dict(nombre='cromo', color=(.62, .62, .60), rug=.16, metal=1.), dict(nombre='goma', color=(.012, .012, .012), rug=.85),
    dict(nombre='vidrio_auto', color=(.010, .013, .014), rug=.05), dict(nombre='negro', color=(.008, .008, .008), rug=.7), dict(nombre='faro', color=(1., .9, .7), emision=(1., .84, .58)),
    dict(nombre='faro_rojo', color=(.35, .01, .008), emision=(.55, .012, .008)), dict(nombre='giro', color=(.55, .2, .02), rug=.3), dict(nombre='llanta', color=(.42, .42, .41), rug=.35, metal=.8),
): material(**args)

FRENTE, COLA, EJE_D, EJE_T, RUEDA = 2.34, -2.38, 1.44, -1.32, .335


def entre(x, tabla):
    for (a, p), (b, q) in zip(tabla, tabla[1:]):
        if x <= b:
            t = max(0, (x - a) / (b - a)); return p + (q - p) * t * t * (3 - 2 * t)
    return tabla[-1][1]


ancho = lambda x: entre(x, ((COLA, .84), (-2.1, .895), (-1., .925), (.6, .925), (1.8, .905), (FRENTE, .865)))
cintura = lambda x: entre(x, ((COLA, .80), (-2.2, .875), (-1.5, .90), (.6, .905), (1.5, .89), (2.2, .85), (FRENTE, .79)))
bajo = lambda x: entre(x, ((COLA, .40), (-1.9, .27), (-1., .22), (1.7, .22), (2.2, .32), (FRENTE, .38)))


def superficie(nombre, filas, mat, tapas=True, angulo=28):
    bm = bmesh.new(); V = [[bm.verts.new(p) for p in f] for f in filas]
    for a, b in zip(V, V[1:]):
        for k in range(len(a) - 1): bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
    if tapas:
        for f in (V[0], V[-1]): bm.faces.new(f)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    return objeto(nombre, bm, mat, True, None, angulo=angulo)


def carroceria():
    filas = []; N = 96
    for i in range(N + 1):
        x = COLA + (FRENTE - COLA) * i / N; w, c, b = ancho(x), cintura(x), bajo(x); h = c - b
        medio = [(w * .80, b), (w * .93, b + .02), (w * .975, b + h * .16), (w * .995, b + h * .40), (w, b + h * .60), (w * 1.0, b + h * .66), (w * .982, b + h * .69), (w * .985, b + h * .84), (w * .965, c - .035), (w * .93, c - .008), (w * .86, c), (w * .5, c + .022), (0, c + .03)]
        filas.append([(x, y, z) for y, z in medio] + [(x, -y, z) for y, z in medio[-2::-1]])
    o = superficie('Carroceria', filas, 'chapa')
    for x in (EJE_D, EJE_T):      # pasarruedas
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=RUEDA + .065, radius2=RUEDA + .065, depth=3, matrix=Matrix.Translation((x, 0, RUEDA + .03)) @ Matrix.Rotation(math.pi / 2, 4, 'X'))
        c = objeto('Corte', bm, 'negro'); m = o.modifiers.new('corte', 'BOOLEAN'); m.operation = 'DIFFERENCE'; m.object = c; m.solver = 'EXACT'
        bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier=m.name); bpy.data.objects.remove(c)
        for s in (-1, 1):
            tubo('LabioRueda', [(x + math.cos(a) * (RUEDA + .067), s * (ancho(x) - .004), RUEDA + .03 + math.sin(a) * (RUEDA + .067)) for a in (math.pi * (k / 24 * 1.12 - .06) for k in range(25))], .009, 'cromo', 8, suavizar=0)
    caja('Interior', (0, 0, .5), (3.9, 1.35, .5), 'negro', 0); caja('Piso', (0, 0, .27), (4., 1.5, .06), 'negro', 0)


# Cabina: base del parabrisas, techo y luneta. (x abajo, x arriba) de cada parante
Z0, Z1 = .90, 1.385
PARANTES = dict(A=(.74, .20), B=(-.24, -.27), C=(-1.30, -1.02), L=(-1.62, -1.06))


def cabina():
    def corte(t):
        """Contorno de la cabina a la altura t (0 cintura, 1 techo): un rectángulo de puntas redondeadas."""
        xa = PARANTES['A'][0] * (1 - t) + PARANTES['A'][1] * t; xl = PARANTES['L'][0] * (1 - t) + PARANTES['L'][1] * t; w = .79 - .145 * t ** 1.15; z = Z0 + (Z1 - Z0) * t; r = .09; P = []
        for cx, cy, a0 in ((xa - r, w - r, 0), (xl + r, w - r, 90), (xl + r, -w + r, 180), (xa - r, -w + r, 270)):
            for k in range(7):
                a = math.radians(a0 + 15 * k); P.append((cx + r * math.cos(a) + (.05 * (1 - (abs(cy + r * math.sin(a)) / w) ** 2) if a0 in (0, 270) else 0), cy + r * math.sin(a), z))
        return P + [P[0]]
    superficie('Cabina', [corte(t / 10) for t in range(9)], 'vidrio_auto', False, 50)
    # Techo: sale del contorno de arriba y se cierra con una curva suave
    c = corte(1.); cx = (PARANTES['A'][1] + PARANTES['L'][1]) / 2; filas = [corte(.80), corte(.86), corte(.93)]
    for k, s in ((1., 0.), (.985, .018), (.95, .032), (.85, .045), (.6, .058), (.3, .063), (.001, .064)): filas.append([(cx + (x - cx) * k, y * k, Z1 + s - .012) for x, y, z in c])
    superficie('Techo', filas, 'chapa', False, 50)
    # Parantes por fuera del vidrio
    for s in (-1, 1):
        def punto(x0, x1, t, sale=.006): return Vector((x0 * (1 - t) + x1 * t, s * (.79 - .145 * t ** 1.15 + sale), Z0 + (Z1 - Z0) * t))
        for n, g0, g1 in (('A', .055, .045), ('B', .045, .04), ('C', .30, .13)):
            x0, x1 = PARANTES[n]; x0, x1 = (x0 - .07, x1 - .06) if n == 'A' else (x0 - .12, x1 + .03) if n == 'C' else (x0, x1); filas = []
            for k in range(9):
                t = k / 8 * .86 - .02; g = g0 + (g1 - g0) * max(t, 0); p = punto(x0, x1, max(t, 0)); p.z = Z0 + (Z1 - Z0) * t
                filas.append([(p.x - g / 2, p.y - s * .03, p.z), (p.x - g / 2, p.y, p.z), (p.x + g / 2, p.y, p.z), (p.x + g / 2, p.y - s * .03, p.z)])
            superficie('Parante' + n, filas, 'chapa')
        for tramo in ((-2.25, -2., -1.76), (-.88, 0, 1.0), (1.88, 2.05, 2.22)): tubo('Moldura', [(x, s * (ancho(x) + .001), bajo(x) + (cintura(x) - bajo(x)) * .63) for x in tramo], .010, 'cromo', 6, suavizar=4)
        for x in (.66, -.29): caja('JuntaPuerta', (x, s * (ancho(x) - .004), .56), (.008, .014, .60), 'negro', 0)
        for x in (-.16, -1.08):
            caja('Manija', (x, s * (ancho(x) + .008), .765), (.15, .022, .024), 'cromo', .008)
        tubo('EspejoPie', [(.52, s * .84, .93), (.52, s * .93, .985)], .008, 'cromo', 8, suavizar=0); caja('Espejo', (.52, s * .97, 1.01), (.05, .15, .095), 'cromo', .02, seg=3)
    for y in (-.32, .32): tubo('Limpia', [(.80, y, .925), (.62, y + .36, 1.03)], .006, 'negro', 6, suavizar=0)


def frente_y_cola():
    for x, s in ((FRENTE, 1), (COLA, -1)):      # paragolpes envolventes
        filas = []
        for k in range(25):
            y = (k / 24 * 2 - 1) * .925; vuelta = max(0, (abs(y) - .74) / .185) ** 2; cx = x + s * (.085 - .20 * vuelta); filas.append([(cx + s * a, y, .47 + b) for a, b in ((-.03, -.07), (.02, -.07), (.042, -.045), (.03, 0), (.042, .045), (.02, .07), (-.03, .07))] )
        superficie('Paragolpes', [f + [f[0]] for f in filas], 'cromo', True, 40)
        for y in (-.42, .42): caja('Una', (x + s * .12, y, .47), (.05, .07, .19), 'cromo', .02, seg=3)
        for y in (-.42, .42): caja('Soporte', (x + s * .02, y, .47), (.16, .08, .07), 'negro', .004)
    caja('ParrillaFondo', (FRENTE + .002, 0, .655), (.02, 1.60, .20), 'negro', .004)
    for k in range(9): caja('ParrillaBarra', (FRENTE + .014, 0, .575 + k * .02), (.012, 1.02, .007), 'cromo', .002)
    for z, y0, m in ((.755, 0, (.03, 1.64, .018)), (.555, 0, (.03, 1.64, .018))): caja('ParrillaMarco', (FRENTE + .012, y0, z), m, 'cromo', .006)
    for y in (-.62, .62):
        for d in (-.105, .105):
            f = torno('FaroAro', [(.066, 0), (.088, 0), (.092, .012), (.084, .026), (.074, .02)], (FRENTE + .004, y + d, .655), 'cromo', 32); f.rotation_euler.y = math.pi / 2
            f = torno('Faro', [(0, .024), (.04, .02), (.076, .008)], (FRENTE + .004, y + d, .655), 'faro', 28); f.rotation_euler.y = math.pi / 2
    for s in (-1, 1):
        caja('Giro', (FRENTE + .03, s * .62, .39), (.03, .17, .055), 'giro', .01)
        caja('LuzColaMarco', (COLA - .003, s * .70, .66), (.02, .25, .17), 'cromo', .012); caja('LuzCola', (COLA - .012, s * .70, .66), (.02, .215, .135), 'faro_rojo', .012)
    caja('PanelCola', (COLA - .002, 0, .66), (.014, 1.12, .15), 'chapa', .006); caja('Cerradura', (COLA - .012, 0, .70), (.02, .05, .05), 'cromo', .015)
    tubo('Escape', [(-2.0, .45, .24), (-2.52, .45, .22)], .024, 'negro', 12, suavizar=0)


def rueda(nombre, x, y):
    r = vacio(nombre, (x, y, RUEDA)); s = 1 if y > 0 else -1; g = Matrix.Rotation(-s * math.pi / 2, 4, 'X')
    for n, perfil, mat in (('Cubierta', [(.19, -.085), (.30, -.095), (RUEDA - .012, -.082), (RUEDA, -.06), (RUEDA, .06), (RUEDA - .012, .082), (.30, .095), (.20, .085)], 'goma'), ('Llanta', [(.205, .082), (.20, .05), (.16, .045), (.15, .06), (0, .065)], 'llanta'),
                           ('Taza', [(.125, .062), (.12, .082), (.07, .098), (0, .102)], 'cromo'), ('Banda', [(.222, .0905), (.262, .0962)], 'llanta')):
        o = torno(n, perfil, (0, 0, 0), mat, 48, padre=r); o.matrix_local = g


carroceria(); cabina(); frente_y_cola()
bpy.context.view_layer.update()
juntar(('Cubierta', 'Llanta', 'Taza', 'Banda'), lambda o: 'Auto')
for n, x in (('D', EJE_D), ('T', EJE_T)):
    for s, m in ((1, 'I'), (-1, 'D')): rueda(f'Rueda{n}{m}', x, s * .74)
exportar(SALIDA)
