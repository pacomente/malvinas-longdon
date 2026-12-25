"""Modela el cuartel del capítulo cuatro: patio, pabellón con galería y la peluquería. Es un lugar inventado, sin nombre ni insignias.
Uso: python generar_cuartel.py <carpeta de texturas> <cuartel.glb>
X = a lo largo del pabellón, Y = hacia adentro del pabellón, Z = arriba. El patio va de Y = -10 a 6; la pared de la galería está en Y = 8."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector
from modelado import MATS, material, objeto, caja, torno, tubo, vacio, juntar, exportar, puerta

SALIDA = sys.argv[-1]
random.seed(81)
REVOQUE = dict(tex='painted_plaster_wall_diff', normal='painted_plaster_wall_nor', trug='painted_plaster_wall_rough')
for args in (
    dict(nombre='cal', tinte=(1.05, 1.0, .90), **REVOQUE), dict(nombre='zocalo', tinte=(.30, .40, .28), **REVOQUE), dict(nombre='cal_vieja', tinte=(.80, .74, .60), **REVOQUE), dict(nombre='interior', tinte=(.86, .90, .80), **REVOQUE),
    dict(nombre='cemento', tex='concrete_pavement_02_diff', normal='concrete_pavement_02_nor', trug='concrete_pavement_02_rough'), dict(nombre='asfalto', tex='asphalt_04_diff', normal='asphalt_04_nor', trug='asphalt_04_rough'),
    dict(nombre='azulejo', tex='azulejo_color', normal='azulejo_normal', trug='azulejo_rugosidad'), dict(nombre='piso', tex='piso_color', normal='piso_normal', trug='piso_rugosidad'),
    dict(nombre='madera', tex='madera_silla_color', normal='madera_silla_normal', trug='madera_silla_rugosidad'), dict(nombre='pintura_madera', color=(.055, .085, .05), rug=.5), dict(nombre='teja', color=(.19, .085, .055), rug=.85),
    dict(nombre='chapa', color=(.34, .35, .34), rug=.5, metal=.6), dict(nombre='hierro', color=(.03, .035, .03), rug=.5), dict(nombre='cromo', color=(.6, .6, .6), rug=.22, metal=1.), dict(nombre='bronce', color=(.52, .34, .14), rug=.3, metal=1.),
    dict(nombre='cuero', color=(.10, .028, .018), rug=.45), dict(nombre='loza', color=(.72, .72, .68), rug=.18), dict(nombre='vidrio_oscuro', color=(.035, .045, .05), rug=.06), dict(nombre='frasco', color=(.10, .22, .30), rug=.08), dict(nombre='frasco2', color=(.35, .20, .05), rug=.1),
    dict(nombre='blanco_mastil', color=(.62, .61, .57), rug=.5), dict(nombre='pasto', color=(.075, .11, .035), rug=1.), dict(nombre='toalla', color=(.60, .58, .52), rug=.95), dict(nombre='luz', emision=(3.2, 2.7, 2.0), color=(1, .9, .7)), dict(nombre='negro', color=(.01, .01, .01), rug=.6)):
    material(**args)


def pared(x0, x1, y0, y1, z0, z1, mat, uv=2.2, huecos=()):
    """Pared recta. huecos: (desde, hasta, z0, z1) a lo largo del lado más largo."""
    largo_x = x1 - x0 > y1 - y0; a0, a1 = (x0, x1) if largo_x else (y0, y1); cortes = sorted({a0, a1, *[h[0] for h in huecos], *[h[1] for h in huecos]})
    for a, b in zip(cortes, cortes[1:]):
        m = (a + b) / 2; z = [z0]
        for h in sorted(huecos, key=lambda h: h[2]):
            if h[0] < m < h[1]: z += [max(z0, min(z1, h[2])), max(z0, min(z1, h[3]))]
        z.append(z1)
        for p, q in zip(z[::2], z[1::2]):
            if q - p < .002: continue
            c, t = ((m, (y0 + y1) / 2, (p + q) / 2), (b - a, y1 - y0, q - p)) if largo_x else (((x0 + x1) / 2, m, (p + q) / 2), (x1 - x0, b - a, q - p))
            bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=t, verts=bm.verts); bmesh.ops.translate(bm, vec=c, verts=bm.verts); objeto('Pared', bm, mat, False, uv)


def ventana(x, y, lado=-1, ancho=1.1, z0=1.1, z1=2.2, vidrio='vidrio_oscuro'):
    """Ventana de hierro repartida."""
    for i in range(4): caja('Hierro', (x - ancho / 2 + ancho * i / 3, y, (z0 + z1) / 2), (.03, .04, z1 - z0), 'pintura_madera', .003)
    for i in range(4): caja('Hierro', (x, y, z0 + (z1 - z0) * i / 3), (ancho, .04, .03), 'pintura_madera', .003)
    if vidrio: caja('Vidrio', (x, y + .012, (z0 + z1) / 2), (ancho, .006, z1 - z0), vidrio, 0)
    caja('Alfeizar', (x, y + lado * .06, z0 - .03), (ancho + .16, .22, .05), 'cemento', .008)


# --- Patio
caja('Patio', (0, -2, -.1), (44, 17, .2), 'asfalto', 0, 3.2); caja('Galeria', (0, 7.2, -.03), (44, 1.8, .16), 'cemento', .02, 1.6)
for y in (-10.6, ): pared(-22, 22, y, y + .25, .7, 3.0, 'cal_vieja'); pared(-22, 22, y - .01, y + .26, 0, .7, 'zocalo'); caja('Tapial', (0, y + .12, 3.03), (44, .4, .08), 'cemento', .01)
for x in (-22, 21.75): pared(x, x + .25, -10.6, 8, .7, 3.0, 'cal_vieja'); pared(x - .01, x + .26, -10.6, 8, 0, .7, 'zocalo')
# Pabellón de enfrente, detrás del tapial: solo el techo y el tanque de agua
caja('Fondo', (-6, -17, 2.4), (26, 6, 4.8), 'cal_vieja', 0, 2.2)
for s in (-1, 1): caja('Techo', (-6, -17 + s * 1.7, 5.4), (27, 3.9, .12), 'teja', .01, .6, rot=None).rotation_euler.x = -s * .38
for x in (12.4, 14.6):
    for y in (-15.6, -13.4): caja('Pata', (x, y, 3.6), (.16, .16, 7.2), 'hierro', .01)
torno('Tanque', [(0, 7.2), (1.75, 7.2), (1.8, 7.3), (1.8, 9.1), (1.7, 9.2), (0, 9.7)], (13.5, -14.5, 0), 'chapa', 40)
caja('Cantero', (-4, -3.4, .05), (3.0, 3.0, .16), 'cemento', .02, 1.6); caja('Pasto', (-4, -3.4, .10), (2.7, 2.7, .12), 'pasto', 0)
torno('Mastil', [(.055, 0), (.05, 3), (.032, 7.8), (.05, 7.84), (.06, 7.9), (.03, 7.97), (0, 8.0)], (-4, -3.4, .1), 'blanco_mastil', 20)
# Franjas pintadas: donde se forma la fila
for x in (-9.5, -7, 8, 10.5): caja('Franja', (x, -2.6, .002), (.09, 8.0, .006), 'blanco_mastil', 0)

# --- Pabellón: pared de la galería con sus puertas y ventanas
P = (3.4, 4.35); Y = 8.0; H = 3.3
huecos = [(P[0], P[1], 0, 2.15), (5.1, 6.4, 1.05, 2.2)]; ventanas = [-19, -16, -10.4, -7.6, -1.6, 9.4, 12.2, 18.2]; puertas = [-13.2, -4.6, 15.2]
huecos += [(x - .55, x + .55, 1.1, 2.2) for x in ventanas] + [(x - .5, x + .5, 0, 2.15) for x in puertas]
pared(-22, 22, Y, Y + .2, .9, H, 'cal', 2.2, huecos); pared(-22, 22, Y - .005, Y + .205, 0, .9, 'zocalo', 2.2, huecos)
for x in ventanas: ventana(x, Y + .1)
ventana(5.75, Y + .1, ancho=1.3, z0=1.05, vidrio=None)
for x in puertas: caja('Puerta', (x, Y + .10, 1.07), (1.0, .05, 2.14), 'pintura_madera', .004); caja('Travesano', (x, Y + .07, 1.0), (.9, .03, .10), 'pintura_madera', .004)
for x0, x1 in ((P[0], P[1]), *((x - .5, x + .5) for x in puertas)):
    for x in (x0 - .04, x1 + .04): caja('Marco', (x, Y - .01, 1.09), (.08, .24, 2.2), 'pintura_madera', .006)
    caja('Marco', ((x0 + x1) / 2, Y - .01, 2.19), (x1 - x0 + .16, .24, .09), 'pintura_madera', .006)
# Galería: columnas, viga y techo de tejas
for x in range(-20, 21, 4): caja('Columna', (x + .6, 6.45, 1.35), (.26, .26, 2.7), 'cal', .012, 2.2); caja('ColumnaPie', (x + .6, 6.45, .45), (.27, .27, .9), 'zocalo', .012, 2.2)
caja('Viga', (0, 6.45, 2.78), (44, .24, .22), 'cal', .01, 2.2); t = caja('Alero', (0, 7.15, 3.02), (44.4, 2.1, .07), 'teja', .01, .6); t.rotation_euler.x = .20
for i in range(110): c = caja('Canaleta', (-22 + i * .404, 7.12, 3.075), (.17, 2.1, .06), 'teja', .025, .6, seg=2); c.rotation_euler.x = .20
c = caja('Techo', (0, 10.4, 4.09), (44.4, 5.6, .1), 'teja', .01, .6); c.rotation_euler.x = .32

# --- Peluquería: X de 2,9 a 7,1; Y de 8,2 a 11,4
X0, X1, Y0, Y1, T = 2.9, 7.1, 8.2, 11.4, 2.9
caja('PisoAdentro', ((X0 + X1) / 2, (Y0 + Y1) / 2 - .05, .0), (X1 - X0, Y1 - Y0 + .5, .1), 'piso', 0, 1.6); caja('Cielorraso', ((X0 + X1) / 2, (Y0 + Y1) / 2, T + .05), (X1 - X0 + .2, Y1 - Y0 + .2, .1), 'cal', 0, 2.2)
for (a, b, c, d) in ((X0, X1, Y1, Y1 + .15), (X0 - .15, X0, Y0, Y1 + .15), (X1, X1 + .15, Y0, Y1 + .15)): pared(a, b, c, d, 1.0, T, 'interior'); pared(a - .004, b + .004, c - .004, d + .004, .05, 1.0, 'azulejo', .62)
pared(X0, X1, Y0, Y0 + .02, 1.0, T, 'interior', 2.2, [(P[0], P[1], 0, 2.15), (5.1, 6.4, 1.05, 2.2)]); pared(X0, X1, Y0, Y0 + .024, .05, 1.0, 'azulejo', .62, [(P[0], P[1], 0, 2.15)])
caja('Guarda', ((X0 + X1) / 2, Y1 - .01, 1.0), (X1 - X0, .03, .035), 'pintura_madera', .006)
puerta('PuertaPeluqueria', (P[0] + .02, Y0 + .02, .05), 96)
# Espejo: el marco. El vidrio lo pone el juego, en X = 5, Z = 1,45, de 1,10 por 0,86
E = Vector((5.0, Y1 - .02, 1.45)); W, A = 1.10, .86
for s in (-1, 1): caja('MarcoEspejo', (E.x + s * (W / 2 + .025), E.y - .005, E.z), (.05, .04, A + .1), 'madera', .008); caja('MarcoEspejo', (E.x, E.y - .005, E.z + s * (A / 2 + .025)), (W, .04, .05), 'madera', .008)
caja('FondoEspejo', (E.x, E.y + .012, E.z), (W, .01, A), 'negro', 0)
caja('Repisa', (E.x, Y1 - .13, .93), (1.5, .26, .035), 'madera', .006)
for s in (-1, 1): caja('Mensula', (E.x + s * .6, Y1 - .10, .84), (.03, .18, .15), 'madera', .005)
for x, r, h, m in ((4.42, .032, .15, 'frasco'), (4.52, .028, .12, 'frasco2'), (4.61, .03, .17, 'loza')): torno('Frasco', [(0, 0), (r, 0), (r, h * .7), (r * .4, h * .82), (r * .4, h), (0, h)], (x, Y1 - .13, .948), m, 24)
torno('Tazon', [(0, 0), (.035, 0), (.055, .05), (.05, .05), (.03, .01), (0, .01)], (5.55, Y1 - .13, .948), 'loza', 28); caja('Peine', (5.30, Y1 - .16, .953), (.16, .03, .006), 'negro', .002).rotation_euler.z = .3
for i in range(3): caja('Toalla', (5.72, Y1 - .13, .96 + i * .028), (.22, .18, .026), 'toalla', .010)
# Sillón: el asiento queda más alto que una silla
S = Vector((5.0, 10.44, 0))
torno('BaseSillon', [(0, .05), (.28, .05), (.28, .075), (.10, .11), (.06, .14), (.06, .44), (.12, .47), (0, .47)], S, 'cromo', 36); caja('Asiento', S + Vector((0, -.02, .535)), (.52, .50, .12), 'cuero', .035, seg=4)
r = caja('Respaldo', S + Vector((0, -.29, .84)), (.48, .09, .50), 'cuero', .035, seg=4); r.rotation_euler.x = .12
for s in (-1, 1): caja('Brazo', S + Vector((s * .30, .0, .78)), (.07, .40, .05), 'cuero', .02, seg=3); caja('BrazoPie', S + Vector((s * .30, .0, .64)), (.03, .05, .24), 'cromo', .006)
tubo('ApoyaPies', [S + Vector((-.16, .22, .30)), S + Vector((-.16, .40, .20)), S + Vector((.16, .40, .20)), S + Vector((.16, .22, .30))], .014, 'cromo', suavizar=0)
# Banco contra la pared, percha y lamparita
caja('Banco', (6.85, 9.6, .50), (.34, 1.5, .04), 'madera', .006); [caja('BancoPata', (6.85, y, .27), (.28, .05, .44), 'madera', .005) for y in (9.0, 10.2)]
caja('Percha', (X0 + .02, 10.2, 1.75), (.03, .8, .09), 'madera', .006); [torno('Gancho', [(0, 0), (.012, 0), (.012, .05), (.018, .06), (0, .065)], (X0 + .035, y, 1.75), 'hierro', 12).__setattr__('rotation_euler', (0, math.pi / 2, 0)) for y in (9.95, 10.2, 10.45)]
tubo('Cable', [(5.0, 9.9, T), (5.0, 9.9, 2.36)], .006, 'negro', suavizar=0); torno('Pantalla', [(.03, .12), (.05, .10), (.19, .0), (.185, .0), (.045, .09), (.03, .11)], (5.0, 9.9, 2.24), 'loza', 36); torno('Lamparita', [(0, 0), (.03, .02), (.034, .045), (.016, .09), (0, .09)], (5.0, 9.9, 2.22), 'luz', 24)
bpy.ops.object.select_all(action='DESELECT')
juntar(('PuertaPeluqueria',), lambda o: 'Peluqueria' if o.matrix_world.translation.y + sum((Vector(c) for c in o.bound_box), Vector()).y / 8 > 8.19 and 2.5 < o.matrix_world.translation.x + sum((Vector(c) for c in o.bound_box), Vector()).x / 8 < 7.4 else 'Patio')
exportar(SALIDA)
