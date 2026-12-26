"""Lo que se entrega el 14 de junio: la pila de fusiles y cascos, un fusil y un casco sueltos, y la bandera y las camillas del puesto de sanidad.
Uso: python generar_entrega.py <carpeta de texturas> <entrega.glb>
Sin texturas. Cada pieza es una malla aparte, centrada en el origen."""
import sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix
from modelado import material, objeto, caja, torno, tubo, exportar

random.seed(14)
for args in (dict(nombre='madera', color=(.11, .045, .018), rug=.55), dict(nombre='hierro', color=(.022, .023, .025), rug=.42, metal=.5), dict(nombre='casco', color=(.035, .045, .022), rug=.75), dict(nombre='lona', color=(.05, .06, .03), rug=1.), dict(nombre='sabana', color=(.62, .61, .58), rug=.95), dict(nombre='rojo', color=(.42, .02, .02), rug=.9), dict(nombre='palo', color=(.20, .15, .10), rug=.9)):
    material(**args)


def fusil():
    """Un FAL de poco peso, acostado sobre Y, con la boca hacia +Y."""
    P = [caja('p', (0, -.36, -.03), (.036, .30, .105), 'madera', .012, seg=3), caja('p', (0, -.52, -.045), (.034, .03, .13), 'hierro', .004), caja('p', (0, -.09, 0), (.040, .30, .062), 'hierro', .006), caja('p', (0, .19, .004), (.044, .27, .05), 'madera', .012, seg=3),
         caja('p', (0, -.02, -.10), (.024, .075, .15), 'hierro', .004, rot=None), caja('p', (0, -.18, -.085), (.030, .045, .11), 'madera', .01), tubo('p', [(0, .30, .006), (0, .60, .006)], .009, 'hierro', 8, suavizar=0), tubo('p', [(0, .32, .032), (0, .43, .032)], .007, 'hierro', 6, suavizar=0), caja('p', (0, .50, .032), (.008, .015, .04), 'hierro', .002)]
    return unir(P)


def casco():
    perfil = [(0, .155), (.05, .151), (.09, .132), (.118, .10), (.132, .055), (.138, .0), (.142, -.012), (.134, -.01), (.126, .05), (.10, .108), (.05, .142), (0, .146)]
    return torno('p', perfil, (0, 0, 0), 'casco', 20)


def unir(piezas, nombre='p'):
    bpy.ops.object.select_all(action='DESELECT')
    for o in piezas: o.select_set(True)
    bpy.context.view_layer.objects.active = piezas[0]; bpy.ops.object.transform_apply(); bpy.ops.object.join(); piezas[0].name = nombre; return piezas[0]


pila = []
for k in range(34):      # abajo, muchos y acostados; arriba, menos y cruzados
    capa = 0 if k < 16 else 1 if k < 27 else 2; r = (1.25, .85, .45)[capa] * math.sqrt(random.random()); a = random.uniform(0, 6.283); f = fusil()
    f.matrix_world = Matrix.Translation((math.cos(a) * r, math.sin(a) * r * .8, .05 + capa * .11 + random.uniform(0, .04))) @ Matrix.Rotation(random.uniform(0, 6.283), 4, 'Z') @ Matrix.Rotation(random.uniform(-.10, .16), 4, 'X') @ Matrix.Rotation(math.pi / 2 * random.choice((-1, 1)) + random.uniform(-.2, .2), 4, 'Y'); pila.append(f)
for k in range(26):
    a = random.uniform(0, 6.283); r = random.uniform(1.0, 2.1); c = casco(); c.matrix_world = Matrix.Translation((1.2 + math.cos(a) * r * .55, 1.5 + math.sin(a) * r * .5, .02 + (.13 if k % 4 == 0 else 0))) @ Matrix.Rotation(random.uniform(0, 6.283), 4, 'Z') @ Matrix.Rotation(random.choice((0., 0., math.pi)) + random.uniform(-.3, .3), 4, 'X')
    if abs(c.matrix_world.to_euler().x) > 2: c.location.z += .15
    pila.append(c)
unir(pila, 'Pila'); f = fusil(); f.name = 'Fusil'; c = casco(); c.name = 'Casco'


def camilla(x):
    P = [tubo('p', [(x + s * .27, -1.1, .18), (x + s * .27, 1.1, .18)], .018, 'palo', 8, suavizar=0) for s in (-1, 1)] + [caja('p', (x, 0, .165), (.54, 1.75, .012), 'lona', .003)] + [caja('p', (x + s * .27, y, .08), (.03, .03, .16), 'hierro', .003) for s in (-1, 1) for y in (-.75, .75)]
    return P
unir(camilla(0) + camilla(.95) + [caja('p', (.95, .1, .20), (.50, 1.5, .06), 'sabana', .025, seg=3)], 'Camillas')

# Una sábana con la cruz pintada, colgada de un palo
def pliega(x, z): return .035 * math.sin(x * 9 + z * 2) * (1 - z / 1.3)
bm = bmesh.new(); V = [[bm.verts.new((-.75 + 1.5 * i / 30, pliega(-.75 + 1.5 * i / 30, 1.3 * j / 24), 1.3 * j / 24)) for i in range(31)] for j in range(25)]
mats = []
for j in range(24):
    for i in range(30):
        x, z = -.75 + 1.5 * (i + .5) / 30, 1.3 * (j + .5) / 24 - .65; q = bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i])); mats.append(int((abs(x) < .13 and abs(z) < .42) or (abs(z) < .13 and abs(x) < .42)))
tela = objeto('p', bm, 'sabana', True); tela.data.materials.append(bpy.data.materials['rojo'])
for q, m in zip(tela.data.polygons, mats): q.material_index = m
g = tela.modifiers.new('grosor', 'SOLIDIFY'); g.thickness = .004; bpy.context.view_layer.objects.active = tela; bpy.ops.object.modifier_apply(modifier='grosor')
unir([tela, tubo('p', [(-.85, 0, 1.31), (.85, 0, 1.31)], .016, 'palo', 8, suavizar=0)], 'Bandera')
exportar(sys.argv[-1])
