"""Modela el camión militar del capítulo uno, a partir de docs/referencias/objetivo_visual_camion.png, sin marca ni insignias.
Uso: python generar_camion.py <carpeta de texturas> <camion.glb>
X = hacia adelante, Y = ancho, Z = arriba, con el piso en Z = 0. Las ruedas son objetos aparte (Rueda...), centrados en su eje, para que giren."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, objeto, caja, torno, tubo, tela, vacio, juntar, exportar

SALIDA = sys.argv[-1]
random.seed(1127)
for args in (
    dict(nombre='pintura', tex='pintura_color', trug='pintura_rugosidad'),
    dict(nombre='lona', tex='lona_color', normal='lona_normal', rug=.95),
    dict(nombre='goma', tex='goma_color', rug=.95),
    dict(nombre='chasis', color=(.022, .022, .02), rug=.8), dict(nombre='negro', color=(.008, .008, .008), rug=.7),
    dict(nombre='vidrio_cabina', color=(.012, .016, .018), rug=.07), dict(nombre='soga', color=(.30, .22, .13), rug=1.),
    dict(nombre='cromo', color=(.45, .45, .43), rug=.25, metal=1.), dict(nombre='ambar', color=(.55, .20, .02), rug=.25), dict(nombre='rojo', color=(.35, .015, .01), rug=.25),
    dict(nombre='faro', color=(1, .92, .75), emision=(1, .84, .58)),
): material(**args)
P = 'pintura'
RD, RT, R = 2.28, -1.85, .52        # ejes delantero y trasero, radio de las ruedas


def casco(nombre, secciones, mat, uv=1.2, angulo=32):
    """Une secciones (x, medio ancho abajo, medio ancho arriba, z abajo, z arriba, redondeo) con las esquinas de arriba redondeadas."""
    bm = bmesh.new(); filas = []
    for x, wa, wb, z0, z1, r in secciones:
        p = [(-wa, z0)]
        for k in range(7): a = math.pi - k / 6 * math.pi / 2; p.append((-wb + r + r * math.cos(a), z1 - r + r * math.sin(a)))
        for k in range(1, 6): t = k / 6; p.append(((-wb + r) + 2 * (wb - r) * t, z1 + .022 * math.sin(math.pi * t)))
        for k in range(7): a = math.pi / 2 - k / 6 * math.pi / 2; p.append((wb - r + r * math.cos(a), z1 - r + r * math.sin(a)))
        p.append((wa, z0)); filas.append([bm.verts.new((x, y, z)) for y, z in p])
    for a, b in zip(filas, filas[1:]):
        for k in range(len(a)): bm.faces.new((a[k], a[(k + 1) % len(a)], b[(k + 1) % len(a)], b[k]))
    bm.faces.new(filas[0]); bm.faces.new(filas[-1])
    return objeto(nombre, bm, mat, True, uv, angulo=angulo)


def panel(nombre, puntos, mat, grosor=.012, uv=1.2):
    """Placa plana de puntos en el espacio, con algo de espesor."""
    bm = bmesh.new(); bm.faces.new([bm.verts.new(p) for p in puntos]); o = objeto(nombre, bm, mat, False, uv)
    s = o.modifiers.new('g', 'SOLIDIFY'); s.thickness = grosor; s.offset = 0
    return o


def guardabarros(cx, cz, r, y0, y1, a0, a1):
    """Arco sobre la rueda, con el borde de afuera doblado hacia abajo."""
    bm = bmesh.new(); filas = []; s = 1 if y1 > y0 else -1
    for i in range(25):
        a = math.radians(a0 + (a1 - a0) * i / 24); c, d = math.cos(a), math.sin(a); f = []
        for y, k in ((y0, r), (y1 - s * .05, r + .012), (y1 - s * .015, r), (y1, r - .035), (y1 - s * .004, r - .085), (y1 - s * .03, r - .085), (y1 - s * .05, r - .02), (y0, r - .02)):
            f.append(bm.verts.new((cx + c * k * 1.04, y, cz + d * k)))
        filas.append(f)
    for a, b in zip(filas, filas[1:]):
        for k in range(8): bm.faces.new((a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k]))
    bm.faces.new(filas[0]); bm.faces.new(filas[-1]); objeto('Guardabarros', bm, P, True, 1.2, angulo=40)


def rueda(nombre, x, y, ancho=.27, doble=False):
    eje = vacio(nombre, (x, y, R)); s = 1 if y > 0 else -1
    for off in ((0, -s * .31) if doble else (0,)):
        m = ancho / 2
        perfil = [(.27, -m * .8), (.33, -m * .95), (.42, -m), (.475, -m * .92), (.495, -m * .7), (.497, 0), (.495, m * .7), (.475, m * .92), (.42, m), (.33, m * .95), (.27, m * .8)]
        o = torno('Goma', perfil, (0, off, 0), 'goma', 56, padre=eje, uv=.5, angulo=50); o.rotation_euler.x = math.pi / 2
        for k in range(30):
            for lado in (-1, 1):
                a = math.tau * (k + (.5 if lado > 0 else 0)) / 30
                q = Matrix.Rotation(a, 3, 'Y') @ Matrix.Rotation(lado * .32, 3, 'Z'); c = caja('Taco', (0, 0, 0), (.055, m * .92, .045), 'goma', .008, .5, rot=q, padre=eje, seg=1); c.location = (math.sin(a) * .497, off + lado * m * .5, math.cos(a) * .497)
        # Llanta: hacia afuera del camión
        e = off + s * .02
        for d in (1,):
            o = torno('Llanta', [(.285, .10), (.27, .115), (.255, .10), (.24, .03), (.19, .005), (.17, .035), (.115, .04), (.105, .085), (.075, .095), (0, .10)], (0, e, 0), P, 40, padre=eje, uv=.6, angulo=40); o.rotation_euler.x = -s * math.pi / 2
        if off == 0:
            for k in range(8):
                a = math.tau * k / 8; b = torno('Bulon', [(0, 0), (.014, 0), (.014, .02), (0, .024)], (math.cos(a) * .143, e + s * .036, math.sin(a) * .143), 'chasis', 6, padre=eje); b.rotation_euler.x = -s * math.pi / 2
    o = torno('Fondo', [(0, -.1), (.27, -.1), (.27, .02), (0, .02)], (0, 0, 0), 'negro', 32, padre=eje); o.rotation_euler.x = math.pi / 2


def cabina():
    # Capó, trompa y cuerpo de la cabina
    casco('Capo', [(1.62, .93, .90, .92, 1.67, .10), (2.2, .91, .86, .92, 1.62, .12), (2.95, .89, .82, .92, 1.52, .13), (3.22, .88, .79, .92, 1.44, .14), (3.30, .87, .77, .94, 1.38, .12)], P)
    caja('CapoNervio', (2.45, 0, 1.60), (1.45, .22, .05), P, .02, 1.2, rot=Matrix.Rotation(.09, 3, 'Y'))
    casco('Cuerpo', [(.50, 1.0, .97, .74, 1.70, .05), (1.0, 1.02, .99, .72, 1.70, .05), (1.62, 1.0, .97, .74, 1.69, .06), (1.78, .97, .93, .80, 1.68, .08)], P)
    # Habitáculo: un volumen de vidrio oscuro, con parantes, techo y marcos de chapa encima
    casco('Habitaculo', [(.56, .95, .84, 1.66, 2.33, .08), (1.18, .95, .84, 1.66, 2.33, .08), (1.66, .93, .84, 1.66, 1.72, .02)], 'vidrio_cabina', None)
    casco('Techo', [(.46, .88, .85, 2.27, 2.40, .10), (.75, .91, .88, 2.27, 2.45, .11), (1.15, .90, .87, 2.27, 2.43, .11), (1.33, .87, .83, 2.26, 2.36, .06)], P)
    casco('Respaldo', [(.46, .97, .86, 1.60, 2.38, .08), (.60, .97, .86, 1.60, 2.38, .08)], P)
    for s in (-1, 1):
        tubo('ParanteA', [(1.70, s * .93, 1.66), (1.24, s * .85, 2.31)], .034, P, 10, suavizar=0)
        tubo('ParanteB', [(.63, s * .965, 1.66), (.63, s * .87, 2.31)], .045, P, 10, suavizar=0)
        tubo('Botaguas', [(.55, s * .89, 2.33), (1.22, s * .88, 2.31)], .018, P, 8, suavizar=0)
        tubo('MarcoVentana', [(1.55, s * .965, 1.70), (.68, s * .972, 1.70)], .02, P, 8, suavizar=0)
        tubo('Ventilete', [(1.30, s * .955, 1.70), (1.20, s * .875, 2.28)], .012, 'negro', 8, suavizar=0)
        # Líneas de la puerta, manija, bisagras y estribo
        y = s * 1.012
        for a, b in (((.70, .84), (.70, 1.66)), ((1.52, .84), (1.52, 1.66)), ((.70, .84), (1.52, .84))): tubo('LineaPuerta', [(a[0], y - s * (.022 if a[1] > 1.6 else 0), a[1]), (b[0], y - s * (.022 if b[1] > 1.6 else 0), b[1])], .0065, 'negro', 6, suavizar=0)
        tubo('Manija', [(.78, y, 1.50), (.78, y + s * .035, 1.50), (.93, y + s * .035, 1.50), (.93, y, 1.50)], .010, 'cromo', 8, suavizar=0)
        caja('Estribo', (1.12, s * .98, .56), (.98, .27, .035), 'chasis', .01, None); 
        for x in (.72, 1.5): caja('EstriboSoporte', (x, s * .93, .65), (.05, .06, .2), 'chasis', .005, None)
        # Espejo con brazo
        tubo('EspejoBrazo', [(1.52, s * .95, 1.84), (1.60, s * 1.20, 2.0), (1.60, s * 1.22, 2.26), (1.30, s * .90, 2.30)], .009, 'negro', 8, suavizar=3)
        caja('Espejo', (1.59, s * 1.225, 2.08), (.035, .17, .28), 'negro', .014, None); caja('EspejoVidrio', (1.571, s * 1.225, 2.08), (.004, .145, .25), 'cromo', .002, None)
        guardabarros(RD, R + .02, .70, s * .78, s * 1.14, -8, 172)
        panel('Falda', [(RD - .72, s * 1.10, .52), (RD - .72, s * 1.12, .66), (1.55, s * 1.0, .86), (1.55, s * .98, .60)], P, .02)
    # Parabrisas partido y limpiaparabrisas
    tubo('ParabrisasMedio', [(1.70, 0, 1.70), (1.245, 0, 2.31)], .018, P, 8, suavizar=0)
    tubo('ParabrisasAbajo', [(1.685, -.92, 1.70), (1.715, 0, 1.705), (1.685, .92, 1.70)], .024, P, 8); tubo('ParabrisasArriba', [(1.27, -.85, 2.30), (1.285, 0, 2.31), (1.27, .85, 2.30)], .026, P, 8)
    for y in (-.62, .2): tubo('Limpia', [(1.71, y, 1.72), (1.60, y + .20, 1.86), (1.50, y + .42, 1.985)], .008, 'negro', 6, suavizar=0)
    caja('Toma', (1.66, 0, 1.70), (.12, 1.2, .02), 'negro', .004, None)
    # Trompa: marco, parrilla, faros con reja y luces de giro
    caja('Trompa', (3.31, 0, 1.17), (.09, 1.72, .48), P, .03, 1.2, seg=3); caja('ParrillaHueco', (3.345, 0, 1.17), (.05, 1.12, .40), 'negro', .02, None)
    for k in range(6): caja('ParrillaBarra', (3.375, 0, 1.005 + k * .066), (.035, 1.14, .026), P, .008, .6)
    for x in (-.19, .19): caja('ParrillaV', (3.36, x, 1.17), (.02, .02, .39), P, .004, .6)
    for s in (-1, 1):
        y = s * .71
        o = torno('FaroAro', [(0, 0), (.125, 0), (.125, .02), (.105, .03), (.098, .015)], (3.35, y, 1.15), 'negro', 32); o.rotation_euler.y = math.pi / 2
        o = torno('FaroLuz', [(.099, .012), (.08, .028), (.04, .038), (0, .041)], (3.35, y, 1.15), 'faro', 28); o.rotation_euler.y = math.pi / 2
        for d in (-.07, 0, .07):
            h = math.sqrt(.135 ** 2 - d * d); tubo('RejaFaro', [(3.36, y + d, 1.15 - h), (3.42, y + d, 1.15 - h * .6), (3.425, y + d, 1.15 + h * .6), (3.36, y + d, 1.15 + h)], .005, 'negro', 6, suavizar=2); tubo('RejaFaro', [(3.36, y - h, 1.15 + d), (3.42, y - h * .6, 1.15 + d), (3.425, y + h * .6, 1.15 + d), (3.36, y + h, 1.15 + d)], .005, 'negro', 6, suavizar=2)
        caja('Giro', (3.33, s * .845, 1.35), (.06, .07, .08), 'ambar', .012, None); torno('Posicion', [(0, 0), (.035, 0), (.03, .02), (0, .028)], (3.345, s * .69, 1.345), 'cromo', 20).rotation_euler.y = math.pi / 2
        tubo('Gancho', [(3.60, s * .55, .80), (3.66, s * .55, .79), (3.66, s * .55, .71), (3.60, s * .55, .70)], .014, 'chasis', 8)
    caja('Paragolpes', (3.52, 0, .76), (.12, 2.24, .25), P, .02, 1.2, seg=3)
    for s in (-1, 1): caja('ParagolpesBrazo', (3.3, s * .42, .74), (.45, .08, .14), 'chasis', .01, None)
    caja('BajoTrompa', (3.05, 0, .84), (.5, 1.5, .16), 'negro', .02, None)


def caja_de_carga():
    x0, x1, w, z = -3.55, .36, 1.17, 1.16
    caja('Piso', ((x0 + x1) / 2, 0, z - .06), (x1 - x0, w * 2, .11), P, .01, 1.2)
    for k in range(7): caja('Travesano', (x0 + .3 + k * .55, 0, z - .16), (.07, w * 1.9, .1), 'chasis', .006, None)
    for s in (-1, 1):
        for k in range(3): caja('Tabla', ((x0 + x1) / 2, s * w, z + .10 + k * .185), (x1 - x0, .03, .165), P, .008, 1.2)
        for k in range(8):
            x = x0 + .06 + k * (x1 - x0 - .12) / 7; caja('Estaca', (x, s * (w + .032), z + .27), (.06, .035, .62), P, .008, 1.2)
            if k < 7:
                m = (x1 - x0 - .12) / 7
                tubo('Soga', [(x, s * (w + .062), z + .28), (x + m * .5, s * (w + .07), z + .60), (x + m, s * (w + .062), z + .28)], .008, 'soga', 6, suavizar=4)
                torno('Ojal', [(.012, 0), (.02, 0), (.02, .006), (.012, .006)], (x + m * .5, s * (w + .055), z + .605), 'cromo', 12).rotation_euler.x = -s * math.pi / 2
    for x in (x0, x1):
        for k in range(3): caja('TablaFrente', (x, 0, z + .10 + k * .185), (.03, w * 2, .165), P, .008, 1.2)
    for y in (-.75, 0, .75): caja('EstacaFondo', (x0 - .03, y, z + .27), (.035, .06, .62), P, .008, 1.2)

    # Lona sobre arcos: se hunde entre arco y arco, cae recta a los costados y tiene pliegues
    alto, n = 1.18, 6; zb = z + .50; W = w + .045
    def f(u, v):
        x = x0 - .04 + u * (x1 - x0 + .08); arco = abs(math.sin(u * n * math.pi)) ** .7
        s = (v - .5) * 2; a = abs(s); lado = math.copysign(1, s)
        if a > .52: t = (a - .52) / .48; y = lado * (W - .03 * (1 - t) - .022 * arco * math.sin(math.pi * t)); h = zb + (alto - .30) * (1 - t)
        else: q = a / .52 * math.pi / 2; y = lado * (W - .03) * math.sin(q) ** .72; h = zb + alto - .30 + .30 * math.cos(q) ** .62 - .045 * arco * math.cos(q)
        p = Vector((x * 1.7, y * 2.2, h * 2.6)); d = noise.noise(p) * .020 + noise.noise(p * 2.7) * .010 + (math.sin(x * 21 + h * 5) * .007 * max(0, a - .6) * 2.5)
        n_ = Vector((0, y, h - 1.7)).normalized(); fin = 1 if a < .98 else 1.004
        return Vector((x, y * fin, h)) + n_ * d, (x, s * 1.9)
    tela('Lona', 150, 96, f, 'lona', 1.1, .012)
    for x, sale in ((x0 - .035, -1), (x1 + .035, 1)):     # los dos frentes de la lona
        def g(u, v, x=x, sale=sale):
            y = (u - .5) * 2; tope = zb + alto - .30 + .30 * max(0, 1 - abs(y) ** 2.77) ** .5 - .01; h = zb - .04 + (tope - zb + .04) * v; p = Vector((y * 2.4, h * 2, x))
            return (x + sale * (.012 + .03 * math.sin(math.pi * v) * (.6 + noise.noise(p)) + .012 * math.sin(y * 17)), y * (W - .015), h), (y * W, h)
        tela('LonaFrente', 60, 30, g, 'lona', 1.1, .012)
    for k in range(n + 1):    # los arcos se marcan como un burlete
        u = k / n; pts = [f(min(max(u, .004), .996), j / 24)[0] for j in range(25)]; c = Vector((pts[0].x, 0, 1.9)); tubo('Burlete', [p + (p - c).normalized() * .008 for p in pts], .017, 'lona', 6, suavizar=2)


def abajo():
    for s in (-1, 1):
        caja('Larguero', (-.1, s * .42, .86), (6.9, .08, .2), 'chasis', .01, None)
        for x, l in ((RD, 1.1), (RT, 1.3)):
            for k in range(4): tubo('Elastico', [(x - l / 2 + k * .1, s * .48, .74 - k * .012), (x, s * .48, .61 - k * .016), (x + l / 2 - k * .1, s * .48, .74 - k * .012)], .016, 'chasis', 6)
        panel('Barrero', [(RT - .74, s * .72, .98), (RT - .74, s * 1.14, .98), (RT - .78, s * 1.14, .42), (RT - .78, s * .72, .42)], 'negro', .015, None)
        caja('BarreroSoporte', (RT + .72, s * .95, .90), (.05, .4, .36), 'chasis', .008, None)
        caja('LuzTrasera', (-3.60, s * .92, .98), (.05, .26, .1), 'rojo', .012, None); caja('LuzTraseraGiro', (-3.60, s * .73, .98), (.05, .1, .1), 'ambar', .012, None)
        caja('Reflector', (.2, s * 1.18, 1.06), (.08, .015, .05), 'rojo', .004, None)
    for x in (RD, RT): tubo('Eje', [(x, -.9, R), (x, .9, R)], .06, 'chasis', 12, suavizar=0)
    torno('Diferencial', [(0, -.2), (.12, -.17), (.2, 0), (.12, .17), (0, .2)], (RT, 0, R), 'chasis', 24); tubo('Cardan', [(RT + .15, 0, R + .02), (1.6, 0, .74)], .045, 'chasis', 12, suavizar=0)
    caja('Motor', (2.5, 0, .85), (1.1, .7, .5), 'negro', .05, None); caja('CajaCambios', (1.45, 0, .80), (.7, .4, .36), 'chasis', .05, None)
    for s, l in ((1, 'Tanque'), (-1, 'Tanque')):
        caja(l, (.02, s * .84, .74), (.78, .46, .44), P, .10, 1.2, seg=5)
        for x in (-.2, .24): caja('Suncho', (x, s * .84, .74), (.04, .476, .456), 'chasis', .10, None, seg=5)
    caja('CajaHerramientas', (-.78, .86, .83), (.52, .4, .36), P, .015, 1.2); caja('CajaCierre', (-.78, 1.065, .90), (.08, .015, .06), 'chasis', .004, None); caja('Auxilio', (-.78, -.86, .80), (.5, .38, .3), 'chasis', .02, None)
    caja('Enganche', (-3.66, 0, .82), (.2, .5, .12), 'chasis', .015, None); caja('ParagolpesTrasero', (-3.62, 0, .84), (.08, 1.5, .12), 'chasis', .01, None)
    tubo('Escape', [(1.5, -.45, .62), (.6, -.55, .56), (-.6, -.6, .56), (-1.0, -.95, .54)], .038, 'chasis', 12)


cabina(); caja_de_carga(); abajo()
rueda('RuedaDI', RD, -.94); rueda('RuedaDD', RD, .94); rueda('RuedaTI', RT, -1.0, .25, True); rueda('RuedaTD', RT, 1.0, .25, True)
juntar(('FaroLuz',), lambda o: o.parent.name if o.parent else 'Camion')
exportar(SALIDA)
