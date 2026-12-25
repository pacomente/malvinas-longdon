"""Modela el campo de tiro para probar al soldado: terreno con espaldón, plataforma, galpón, bolsas de arena, postes y blancos. Es un lugar inventado.
Uso: python generar_campo.py <carpeta de texturas> <campo.glb>. Al lado deja blanco_chapa.glb y blanco_papel.glb.
Y = hacia los blancos, Z = arriba. Se tira desde Y = 0. Lo que termina en -col choca."""
import sys, math, random
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from modelado import MATS, material, objeto, caja, torno, tubo, juntar, exportar

SALIDA = Path(sys.argv[-1]); random.seed(82)
for args in (dict(nombre='suelo', color=(.1, .12, .05), rug=1.), dict(nombre='cemento', tex='concrete_pavement_02_diff', normal='concrete_pavement_02_nor', trug='concrete_pavement_02_rough'),
             dict(nombre='chapa_techo', tex='worn_corrugated_iron_diff', normal='worn_corrugated_iron_nor', trug='worn_corrugated_iron_rough'), dict(nombre='tabla', tex='weathered_planks_diff', normal='weathered_planks_nor', trug='weathered_planks_rough'),
             dict(nombre='arpillera', color=(.23, .185, .115), rug=1., normal='lona_normal', fuerza=1.6), dict(nombre='lona', color=(.075, .08, .045), rug=.95, normal='lona_normal'), dict(nombre='hierro', color=(.05, .05, .045), rug=.6, metal=.6),
             dict(nombre='blanco_pintado', color=(.60, .59, .55), rug=.55, normal='camisa_normal', fuerza=.3), dict(nombre='rojo', color=(.33, .045, .03), rug=.6), dict(nombre='verde_caja', color=(.055, .065, .032), rug=.6), dict(nombre='papel', tex='blanco_papel', rug=.9), dict(nombre='monte', color=(.030, .042, .022), rug=1.)):
    if args.get('tex') == 'blanco_papel': args['color'] = (.5, .5, .5)
    material(**args)

suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))


def altura(x, y):
    """Casi plano donde se camina; se levanta en el espaldón del fondo y en los costados."""
    n = noise.noise(Vector((x * .05, y * .05, 3))) * .35 + noise.noise(Vector((x * .19, y * .19, 7))) * .07
    llano = suave((max(abs(x), abs(y + 2) * .8) - 7) / 10); b = suave((y - 106) / 9) * 6.2 * (1 + .12 * noise.noise(Vector((x * .13, 1, 5)))); l = suave((abs(x) - 24 - 2 * noise.noise(Vector((y * .06, 2, 1)))) / 8) * 2.6; atras = suave((-y - 16) / 9) * 2.0
    return n * llano + max(b, l, atras) + .5 * noise.noise(Vector((x * .3, y * .3, 1))) * min(1, max(b, l, atras)) * .5


bm = bmesh.new(); nx, ny = 76, 150; V = []
for j in range(ny + 1):
    V.append([bm.verts.new((x, y, altura(x, y))) for x, y in (((i / nx - .5) * 96, -32 + 165 * j / ny) for i in range(nx + 1))])
for j in range(ny):
    for i in range(nx): bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]))
objeto('Suelo-col', bm, 'suelo', True, 1., None, 180)
# Monte de árboles, muy lejos
bm = bmesh.new(); f = []
for i in range(241):
    a = 2 * math.pi * i / 240; r = 250; h = 9 + 5 * noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, 0))) + 3.5 * abs(noise.noise(Vector((math.cos(a) * 60, math.sin(a) * 60, 4)))); f.append((bm.verts.new((math.cos(a) * r, 50 + math.sin(a) * r, -4)), bm.verts.new((math.cos(a) * r, 50 + math.sin(a) * r, h))))
for p, q in zip(f, f[1:]): bm.faces.new((p[0], p[1], q[1], q[0]))
objeto('Monte', bm, 'monte', True, 6.)

caja('Losa', (0, -1.6, .02), (9.0, 4.4, .16), 'cemento', .02, 1.8)


def bolsa(x, y, z, giro):
    o = caja('Bolsa', (x, y, z), (.52, .30, .17), 'arpillera', .075, .35, seg=5); o.rotation_euler.z = giro + random.uniform(-.07, .07); o.rotation_euler.x = random.uniform(-.05, .05); o.scale = (random.uniform(.94, 1.04),) * 3


# Parapeto de bolsas: alto para tirar rodilla en tierra a la derecha, bajo para cuerpo a tierra a la izquierda
for x0, filas in ((2.6, 5), (-3.6, 1)):
    for k in range(filas):
        for i in range(4 - k % 2): bolsa(x0 - .75 + i * .5 + (k % 2) * .25, .95, .15 + k * .155, 0)
# Galpón abierto detrás de la línea
for x in (-4.2, 0, 4.2):
    for y, h in ((-3.7, 2.55), (-6.6, 2.15)): caja('Poste', (x, y, h / 2), (.13, .13, h), 'tabla', .01, .8)
caja('Fondo', (0, -6.68, 1.05), (8.6, .05, 2.1), 'tabla', .004, 1.6); t = caja('Techo', (0, -5.15, 2.42), (9.4, 3.9, .035), 'chapa_techo', 0, 1.8); t.rotation_euler.x = .133
for y, z in ((-3.7, 2.56), (-6.6, 2.17)): caja('Viga', (0, y, z), (8.8, .09, .14), 'tabla', .008, .8)
caja('Contrapiso', (0, -5.1, .0), (8.8, 3.6, .12), 'cemento', .02, 1.8)
# Mesa con cajones de munición
caja('Mesa', (-2.2, -5.9, .80), (2.0, .72, .05), 'tabla', .006, .9)
for x in (-3.05, -1.35):
    for y in (-6.15, -5.65): caja('PataMesa', (x, y, .40), (.07, .07, .78), 'tabla', .006, .5)
for x, y, z, g in ((-2.75, -5.95, .93, .1), (-2.2, -5.85, .93, -.15), (1.6, -6.15, .17, .05), (1.62, -6.12, .39, -.1), (2.35, -6.1, .17, .2)):
    m = (.36, .19, .20) if z > .5 else (.62, .34, .21); o = caja('Cajon', (x, y, z), m, 'verde_caja', .008, .4); o.rotation_euler.z = g
    for s in (-1, 1): p = caja('Herraje', (x + math.cos(g) * s * m[0] * .28 + math.sin(g) * m[1] * .505, y + math.sin(g) * s * m[0] * .28 - math.cos(g) * m[1] * .505 * -1, z + m[2] * .2), (.03, .012, .05), 'hierro', .002); p.rotation_euler.z = g
caja('Lona', (3.4, -5.95, .30), (.9, .62, .42), 'lona', .09, .5, seg=4)
# Mojones con la distancia y soga de los costados
for y in (10, 25, 50, 100):
    for s in (-1, 1): caja('Mojon', (s * 9, y, .55 + altura(s * 9, y)), (.09, .09, 1.1), 'blanco_pintado', .008); caja('Placa', (s * 9, y - .06, .98 + altura(s * 9, y)), (.62, .03, .40), 'blanco_pintado', .006)
for s in (-1, 1):
    for y in range(4, 101, 8): caja('Estaca', (s * 11, y, .4 + altura(s * 11, y)), (.055, .055, .9), 'tabla', .005, .5)
    for y in range(4, 93, 8): tubo('Soga', [(s * 11, y, .78 + altura(s * 11, y)), (s * 11, y + 4, .66 + altura(s * 11, y + 4)), (s * 11, y + 8, .78 + altura(s * 11, y + 8))], .009, 'arpillera', 6)
# Bandera roja: se está tirando
tubo('Asta', [(-7.4, -2, 0), (-7.4, -2, 4.2)], .022, 'blanco_pintado', 10, suavizar=0)

MADERA = ('Poste', 'Fondo', 'Viga', 'Mesa', 'PataMesa', 'Cajon', 'Herraje', 'Mojon', 'Placa', 'Estaca')
base = lambda o: o.name.split('.')[0]
juntar(('Suelo-col', 'Monte'), lambda o: 'Cemento-col' if base(o) in ('Losa', 'Contrapiso') else 'Madera-col' if base(o) in MADERA else 'Techo-col' if base(o) == 'Techo' else 'Bolsas-col' if base(o) in ('Bolsa', 'Lona') else 'Resto')
exportar(str(SALIDA))


# --- Blancos. El origen queda en el pie, donde la chapa gira al caer
def limpiar():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)


limpiar(); bm = bmesh.new()
C = [(-.23, .35), (-.25, .95), (-.21, 1.08), (-.10, 1.15), (-.085, 1.20), (-.115, 1.30), (-.10, 1.41), (-.04, 1.47), (.04, 1.47), (.10, 1.41), (.115, 1.30), (.085, 1.20), (.10, 1.15), (.21, 1.08), (.25, .95), (.23, .35)]
f = bm.faces.new([bm.verts.new((x, 0, z)) for x, z in C]); r = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, .014, 0), verts=[v for v in r['geom'] if isinstance(v, bmesh.types.BMVert)]); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
objeto('Chapa', bm, 'blanco_pintado', False, .4)
bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, segments=36, radius=.105); bmesh.ops.rotate(bm, matrix=Matrix.Rotation(math.pi / 2, 3, 'X'), verts=bm.verts); bmesh.ops.translate(bm, vec=(0, -.003, .86), verts=bm.verts); objeto('Centro', bm, 'rojo')
for x in (-.16, .16): caja('Pie', (x, .022, .24), (.045, .02, .50), 'hierro', .003)
juntar((), lambda o: 'Blanco'); exportar(str(SALIDA.with_name('blanco_chapa.glb')))

limpiar()
for x in (-.36, .36): caja('Liston', (x, .02, .82), (.05, .04, 1.64), 'tabla', .004, .5)
for z in (.52, 1.60): caja('Travesano', (0, .045, z), (.80, .03, .06), 'tabla', .004, .5)
bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); f = bm.faces.new([bm.verts.new(p) for p in ((-.34, -.004, .56), (.34, -.004, .56), (.34, -.004, 1.56), (-.34, -.004, 1.56))])
for l, t in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[capa].uv = t
objeto('Papel', bm, 'papel'); caja('Tablero', (0, .008, 1.06), (.69, .018, 1.01), 'tabla', .002, .5)
juntar((), lambda o: 'Blanco'); exportar(str(SALIDA.with_name('blanco_papel.glb')))
