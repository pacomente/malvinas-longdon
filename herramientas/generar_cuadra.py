"""Modela la cuadra del capítulo cuatro: el dormitorio largo de los conscriptos, con cuchetas de hierro, roperos y ventanas altas. Lugar inventado, sin insignias.
Uso: python generar_cuadra.py <carpeta de texturas> <cuadra.glb>
X = de una pared larga a la otra, Y = a lo largo, Z = arriba. Las cabeceras van contra las paredes largas; el pasillo queda en el medio.
Los que duermen, con su frazada y su almohada, los hace generar_gente_cuadra.py."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, noise
from modelado import MATS, material, objeto, caja, torno, tubo, tela, juntar, exportar

SALIDA = sys.argv[-1]
random.seed(1981)
REVOQUE = dict(tex='painted_plaster_wall_diff', normal='painted_plaster_wall_nor', trug='painted_plaster_wall_rough')
for args in (
    dict(nombre='pared', tinte=(.92, .92, .82), **REVOQUE), dict(nombre='zocalo', tinte=(.30, .40, .30), **REVOQUE), dict(nombre='cielo', tinte=(.86, .85, .80), **REVOQUE),
    dict(nombre='piso', tex='piso_color', normal='piso_normal', trug='piso_rugosidad'), dict(nombre='cemento', tex='concrete_pavement_02_diff', normal='concrete_pavement_02_nor', trug='concrete_pavement_02_rough'),
    dict(nombre='hierro', color=(.16, .19, .15), rug=.42, metal=.0), dict(nombre='alambre', color=(.20, .20, .19), rug=.45, metal=.7), dict(nombre='ropero', color=(.17, .21, .18), rug=.5), dict(nombre='negro', color=(.01, .01, .01), rug=.7),
    dict(nombre='pintura_madera', color=(.10, .13, .09), rug=.5), dict(nombre='vidrio', color=(.05, .07, .10), rug=.08, alfa=.25), dict(nombre='colchon', tex='rayas_color', normal='camisa_normal', tinte=(.80, .78, .72), rug=.95),
    dict(nombre='toalla', color=(.52, .50, .44), normal='camisa_normal', rug=1.), dict(nombre='verde', color=(.052, .062, .030), normal='lona_normal', rug=.95), dict(nombre='loza', color=(.62, .62, .58), rug=.25), dict(nombre='luz', emision=(1.5, 1.0, .5), color=(1, .8, .5)), dict(nombre='bronce', color=(.52, .34, .14), rug=.3, metal=1.)):
    material(**args)

ANCHO, LARGO, ALTO = 7.4, 16.0, 3.5
CAMAS = [1.7 + 1.8 * i for i in range(8)]      # el medio de cada cucheta, a lo largo
LC, AC = 1.94, .82                             # largo y ancho de la cama
ABAJO, ARRIBA = .50, 1.58                      # altura de cada colchón
X_CAMA = ANCHO / 2 - .12 - LC / 2
VENTANAS = [(a + b) / 2 for a, b in zip(CAMAS, CAMAS[1:])][::2] + [LARGO - .75]
PUERTA = (-.5, .5)


def pared(x0, x1, y0, y1, z0, z1, mat, huecos=()):
    largo_x = x1 - x0 > y1 - y0; a0, a1 = (x0, x1) if largo_x else (y0, y1); cortes = sorted({a0, a1, *[h[0] for h in huecos], *[h[1] for h in huecos]})
    for a, b in zip(cortes, cortes[1:]):
        m = (a + b) / 2; z = [z0]
        for h in huecos:
            if h[0] < m < h[1]: z += [max(z0, min(z1, h[2])), max(z0, min(z1, h[3]))]
        z.append(z1)
        for p, q in zip(z[::2], z[1::2]):
            if q - p < .002: continue
            c, t = ((m, (y0 + y1) / 2, (p + q) / 2), (b - a, y1 - y0, q - p)) if largo_x else (((x0 + x1) / 2, m, (p + q) / 2), (x1 - x0, b - a, q - p))
            caja('Pared', c, t, mat, 0, 2.2)


# --- El cuarto
caja('Piso', (0, LARGO / 2, -.06), (ANCHO + .6, LARGO + .6, .12), 'piso', 0, 1.6); caja('Cielorraso', (0, LARGO / 2, ALTO + .06), (ANCHO + .6, LARGO + .6, .12), 'cielo', 0, 2.2)
VZ = (2.12, 2.92); VA = 1.0; hv = [(y - VA / 2, y + VA / 2, *VZ) for y in VENTANAS]
for s in (-1, 1):
    x = s * ANCHO / 2; a, b = sorted((x, x + s * .28)); pared(a, b, -.28, LARGO + .28, 1.45, ALTO, 'pared', hv); pared(min(a, x - s * .006), max(b, x - s * .006), -.28, LARGO + .28, 0, 1.45, 'zocalo')
    caja('Guarda', (x - s * .008, LARGO / 2, 1.45), (.02, LARGO, .03), 'pintura_madera', .004)
    for y in VENTANAS:
        for i in range(4): caja('Hierro', (x + s * .12, y - VA / 2 + VA * i / 3, sum(VZ) / 2), (.035, .028, VZ[1] - VZ[0]), 'pintura_madera', .003)
        for i in range(3): caja('Hierro', (x + s * .12, y, VZ[0] + (VZ[1] - VZ[0]) * i / 2), (.035, VA, .028), 'pintura_madera', .003)
        caja('Alfeizar', (x - s * .02, y, VZ[0] - .02), (.34, VA + .12, .04), 'cemento', .006)
PB = [(PUERTA[0], PUERTA[1], 0, 2.15)]
for y0, y1, cara, h in ((-.28, 0, 0, []), (LARGO, LARGO + .28, LARGO, PB)):
    e = .006 if cara == 0 else -.006
    pared(-ANCHO / 2, ANCHO / 2, y0, y1, 1.45, ALTO, 'pared', h); pared(-ANCHO / 2, ANCHO / 2, min(y0, cara + e), max(y1, cara + e), 0, 1.45, 'zocalo', h)
for x in (-1, 1): caja('Marco', (x * .54, LARGO - .01, 1.09), (.08, .32, 2.2), 'pintura_madera', .006); caja('Marco', (x * .54, .01, 1.09), (.08, .06, 2.2), 'pintura_madera', .006)
for y in (LARGO - .01, .01): caja('Marco', (0, y, 2.19), (1.16, .32 if y > 1 else .06, .09), 'pintura_madera', .006)
# Puerta de entrada, cerrada, de dos hojas
for s in (-1, 1):
    caja('Hoja', (s * .25, .02, 1.07), (.485, .045, 2.13), 'pintura_madera', .004)
    for z, h in ((.5, .7), (1.5, .95)): caja('Panel', (s * .25, .045, z), (.33, .012, h), 'pintura_madera', .005)
torno('Pomo', [(0, 0), (.02, 0), (.012, .02), (.024, .04), (.02, .06), (0, .065)], (.06, .04, 1.05), 'bronce', 24).rotation_euler.x = -math.pi / 2
# El baño, detrás de la puerta del fondo: solo se ve una pared de azulejo iluminada
Y = LARGO + .28; caja('PisoBano', (0, Y + 1.0, -.06), (3.2, 2.4, .12), 'cemento', 0, 1.6); caja('CieloBano', (0, Y + 1.0, 2.7), (3.2, 2.4, .1), 'cielo', 0, 2.2)
caja('ParedBano', (0, Y + 2.05, 1.35), (3.2, .1, 2.7), 'loza', 0); caja('ParedBano', (-1.55, Y + 1, 1.35), (.1, 2.2, 2.7), 'loza', 0); caja('ParedBano', (1.55, Y + 1, 1.35), (.1, 2.2, 2.7), 'loza', 0)
caja('Pileton', (0, Y + 1.75, .82), (1.9, .5, .16), 'cemento', .02, 1.6); [caja('PiletonPie', (x, Y + 1.8, .37), (.12, .4, .74), 'cemento', .01, 1.6) for x in (-.75, .75)]
for x in (-.6, 0, .6): tubo('Canilla', [(x, Y + 2.0, 1.25), (x, Y + 1.88, 1.27), (x, Y + 1.82, 1.20)], .012, 'bronce', 10)
# Vigas y lámparas de chapa; de noche queda prendida solo la del fondo
for y in (4.4, 8.0, 11.6): caja('Viga', (0, y, ALTO - .11), (ANCHO, .2, .22), 'cielo', .01, 2.2)
for i, y in enumerate((2.6, 6.2, 9.8, 13.4)):
    tubo('Cable', [(0, y, ALTO), (0, y, 2.86)], .006, 'negro', suavizar=0); torno('Pantalla', [(.03, .16), (.06, .14), (.20, .0), (.195, .0), (.055, .13), (.03, .15)], (0, y, 2.74), 'hierro', 36); torno('Lamparita', [(0, 0), (.03, .02), (.034, .045), (.016, .09), (0, .09)], (0, y, 2.74), 'luz' if i == 3 else 'loza', 24)


def cucheta(s, y):
    """Dos camas de caño, una arriba de la otra. s: de qué lado del pasillo (1 o -1)."""
    X = lambda t: s * (X_CAMA + t * (LC / 2 + .02))      # t = 1 en la cabecera, -1 en los pies
    for t in (-1, 1):
        for k in (-1, 1):
            tubo('Cano', [(X(t), y + k * AC / 2, 0), (X(t), y + k * AC / 2, 2.0)], .021, 'hierro', 12, suavizar=0); torno('Regaton', [(0, 0), (.027, 0), (.027, .03), (.022, .035)], (X(t), y + k * AC / 2, 0), 'negro', 14); torno('Tapa', [(.022, 0), (.019, .012), (0, .016)], (X(t), y + k * AC / 2, 2.0), 'hierro', 14)
        for z in (ABAJO - .13, ABAJO + .34, ARRIBA - .13, 1.96): tubo('Cano', [(X(t), y - AC / 2, z), (X(t), y + AC / 2, z)], .015, 'hierro', 10, suavizar=0)
        for k in (-.22, 0, .22): tubo('Barrote', [(X(t), y + k, ARRIBA - .13), (X(t), y + k, 1.96)], .008, 'hierro', 8, suavizar=0); tubo('Barrote', [(X(t), y + k, ABAJO - .13), (X(t), y + k, ABAJO + .34)], .008, 'hierro', 8, suavizar=0)
    for z in (ABAJO - .13, ARRIBA - .13):
        for k in (-1, 1): caja('Larguero', (s * X_CAMA, y + k * (AC / 2 - .006), z), (LC, .012, .045), 'hierro', .002)
        # El elástico: flejes a lo largo y resortes a lo ancho
        for j in range(8): caja('Fleje', (s * X_CAMA, y - .35 + .10 * j, z + .012), (LC - .04, .018, .002), 'alambre', 0)
        for j in range(17): caja('Fleje', (s * X_CAMA - LC / 2 + .10 + .109 * j, y, z + .009), (.018, AC - .04, .002), 'alambre', 0)
        o = caja('Colchon', (s * X_CAMA, y, z + .072), (LC - .06, AC - .04, .115), 'colchon', .035, .30, seg=3)


def ropero(s, y):
    """Ropero de chapa de dos puertas, uno por conscripto."""
    x = s * (ANCHO / 2 - .27); caja('Ropero', (x, y, .93), (.46, .66, 1.72), 'ropero', .006); caja('Patas', (x, y, .04), (.40, .60, .08), 'negro', 0); f = x - s * .233
    for k in (-1, 1):
        caja('PuertaRopero', (f, y + k * .163, .93), (.012, .312, 1.64), 'ropero', .004)
        for j in range(4): caja('Rejilla', (f - s * .007, y + k * .163, 1.52 + .035 * j), (.006, .17, .008), 'negro', 0)
        caja('Manija', (f - s * .014, y + k * .05, 1.0), (.02, .014, .10), 'alambre', .003); caja('Candado', (f - s * .02, y + k * .05, .90), (.014, .034, .04), 'bronce', .004)


def toalla(s, y, z, fase):
    """Toalla colgada del caño de los pies, a caballo."""
    x = s * (X_CAMA - LC / 2 - .02); lado = random.choice((-.17, .15)); cae = (random.uniform(.24, .34), random.uniform(.26, .38))
    def f(u, v):
        d = u * (cae[0] + cae[1]) - cae[0]; w = (v - .5) * .34; r = .021; onda = .010 * math.sin(v * 9 + fase) * min(1, abs(d) * 6)
        px = x + (math.copysign(r, d) if abs(d) > .03 else r * d / .03) + onda; pz = z + r - max(0, abs(d) - .02) + .004 * noise.noise(Vector((v * 5, u * 5, fase)))
        return (px, y + lado + w, pz), (d, w)
    tela('Toalla', 26, 14, f, 'toalla', .14, .006)


for s in (-1, 1):
    for i, y in enumerate(CAMAS):
        cucheta(s, y)
        if i < len(CAMAS) - 1: ropero(s, y + .9)
        for z in (1.96, ABAJO + .34):
            if random.random() < .55: toalla(s, y, z, random.uniform(0, 6))
juntar((), lambda o: 'Camas' if o.name.startswith(('Cano', 'Regaton', 'Tapa', 'Barrote', 'Larguero', 'Fleje', 'Colchon', 'Toalla')) else 'Roperos' if o.name.startswith(('Ropero', 'Patas', 'PuertaRopero', 'Rejilla', 'Manija', 'Candado')) else 'Cuadra')
exportar(SALIDA)
