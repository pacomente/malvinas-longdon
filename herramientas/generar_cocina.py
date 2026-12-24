"""Modela la casa del capítulo uno (cocina, pasillo, pieza de Martín y calle) y la guarda en un .glb.
Uso: python generar_cocina.py <carpeta de texturas> <cocina.glb>
Antes hay que copiar ahí lo de herramientas/texturas_base (paisaje de la ventana y revoque de Poly Haven).
Medidas en metros. X = derecha, Y = hacia el fondo, Z = arriba. La puerta está en Y = -1,9."""
import sys, math, random
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, noise

TEX, SALIDA = sys.argv[-2:]
random.seed(24)
bpy.ops.wm.read_factory_settings(use_empty=True)
MATS = {}


def material(nombre, color=None, rug=.5, metal=0., tex=None, normal=None, trug=None, tinte=None, emision=None, alfa=1., fuerza=1., brilla=False):
    m = bpy.data.materials.new(nombre); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value = rug; b.inputs['Metallic'].default_value = metal
    if color: b.inputs['Base Color'].default_value = (*color, 1)

    def imagen(archivo, dato):
        i = bpy.data.images.load(f'{TEX}/{archivo}.jpg', check_existing=True)
        if dato: i.colorspace_settings.name = 'Non-Color'
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = i
        return t
    if tex: nt.links.new(imagen(tex, False).outputs[0], b.inputs['Base Color'])
    if brilla: nt.links.new(b.inputs['Base Color'].links[0].from_socket, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1
    if trug:
        s = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(imagen(trug, True).outputs[0], s.inputs[0])
        nt.links.new(s.outputs[1], b.inputs['Roughness'])
    if normal:
        n = nt.nodes.new('ShaderNodeNormalMap'); n.inputs['Strength'].default_value = fuerza
        nt.links.new(imagen(normal, True).outputs[0], n.inputs['Color']); nt.links.new(n.outputs[0], b.inputs['Normal'])
    if emision:
        b.inputs['Emission Color'].default_value = (*emision, 1); b.inputs['Emission Strength'].default_value = 1
    if alfa < 1: b.inputs['Alpha'].default_value = alfa
    MATS[nombre] = m


for args in (
    dict(nombre='revoque', tex='painted_plaster_wall_diff', normal='painted_plaster_wall_nor', trug='painted_plaster_wall_rough'),
    dict(nombre='azulejo', tex='azulejo_color', normal='azulejo_normal', trug='azulejo_rugosidad', fuerza=.6),
    dict(nombre='piso', tex='piso_color', normal='piso_normal', trug='piso_rugosidad'),
    dict(nombre='hule', tex='hule_color', normal='hule_normal', trug='hule_rugosidad'),
    dict(nombre='madera_radio', tex='madera_radio_color', normal='madera_radio_normal', trug='madera_radio_rugosidad', fuerza=.4),
    dict(nombre='madera_silla', tex='madera_silla_color', normal='madera_silla_normal', trug='madera_silla_rugosidad', fuerza=.6),
    dict(nombre='parlante', tex='parlante_color', normal='parlante_normal', rug=.95),
    dict(nombre='dial', tex='dial_color', rug=.25),
    dict(nombre='cuadro', tex='cuadro_color', rug=.45),
    dict(nombre='frazada', tex='frazada_color', normal='frazada_normal', rug=1.),
    dict(nombre='reloj', tex='reloj_color', rug=.4),
    dict(nombre='tela_blanca', color=(.70, .69, .66), normal='camisa_normal', rug=.95),
    dict(nombre='asfalto', tex='asphalt_04_diff', normal='asphalt_04_nor', trug='asphalt_04_rough'),
    dict(nombre='vereda', tex='concrete_pavement_02_diff', normal='concrete_pavement_02_nor', trug='concrete_pavement_02_rough'),
    dict(nombre='cuero', color=(.10, .045, .02), rug=.5),
    dict(nombre='tapa_azul', color=(.05, .09, .2), rug=.7),
    dict(nombre='tapa_roja', color=(.25, .04, .03), rug=.7),
    dict(nombre='farol', color=(1, .85, .6), emision=(1, .72, .4)),
    dict(nombre='ventana_oscura', color=(.02, .025, .035), rug=.15),
    dict(nombre='afuera', tex='afuera', rug=1., brilla=True),
    dict(nombre='repasador', tex='camisa_color', normal='camisa_normal', rug=.95),
    dict(nombre='yerba', tex='yerba_color', rug=1.),
    dict(nombre='pintura_madera', color=(.42, .37, .28), rug=.42),
    dict(nombre='persiana', color=(.17, .17, .15), rug=.55),
    dict(nombre='esmalte', color=(.62, .60, .54), rug=.22),
    dict(nombre='esmalte_verde', color=(.055, .075, .06), rug=.3),
    dict(nombre='esmalte_blanco', color=(.75, .70, .60), rug=.4),
    dict(nombre='aluminio', color=(.52, .51, .50), rug=.3, metal=1.),
    dict(nombre='bronce', color=(.42, .27, .12), rug=.36, metal=1.),
    dict(nombre='baquelita', color=(.012, .011, .01), rug=.24),
    dict(nombre='hierro', color=(.03, .03, .03), rug=.6),
    dict(nombre='calabaza', color=(.075, .03, .016), rug=.3),
    dict(nombre='barro', color=(.32, .12, .06), rug=.85),
    dict(nombre='tierra', color=(.03, .02, .014), rug=1.),
    dict(nombre='hoja', color=(.05, .12, .035), rug=.5),
    dict(nombre='vidrio', color=(.75, .82, .8), rug=.06, alfa=.22),
    dict(nombre='conserva', color=(.28, .07, .025), rug=.3),
    dict(nombre='legumbre', color=(.42, .30, .15), rug=.9),
    dict(nombre='foco', color=(1, .8, .5), rug=.3),
):
    material(**args)


def objeto(nombre, bm, mat, suave=False, uv=None, padre=None, angulo=35):
    """uv: metros que ocupa la textura (proyección de caja). None = no tocar las UV."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if uv:
        capa = bm.loops.layers.uv.verify()
        for f in bm.faces:
            n = f.normal; e = max(range(3), key=lambda k: abs(n[k]))
            for l in f.loops:
                c = l.vert.co
                l[capa].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][0] / uv, ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][1] / uv
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    for m in (mat if isinstance(mat, (list, tuple)) else [mat]): me.materials.append(MATS[m])
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o)
    if suave:
        me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(angulo))
    if padre: o.parent = padre
    return o


def caja(nombre, centro, medida, mat, bisel=.004, uv=.6, rot=None, padre=None, seg=2):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=medida, verts=bm.verts)
    if bisel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bisel, min(medida) * .45), segments=seg, affect='EDGES', profile=.5)
    if rot: bmesh.ops.rotate(bm, matrix=rot, verts=bm.verts)
    o = objeto(nombre, bm, mat, True, uv, padre); o.location = centro
    return o


def torno(nombre, perfil, centro, mat, lados=48, uv=None, padre=None, angulo=40):
    """Gira un perfil (radio, altura) alrededor de Z."""
    bm = bmesh.new(); filas = []
    for r, z in perfil:
        filas.append([bm.verts.new((max(r, 1e-5) * math.cos(a), max(r, 1e-5) * math.sin(a), z)) for a in (2 * math.pi * k / lados for k in range(lados))])
    capa = bm.loops.layers.uv.verify()
    for i in range(len(filas) - 1):
        for k in range(lados):
            j = (k + 1) % lados
            f = bm.faces.new((filas[i][k], filas[i][j], filas[i + 1][j], filas[i + 1][k]))
            for l, (u, v) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))): l[capa].uv = u / lados, v / len(filas)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    o = objeto(nombre, bm, mat, True, uv, padre, angulo); o.location = centro
    return o


def tubo(nombre, puntos, radio, mat, lados=12, padre=None, suavizar=6):
    """Caño que pasa por los puntos. radio puede ser una lista."""
    P = [Vector(p) for p in puntos]; R = radio if isinstance(radio, (list, tuple)) else [radio] * len(P)
    if suavizar and len(P) > 2:
        Q, S = [], []
        for i in range(len(P) - 1):
            a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
            for k in range(suavizar):
                t = k / suavizar
                Q.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3)); S.append(R[i] * (1 - t) + R[i + 1] * t)
        P, R = Q + [P[-1]], S + [R[-1]]
    bm = bmesh.new(); filas = []; ref = None
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        ref = (ref or t.orthogonal()); ref = (ref - t * ref.dot(t)).normalized(); bi = t.cross(ref)
        filas.append([bm.verts.new(p + (ref * math.cos(a) + bi * math.sin(a)) * R[i]) for a in (2 * math.pi * k / lados for k in range(lados))])
    for i in range(len(filas) - 1):
        for k in range(lados): bm.faces.new((filas[i][k], filas[i][(k + 1) % lados], filas[i + 1][(k + 1) % lados], filas[i + 1][k]))
    bm.faces.new(filas[0]); bm.faces.new(filas[-1])
    return objeto(nombre, bm, mat, True, .3, padre)


def tela(nombre, nu, nv, funcion, mat, uv, grosor=.002, padre=None):
    """funcion(u, v) con u y v de 0 a 1 -> (posición, uv en metros)."""
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); V = []; U = []
    for i in range(nu + 1):
        V.append([]); U.append([])
        for j in range(nv + 1):
            p, t = funcion(i / nu, j / nv); V[-1].append(bm.verts.new(p)); U[-1].append(t)
    for i in range(nu):
        for j in range(nv):
            f = bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]))
            for l, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))): l[capa].uv = U[a][b][0] / uv, U[a][b][1] / uv
    o = objeto(nombre, bm, mat, True, None, padre, 180)
    s = o.modifiers.new('grosor', 'SOLIDIFY'); s.thickness = grosor; s.offset = 0
    return o


def vacio(nombre, pos, giro=0.):
    o = bpy.data.objects.new(nombre, None); bpy.context.scene.collection.objects.link(o)
    o.location = pos; o.rotation_euler.z = giro
    return o


Y2 = 4.3        # donde empieza la pieza de Martín, detrás del pasillo


def puerta(nombre, pos, giro):
    hoja = vacio(nombre, pos, math.radians(giro)); w = .78
    caja('PuertaHoja', (w / 2, 0, 1.0), (w, .036, 2.0), 'pintura_madera', .003, .6, padre=hoja)
    for z, h in ((.42, .56), (1.42, .92)):
        for lado in (-1, 1):
            caja('PuertaPanel', (w / 2, lado * .017, z), (w - .24, .012, h), 'pintura_madera', .005, .6, padre=hoja)
            for x, z2, mx, mz in ((.105, z, .02, h + .04), (w - .105, z, .02, h + .04), (w / 2, z - h / 2 - .01, w - .2, .02), (w / 2, z + h / 2 + .01, w - .2, .02)):
                caja('PuertaMoldura', (x, lado * .021, z2), (mx, .016, mz), 'pintura_madera', .006, .6, padre=hoja)
    for lado in (-1, 1):
        o = torno('Picaporte', [(0, 0), (.026, 0), (.026, .004), (.011, .008), (.009, .03), (.022, .036), (.03, .05), (.027, .064), (.012, .073), (0, .074)], (w - .06, lado * .018, 1.0), 'bronce', 32, padre=hoja)
        o.rotation_euler.x = -lado * math.pi / 2
        caja('Chapa', (w - .06, lado * .019, .97), (.045, .004, .19), 'bronce', .002, padre=hoja)


def cuarto():
    X, Y, H, E = 1.8, 1.9, 2.7, .16
    caja('Piso', (0, 0, -.05), (2 * X + .3, 2 * Y + .3, .1), 'piso', 0, .6)
    caja('Techo', (0, 0, H + .05), (2 * X + .3, 2 * Y + .3, .1), 'revoque', 0, 2.2)
    caja('ParedIzq', (-X - E / 2, 0, H / 2), (E, 2 * Y + .3, H), 'revoque', 0, 2.2)
    caja('ParedDer', (X + E / 2, 0, H / 2), (E, 2 * Y + .3, H), 'revoque', 0, 2.2)
    # Fondo, con el hueco de la ventana
    x0, x1, z0, z1 = -1.38, -.18, .98, 2.2
    for n, a, b, c, d in (('Abajo', -X, X, 0, z0), ('Arriba', -X, X, z1, H), ('Izq', -X, x0, z0, z1), ('Der', x1, X, z0, z1)):
        caja('Fondo' + n, ((a + b) / 2, Y + E / 2, (c + d) / 2), (b - a, E, d - c), 'revoque', 0, 2.2)
    # Azulejos hasta 1,65 m, a la derecha de la ventana y en la pared derecha
    alto = 1.65
    caja('AzulejoFondo', ((x1 + .07 + X) / 2, Y - .006, alto / 2), (X - x1 - .07, .012, alto), 'azulejo', .003, .6)
    caja('AzulejoFondoBajo', ((-X + x1 + .07) / 2, Y - .006, .45), (x1 + .07 + X, .012, .9), 'azulejo', .003, .6)
    caja('AzulejoDer', (X - .006, .55, alto / 2), (.012, 2 * (Y - .55), alto), 'azulejo', .003, .6)
    caja('GuardaFondo', ((x1 + .07 + X) / 2, Y - .01, alto + .008), (X - x1 - .07, .022, .018), 'madera_silla', .006)
    caja('GuardaDer', (X - .01, .55, alto + .008), (.022, 2 * (Y - .55), .018), 'madera_silla', .006)
    # Pared de la puerta, con el vano abierto a un pasillo oscuro
    px0, px1, ph = -.62, .24, 2.05
    for n, a, b, c, d in (('Izq', -X, px0, 0, H), ('Der', px1, X, 0, H), ('Arriba', px0, px1, ph, H)):
        caja('Frente' + n, ((a + b) / 2, -Y - E / 2, (c + d) / 2), (b - a, E, d - c), 'revoque', 0, 2.2)
    for n, x in (('A', px0 + .02), ('B', px1 - .02)): caja('Marco' + n, (x, -Y - .06, ph / 2), (.05, .24, ph), 'pintura_madera', .006)
    caja('MarcoC', ((px0 + px1) / 2, -Y - .06, ph - .02), (px1 - px0, .24, .05), 'pintura_madera', .006)
    largo = Y2 - Y - E
    for n, c, m, mat, u in (('Piso', (-.2, -Y - E - largo / 2, -.05), (1.7, largo + E, .1), 'piso', .6), ('Techo', (-.2, -Y - E - largo / 2, H + .05), (1.7, largo + E, .1), 'revoque', 2.2),
                            ('Izq', (-.98, -Y - E - largo / 2, H / 2), (.1, largo, H), 'revoque', 2.2), ('Der', (.6, -Y - E - largo / 2, H / 2), (.1, largo, H), 'revoque', 2.2)):
        caja('Pasillo' + n, c, m, mat, 0, u)
    # Hoja de la puerta, abierta hacia adentro sobre la izquierda
    puerta('Puerta', (px0 + .045, -Y + .02, 0), 74)
    caja('Zocalo1', (-X + .008, 0, .05), (.016, 2 * Y, .1), 'madera_silla', .004)
    # Ventana
    m = .055
    for n, c, s in (('Izq', (x0 + m / 2, Y + .03, (z0 + z1) / 2), (m, .15, z1 - z0)), ('Der', (x1 - m / 2, Y + .03, (z0 + z1) / 2), (m, .15, z1 - z0)),
                    ('Arr', ((x0 + x1) / 2, Y + .03, z1 - m / 2), (x1 - x0, .15, m)), ('Aba', ((x0 + x1) / 2, Y + .03, z0 + m / 2), (x1 - x0, .15, m))):
        caja('Ventana' + n, c, s, 'pintura_madera', .006)
    for n, c, s in (('I', (x0 - .03, Y - .01, (z0 + z1) / 2), (.07, .024, z1 - z0 + .13)), ('D', (x1 + .03, Y - .01, (z0 + z1) / 2), (.07, .024, z1 - z0 + .13)), ('A', ((x0 + x1) / 2, Y - .01, z1 + .03), (x1 - x0 + .06, .024, .07))):
        caja('Tapajunta' + n, c, s, 'pintura_madera', .007)
    caja('Repisa', ((x0 + x1) / 2, Y - .06, z0 - .015), (x1 - x0 + .16, .24, .035), 'pintura_madera', .01)
    # Las dos hojas con vidrio, abiertas hacia adentro
    for lado, bx in ((1, x0 + m), (-1, x1 - m)):
        h = vacio('HojaVentana', (bx, Y - .03, 0), lado * math.radians(-78 if lado > 0 else -62)); an = (x1 - x0) / 2 - m; zc = (z0 + z1) / 2; al = z1 - z0 - 2 * m
        for x in (.02, an - .02): caja('HojaV', (lado * x, 0, zc), (.042, .03, al), 'pintura_madera', .005, padre=h)
        for z in (z0 + m + .025, zc + .1, z1 - m - .025): caja('HojaH', (lado * an / 2, 0, z), (an, .028, .042), 'pintura_madera', .005, padre=h)
        caja('Vidrio', (lado * an / 2, 0, zc), (an - .05, .004, al - .05), 'vidrio', 0, padre=h)
    # Persiana a medio bajar: las tablitas dejan pasar rayas de luz
    paso = .047; n = 17
    for k in range(n):
        z = z1 - .06 - k * paso
        caja('Tablita', ((x0 + x1) / 2, Y + .125, z), (x1 - x0 - .1, .012, paso - (.0085 if k % 2 else .0055)), 'persiana', .004, .6)
    caja('PersianaZocalo', ((x0 + x1) / 2, Y + .125, z1 - .06 - n * paso + .004), (x1 - x0 - .1, .018, .05), 'persiana', .006)
    tubo('Cinta', [(x0 - .09, Y - .012, 2.3), (x0 - .09, Y - .012, 1.05)], .008, 'repasador', 4, suavizar=0)


def pano(nombre, esquinas, mat):
    """Rectángulo con la textura entera."""
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); f = bm.faces.new([bm.verts.new(p) for p in esquinas])
    for l, t in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[capa].uv = t
    return objeto(nombre, bm, mat)


def calle():
    c = vacio('Calle', (0, 0, 0))
    caja('VeredaCerca', (0, 3.2, -.3), (60, 2.2, .2), 'vereda', .02, 2, padre=c)
    caja('Asfalto', (0, 7.1, -.42), (60, 5.8, .2), 'asfalto', 0, 3, padre=c)
    caja('VeredaLejos', (0, 11, -.3), (60, 2.2, .2), 'vereda', .02, 2, padre=c)
    x = -22.
    for ancho, alto in ((8, 3.9), (7, 5.2), (6.5, 3.7), (8.5, 4.3), (7, 3.8), (8, 5.6), (7, 4.)):
        m = x + ancho / 2
        caja('Casa', (m, 13.6, alto / 2 - .2), (ancho - .04, 3, alto), 'revoque', .01, 3, padre=c)
        caja('Cornisa', (m, 12.02, alto - .5), (ancho - .1, .25, .14), 'revoque', .03, 3, padre=c)
        caja('PuertaCasa', (m - ancho * .28, 12.08, .85), (1., .08, 2.1), 'madera_silla', .01, 1, padre=c)
        for q in (.02, .3):
            caja('VentanaCasa', (m + ancho * q, 12.08, 1.45), (1.1, .06, 1.5), 'ventana_oscura', .01, 1, padre=c)
            caja('PersianaCasa', (m + ancho * q, 12.04, 1.75), (1.06, .05, .9), 'persiana', .01, 1, padre=c)
        x += ancho
    for x in (-13., -4.6, 6.5):
        tubo('Tronco', [(x, 10.4, -.2), (x + .06, 10.4, 1.4), (x - .05, 10.45, 2.6)], [.17, .13, .11], 'cuero', 10, c)
        for k in range(26):
            bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=random.uniform(.35, .7))
            for v in bm.verts: v.co *= 1 + .35 * noise.noise(v.co * 5 + Vector((k, x, 0)))
            objeto('Copa', bm, 'hoja', False, .5, c).location = (x + random.gauss(0, .8), 10.4 + random.gauss(0, .6), 3.6 + random.gauss(0, .55))
    tubo('PosteFarol', [(1.2, 10.15, -.2), (1.2, 10.15, 4.6), (1.2, 9.7, 5.1), (1.2, 9., 5.15)], [.07, .05, .04, .04], 'hierro', 12, c)
    caja('Farol', (1.2, 8.95, 5.08), (.2, .45, .07), 'farol', .02, padre=c)
    pano('Afuera', ((-34, 24, -1), (34, 24, -1), (34, 24, 15), (-34, 24, 15)), 'afuera')


def manta(nombre, cx, cy, h, lx, ly, cae, mat, uv, arruga=0., grosor=.012, abierta=False):
    """Tela apoyada sobre un rectángulo, que cuelga de los bordes."""
    def f(u, v):
        x, y = (u - .5) * (lx + 2 * cae), (v - .5) * (ly + (cae if abierta else 2 * cae)) - (cae / 2 if abierta else 0)
        ax, ay = max(abs(x) - lx / 2, 0), max(abs(y) - ly / 2, 0); sx, sy = math.copysign(1, x), math.copysign(1, y)
        bx, by = min(max(x, -lx / 2), lx / 2), min(max(y, -ly / 2), ly / 2); d = math.hypot(ax, ay); p = Vector((x * 3.1, y * 2.6, 1.7))
        z = arruga * (abs(noise.noise(p)) * 1.4 + abs(noise.noise(p * 2.7)) * .5)
        if d > 0:
            z = z * math.exp(-d * 14) - max(d - .02, 0); onda = .012 + .02 * (d / cae) * (1 + math.sin((x if ay else y) * 13)); bx += sx * ax / d * onda; by += sy * ay / d * onda
        return (cx + bx, cy + by, h + z), (x, y)
    return tela(nombre, 56, 84, f, mat, uv, grosor)


def pieza():
    """Pieza de Martín: Y de -7,6 a -4,46."""
    E, H, x0, x1, y1, y0 = .16, 2.7, -1.75, 1.45, -Y2 - .16, -7.6
    cx, cy, lx, ly = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
    caja('PiezaPiso', (cx, cy - .05, -.05), (lx + .3, ly + .22, .1), 'madera_silla', 0, .8)
    caja('PiezaTecho', (cx, cy, H + .05), (lx + .3, ly + .3, .1), 'revoque', 0, 2.2)
    caja('PiezaIzq', (x0 - E / 2, cy, H / 2), (E, ly + .3, H), 'revoque', 0, 2.2)
    caja('PiezaDer', (x1 + E / 2, cy, H / 2), (E, ly + .3, H), 'revoque', 0, 2.2)
    px0, px1, ph = -.62, .24, 2.05
    for n, a, b, c, d in (('I', x0, px0, 0, H), ('D', px1, x1, 0, H), ('A', px0, px1, ph, H)): caja('PiezaFrente' + n, ((a + b) / 2, y1 + E / 2, (c + d) / 2), (b - a, E, d - c), 'revoque', 0, 2.2)
    for x in (px0 + .02, px1 - .02): caja('PiezaMarco', (x, y1 + .06, ph / 2), (.05, .24, ph), 'pintura_madera', .006)
    caja('PiezaMarcoA', ((px0 + px1) / 2, y1 + .06, ph - .02), (px1 - px0, .24, .05), 'pintura_madera', .006)
    puerta('PuertaPieza', (px1 - .045, y1 - .02, 0), -84)
    # Ventana con la persiana baja: entran rayas de luz
    vx0, vx1, z0, z1 = -.25, .75, 1.02, 2.12
    for n, a, b, c, d in (('Ab', x0, x1, 0, z0), ('Ar', x0, x1, z1, H), ('I', x0, vx0, z0, z1), ('D', vx1, x1, z0, z1)): caja('PiezaFondo' + n, ((a + b) / 2, y0 - E / 2, (c + d) / 2), (b - a, E, d - c), 'revoque', 0, 2.2)
    vm = (vx0 + vx1) / 2; zm = (z0 + z1) / 2
    for c, m in (((vx0 + .025, y0 - .04, zm), (.05, .13, z1 - z0)), ((vx1 - .025, y0 - .04, zm), (.05, .13, z1 - z0)), ((vm, y0 - .04, zm), (.05, .05, z1 - z0)), ((vm, y0 - .04, z1 - .025), (vx1 - vx0, .13, .05)), ((vm, y0 + .01, z0 - .01), (vx1 - vx0 + .14, .2, .03)),
                 ((vx0 - .03, y0 + .01, zm), (.07, .024, z1 - z0 + .1)), ((vx1 + .03, y0 + .01, zm), (.07, .024, z1 - z0 + .1)), ((vm, y0 + .01, z1 + .03), (vx1 - vx0 + .13, .024, .07))): caja('PiezaVentana', c, m, 'pintura_madera', .006)
    for k in range(22): caja('PiezaTablita', (vm, y0 - .12, z1 - .05 - k * .047), (vx1 - vx0 - .08, .012, .047 - (.013 if k % 3 == 1 else .008)), 'persiana', .003)
    pano('AfueraPieza', ((vx1 + .4, y0 - .6, z0 - .4), (vx0 - .4, y0 - .6, z0 - .4), (vx0 - .4, y0 - .6, z1 + .4), (vx1 + .4, y0 - .6, z1 + .4)), 'afuera')
    # Cama
    bx, by, bw, bl = -1.24, -6.58, .92, 1.9
    for y, h in ((by - bl / 2 - .02, 1.02), (by + bl / 2 + .02, .72)):
        for s in (-1, 1): caja('CamaPata', (bx + s * (bw / 2 - .01), y, h / 2), (.055, .055, h), 'madera_silla', .012)
        caja('CamaTabla', (bx, y, h - .2), (bw, .028, .34), 'madera_silla', .01)
    for s in (-1, 1): caja('CamaLargo', (bx + s * (bw / 2 - .015), by, .3), (.03, bl, .13), 'madera_silla', .006)
    caja('Colchon', (bx, by, .43), (bw - .04, bl - .02, .19), 'tela_blanca', .045, .4, seg=4)
    manta('Sabana', bx, by + .3, .53, bw - .02, 1.24, .16, 'tela_blanca', .4, .02, .006)
    manta('Frazada', bx, by + .42, .545, bw, 1.05, .27, 'frazada', .5, .045)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=24, radius=1)
    for v in bm.verts:
        c = v.co; q = Vector([math.copysign(abs(k) ** .55, k) for k in c]); v.co = Vector((q.x * .33, q.y * .19, q.z * .065 * (1 - .45 * math.exp(-(c.x ** 2 + c.y ** 2) * 5) * (c.z > 0)))) + Vector((0, 0, .012 * noise.noise(c * 3)))
    objeto('Almohada', bm, 'tela_blanca', True, .3, angulo=180).location = (bx, by - .7, .575)
    # Mesa de luz con despertador
    mx, my = -.55, -7.36
    caja('MesaLuz', (mx, my, .27), (.36, .34, .5), 'madera_silla', .008); caja('MesaLuzTapa', (mx, my, .53), (.4, .38, .022), 'madera_silla', .006); caja('MesaLuzCajon', (mx, my + .172, .42), (.3, .012, .13), 'madera_silla', .004)
    r = torno('Despertador', [(0, -.022), (.045, -.022), (.052, -.016), (.052, .018), (.046, .022), (0, .02)], (mx + .05, my + .02, .6), 'bronce', 40); r.rotation_euler = (-math.pi / 2, 0, 0)
    pano('RelojCara', [(mx + .05 - a * .043, my + .043, .6 + b * .043) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))][::-1], 'reloj')
    for s in (-1, 1): torno('DespertadorCampana', [(0, .02), (.012, .018), (.02, .006), (.021, 0)], (mx + .05 + s * .03, my + .02, .648), 'bronce', 20)
    # Escritorio con útiles, silla con la valija de la escuela
    ex, ey = .55, -7.28
    caja('Escritorio', (ex, ey, .74), (1.05, .52, .028), 'madera_silla', .006)
    for a in (-1, 1):
        for b in (-1, 1): caja('EscritorioPata', (ex + a * .48, ey + b * .21, .365), (.045, .045, .73), 'madera_silla', .006)
    caja('EscritorioFaja', (ex, ey + .2, .68), (.94, .02, .09), 'madera_silla', .003)
    z = .754
    for k, (mat, g, w) in enumerate((('tapa_azul', 8, .17), ('tapa_roja', -5, .16), ('repasador', 14, .15))):
        caja('Libro', (ex - .32, ey - .02, z + .012), (w, w * 1.4, .022), mat, .003, .3, rot=Matrix.Rotation(math.radians(g), 3, 'Z')); z += .024
    caja('Cuaderno', (ex + .1, ey + .06, .759), (.33, .21, .006), 'tela_blanca', .002, .3, rot=Matrix.Rotation(math.radians(-7), 3, 'Z'))
    tubo('Lapiz', [(ex + .16, ey + .02, .767), (ex + .3, ey + .1, .767)], .0036, 'tapa_roja', 6, suavizar=0)
    silla('SillaPieza', ex + .08, ey + .58, math.radians(172))
    caja('Valija', (ex + .08, ey + .6, .6), (.34, .1, .25), 'cuero', .02, .3, seg=3, rot=Matrix.Rotation(math.radians(8), 3, 'X'))
    tubo('ValijaManija', [(ex + .01, ey + .59, .72), (ex + .03, ey + .59, .765), (ex + .13, ey + .59, .765), (ex + .15, ey + .59, .72)], .008, 'cuero')
    # Ropero
    rx, ry = 1.45 - .29, -5.35
    caja('Ropero', (rx, ry, 1.), (.55, 1.1, 1.9), 'madera_silla', .01); caja('RoperoCornisa', (rx - .02, ry, 1.97), (.62, 1.18, .05), 'madera_silla', .015); caja('RoperoZocalo', (rx, ry, .03), (.5, 1.04, .06), 'madera_silla', .004)
    for s in (-1, 1):
        caja('RoperoPuerta', (rx - .279, ry + s * .265, 1.02), (.018, .51, 1.76), 'madera_silla', .005, .5); caja('RoperoPanel', (rx - .29, ry + s * .265, 1.02), (.012, .36, 1.5), 'madera_silla', .006, .45)
        torno('RoperoTirador', [(0, 0), (.007, 0), (.007, .014), (.015, .02), (0, .03)], (rx - .288, ry + s * .05, 1.), 'bronce', 16).rotation_euler.y = -math.pi / 2
    # Guardapolvo blanco colgado: hoy no hay escuela
    gx, gy, gz = -1.745, -5.02, 1.72
    caja('Percha', (gx + .008, gy, gz + .02), (.016, .5, .07), 'madera_silla', .004)
    torno('PerchaGancho', [(0, 0), (.008, 0), (.007, .04), (.013, .05), (0, .058)], (gx + .014, gy, gz + .015), 'bronce', 12).rotation_euler.y = math.pi / 2
    def cuerpo(u, v):
        ancho = .05 + .36 * min(1, v * 5) ** .5 + .1 * v; y = (u - .5) * ancho
        return (gx + .045 + .022 * math.sin(u * 7 * math.pi) * v + .03 * math.cos((u - .5) * math.pi), gy + y, gz - v * .98 - .16 * abs(u - .5) * (v < .3) * (1 - v / .3)), (y, v)
    tela('Guardapolvo', 60, 40, cuerpo, 'tela_blanca', .3, .006)
    for s in (-1, 1): tubo('GuardapolvoManga', [(gx + .05, gy + s * .15, gz - .1), (gx + .06, gy + s * .215, gz - .3), (gx + .055, gy + s * .235, gz - .56)], [.05, .052, .058], 'tela_blanca', 14)
    # Alfombra, pelota y foco apagado
    caja('Alfombra', (-.3, -6.2, .006), (.75, 1.3, .012), 'frazada', .004, .8)
    torno('Pelota', [(.11 * math.sin(a), -.11 * math.cos(a)) for a in (math.pi * k / 20 for k in range(21))], (.28, -4.95, .11), 'cuero', 32, angulo=180)
    tubo('PiezaCable', [(cx, cy, 2.35), (cx, cy, 2.7)], .004, 'baquelita', 8, suavizar=0)
    torno('PiezaPortalampara', [(0, 0), (.02, 0), (.018, -.05), (0, -.05)], (cx, cy, 2.35), 'baquelita', 16); torno('PiezaFoco', [(0, -.1), (.022, -.09), (.03, -.07), (.026, -.05), (.013, -.02), (0, -.02)], (cx, cy, 2.31), 'vidrio', 24, angulo=180)


MESA = (.05, .55, .74); LX, LY = 1.24, .86


def mesa():
    cx, cy, h = MESA; g = .025
    caja('MesaTapa', (cx, cy, h - .018), (LX, LY, .03), 'madera_silla', .006)
    for sx in (-1, 1):
        for sy in (-1, 1): caja('MesaPata', (cx + sx * (LX / 2 - .07), cy + sy * (LY / 2 - .07), (h - .03) / 2), (.055, .055, h - .03), 'madera_silla', .008)
        caja('MesaFaja', (cx + sx * (LX / 2 - .07), cy, h - .08), (.022, LY - .16, .09), 'madera_silla', .003)
    cae = .25
    def f(u, v):
        x, y = (u - .5) * (LX + 2 * cae), (v - .5) * (LY + 2 * cae)
        ax, ay = max(abs(x) - LX / 2, 0), max(abs(y) - LY / 2, 0); sx, sy = math.copysign(1, x), math.copysign(1, y)
        bx, by = min(max(x, -LX / 2), LX / 2), min(max(y, -LY / 2), LY / 2)
        d = math.hypot(ax, ay); z = 0.
        if d > 0:
            r = .012; dx, dy = ax / d, ay / d
            fuera = r * math.sin(min(d / r, math.pi / 2)); z = -(r * (1 - math.cos(min(d / r, math.pi / 2))) + max(d - r * math.pi / 2, 0))
            k = max(d - .02, 0) / cae
            if ax and ay: onda = .045 * k * math.sin(math.atan2(ay, ax) * 2) - .012 * k
            else: onda = .017 * k * (1 + math.sin((x if ay else y) * 17 + sx * 1.3 + sy)) + .006 * k * math.sin((x if ay else y) * 41)
            bx += sx * dx * (fuera + max(onda, -.004)); by += sy * dy * (fuera + max(onda, -.004))
        else:
            z = .0012 * noise.noise(Vector((x * 5, y * 5, 0)))
        return (cx + bx, cy + by, h + z), (x, y)
    tela('Mantel', 150, 120, f, 'hule', .52, .0015)


def silla(nombre, x, y, giro):
    s = vacio(nombre, (x, y, 0), giro)
    caja('SillaAsiento', (0, 0, .445), (.42, .40, .03), 'madera_silla', .012, padre=s, seg=3)
    for a in (-1, 1):
        tubo('SillaPataD', [(a * .17, .16, .44), (a * .185, .175, 0)], [.02, .014], 'madera_silla', padre=s, suavizar=0)
        tubo('SillaPataT', [(a * .185, -.21, 0), (a * .175, -.175, .44), (a * .18, -.2, .72), (a * .19, -.25, .93)], [.016, .02, .018, .014], 'madera_silla', padre=s)
        tubo('SillaBarra', [(a * .178, .168, .2), (a * .18, -.192, .2)], .01, 'madera_silla', padre=s, suavizar=0)
    for z, alto, y in ((.88, .09, -.238), (.74, .045, -.208), (.62, .045, -.192)):
        bm = bmesh.new(); V = []
        for i in range(13):
            t = i / 12 * 2 - 1; q = y - .028 * (1 - t * t)
            V.append([bm.verts.new((t * .19, q + dy, z + dz * alto / 2)) for dy, dz in ((-.009, -1), (.009, -1), (.009, 1), (-.009, 1))])
        for i in range(12):
            for k in range(4): bm.faces.new((V[i][k], V[i][(k + 1) % 4], V[i + 1][(k + 1) % 4], V[i + 1][k]))
        bm.faces.new(V[0]); bm.faces.new(V[-1])
        objeto('SillaTravesa', bm, 'madera_silla', True, .6, s)


def radio():
    r = vacio('Radio', (MESA[0] + .0, MESA[1] + .2, MESA[2] + .002), math.radians(-6))
    W, D, H = .46, .17, .25; f = -D / 2
    caja('RadioCuerpo', (0, 0, H / 2 + .012), (W, D, H), 'madera_radio', .016, .4, padre=r, seg=4)
    for x in (-.19, .19):
        for y in (-.055, .055): torno('RadioPie', [(0, 0), (.012, 0), (.012, .014), (0, .014)], (x, y, 0), 'baquelita', 16, padre=r)
    caja('RadioFrente', (0, f - .001, H / 2 + .012), (W - .03, .006, H - .03), 'baquelita', .003, padre=r)
    caja('RadioTelaA', (-.098, f - .004, .137), (.212, .004, .2), 'parlante', .001, .05, padre=r)
    caja('RadioTelaB', (.115, f - .004, .19), (.19, .004, .095), 'parlante', .001, .05, padre=r)
    for k in range(13): caja('RadioListon', (-.098, f - .007, .047 + k * .015), (.214, .005, .0028), 'bronce', .001, padre=r)
    for k in range(6): caja('RadioListon', (.115, f - .007, .153 + k * .015), (.192, .005, .0028), 'bronce', .001, padre=r)
    caja('RadioMarcoDial', (.115, f - .004, .092), (.196, .006, .074), 'bronce', .003, padre=r)
    caja('RadioPlaca', (.115, f - .0065, .092), (.188, .005, .067), 'baquelita', .002, padre=r)
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); a, b = .047, .017
    q = bm.faces.new([bm.verts.new(p) for p in ((-a, 0, -b), (a, 0, -b), (a, 0, b), (-a, 0, b))])
    for l, t in zip(q.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[capa].uv = t
    objeto('RadioDial', bm, 'dial', padre=r).location = (.115, f - .0098, .096)
    for i, (x, rad) in enumerate(((.044, .015), (.186, .017))):
        k = torno('RadioPerilla%d' % i, [(0, 0), (rad, 0), (rad, .002), (rad * .86, .004), (rad * .82, .016), (rad * .7, .019), (0, .0185)], (x, f - .008, .092), 'bronce', 32, padre=r); k.rotation_euler.x = math.pi / 2
        m = caja('RadioMarca%d' % i, (0, rad * .5, .0195), (.0015, rad * .6, .001), 'baquelita', 0, padre=k)
    for k in range(4): caja('RadioTecla', (.052 + k * .042, f - .009, .066), (.03, .01, .008), 'esmalte_blanco', .002, padre=r)
    tubo('RadioManija', [(-.12, 0, H + .01), (-.115, 0, H + .027), (0, 0, H + .031), (.115, 0, H + .027), (.12, 0, H + .01)], .006, 'baquelita', padre=r)


def vajilla():
    x, y, z = MESA[0] + .12, MESA[1] - .1, MESA[2] + .002
    # Mate con bombilla
    torno('Mate', [(0, 0), (.022, 0), (.036, .012), (.043, .032), (.042, .052), (.033, .072), (.029, .08), (.026, .079), (.028, .066)], (x, y, z), 'calabaza', 40)
    torno('MateVirola', [(.0285, .073), (.032, .073), (.0325, .083), (.031, .086), (.027, .086), (.0265, .078)], (x, y, z), 'aluminio', 40)
    torno('Yerba', [(0, .072), (.015, .073), (.0285, .069)], (x, y, z), 'yerba', 24, uv=.05)
    tubo('Bombilla', [(x + .004, y, z + .05), (x + .02, y + .006, z + .125), (x + .034, y + .008, z + .163), (x + .05, y + .01, z + .172)], [.0032, .0032, .003, .0042], 'aluminio')
    # Pava
    px, py = x + .19, y + .09
    torno('Pava', [(0, .002), (.083, .002), (.092, .008), (.094, .03), (.088, .075), (.074, .108), (.052, .124), (.05, .128), (.047, .131), (.03, .137), (0, .14)], (px, py, z), 'aluminio', 56, angulo=30)
    torno('PavaPomo', [(0, .138), (.006, .138), (.006, .146), (.014, .15), (.014, .16), (.006, .165), (0, .165)], (px, py, z), 'baquelita', 24)
    d = Vector((.82, -.57, 0))
    P = Vector((px, py, z)); tubo('PavaPico', [P + d * .07 + Vector((0, 0, .045)), P + d * .115 + Vector((0, 0, .066)), P + d * .14 + Vector((0, 0, .11)), P + d * .165 + Vector((0, 0, .126))], [.022, .017, .012, .009], 'aluminio', 20)
    tubo('PavaManija', [P + d * .066 + Vector((0, 0, .112)), P + d * .072 + Vector((0, 0, .175)), P + d * .045 + Vector((0, 0, .213)), P - d * .045 + Vector((0, 0, .213)), P - d * .072 + Vector((0, 0, .175)), P - d * .066 + Vector((0, 0, .112))], [.004, .004, .0095, .0095, .004, .004], 'baquelita', 14)
    # Cenicero de vidrio
    torno('Cenicero', [(0, .004), (.034, .004), (.043, .028), (.05, .03), (.052, .026), (.046, .002), (0, .0)], (MESA[0] - .2, MESA[1] - .1, z), 'vidrio', 12, angulo=15)
    # Repasador arrugado
    ox, oy = MESA[0] + .17, MESA[1] - .29
    def f(u, v):
        a, b = (u - .5) * .3, (v - .5) * .17
        p = Vector((a * 9, b * 11, 3.7)); n = abs(noise.noise(p)) * .034 + abs(noise.noise(p * 2.3)) * .012
        borde = min(u, 1 - u, v, 1 - v); q = Vector((a, b)) + Vector((noise.noise(p + Vector((9, 0, 0))), noise.noise(p + Vector((0, 9, 0))))) * .03
        c, s = math.cos(.35), math.sin(.35)
        return (ox + q.x * c - q.y * s, oy + q.x * s + q.y * c, z + .004 + n * min(1, borde * 7)), (a, b)
    tela('Repasador', 60, 40, f, 'repasador', .25)


def pared_fondo():
    Y = 1.888
    # Estante con frascos
    caja('Estante', (.5, Y - .08, 1.72), (.62, .16, .022), 'madera_silla', .004)
    for x in (.27, .73):
        caja('Mensula', (x, Y - .012, 1.66), (.022, .024, .11), 'madera_silla', .004)
        caja('Mensula2', (x, Y - .055, 1.665), (.018, .13, .02), 'madera_silla', .004, rot=Matrix.Rotation(math.radians(-38), 3, 'X'))
    for x, r, h, mat in ((.27, .043, .15, 'conserva'), (.385, .04, .115, 'legumbre'), (.5, .046, .1, 'yerba'), (.61, .042, .125, 'legumbre'), (.72, .036, .09, 'conserva')):
        p = (x, Y - .08, 1.7315)
        torno('Frasco', [(0, 0), (r, 0), (r, h * .84), (r * .84, h * .93), (r * .84, h)], p, 'vidrio', 28)
        torno('FrascoRelleno', [(0, .004), (r * .93, .004), (r * .93, h * .72), (0, h * .73)], p, mat, 24, uv=.08)
        torno('FrascoTapa', [(0, h * .97), (r * .92, h * .97), (r * .92, h * 1.11), (r * .85, h * 1.13), (0, h * 1.13)], p, 'bronce', 28)
    # Repasador colgado
    torno('Gancho', [(0, 0), (.008, 0), (.008, .03), (.012, .034), (0, .038)], (.92, Y, 1.6), 'bronce', 12).rotation_euler.x = math.pi / 2
    def f(u, v):
        w = .04 + .17 * min(1, v * 2.4) ** .6; a = (u - .5) * w; q = math.sin(u * 5 * math.pi) * .013 * min(1, .3 + v)
        return (.92 + a, Y - .025 - q - .01 * math.sin(v * 3), 1.6 - v * .52 - .03 * abs(u - .5)), (u * .4, v * .55)
    tela('RepasadorColgado', 40, 30, f, 'repasador', .25)
    # Calefón
    c = (1.3, Y - .2, 1.42)
    torno('Calefon', [(0, 0), (.1, 0), (.165, .012), (.178, .03), (.18, .05), (.18, .79), (.178, .81), (.15, .835), (.07, .85), (.06, .87), (.06, .9), (0, .9)], c, 'esmalte', 56, angulo=25)
    for z in (.055, .775): torno('CalefonAro', [(.18, z), (.184, z + .003), (.184, z + .017), (.18, z + .02)], c, 'esmalte', 56)
    tubo('CalefonTiraje', [(c[0], c[1], 2.3), (c[0], c[1], 2.72)], .052, 'aluminio', 24, suavizar=0)
    caja('CalefonChapa', (c[0], c[1] - .182, c[2] + .2), (.085, .008, .1), 'esmalte_blanco', .003)
    caja('CalefonLlave', (c[0], c[1] - .19, c[2] + .185), (.03, .015, .03), 'baquelita', .004)
    caja('CalefonMarca', (c[0], c[1] - .182, c[2] + .33), (.06, .006, .022), 'bronce', .002)
    for x, l in ((-.08, .5), (.08, .6)): tubo('CalefonCano', [(c[0] + x, c[1], c[2] + .02), (c[0] + x, c[1], c[2] - .12), (c[0] + x, c[1] + .15, c[2] - .2), (c[0] + x, c[1] + .175, c[2] - l)], .009, 'bronce')


def pared_derecha():
    # Cocina a gas con olla
    x, y = 1.8 - .29, .75
    caja('CocinaCuerpo', (x, y, .44), (.54, .56, .86), 'esmalte', .014, seg=3)
    caja('CocinaPlancha', (x, y, .875), (.56, .58, .02), 'esmalte', .006)
    caja('CocinaRespaldo', (1.8 - .025, y, .98), (.025, .56, .2), 'esmalte', .008)
    f = x - .272
    caja('CocinaPuerta', (f, y, .4), (.016, .5, .46), 'esmalte', .008)
    caja('CocinaVisor', (f - .009, y, .44), (.004, .3, .17), 'baquelita', .002)
    tubo('CocinaManija', [(f, y - .19, .66), (f - .035, y - .19, .66), (f - .035, y + .19, .66), (f, y + .19, .66)], .008, 'aluminio', suavizar=0)
    caja('CocinaCajon', (f, y, .09), (.014, .5, .11), 'esmalte', .006)
    for k in range(5):
        o = torno('CocinaPerilla', [(0, 0), (.021, 0), (.021, .006), (.015, .01), (.014, .024), (0, .025)], (f + .003, y - .2 + k * .1, .78), 'baquelita', 24); o.rotation_euler.y = -math.pi / 2
    for a in (-.13, .13):
        for b in (-.13, .13):
            torno('Hornalla', [(0, .0), (.045, 0), (.045, .012), (.03, .017), (0, .017)], (x + a, y + b, .885), 'hierro', 24)
            for g in (0, math.pi / 2): caja('Rejilla', (x + a, y + b, .912), (.21, .009, .009), 'hierro', .002, rot=Matrix.Rotation(g, 3, 'Z'))
    p = (x + .1, y + .13, .918)
    torno('Olla', [(0, 0), (.1, 0), (.108, .008), (.108, .115), (.113, .118), (.113, .123), (.108, .126), (.06, .143), (0, .147)], p, 'aluminio', 48)
    torno('OllaPomo', [(0, .145), (.007, .145), (.007, .156), (.016, .16), (.016, .17), (0, .173)], p, 'baquelita', 20)
    for s in (-1, 1): tubo('OllaAsa', [(p[0] - .03, p[1] + s * .106, p[2] + .095), (p[0] - .02, p[1] + s * .142, p[2] + .098), (p[0] + .02, p[1] + s * .142, p[2] + .098), (p[0] + .03, p[1] + s * .106, p[2] + .095)], .006, 'baquelita')
    # Mesada con cajones, hacia el fondo
    caja('Mesada', (1.8 - .27, 1.48, .88), (.54, .8, .035), 'esmalte_blanco', .006)
    caja('MesadaMueble', (1.8 - .26, 1.48, .43), (.5, .78, .86), 'pintura_madera', .006)
    for yy in (1.29, 1.67):
        caja('MesadaPuerta', (1.8 - .515, yy, .42), (.016, .36, .68), 'pintura_madera', .006)
        torno('MesadaTirador', [(0, 0), (.006, 0), (.006, .012), (.014, .018), (0, .026)], (1.8 - .522, yy + (.13 if yy < 1.4 else -.13), .62), 'bronce', 16).rotation_euler.y = -math.pi / 2
    # Cuadro
    cy, cz, w, h = .62, 2.02, .62, .44
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify()
    q = bm.faces.new([bm.verts.new((0, a * w / 2, b * h / 2)) for a, b in ((1, -1), (-1, -1), (-1, 1), (1, 1))])
    for l, t in zip(q.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[capa].uv = t
    objeto('CuadroTela', bm, 'cuadro').location = (1.782, cy, cz)
    for a, b, my, mz in ((0, h / 2 + .018, w + .075, .042), (0, -h / 2 - .018, w + .075, .042), (w / 2 + .018, 0, .042, h), (-w / 2 - .018, 0, .042, h)):
        caja('CuadroMarco', (1.783, cy + a, cz + b), (.032, my, mz), 'madera_radio', .009, .3, seg=3)


def lampara():
    x, y, z = MESA[0] + .02, MESA[1] - .02, 1.72
    tubo('LamparaCable', [(x, y, z + .2), (x, y, 2.7)], .0045, 'baquelita', 8, suavizar=0)
    torno('LamparaFloron', [(0, 2.7), (.05, 2.7), (.045, 2.68), (.012, 2.665), (0, 2.665)], (x, y, 0), 'esmalte_verde', 24)
    fuera = [(.022, .2), (.028, .17), (.042, .155), (.075, .142), (.125, .11), (.165, .062), (.187, .014), (.194, .004), (.195, 0)]
    torno('LamparaPantalla', fuera, (x, y, z), 'esmalte_verde', 64, angulo=60)
    torno('LamparaInterior', [(r - .004, h - .003) for r, h in fuera], (x, y, z), 'esmalte_blanco', 64, angulo=60)
    torno('LamparaPortalampara', [(0, .165), (.02, .165), (.02, .105), (0, .105)], (x, y, z), 'baquelita', 24)
    torno('Foco', [(0, .02), (.012, .0215), (.024, .03), (.03, .046), (.028, .062), (.018, .083), (.013, .1), (.013, .11), (0, .11)], (x, y, z), 'foco', 32, angulo=180)


def planta():
    c = Vector((-1.5, 1.74, 1.0))
    torno('Maceta', [(0, 0), (.055, 0), (.075, .1), (.082, .1), (.084, .125), (.076, .125), (.07, .1)], c, 'barro', 32)
    torno('MacetaTierra', [(0, .108), (.073, .104)], c, 'tierra', 24)
    bm = bmesh.new()
    for k in range(34):
        a = random.uniform(0, 2 * math.pi); al = random.uniform(.12, .42); ab = random.uniform(.05, .2)
        base = c + Vector((math.cos(a) * .02, math.sin(a) * .02, .1)); punta = c + Vector((math.cos(a) * ab, math.sin(a) * ab * .7, .12 + al))
        lado = Vector((-math.sin(a), math.cos(a), 0)); largo = random.uniform(.08, .13); an = largo * .33; dir_ = Vector((math.cos(a), math.sin(a), random.uniform(-.5, .3))).normalized()
        t = [bm.verts.new(base + lado * s * .0015) for s in (-1, 1)] + [bm.verts.new(punta + lado * s * .0015) for s in (1, -1)]; bm.faces.new(t)
        filas = []
        for i in range(7):
            u = i / 6; w = an * math.sin(math.pi * min(1, u * .93 + .04)) ** .8; p = punta + dir_ * largo * u + Vector((0, 0, -.045 * u * u))
            filas.append([bm.verts.new(p + lado * w * s + Vector((0, 0, .012 * abs(s) * (w / an)))) for s in (-1, 0, 1)])
        for i in range(6):
            for j in range(2): bm.faces.new((filas[i][j], filas[i][j + 1], filas[i + 1][j + 1], filas[i + 1][j]))
    objeto('Planta', bm, 'hoja', True, .1, angulo=180)


calle(); pieza(); cuarto(); mesa(); radio(); vajilla(); pared_fondo(); pared_derecha(); lampara(); planta()
silla('SillaPadre', -.74, .32, math.radians(-68))
silla('SillaMadre', .86, .3, math.radians(66))
MATS['hoja'].use_backface_culling = False

# Junta las piezas con el mismo padre en una sola malla, salvo las que se mueven o brillan.
APARTE = ('RadioDial', 'RadioPerilla', 'RadioMarca', 'Foco', 'Afuera', 'Vidrio', 'Cenicero', 'PiezaFoco')
dg = bpy.context.evaluated_depsgraph_get()
grupos = {}
bpy.context.view_layer.update()
for o in list(bpy.context.scene.objects):
    if o.type != 'MESH' or o.name.startswith(APARTE): continue
    zona = o.parent.name if o.parent else ('Cuarto' if o.data.materials[0].name in ('revoque', 'piso', 'azulejo', 'persiana') else 'Cosas')
    centro = sum(((o.matrix_world @ Vector(c)).y for c in o.bound_box)) / 8
    if not o.parent and centro < -4.35: zona = 'Pieza' + zona
    grupos.setdefault(zona, []).append(o)
for zona, lista in grupos.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in lista: o.select_set(True)
    bpy.context.view_layer.objects.active = lista[0]
    bpy.ops.object.convert(target='MESH')
    if len(lista) > 1: bpy.ops.object.join()
    bpy.context.view_layer.objects.active.name = 'Malla' + zona
print('triángulos', sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons), 'objetos', len(bpy.data.objects))
bpy.ops.export_scene.gltf(filepath=SALIDA, export_format='GLB', export_yup=True, export_apply=True, export_tangents=True, export_image_format='JPEG', export_jpeg_quality=90, export_animations=False)
