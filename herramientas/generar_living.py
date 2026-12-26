"""Modela el living del capítulo tres, con el televisor y su antena.
Uso: python generar_living.py <carpeta de texturas> <living.glb>
Medidas en metros. X = derecha, Y = hacia el fondo, Z = arriba. La tele mira hacia -Y y la antena (Antena) gira sobre su base."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, objeto, caja, torno, tubo, tela, vacio, puerta, pano, manta, juntar, exportar

SALIDA = sys.argv[-1]
random.seed(78)
for args in (
    dict(nombre='revoque', tex='painted_plaster_wall_diff', normal='painted_plaster_wall_nor', trug='painted_plaster_wall_rough'),
    dict(nombre='empapelado', tex='empapelado_color', normal='painted_plaster_wall_nor', rug=.85, fuerza=.4),
    dict(nombre='parque', tex='madera_silla_color', normal='madera_silla_normal', trug='madera_silla_rugosidad', tinte=(.75, .62, .5)),
    dict(nombre='madera_silla', tex='madera_silla_color', normal='madera_silla_normal', trug='madera_silla_rugosidad', fuerza=.6),
    dict(nombre='madera_tele', tex='madera_radio_color', normal='madera_radio_normal', trug='madera_radio_rugosidad', fuerza=.4),
    dict(nombre='tapizado', tex='tapizado_color', normal='tapizado_normal', rug=.95),
    dict(nombre='alfombra', tex='frazada_color', normal='frazada_normal', rug=1.),
    dict(nombre='parlante', tex='parlante_color', normal='parlante_normal', rug=.95),
    dict(nombre='tela_blanca', color=(.62, .59, .52), normal='camisa_normal', rug=.95),
    dict(nombre='cuadro', tex='cuadro_color', rug=.45), dict(nombre='afuera', tex='afuera', rug=1., brilla=True),
    dict(nombre='pintura_madera', color=(.42, .37, .28), rug=.42), dict(nombre='persiana', color=(.17, .17, .15), rug=.55),
    dict(nombre='cuero', color=(.10, .045, .02), rug=.5), dict(nombre='pantalla_lampara', color=(.62, .48, .30), rug=.9, emision=(.55, .27, .09)),
    dict(nombre='aluminio', color=(.52, .51, .50), rug=.3, metal=1.), dict(nombre='bronce', color=(.42, .27, .12), rug=.36, metal=1.),
    dict(nombre='baquelita', color=(.012, .011, .01), rug=.24), dict(nombre='carcasa', color=(.05, .036, .026), rug=.7), dict(nombre='vidrio_tele', color=(.05, .055, .055), rug=.12),
    dict(nombre='vidrio', color=(.75, .82, .8), rug=.06, alfa=.22), dict(nombre='calabaza', color=(.075, .03, .016), rug=.3), dict(nombre='termo', color=(.05, .09, .2), rug=.35),
    dict(nombre='tapa_roja', color=(.25, .04, .03), rug=.7), dict(nombre='tapa_azul', color=(.05, .09, .2), rug=.7),
    dict(nombre='celeste', color=(.13, .28, .45), rug=.9), dict(nombre='blanco', color=(.42, .42, .40), rug=.9), dict(nombre='sol', color=(.75, .45, .06), rug=.8),
): material(**args)
X, Y, H, E = 2.2, 2.2, 2.7, .16


def pared(nombre, eje, fijo, desde, hasta, huecos):
    """Pared con huecos (a, b, z0, z1), con zócalo. eje: hacia dónde corre."""
    def bloque(a, b, c, d):
        if b - a < .001 or d - c < .001: return
        m = ((a + b) / 2, fijo, (c + d) / 2) if eje == 'x' else (fijo, (a + b) / 2, (c + d) / 2)
        caja(nombre, m, (b - a, E, d - c) if eje == 'x' else (E, b - a, d - c), 'empapelado', 0, .62)
    x = desde
    for a, b, z0, z1 in sorted(huecos):
        bloque(x, a, 0, H); bloque(a, b, 0, z0); bloque(a, b, z1, H); x = b
    bloque(x, hasta, 0, H); s = -1 if fijo > 0 else 1; x = desde
    for a, b, z0, z1 in sorted(huecos) + [(hasta, hasta, 0, 0)]:
        if z0 > 0: continue
        if a - x > .01: caja('Zocalo', ((x + a) / 2, fijo + s * (E / 2 + .008), .06) if eje == 'x' else (fijo + s * (E / 2 + .008), (x + a) / 2, .06), (a - x, .016, .12) if eje == 'x' else (.016, a - x, .12), 'madera_silla', .004)
        x = b


def cuarto():
    caja('Piso', (0, 0, -.05), (2 * X + .3, 2 * Y + .3, .1), 'parque', 0, .8); caja('Techo', (0, 0, H + .05), (2 * X + .3, 2 * Y + .3, .1), 'revoque', 0, 2.2)
    pared('ParedIzq', 'y', -X - E / 2, -Y - E, Y + E, []); pared('ParedFondo', 'x', Y + E / 2, -X, X, [])
    # A la calle: ventana y puerta
    v0, v1, z0, z1 = -1.25, .15, .95, 2.15; p0, p1, ph = .85, 1.7, 2.05
    pared('ParedDer', 'y', X + E / 2, -Y - E, Y + E, [(v0, v1, z0, z1), (p0, p1, 0, ph)])
    vm, zm = (v0 + v1) / 2, (z0 + z1) / 2
    for c, m in (((X + .04, v0 + .03, zm), (.15, .055, z1 - z0)), ((X + .04, v1 - .03, zm), (.15, .055, z1 - z0)), ((X + .04, vm, zm), (.05, .05, z1 - z0)), ((X + .04, vm, z1 - .03), (.15, v1 - v0, .055)), ((X + .02, vm, z0 + .01), (.2, v1 - v0 + .12, .03)),
                 ((X - .01, v0 - .03, zm), (.024, .07, z1 - z0 + .13)), ((X - .01, v1 + .03, zm), (.024, .07, z1 - z0 + .13)), ((X - .01, vm, z1 + .03), (.024, v1 - v0 + .13, .07))): caja('Ventana', c, m, 'pintura_madera', .006)
    caja('VentanaVidrio', (X + .04, vm, zm), (.004, v1 - v0 - .1, z1 - z0 - .08), 'vidrio', 0)
    for k in range(18): caja('Tablita', (X + .13, vm, z1 - .05 - k * .047), (.012, v1 - v0 - .08, .047 - (.012 if k % 3 == 1 else .007)), 'persiana', .003)
    pano('Afuera', ((X + 1.1, v1 + 1.4, .2), (X + 1.1, v0 - 1.4, .2), (X + 1.1, v0 - 1.4, 2.9), (X + 1.1, v1 + 1.4, 2.9)), 'afuera')
    # Cortinas corridas a los costados
    for y, s in ((v0 - .05, 1), (v1 + .05, -1)):
        def f(u, v, y=y, s=s): return (X - .07 - .028 * math.sin(u * 9 * math.pi) * (.5 + .5 * v), y + s * (u - .25) * (.34 - .05 * math.sin(v * math.pi)), 2.32 - v * 1.62), (u * .8, v * 1.6)
        tela('Cortina', 70, 24, f, 'tela_blanca', .3, .004)
    tubo('Barral', [(X - .07, v0 - .25, 2.33), (X - .07, v1 + .25, 2.33)], .012, 'bronce', 12, suavizar=0)
    for y in (p0 + .025, p1 - .025): caja('MarcoPuerta', (X + .02, y, ph / 2), (.2, .05, ph), 'pintura_madera', .006)
    caja('MarcoPuertaA', (X + .02, (p0 + p1) / 2, ph - .025), (.2, p1 - p0, .05), 'pintura_madera', .006)
    puerta('PuertaCalle', (X + .03, p0 + .035, 0), 90)
    # Al resto de la casa: vano a un pasillo oscuro
    q0, q1 = -1.95, -1.1
    pared('ParedFrente', 'x', -Y - E / 2, -X, X, [(q0, q1, 0, ph)])
    for x in (q0 + .02, q1 - .02): caja('MarcoPasillo', (x, -Y - .06, ph / 2), (.05, .24, ph), 'pintura_madera', .006)
    caja('MarcoPasilloA', ((q0 + q1) / 2, -Y - .06, ph - .02), (q1 - q0, .24, .05), 'pintura_madera', .006)
    qm = (q0 + q1) / 2
    for c, m in (((qm, -3.1, -.05), (1.1, 1.6, .1)), ((qm, -3.1, H + .05), (1.1, 1.6, .1)), ((q0 - .1, -3.1, H / 2), (.1, 1.6, H)), ((q1 + .1, -3.1, H / 2), (.1, 1.6, H)), ((qm, -3.9, H / 2), (1.1, .1, H))): caja('Pasillo', c, m, 'revoque', 0, 2.2)


def almohadon(nombre, c, m, mat='tapizado', rot=None, hunde=0.):
    """Almohadón de esquinas redondas, algo hundido donde se sientan."""
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=28, radius=1)
    for v in bm.verts:
        q = [math.copysign(abs(k) ** .32, k) for k in v.co]; n = noise.noise(v.co * 2 + Vector(c)) * .012
        p = Vector((q[0] * m[0] / 2 + n, q[1] * m[1] / 2 + n, q[2] * m[2] / 2 + n))
        if hunde and p.z > 0: p.z -= hunde * math.exp(-(q[0] ** 2 + q[1] ** 2) * 1.5)
        v.co = (rot @ p if rot else p) + Vector(c)
    return objeto(nombre, bm, mat, True, .35, angulo=180)


def sillon(cx, cy, giro, plazas):
    """Sillón de madera y tapizado; el que se sienta mira a -Y del sillón, que es adonde da el respaldo invertido."""
    antes = set(bpy.data.objects); w = .62 * plazas
    caja('SillonBase', (0, 0, .24), (w + .1, .74, .12), 'madera_silla', .015)
    for k in range(plazas):
        x = (k - (plazas - 1) / 2) * .62
        almohadon('SillonAsiento', (x, .04, .365), (.61, .68, .17), hunde=.03)
        almohadon('SillonRespaldo', (x, -.30, .66), (.61, .18, .54), rot=Matrix.Rotation(math.radians(12), 3, 'X'))
    caja('SillonFondo', (0, -.40, .56), (w + .08, .035, .66), 'madera_silla', .012, rot=Matrix.Rotation(math.radians(10), 3, 'X'))
    for s in (-1, 1):
        x = s * (w / 2 + .065)
        caja('SillonBrazo', (x, .0, .575), (.09, .72, .035), 'madera_silla', .016, seg=3)
        for y in (-.3, .3): tubo('SillonPata', [(x, y, .57), (x, y * 1.08, 0)], [.024, .017], 'madera_silla', 12, suavizar=0)
    m = Matrix.Translation((cx, cy, 0)) @ Matrix.Rotation(giro, 4, 'Z')
    bpy.context.view_layer.update()
    for o in set(bpy.data.objects) - antes: o.matrix_world = m @ o.matrix_world


def televisor(cx=-.15, cy=1.15):
    # Mesita con ruedas
    for z, w in ((.52, .74), (.18, .66)): caja('TeleMesa', (cx, cy, z), (w, .46, .025), 'madera_silla', .008)
    for a in (-1, 1):
        for b in (-1, 1):
            tubo('TeleMesaPata', [(cx + a * .33, cy + b * .19, .52), (cx + a * .33, cy + b * .19, .05)], .012, 'bronce', 12, suavizar=0); torno('TeleRueda', [(0, 0), (.022, .004), (.026, .022), (.022, .042), (0, .046)], (cx + a * .33, cy + b * .19, .002), 'baquelita', 16)
    for k, m in enumerate(('tapa_roja', 'tapa_azul', 'blanco')): caja('Revistas', (cx + .1 - k * .01, cy, .20 + k * .009), (.21, .28, .008), m, .001, rot=Matrix.Rotation(.1 * k, 3, 'Z'))
    # Gabinete de madera; atrás, la tapa de cartón con ranuras y el bulto del tubo
    z = .535; w, h, d = .66, .47, .36; f = cy - d / 2
    caja('TeleGabinete', (cx, cy, z + h / 2 + .01), (w, d, h), 'madera_tele', .014, .4, seg=3)
    caja('TeleFrente', (cx, f - .004, z + h / 2 + .01), (w - .035, .014, h - .035), 'baquelita', .006)
    caja('TeleMarco', (cx - .075, f - .012, z + h / 2 + .01), (.475, .012, .395), 'aluminio', .02, seg=4)
    caja('TeleTapa', (cx, cy + d / 2 + .02, z + h / 2), (w - .05, .05, h - .06), 'carcasa', .02, seg=3)
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=40, radius1=.17, radius2=.07, depth=.15, matrix=Matrix.Translation((cx, cy + d / 2 + .11, z + h / 2)) @ Matrix.Rotation(-math.pi / 2, 4, 'X')); objeto('TeleTubo', bm, 'carcasa', True, angulo=30)
    for k in range(9):
        for s in (-1, 1): caja('TeleRanura', (cx + s * .235, cy + d / 2 + .046, z + .1 + k * .03), (.11, .004, .010), 'negro' if 'negro' in MATS else 'baquelita', 0)
    tubo('TeleCable', [(cx + .2, cy + d / 2 + .05, z + .06), (cx + .24, cy + d / 2 + .12, .3), (cx + .3, cy + .42, .012), (cx + .7, cy + .75, .012), (cx + 1.0, Y - .02, .1), (cx + 1.0, Y - .01, .3)], .0045, 'baquelita', 8)
    # Vidrio curvo, con UV de 0 a 1 para el shader de la pantalla
    a, b = .215, .172
    def vidrio(u, v):
        x, y = u * 2 - 1, v * 2 - 1; r = 1 - .07 * (x * x * y * y)
        return (cx - .075 + x * a * (1 - .05 * y * y) * r, f - .016 - .028 * (1 - x * x) * (1 - y * y) ** .5 if abs(y) < 1 else f - .016, z + h / 2 + .01 + y * b * (1 - .05 * x * x) * r), (u, v)
    tela('TeleVidrio', 32, 26, vidrio, 'vidrio_tele', 1., .001)
    for zz, r in ((.36, .034), (.265, .034)):
        o = torno('TelePerilla', [(0, 0), (r, 0), (r, .006), (r * .62, .010), (r * .55, .028), (0, .03)], (cx + .245, f - .011, z + zz), 'aluminio', 32); o.rotation_euler.x = math.pi / 2
    caja('TeleParlante', (cx + .245, f - .012, z + .125), (.115, .006, .16), 'parlante', .002, .05)
    for k in range(9): caja('TeleRejilla', (cx + .245, f - .016, z + .055 + k * .018), (.117, .006, .004), 'aluminio', .001)
    # Carpetita tejida, con puntas
    def carpeta(u, v):
        r = u * (.17 + .02 * abs(math.sin(v * 12 * math.pi))); an = v * 2 * math.pi; x, y = r * math.cos(an) * 1.25, r * math.sin(an)
        return (cx + x, cy + y, z + h + .0125 + .002 * math.sin(u * 30)), (x, y)
    tela('Carpetita', 12, 120, carpeta, 'tela_blanca', .05, .002)
    # Antena de dos varillas: gira entera
    ant = vacio('Antena', (cx, cy, z + h + .014))
    torno('AntenaBase', [(0, 0), (.062, 0), (.066, .008), (.058, .026), (.034, .042), (.018, .05), (0, .052)], (0, 0, 0), 'baquelita', 40, padre=ant)
    for s in (-1, 1):
        p = Vector((s * .014, 0, .045)); q = Vector((s * .27, 0, .43)); torno('AntenaRotula', [(0, -.013), (.01, -.008), (.013, 0), (.01, .008), (0, .013)], p, 'aluminio', 16, padre=ant)
        for i, (t0, t1, r) in enumerate(((0, .42, .0036), (.40, .74, .0027), (.72, 1, .0018))): tubo('AntenaVarilla', [p.lerp(q, t0), p.lerp(q, t1)], r, 'aluminio', 10, padre=ant, suavizar=0)
        torno('AntenaPunta', [(0, -.005), (.005, 0), (0, .005)], q, 'aluminio', 12, padre=ant)
    tubo('AntenaCinta', [(.0, .05, .012), (.02, .16, .008), (.04, .23, -.05), (.05, .245, -.2)], .004, 'cuero', 8, padre=ant)


def muebles():
    sillon(-.62, -1.0, 0, 2); sillon(.82, -.82, math.radians(20), 1)
    manta('Alfombra', -.1, .1, .008, 2.0, 1.35, .01, 'alfombra', .9, .004, .008)
    # Mesa ratona con mate, termo y el diario
    cx, cy = -.1, -.02
    caja('Ratona', (cx, cy, .39), (.92, .46, .03), 'madera_silla', .012, seg=3)
    for a in (-1, 1):
        for b in (-1, 1): tubo('RatonaPata', [(cx + a * .38, cy + b * .16, .38), (cx + a * .43, cy + b * .2, 0)], [.02, .013], 'madera_silla', 12, suavizar=0)
    z = .406
    torno('Mate', [(0, 0), (.022, 0), (.036, .012), (.043, .032), (.042, .052), (.033, .072), (.029, .08), (.026, .079), (.028, .066)], (cx + .22, cy - .08, z), 'calabaza', 40); torno('MateVirola', [(.0285, .073), (.032, .073), (.0325, .083), (.027, .086)], (cx + .22, cy - .08, z), 'aluminio', 32)
    tubo('Bombilla', [(cx + .222, cy - .08, z + .05), (cx + .235, cy - .085, z + .125), (cx + .25, cy - .10, z + .165)], .0032, 'aluminio')
    torno('Termo', [(0, 0), (.048, 0), (.05, .01), (.05, .20), (.04, .225), (.038, .29), (.03, .30), (0, .30)], (cx + .34, cy + .04, z), 'termo', 40); torno('TermoAro', [(.0505, .0), (.052, .002), (.052, .02), (.0505, .022)], (cx + .34, cy + .04, z), 'aluminio', 40)
    caja('Diario', (cx - .22, cy, z + .004), (.29, .38, .008), 'blanco', .002, rot=Matrix.Rotation(.25, 3, 'Z')); torno('Cenicero', [(0, .004), (.034, .004), (.043, .028), (.05, .03), (.052, .026), (.046, .002), (0, 0)], (cx + .04, cy + .08, z), 'vidrio', 12, angulo=15)
    # Banderita en un vaso: papel y palito
    bx, by = cx + .06, cy - .12; torno('Vaso', [(0, .003), (.028, .003), (.034, .1), (.036, .1), (.030, 0), (0, 0)], (bx, by, z), 'vidrio', 28); tubo('Palito', [(bx + .02, by, z + .01), (bx - .015, by, z + .36)], .0025, 'madera_silla', 8, suavizar=0)
    for k, m in enumerate(('celeste', 'blanco', 'celeste')):
        def f(u, v, k=k): return (bx - .013 - u * .2, by + .012 * math.sin(u * 6) * (.4 + u), z + .34 - (k + v) * .042 - .02 * u), (u, v)
        tela('Banderita', 16, 3, f, m, .3, .001)
    # Aparador con platos, retratos y lámpara
    ax, ay = 1.05, -1.95
    caja('Aparador', (ax, ay, .47), (1.5, .42, .74), 'madera_silla', .012); caja('AparadorTapa', (ax, ay, .855), (1.56, .46, .03), 'madera_silla', .01)
    for a in (-.65, .65): caja('AparadorPata', (ax + a, ay, .05), (.06, .36, .1), 'madera_silla', .008)
    for k in range(3):
        x = ax + (k - 1) * .49; caja('AparadorPuerta', (x, ay + .213, .46), (.46, .014, .64), 'madera_silla', .006, .5); torno('AparadorTirador', [(0, 0), (.007, 0), (.007, .014), (.014, .02), (0, .03)], (x + .17, ay + .22, .5), 'bronce', 16).rotation_euler.x = -math.pi / 2
    torno('LamparaPie', [(0, 0), (.075, 0), (.07, .015), (.025, .03), (.04, .10), (.055, .17), (.035, .25), (.012, .27), (.012, .34)], (ax + .52, ay, .87), 'calabaza', 40); torno('LamparaPantalla', [(.16, .29), (.10, .50)], (ax + .52, ay, .87), 'pantalla_lampara', 48)
    for x, w, h in ((-.45, .16, .21), (-.2, .13, .17)):
        r = Matrix.Rotation(math.radians(-12), 3, 'X'); caja('Retrato', (ax + x, ay + .02, .87 + h / 2), (w, .014, h), 'bronce', .004, rot=r); caja('RetratoFoto', (ax + x, ay + .028, .87 + h / 2), (w - .03, .012, h - .03), 'tela_blanca', .001, rot=r)
    # Cuadro sobre el sillón y foco apagado del techo
    cq = (-.35, -Y + .015, 1.72); caja('CuadroMarco', cq, (.86, .03, .6), 'madera_silla', .01)
    pano('CuadroTela', [(cq[0] + a * .38, -Y + .034, cq[2] + b * .25) for a, b in ((1, -1), (-1, -1), (-1, 1), (1, 1))], 'cuadro')
    tubo('Cable', [(0, .1, 2.42), (0, .1, 2.7)], .004, 'baquelita', 8, suavizar=0); torno('Tulipa', [(.02, 0), (.05, -.02), (.12, -.09), (.17, -.13)], (0, .1, 2.43), 'tela_blanca', 48)


cuarto(); muebles(); televisor()
juntar(('TeleVidrio',), lambda o: (o.parent.name if o.parent else 'Living'))
exportar(SALIDA)
