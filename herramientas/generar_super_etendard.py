"""Modela el Super Étendard de la Aviación Naval, con su misil Exocet (pieza aparte) y las dos matrículas del 4 de mayo de 1982.
Uso: python generar_super_etendard.py <carpeta de texturas> <super_etendard.glb>
X = adelante; Z = arriba; el origen está en el medio del fuselaje. Medidas de la Armada: 14,31 m de largo y 9,60 m de envergadura."""
import sys, math
import bpy, bmesh
from mathutils import Vector, Matrix
from modelado import material, objeto, juntar, exportar, caja, tubo

for args in (dict(nombre='SE_Gris', color=(.075, .100, .128), rug=.5), dict(nombre='SE_Panza', color=(.50, .54, .55), rug=.5), dict(nombre='SE_Vidrio', color=(.02, .03, .035), rug=.05),
             dict(nombre='SE_Negro', color=(.012, .012, .013), rug=.6), dict(nombre='SE_Metal', color=(.16, .15, .14), rug=.4, metal=.85), dict(nombre='SE_Celeste', color=(.16, .42, .72), rug=.55),
             dict(nombre='SE_Blanco', color=(.75, .77, .77), rug=.55), dict(nombre='SE_Misil', color=(.62, .64, .63), rug=.4), dict(nombre='SE_Casco', color=(.70, .70, .68), rug=.35), dict(nombre='SE_Traje', color=(.10, .11, .07), rug=.9),
             dict(nombre='SE_Naranja', color=(.52, .17, .03), rug=.8), dict(nombre='SE_Visera', color=(.012, .014, .016), rug=.06), dict(nombre='SE_Rojo', color=(.55, .03, .02), rug=.5), dict(nombre='SE_Quemado', color=(.20, .17, .14), rug=.38, metal=.8),
             dict(nombre='SE_Luz_Roja', color=(1, .08, .04), rug=.2), dict(nombre='SE_Luz_Verde', color=(.05, 1, .30), rug=.2)):
    material(**args)


def curva(tabla, x):
    """Interpola suave entre filas (x, a, b, c...), que van de adelante para atrás."""
    if x >= tabla[0][0]: return tabla[0][1:]
    for i in range(len(tabla) - 1):
        p, q = tabla[i], tabla[i + 1]
        if x >= q[0]:
            t = (p[0] - x) / (p[0] - q[0]); o, r = tabla[max(i - 1, 0)], tabla[min(i + 2, len(tabla) - 1)]
            s = []
            for k in range(1, len(p)):
                m0 = (q[k] - o[k]) / max(o[0] - q[0], 1e-6) * (p[0] - q[0]); m1 = (r[k] - p[k]) / max(p[0] - r[0], 1e-6) * (p[0] - q[0])
                s.append((2*t**3 - 3*t*t + 1) * p[k] + (t**3 - 2*t*t + t) * m0 + (-2*t**3 + 3*t*t) * q[k] + (t**3 - t*t) * m1)
            return s
    return tabla[-1][1:]


def lofteado(nombre, tabla, mats, n=40, pasos=70, cual=None, cierra=True, corre=Vector()):
    """tabla: x, medio ancho, arriba, abajo, exponente de la sección (2 = elipse)."""
    bm = bmesh.new(); V = []
    x0, x1 = tabla[0][0], tabla[-1][0]
    for i in range(pasos + 1):
        x = x0 + (x1 - x0) * i / pasos; a, s, b, e = curva(tabla, x)
        m, h = (s + b) / 2, max((s - b) / 2, .004); a = max(a, .004); V.append([])
        for k in range(n):
            t = 2 * math.pi * (k + .5) / n; c, d = math.cos(t), math.sin(t); p = 2 / e
            V[-1].append(bm.verts.new(Vector((x, math.copysign(abs(c) ** p, c) * a, m + math.copysign(abs(d) ** p, d) * h)) + corre))
    for f, g in zip(V, V[1:]):
        for k in range(n): bm.faces.new((f[k], f[(k + 1) % n], g[(k + 1) % n], g[k]))
    if cierra: bm.faces.new(V[0]); bm.faces.new(V[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if cual:
        for f in bm.faces: f.material_index = cual(f)
    return objeto(nombre, bm, mats, True, angulo=42)


def ala(nombre, raiz, punta, mats, parada=False, espejo=True, tramos=10):
    """raiz y punta: (al costado, x de adelante, x de atrás, z, grueso). Perfil fino y redondeado adelante."""
    perfil = [(0, 0), (.012, .30), (.05, .60), (.15, .90), (.35, 1.0), (.6, .72), (.82, .34), (1, .03)]
    for lado in ((1, -1) if espejo else (1,)):
        bm = bmesh.new(); V = []
        for i in range(tramos + 1):
            t = i / tramos; r = [p + (q - p) * t for p, q in zip(raiz, punta)]; V.append([])
            for u, g in perfil + [(u, -g) for u, g in perfil[-1:0:-1]]:
                x = r[1] + (r[2] - r[1]) * u; g *= r[4]
                V[-1].append(bm.verts.new((x, g, r[0]) if parada else (x, r[0] * lado, r[3] + g)))
        n = len(V[0])
        for f, g in zip(V, V[1:]):
            for k in range(n): bm.faces.new((f[k], f[(k + 1) % n], g[(k + 1) % n], g[k]))
        bm.faces.new(V[0]); bm.faces.new(V[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        objeto(nombre, bm, mats, True, angulo=45)


PIEL = ['SE_Gris']
abajo = None  # El color de arriba y el de abajo los separa shaders/pintura_avion.gdshader
# Fuselaje: trompa apuntada y caída, panza llena, y se afina hasta la tobera
FUSELAJE = [(7.15, .01, -.20, -.22, 2), (6.85, .10, -.09, -.31, 2), (6.2, .27, .07, -.47, 2), (5.3, .42, .24, -.62, 2.1), (4.3, .52, .42, -.72, 2.2), (3.2, .58, .62, -.80, 2.3), (2.0, .64, .80, -.86, 2.4), (.4, .70, .86, -.90, 2.4), (-1.6, .70, .82, -.88, 2.3), (-3.4, .64, .74, -.74, 2.2), (-5.0, .56, .62, -.56, 2.1), (-6.35, .45, .48, -.42, 2)]
lofteado('Fuselaje', FUSELAJE, PIEL)
TOMA = [(2.75, .27, .40, -.52, 2.8), (2.2, .32, .46, -.60, 2.8), (1.0, .38, .52, -.70, 2.8), (-.8, .36, .48, -.70, 2.6), (-2.8, .26, .32, -.52, 2.3), (-4.6, .10, .10, -.26, 2)]
# Tomas de aire a los costados, y el lomo que las sigue
for s in (1, -1):
    lofteado('Toma', TOMA, PIEL, n=28, pasos=36, cual=abajo, corre=Vector((0, s * .62, 0)))
    lofteado('BocaToma', [(2.765, .215, .34, -.46, 2.8), (2.76, .215, .34, -.46, 2.8)], 'SE_Negro', n=28, pasos=1, corre=Vector((0, s * .64, 0)))
    # El labio de la toma, y la rendija que la separa del fuselaje
    lofteado('LabioToma', [(2.80, .272, .402, -.522, 2.8), (2.74, .292, .424, -.546, 2.8)], 'SE_Panza', n=28, pasos=1, cierra=False, corre=Vector((0, s * .62, 0)))
    caja('Rendija', (2.35, s * .50, -.06), (.9, .05, .78), 'SE_Negro', .01)
# Tobera: el anillo de chapa recocida, los gajos y lo negro de adentro
lofteado('ColaQuemada', [(-5.98, .485, .525, -.462, 2), (-6.36, .456, .487, -.427, 2)], 'SE_Quemado', n=40, pasos=4, cierra=False)
for k in range(18):
    t0, t1 = 2 * math.pi * (k + .06) / 18, 2 * math.pi * (k + .94) / 18; bm = bmesh.new(); F = []
    for x, r, g in ((-6.30, .435, .012), (-6.55, .415, .014), (-6.80, .372, .012)):
        F.append([bm.verts.new((x, math.cos(t) * q, .035 + math.sin(t) * q)) for q in (r, r - g) for t in (t0, (t0 + t1) / 2, t1)])
    for f, g in zip(F, F[1:]):
        for o in (0, 3):
            for i in (0, 1): bm.faces.new((f[o + i], f[o + i + 1], g[o + i + 1], g[o + i]))
        for i in (0, 2): bm.faces.new((f[i], f[i + 3], g[i + 3], g[i]))
    bm.faces.new((F[-1][0], F[-1][1], F[-1][4], F[-1][3])); bm.faces.new((F[-1][1], F[-1][2], F[-1][5], F[-1][4])); objeto('Gajo', bm, 'SE_Metal', True, angulo=30)
lofteado('Forro', [(-6.20, .415, .45, -.38, 2), (-6.55, .395, .43, -.36, 2), (-6.77, .352, .387, -.317, 2)], 'SE_Negro', n=36, pasos=6, cierra=False)
lofteado('Fuego', [(-6.20, .40, .44, -.37, 2), (-6.42, .37, .41, -.34, 2)], 'SE_Negro', n=32, pasos=1)
ala('Ala', (.62, 1.75, -2.55, -.18, .125), (4.80, -2.35, -3.55, -.42, .035), PIEL)
ala('Timon', (.05, -4.95, -6.75, 1.42, .055), (1.72, -6.20, -7.05, 1.40, .022), PIEL)
ala('Deriva', (.55, -2.30, -6.45, 0, .10), (2.86, -5.35, -7.10, 0, .035), ['SE_Gris'], parada=True, espejo=False)
ala('Aleta', (-.70, -4.3, -5.7, 0, .03), (-1.02, -4.9, -5.7, 0, .015), ['SE_Panza'], parada=True, espejo=False)
# Cabina: el vidrio, los marcos y el piloto
lofteado('Cabina', [(4.95, .02, .33, .22, 2), (4.55, .24, .62, .2, 2), (4.1, .34, .92, .2, 2), (3.55, .38, 1.06, .2, 2), (2.9, .36, 1.02, .2, 2), (2.3, .25, .88, .2, 2), (1.95, .06, .80, .2, 2)], 'SE_Vidrio', n=32, pasos=40)
for x, a, h in ((4.18, .335, .89), (2.42, .275, .915)):
    lofteado('Marco', [(x + .035, a + .012, h + .012, .2, 2), (x - .035, a + .02, h + .02, .2, 2)], 'SE_Gris', n=32, pasos=1, cierra=False)
lofteado('Lomo', [(2.35, .20, .90, .5, 2), (1.6, .26, .96, .5, 2), (.2, .24, .95, .5, 2), (-1.6, .16, .90, .5, 2), (-3.0, .08, .80, .5, 2)], 'SE_Gris', n=24, pasos=20)
# Soportes, y el tanque del ala izquierda que equilibra al misil
for y in (2.15, -2.15):
    lofteado('Soporte', [(-.1, .02, 0, -.32, 3), (-.5, .06, 0, -.36, 3), (-1.7, .06, 0, -.36, 3), (-2.1, .02, 0, -.32, 3)], 'SE_Panza', n=16, pasos=8, corre=Vector((0, y, -.24)))
lofteado('Tanque', [(1.9, .01, .01, -.01, 2), (1.4, .17, .17, -.17, 2), (.5, .28, .28, -.28, 2), (-1.4, .29, .29, -.29, 2), (-2.6, .17, .17, -.17, 2), (-3.4, .02, .02, -.02, 2)], 'SE_Panza', n=28, pasos=30, corre=Vector((0, 2.15, -.86)))


def piel(x, z):
    """A cuánto del medio queda la chapa a esa altura."""
    lejos = 0.
    for tabla, corre in ((FUSELAJE, 0.), (TOMA, .62)):
        if tabla is TOMA and not -4.6 <= x <= 2.75: continue
        a, s, b, e = curva(tabla, x); m, h = (s + b) / 2, (s - b) / 2; u = abs(z - m) / h
        if u < 1: lejos = max(lejos, corre + a * (1 - u ** e) ** (1 / e))
    return lejos


def letras(nombre, texto, alto, donde, giro, mat):
    c = bpy.data.curves.new(nombre, 'FONT'); c.body = texto; c.size = alto; c.align_x = 'CENTER'; c.align_y = 'CENTER'
    o = bpy.data.objects.new(nombre, c); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.transform(bm, matrix=Matrix.Translation(donde) @ giro.to_4x4(), verts=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.subdivide_edges(bm, edges=[a for a in bm.edges if a.calc_length() > .08], cuts=2)
    for v in bm.verts: v.co.y = math.copysign(max(piel(v.co.x, donde.z + k * alto * .4) for k in (-1, -.5, 0, .5, 1)) + .008, donde.y)
    n = bpy.data.meshes.new(nombre); bm.to_mesh(n); n.materials.clear(); n.materials.append(bpy.data.materials[mat])
    o = bpy.data.objects.new(nombre, n); bpy.context.scene.collection.objects.link(o)
    return o


# De costado: el texto se lee parado desde afuera
babor = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))); estribor = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
for s, giro in ((1, babor), (-1, estribor)):
    for numero in ('202', '203'):
        letras('Num%s_%d' % (numero, s > 0), '3-A-' + numero, .30, Vector((4.95, s * .475, -.17)), giro @ Matrix.Rotation(0, 3, 'Z'), 'SE_Blanco')
    # La bandera en el timón
    for k, mat in enumerate(('SE_Celeste', 'SE_Blanco', 'SE_Celeste')):
        z = 2.42 - k * .17; bm = bmesh.new()
        bm.faces.new([bm.verts.new((x, s * .062, z + dz)) for x, dz in ((-6.05, 0), (-6.85, 0), (-6.85, -.17), (-6.05, -.17))]); objeto('Bandera', bm, mat)


def bola(nombre, centro, medida, mat, giro=0., u=24, v=16):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1); o = objeto(nombre, bm, mat, True, angulo=180)
    o.scale = medida; o.location = centro; o.rotation_euler.y = giro; return o


# El piloto: casco blanco con la visera baja, máscara, chaleco, arnés y los brazos a los mandos
bola('Casco', (3.44, 0, .795), (.138, .122, .135), 'SE_Casco'); bola('Visera', (3.478, 0, .806), (.112, .1185, .080), 'SE_Visera'); bola('CantoVisera', (3.472, 0, .868), (.094, .112, .020), 'SE_Negro')
bola('Mascara', (3.548, 0, .735), (.052, .050, .058), 'SE_Negro'); tubo('Manguera', [(3.585, 0, .71), (3.60, .03, .62), (3.54, .08, .50), (3.44, .13, .42)], .018, 'SE_Negro', 8)
bola('Torso', (3.39, 0, .42), (.15, .215, .25), 'SE_Traje'); bola('Chaleco', (3.455, 0, .46), (.10, .165, .155), 'SE_Naranja')
for s in (1, -1):
    bola('Hombro', (3.38, s * .19, .56), (.085, .075, .08), 'SE_Traje'); tubo('Brazo', [(3.38, s * .215, .55), (3.47, s * .25, .40), (3.68, s * .17, .36)], [.060, .054, .042], 'SE_Traje', 10); bola('Guante', (3.71, s * .155, .365), (.055, .042, .045), 'SE_Negro')
    caja('Arnes', (3.545, s * .075, .47), (.012, .036, .24), 'SE_Panza', .003)
# El asiento eyectable, con las dos manijas de arriba, y la mira
caja('Respaldo', (3.215, 0, .56), (.10, .36, .62), 'SE_Negro', .02); caja('Cabecera', (3.22, 0, .875), (.13, .25, .17), 'SE_Traje', .03); caja('RielAsiento', (3.12, 0, .62), (.06, .22, .66), 'SE_Metal', .01)
for s in (1, -1): tubo('Manija', [(3.27, s * .03, .955), (3.33, s * .05, .985), (3.33, s * .09, .955), (3.27, s * .10, .93)], .010, 'SE_Rojo', 6)
caja('Visor', (4.02, 0, .66), (.20, .10, .09), 'SE_Negro', .02); caja('Tablero', (4.12, 0, .52), (.20, .44, .20), 'SE_Negro', .06)
for y in (.305, -.305): tubo('Borde', [(4.15, y, .575), (3.5, y * 1.10, .60), (2.7, y * 1.02, .60)], .022, 'SE_Gris', 8)
# Lo que asoma: el tubo de la trompa, las antenas, las guías del ala, los refuerzos de los alerones y las luces
tubo('Pitot', [(7.10, 0, -.21), (7.62, 0, -.215)], [.016, .009], 'SE_Metal', 8, suavizar=0)
for x, z, h, l in ((.6, .92, .15, .20), (-2.1, .84, .11, .16)):
    bm = bmesh.new(); R = [[bm.verts.new((X, y * (.4 if Z > z + .1 else 1), Z)) for X, Z in ((x, z), (x - l, z), (x - l * 1.25, z + h), (x - l * .7, z + h))] for y in (-.014, .014)]
    bm.faces.new(R[0]); bm.faces.new(R[1])
    for i in range(4): bm.faces.new((R[0][i], R[0][(i + 1) % 4], R[1][(i + 1) % 4], R[1][i]))
    objeto('Antena', bm, 'SE_Gris')
caja('AntenaPanza', (.9, 0, -.95), (.30, .02, .16), 'SE_Negro', .006)
lofteado('Paracaidas', [(-5.2, .05, .80, .62, 2), (-5.8, .11, .84, .55, 2), (-7.05, .10, .76, .58, 2), (-7.30, .03, .70, .64, 2)], 'SE_Gris', n=20, pasos=14)
for s in (1, -1):
    bm = bmesh.new(); R = [[bm.verts.new((X, s * 3.55 + y, Z)) for X, Z in ((-1.06, -.30), (-2.6, -.31), (-2.5, -.20), (-1.5, -.17), (-.98, -.24))] for y in (-.010, .010)]
    bm.faces.new(R[0]); bm.faces.new(R[1])
    for i in range(5): bm.faces.new((R[0][i], R[0][(i + 1) % 5], R[1][(i + 1) % 5], R[1][i]))
    objeto('GuiaAla', bm, 'SE_Gris')
    for y in (1.25, 3.05): lofteado('Refuerzo', [(-2.0, .012, .01, -.03, 2), (-2.5, .045, .01, -.10, 2), (-3.25, .012, 0, -.03, 2)], 'SE_Panza', n=12, pasos=8, corre=Vector((0, s * y, -.24 - (y - .62) * .057)))
    caja('Canon', (2.42, s * .80, -.60), (.90, .10, .09), 'SE_Negro', .03); tubo('Cano', [(2.85, s * .80, -.60), (3.10, s * .80, -.60)], .024, 'SE_Metal', 10, suavizar=0)
    bola('Luz', (-2.72, s * 4.81, -.42), (.16, .035, .030), 'SE_Luz_Roja' if s > 0 else 'SE_Luz_Verde', u=12, v=8)
    # El triángulo rojo que avisa que el asiento es eyectable
    bm = bmesh.new(); z = .12; bm.faces.new([bm.verts.new((x, s * (piel(x, zz) + .006), zz)) for x, zz in ((3.62, z + .15), (3.52, z), (3.72, z))]); objeto('Aviso', bm, 'SE_Rojo')
    for x in (.95, -.35): caja('Gancho', (-.55 + x * .6, s * 2.15, -.60), (.10, .05, .12), 'SE_Negro', .01)
juntar(('Num',), lambda o: 'Avion')

# El Exocet AM39: 4,69 m de largo y 35 cm de diámetro
antes = set(bpy.data.objects)
lofteado('MisilCuerpo', [(2.345, .01, .01, -.01, 2), (2.1, .09, .09, -.09, 2), (1.7, .155, .155, -.155, 2), (1.3, .175, .175, -.175, 2), (0, .175, .175, -.175, 2), (-2.2, .175, .175, -.175, 2), (-2.345, .15, .15, -.15, 2)], 'SE_Misil', n=28, pasos=40)
for x in (.95, -.35): lofteado('MisilAro', [(x, .178, .178, -.178, 2), (x - .05, .178, .178, -.178, 2)], 'SE_Negro', n=28, pasos=1, cierra=False)
lofteado('MisilBoca', [(-2.35, .12, .12, -.12, 2), (-2.355, .12, .12, -.12, 2)], 'SE_Negro', n=24, pasos=1)
for k in range(4):
    g = Matrix.Rotation(math.pi / 4 + k * math.pi / 2, 4, 'X')
    for a, b, l, c in ((.35, -.95, .55, -.95), (-1.85, -2.28, .38, -2.28)):
        bm = bmesh.new(); P = [(a, 0, .16), (b, 0, .16), (c, 0, l), (a - (l - .16) * 1.5, 0, l)]
        R = [[bm.verts.new((x, y, z)) for x, _, z in P] for y in (-.012, .012)]
        bm.faces.new(R[0]); bm.faces.new(R[1])
        for i in range(4): bm.faces.new((R[0][i], R[0][(i + 1) % 4], R[1][(i + 1) % 4], R[1][i]))
        bmesh.ops.transform(bm, matrix=g, verts=bm.verts); objeto('MisilAleta', bm, 'SE_Misil')
bpy.ops.object.select_all(action='DESELECT'); lista = [o for o in bpy.data.objects if o not in antes]
for o in lista: o.select_set(True)
bpy.context.view_layer.objects.active = lista[0]; bpy.ops.object.join()
exocet = bpy.context.view_layer.objects.active; exocet.name = 'Exocet'; exocet.location = (-.55, -2.15, -.80)
exportar(sys.argv[-1])
