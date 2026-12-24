"""Modela la cuadra del capítulo dos, de día: vereda, fachadas de Martín y de Laura, calle, árboles y casas de enfrente.
Uso: python generar_vereda.py <carpeta de texturas> <vereda.glb>
Mismas medidas que la casa del capítulo uno: la ventana de la cocina está en el mismo lugar y el piso de adentro en Z = 0.
X = a lo largo de la cuadra, Y = hacia la calle, Z = arriba. La línea de las fachadas está en Y = 2,1 y la vereda en Z = -0,2."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, objeto, caja, torno, tubo, tela, vacio, juntar, exportar

SALIDA = sys.argv[-1]
random.seed(77)
F, V = 2.1, -.2        # línea de fachadas y altura de la vereda

REVOQUE = dict(tex='painted_plaster_wall_diff', normal='painted_plaster_wall_nor', trug='painted_plaster_wall_rough')
GASTADO = dict(tex='worn_plaster_wall_diff', normal='worn_plaster_wall_nor', trug='worn_plaster_wall_rough')
for args in (
    dict(nombre='crema', tinte=(1., .93, .74), **REVOQUE), dict(nombre='verde_agua', tinte=(.66, .84, .74), **REVOQUE),
    dict(nombre='rosado', tinte=(1., .74, .62), **GASTADO), dict(nombre='gris', tinte=(.80, .80, .78), **GASTADO), dict(nombre='ocre', tinte=(.95, .74, .46), **REVOQUE),
    dict(nombre='blanco', tinte=(1.15, 1.12, 1.05), **REVOQUE),
    dict(nombre='ladrillo', tex='brick_wall_006_diff', normal='brick_wall_006_nor', trug='brick_wall_006_rough'),
    dict(nombre='vainillas', tex='vainillas_color', normal='vainillas_normal', trug='vainillas_rugosidad'),
    dict(nombre='asfalto', tex='asphalt_04_diff', normal='asphalt_04_nor', trug='asphalt_04_rough'),
    dict(nombre='cordon', tex='concrete_pavement_02_diff', normal='concrete_pavement_02_nor', trug='concrete_pavement_02_rough'),
    dict(nombre='corteza', tex='bark_platanus_diff', normal='bark_platanus_nor', trug='bark_platanus_rough'),
    dict(nombre='madera', tex='madera_silla_color', normal='madera_silla_normal', trug='madera_silla_rugosidad'),
    dict(nombre='verde_ingles', color=(.018, .07, .045), rug=.42), dict(nombre='marron', color=(.10, .045, .022), rug=.45), dict(nombre='celeste', color=(.16, .30, .36), rug=.45),
    dict(nombre='marmol', color=(.62, .60, .55), rug=.35), dict(nombre='persiana_clara', color=(.44, .40, .30), rug=.55), dict(nombre='persiana_verde', color=(.05, .12, .08), rug=.5),
    dict(nombre='hierro', color=(.018, .018, .018), rug=.5), dict(nombre='bronce', color=(.52, .34, .14), rug=.3, metal=1.), dict(nombre='zinc', color=(.30, .31, .31), rug=.5, metal=.7),
    dict(nombre='vidrio_oscuro', color=(.035, .045, .05), rug=.06), dict(nombre='cortina', color=(.55, .52, .45), rug=.9),
    dict(nombre='barro', color=(.36, .13, .06), rug=.85), dict(nombre='tierra', color=(.045, .03, .02), rug=1.), dict(nombre='malvon', color=(.50, .03, .03), rug=.6),
    dict(nombre='planta', color=(.055, .14, .04), rug=.55), dict(nombre='hojas', color=(.08, .18, .05), rug=.8), dict(nombre='poste', color=(.10, .075, .055), rug=.9), dict(nombre='loza', color=(.7, .7, .66), rug=.2),
):
    material(**args)


def muro(nombre, x0, x1, y, alto, huecos, mat, uv=2.2, base=V, grosor=.2):
    """Pared al frente (cara en Y = y) con huecos (x0, x1, z0, z1)."""
    xs = sorted({x0, x1, *[h[0] for h in huecos], *[h[1] for h in huecos]})
    for a, b in zip(xs, xs[1:]):
        m = (a + b) / 2; cortes = [base]
        for h in sorted(huecos, key=lambda h: h[2]):
            if h[0] < m < h[1]: cortes += [h[2], h[3]]
        cortes.append(alto)
        for z0, z1 in zip(cortes[::2], cortes[1::2]):
            if z1 - z0 > .001:
                bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=(b - a, grosor, z1 - z0), verts=bm.verts)
                bmesh.ops.translate(bm, vec=(m, y - grosor / 2, (z0 + z1) / 2), verts=bm.verts); objeto(nombre, bm, mat, False, uv)


def moldura(nombre, x0, x1, y, z, perfil, mat):
    """Perfil (sale, sube) corrido a lo largo de la fachada."""
    bm = bmesh.new(); filas = [[bm.verts.new((x, y + s, z + h)) for s, h in perfil] for x in (x0, x1)]
    for k in range(len(perfil) - 1): bm.faces.new((filas[0][k], filas[1][k], filas[1][k + 1], filas[0][k + 1]))
    for f in filas: bm.faces.new(f)
    objeto(nombre, bm, mat, True, 2.2, angulo=30)


CORNISA = [(0, 0), (.03, 0), (.04, .05), (.10, .09), (.12, .12), (.22, .16), (.25, .19), (.25, .25), (0, .29)]
ZOCALO = [(0, 0), (.035, 0), (.035, .52), (.02, .56), (0, .57)]


def marco(x0, x1, z0, z1, y, mat, ancho=.12, sale=.035, umbral=True):
    m = (x0 + x1) / 2
    for x in (x0 - ancho / 2, x1 + ancho / 2): caja('Marco', (x, y + sale / 2, (z0 + z1) / 2), (ancho, sale, z1 - z0), mat, .008, 2.2)
    caja('Dintel', (m, y + sale * .8, z1 + ancho * .6), (x1 - x0 + ancho * 2.5, sale * 1.6, ancho * 1.2), mat, .012, 2.2)
    if umbral: caja('Alfeizar', (m, y + .05, z0 - .03), (x1 - x0 + .22, .2, .06), 'marmol', .012, 2.2)


def persiana(x0, x1, z0, z1, y, mat, baja=1.):
    """Persiana de enrollar; baja = cuánto del vano tapa."""
    n = int((z1 - z0) * baja / .052)
    for k in range(n): caja('Tablita', ((x0 + x1) / 2, y, z1 - .026 - k * .052), (x1 - x0 - .03, .014, .048), mat, .006, None, seg=1)
    caja('TablitaFinal', ((x0 + x1) / 2, y + .002, z1 - n * .052 - .02), (x1 - x0 - .03, .024, .05), mat, .006, None)


def ventana(x0, x1, z0, z1, y, mat, mat_pers, baja, hojas='blanco'):
    persiana(x0, x1, z0, z1, y - .07, mat_pers, baja)
    m = (x0 + x1) / 2
    caja('Vidrio', (m, y - .125, (z0 + z1) / 2), (x1 - x0, .01, z1 - z0), 'vidrio_oscuro', 0)
    for x in (x0 + .03, m, x1 - .03): caja('HojaV', (x, y - .11, (z0 + z1) / 2), (.06, .035, z1 - z0), 'marmol', .005)
    for z in (z0 + .03, z1 - .03): caja('HojaH', (m, y - .11, z), (x1 - x0, .035, .06), 'marmol', .005)
    marco(x0, x1, z0, z1, y, mat)


def puerta_calle(x0, x1, z0, z1, y, mat, mat_marco, postigo=True):
    """Puerta de dos hojas con tableros, mirilla de vidrio con reja y manijón de bronce."""
    w = (x1 - x0) / 2
    caja('Contramarco', ((x0 + x1) / 2, y - .15, z1 - .02), (x1 - x0, .06, .05), mat, .006)
    for i, m in enumerate((x0 + w / 2, x1 - w / 2)):
        caja('Hoja', (m, y - .15, (z0 + z1) / 2), (w - .008, .045, z1 - z0 - .03), mat, .006)
        for a, b in ((.10, .40), (.46, .56)) + (() if postigo else ((.62, .93),)):
            H = z1 - z0; c = z0 + H * (a + b) / 2; caja('Tablero', (m, y - .122, c), (w - .16, .022, H * (b - a)), mat, .012, seg=3)
            caja('TableroCentro', (m, y - .108, c), (w - .25, .02, H * (b - a) - .09), mat, .01, seg=2)
        if postigo:
            H = z1 - z0; c = z0 + H * .775; h = H * .31
            caja('PostigoVidrio', (m, y - .123, c), (w - .19, .006, h), 'vidrio_oscuro', 0)
            for x in (m - w / 2 + .08, m + w / 2 - .08): caja('PostigoMarco', (x, y - .117, c), (.035, .025, h + .05), mat, .006)
            for z in (c - h / 2, c + h / 2): caja('PostigoMarco', (m, y - .117, z), (w - .13, .025, .035), mat, .006)
            for k in range(4): tubo('PostigoReja', [(m - w / 2 + .12 + k * (w - .24) / 3, y - .105, c - h / 2), (m - w / 2 + .12 + k * (w - .24) / 3, y - .105, c + h / 2)], .006, 'hierro', 8, suavizar=0)
    caja('Tapajunta', ((x0 + x1) / 2, y - .118, (z0 + z1) / 2), (.045, .03, z1 - z0 - .04), mat, .01)
    mx = x0 + w + .075
    torno('Manijon', [(0, 0), (.03, 0), (.03, .008), (.014, .014), (.012, .035), (.03, .045), (.036, .06), (.03, .075), (0, .08)], (mx, y - .125, z0 + 1.0), 'bronce', 28).rotation_euler.x = -math.pi / 2
    caja('Buzon', (x0 + w * .5, y - .095, z0 + (z1 - z0) * .51), (.22, .012, .05), 'bronce', .004)
    caja('Umbral', ((x0 + x1) / 2, y - .06, (V + z0) / 2), (x1 - x0 + .1, .42, z0 - V), 'marmol', .014, 2.2)
    marco(x0, x1, z0, z1, y, mat_marco, .14, .045, False)


def maceta(x, y, z, r, h, flor):
    torno('Maceta', [(0, 0), (r * .72, 0), (r, h * .84), (r * 1.1, h * .84), (r * 1.12, h), (r, h), (r * .95, h * .88)], (x, y, z), 'barro', 28)
    torno('MacetaTierra', [(0, h * .9), (r * .96, h * .88)], (x, y, z), 'tierra', 20)
    bm = bmesh.new(); fl = bmesh.new(); c = Vector((x, y, z + h * .9))
    for k in range(70):
        a = random.uniform(0, math.tau); al = random.uniform(.05, .30) * (r / .11); ab = random.uniform(.02, .17) * (r / .11); p = c + Vector((math.cos(a) * ab, math.sin(a) * ab, al)); t = random.uniform(.028, .045)
        n = Vector((math.cos(a) * .7, math.sin(a) * .7, 1 + random.random())).normalized(); u = n.orthogonal().normalized(); w = n.cross(u)
        vs = [bm.verts.new(p + (u * math.cos(q) + w * math.sin(q)) * t * (1 + .12 * math.cos(q * 5)) + n * .006 * math.cos(q * 2)) for q in (math.tau * j / 9 for j in range(9))]; bm.faces.new(vs)
        b = bm.verts.new(c + Vector((math.cos(a) * .01, math.sin(a) * .01, 0))); b2 = bm.verts.new(b.co + Vector((.004, .002, 0))); bm.faces.new((b, b2, vs[0]))
    if flor:
        for k in range(9):
            a = random.uniform(0, math.tau); p = c + Vector((math.cos(a) * r * random.uniform(.2, 1.1), math.sin(a) * r * random.uniform(.2, 1.1), random.uniform(.24, .36) * (r / .11)))
            for j in range(9): bmesh.ops.create_icosphere(fl, subdivisions=1, radius=random.uniform(.010, .015), matrix=Matrix.Translation(p + Vector((random.gauss(0, .014), random.gauss(0, .014), random.gauss(0, .009)))))
        objeto('Flor', fl, 'malvon', True, .1)
    else: fl.free()
    objeto('Mata', bm, 'planta', False, .1)


def arbol(x, y, alto=3.1, radio=2.1, n=150):
    """Tronco con ramas y copa de ramitos: cada plano lleva la textura de hojas y una normal que sale del centro."""
    c = Vector((x, y, V + alto + radio * .62)); t = [Vector((x, y, V - .05)), Vector((x + .05, y - .02, V + alto * .4)), Vector((x - .03, y + .04, V + alto * .8))]
    tubo('Tronco', t, [.17, .125, .11], 'corteza', 16)
    puntas = []
    for k in range(7):
        a = math.tau * k / 7 + random.uniform(-.3, .3); d = Vector((math.cos(a), math.sin(a), random.uniform(.5, 1.3))).normalized(); p = t[2] + d * radio * .45; q = p + (d + Vector((0, 0, .25))).normalized() * radio * .5
        tubo('Rama', [t[2] - Vector((0, 0, .12)), p, q], [.075, .045, .015], 'corteza', 8); puntas += [p, q]
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); nor = []
    for k in range(n):
        while True:
            d = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-.75, 1)))
            if .25 < d.length < 1: break
        if random.random() < .7: d = d.normalized() * random.uniform(.72, 1)
        p = c + Vector((d.x * radio, d.y * radio, d.z * radio * .8)); s = random.uniform(.42, .72)
        e = (d + Vector((random.gauss(0, .5), random.gauss(0, .5), random.gauss(0, .5)))).normalized(); u = e.orthogonal().normalized(); u = Matrix.Rotation(random.uniform(0, math.tau), 3, e) @ u; w = e.cross(u)
        vs = [bm.verts.new(p + u * a * s + w * b * s) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; f = bm.faces.new(vs)
        for l, uv in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[capa].uv = uv
        nor += [(d.normalized() + Vector((0, 0, .35)) + (v.co - p) * .5).normalized() for v in vs]
    me = bpy.data.meshes.new('Copa'); bm.to_mesh(me); bm.free(); me.materials.append(MATS['hojas']); me.shade_smooth(); me.normals_split_custom_set_from_vertices(nor)
    o = bpy.data.objects.new('Copa', me); bpy.context.scene.collection.objects.link(o)
    # Cantero en la vereda
    caja('Cantero', (x, y, V + .004), (.9, .8, .012), 'tierra', 0, .5)
    for dx, dy, mx, my in ((0, .42, .98, .06), (0, -.42, .98, .06), (.46, 0, .06, .8), (-.46, 0, .06, .8)): caja('CanteroBorde', (x + dx, y + dy, V + .02), (mx, my, .07), 'cordon', .01, 2)


def casa_martin():
    x0, x1, H = -2.1, 4.75, 3.45; P = (2.62, 3.66, -.04, 2.32); W = (-1.38, -.18, .99, 2.16)
    muro('Frente', x0, x1, F, H, [P, W], 'crema')
    ventana(*W, F, 'blanco', 'persiana_clara', .72)
    puerta_calle(*P, F, 'marron', 'blanco')
    for a, b in ((x0, P[0] - .14), (P[1] + .14, x1)): moldura('Zocalo', a, b, F, V, ZOCALO, 'gris')
    moldura('Cornisa', x0, x1, F, H - .42, CORNISA, 'blanco'); caja('Parapeto', ((x0 + x1) / 2, F - .1, H + .1), (x1 - x0, .22, .5), 'crema', .01, 2.2); caja('Remate', ((x0 + x1) / 2, F - .09, H + .37), (x1 - x0 + .03, .3, .06), 'blanco', .012, 2.2)
    # Luz de la entrada, timbre, medidor y bajada de agua
    tubo('Aplique', [(4.05, F, 2.02), (4.05, F + .13, 2.08), (4.05, F + .17, 2.0)], .009, 'hierro'); torno('ApliqueTulipa', [(.018, .09), (.03, .08), (.055, .03), (.07, 0), (.066, 0), (.05, .03)], (4.05, F + .17, 1.9), 'loza', 24)
    torno('Timbre', [(0, 0), (.028, 0), (.026, .012), (.01, .016), (.009, .022), (0, .023)], (3.96, F, 1.22), 'loza', 24).rotation_euler.x = -math.pi / 2
    caja('Medidor', (1.62, F + .012, 1.05), (.34, .03, .46), 'gris', .008, 2.2); caja('MedidorTapa', (1.62, F + .03, 1.05), (.27, .012, .38), 'zinc', .006)
    tubo('Bajada', [(4.62, F + .05, 3.0), (4.62, F + .05, V + .1), (4.62, F + .12, V + .03)], .04, 'zinc', 14, suavizar=0)


def casa_laura():
    x0, x1, H = 4.75, 11.9, 3.75; P = (5.62, 6.72, -.04, 2.42); W = (8.35, 9.75, .72, 2.36)
    muro('Frente', x0, x1, F, H, [P, W], 'verde_agua')
    ventana(*W, F, 'blanco', 'persiana_verde', .34)
    caja('Cortina', ((W[0] + W[1]) / 2, F - .14, 1.35), (W[1] - W[0], .006, 1.25), 'cortina', 0)
    puerta_calle(*P, F, 'verde_ingles', 'blanco')
    for a, b in ((x0, P[0] - .14), (P[1] + .14, x1)):
        muro('ZocaloLadrillo', a, b, F + .05, .52, [], 'ladrillo', 1.6, grosor=.06); caja('ZocaloTapa', ((a + b) / 2, F + .035, .54), (b - a, .1, .045), 'marmol', .008, 2.2)
    moldura('Cornisa', x0, x1, F, H - .5, CORNISA, 'blanco'); caja('Parapeto', ((x0 + x1) / 2, F - .1, H + .12), (x1 - x0, .22, .56), 'verde_agua', .01, 2.2); caja('Remate', ((x0 + x1) / 2, F - .09, H + .42), (x1 - x0 + .03, .3, .07), 'blanco', .012, 2.2)
    for x in (x0 + .12, x1 - .12, 7.55): caja('Pilastra', (x, F + .02, 1.9), (.24, .06, 2.7), 'blanco', .012, 2.2)
    # Reja con volutas en la ventana
    y = F + .16
    for z in (W[2] + .06, 1.5, W[3] - .08): caja('RejaH', ((W[0] + W[1]) / 2, y, z), (W[1] - W[0] + .1, .028, .012), 'hierro', .002, None)
    for k in range(12):
        x = W[0] + .02 + k * (W[1] - W[0] - .04) / 11; tubo('RejaV', [(x, y, W[2] - .02), (x, y, W[3] + .02)], .0075, 'hierro', 8, suavizar=0)
        if k < 11:
            m = x + (W[1] - W[0] - .04) / 22; tubo('Voluta', [(m + .033 * math.cos(a), y, 1.62 + .05 * math.sin(a)) for a in (math.tau * j / 10 for j in range(11))], .004, 'hierro', 6, suavizar=2)
    for x in (W[0] - .04, W[1] + .04):
        for z in (W[2] + .06, W[3] - .08): tubo('RejaAnclaje', [(x, F, z), (x, y, z)], .008, 'hierro', 8, suavizar=0)
    for x in (8.6, 9.05, 9.5): maceta(x, F + .085, W[2] + .002, .062, .11, True)
    maceta(7.12, F + .30, V, .17, .30, False)
    torno('Timbre', [(0, 0), (.028, 0), (.026, .012), (.01, .016), (.009, .022), (0, .023)], (7.0, F, 1.22), 'bronce', 24).rotation_euler.x = -math.pi / 2
    tubo('Aplique', [(6.17, F, 2.86), (6.17, F + .2, 2.92), (6.17, F + .24, 2.84)], .01, 'hierro'); torno('ApliqueTulipa', [(.02, .1), (.05, .085), (.11, .02), (.125, 0), (.12, 0), (.05, .06)], (6.17, F + .24, 2.72), 'verde_ingles', 28)


def vecina(x0, x1, H, mat, y, lado, puerta_en, ventanas, color):
    """Casa de relleno. lado = 1 en esta vereda, -1 enfrente (se arma igual y se da vuelta)."""
    antes = set(bpy.context.scene.objects); L = x1 - x0
    P = (puerta_en, puerta_en + 1., -.04, 2.3); Ws = [(a, a + 1.25, .85, 2.25) for a in ventanas]
    muro('Frente', 0, L, 0, H, [P] + Ws, mat); puerta_calle(*P, 0, color, 'blanco', random.random() < .6)
    for w in Ws: ventana(*w, 0, 'blanco', random.choice(('persiana_clara', 'persiana_verde')), random.uniform(.2, .95))
    moldura('Zocalo', 0, P[0] - .14, 0, V, ZOCALO, 'gris'); moldura('Zocalo', P[1] + .14, L, 0, V, ZOCALO, 'gris')
    moldura('Cornisa', 0, L, 0, H - .45, CORNISA, 'blanco'); caja('Remate', (L / 2, -.09, H + .04), (L, .3, .09), 'blanco', .012, 2.2)
    M = Matrix.Translation((x0, y, 0)) if lado == 1 else Matrix.Translation((x1, y, 0)) @ Matrix.Rotation(math.pi, 4, 'Z')
    bpy.context.view_layer.update()
    for o in set(bpy.context.scene.objects) - antes: o.matrix_world = M @ o.matrix_world


def calle():
    caja('Vereda', (0, (F + 4.45) / 2 - .1, V - .1), (90, 4.45 - F + .2, .2), 'vainillas', 0, .4)
    caja('Cordon', (0, 4.53, V - .08), (90, .16, .2), 'cordon', .02, 2)
    caja('Asfalto', (0, 7.2, -.42), (90, 5.4, .2), 'asfalto', 0, 3)
    caja('CordonLejos', (0, 9.87, V - .08), (90, .16, .2), 'cordon', .02, 2)
    caja('VeredaLejos', (0, 11.1, V - .1), (90, 2.3, .2), 'vainillas', 0, .4)
    casa_martin(); casa_laura()
    vecina(-9.4, -2.1, 3.6, 'rosado', F, 1, 1.0, (3.1, 5.3), 'celeste'); vecina(-16.5, -9.4, 4.1, 'gris', F, 1, 5.2, (1.2, 3.1), 'marron'); vecina(-24, -16.5, 3.5, 'ocre', F, 1, .8, (3., 5.2), 'verde_ingles')
    vecina(11.9, 18.6, 3.5, 'ocre', F, 1, .9, (3., 4.9), 'marron'); vecina(18.6, 26.5, 4.2, 'rosado', F, 1, 5.6, (1.1, 3.2), 'verde_ingles'); vecina(26.5, 34, 3.6, 'gris', F, 1, 1., (3.2, 5.4), 'marron')
    for a, b, h, m, p, w, c in ((-24, -16.4, 3.8, 'gris', 1., (3.2, 5.4), 'marron'), (-16.4, -9, 3.5, 'crema', 5.6, (1., 3.2), 'verde_ingles'), (-9, -2.2, 4.3, 'ladrillo', .9, (2.8, 4.9), 'marron'), (-2.2, 5.2, 3.6, 'rosado', 5.4, (1., 3.1), 'celeste'),
                                (5.2, 12.2, 4.0, 'crema', .9, (2.9, 5.), 'marron'), (12.2, 19.8, 3.5, 'gris', 5.7, (1.1, 3.4), 'verde_ingles'), (19.8, 27, 4.2, 'ocre', 1., (3., 5.), 'marron'), (27, 34, 3.6, 'verde_agua', 5., (.9, 2.9), 'marron')):
        vecina(a, b, h, m, 12.2, -1, p, w, c)
    for x, y in ((.95, 3.82), (10.6, 3.82), (-7.6, 3.82), (19.5, 3.82), (-4.6, 10.5), (4.2, 10.5), (13.4, 10.5), (-14.5, 10.5), (23, 10.5)):
        arbol(x, y, random.uniform(2.7, 3.2), random.uniform(1.8, 2.2))
    # Las esquinas: del otro lado de la calle que cruza, más casas y árboles que cierran la vista
    for lado in (-1, 1):
        for y0, y1, h, m in ((-2, 4.4, 3.8, 'crema'), (4.4, 10, 4.6, 'rosado'), (10, 17, 3.6, 'ocre')):
            caja('Fondo', (lado * 46.5, (y0 + y1) / 2, h / 2 + V), (3, y1 - y0 - .03, h), m, .01, 2.2); caja('FondoRemate', (lado * 44.95, (y0 + y1) / 2, h - .3), (.3, y1 - y0, .16), 'blanco', .02, 2.2)
            for y in (y0 + 1.6, y1 - 1.6): caja('FondoVentana', (lado * 44.98, y, 1.4), (.06, 1.2, 1.5), 'persiana_verde', .01, None); caja('FondoMarco', (lado * 45.0, y, 1.4), (.05, 1.45, 1.75), 'blanco', .01, 2.2)
        for y in (3.2, 10.8): arbol(lado * 42.5, y, 3., 2.2)
    # Postes y cables
    for x in (-12.5, 7.95, 28):
        torno('Poste', [(0, V), (.13, V), (.09, 7.2), (0, 7.22)], (x, 4.18 if x != 7.95 else 10.15, 0), 'poste', 16)
    for z in (6.4, 6.65, 6.9):
        caja('Aislador', (7.95, 10.06, z), (.05, .1, .07), 'loza', .01)
        tubo('Cable', [(-40 + 8 * k, 10.0, z - .35 * (1 - (((-40 + 8 * k - 7.95) / 20) % 2 - 1) ** 2)) for k in range(12)], .009, 'hierro', 5, suavizar=3)
    # Tapa de luz y tapa de agua en la vereda
    caja('Tapa', (5.0, 3.2, V + .003), (.36, .26, .008), 'hierro', .002, None); torno('TapaAgua', [(0, .006), (.1, .006), (.105, 0)], (7.9, 3.6, V), 'hierro', 24)


calle()
juntar(('Copa',), lambda o: {'Copa': 'Copas'}.get(o.data.materials[0].name, 'Cerca' if abs(sum((o.matrix_world @ Vector(c)).x for c in o.bound_box) / 8 - 4) < 9 and (o.matrix_world @ Vector(o.bound_box[0])).y < 5 else 'Lejos'))
bpy.ops.object.select_all(action='DESELECT'); copas = [o for o in bpy.data.objects if o.name.startswith('Copa')]
for o in copas: o.select_set(True)
bpy.context.view_layer.objects.active = copas[0]; bpy.ops.object.join(); copas[0].name = 'Copas'
exportar(SALIDA)
