"""Modela el Super Étendard de la Aviación Naval, con su misil Exocet (pieza aparte) y las dos matrículas del 4 de mayo de 1982.
Uso: python generar_super_etendard.py <carpeta de texturas> <super_etendard.glb>
X = adelante; Z = arriba; el origen está en el medio del fuselaje. Medidas de la Armada: 14,31 m de largo y 9,60 m de envergadura."""
import sys, math
import bpy, bmesh
from mathutils import Vector, Matrix
from medidas_super_etendard import ALA, ALA_Z, COLA, COLA_Z, DERIVA, PUNTA_DERIVA, TIMON, borde
from modelado import material, objeto, juntar, exportar, caja, tubo

for args in (dict(nombre='SE_Gris', color=(.075, .100, .128), rug=.5), dict(nombre='SE_Panza', color=(.50, .54, .55), rug=.5), dict(nombre='SE_Vidrio', color=(.02, .03, .035), rug=.05),
             dict(nombre='SE_Negro', color=(.012, .012, .013), rug=.6), dict(nombre='SE_Metal', color=(.16, .15, .14), rug=.4, metal=.85), dict(nombre='SE_Celeste', color=(.16, .42, .72), rug=.55),
             dict(nombre='SE_Blanco', color=(.75, .77, .77), rug=.55), dict(nombre='SE_Misil', color=(.62, .64, .63), rug=.4), dict(nombre='SE_Casco', color=(.70, .70, .68), rug=.35), dict(nombre='SE_Traje', color=(.10, .11, .07), rug=.9),
             dict(nombre='SE_Naranja', color=(.52, .17, .03), rug=.8), dict(nombre='SE_Visera', color=(.012, .014, .016), rug=.06), dict(nombre='SE_Rojo', color=(.55, .03, .02), rug=.5), dict(nombre='SE_Quemado', color=(.20, .17, .14), rug=.38, metal=.8),
             dict(nombre='SE_Radomo', color=(.030, .033, .038), rug=.42), dict(nombre='SE_Sol', color=(.80, .42, .04), rug=.55), dict(nombre='SE_Luz_Roja', color=(1, .08, .04), rug=.2), dict(nombre='SE_Luz_Verde', color=(.05, 1, .30), rug=.2)):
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


PERFIL = [(0, 0), (.004, .16), (.014, .31), (.04, .53), (.09, .74), (.18, .92), (.32, 1.0), (.48, .90), (.64, .66), (.82, .34), (1, .03)]


def grosor(u):
    for (a, p), (b, q) in zip(PERFIL, PERFIL[1:]):
        if u <= b: return p + (q - p) * (u - a) / (b - a)


def ala(nombre, tabla, alto, grueso, mats, parada=False, espejo=True):
    """tabla: (al costado, x de adelante, x de atrás); grueso(y) es la mitad del espesor."""
    filas = []
    for p, q in zip(tabla, tabla[1:]):
        n = max(1, round((q[0] - p[0]) / .22)); filas += [[a + (b - a) * k / n for a, b in zip(p, q)] for k in range(n)]
    filas.append(list(tabla[-1]))
    for lado in ((1, -1) if espejo else (1,)):
        bm = bmesh.new(); V = []
        for y, a, b in filas:
            V.append([])
            for u, g in PERFIL + [(u, -g) for u, g in PERFIL[-1:0:-1]]:
                x = a + (b - a) * u; g *= grueso(y)
                V[-1].append(bm.verts.new((x, g, y) if parada else (x, y * lado, alto(y) + g)))
        n = len(V[0])
        for f, g in zip(V, V[1:]):
            for k in range(n): bm.faces.new((f[k], f[(k + 1) % n], g[(k + 1) % n], g[k]))
        bm.faces.new(V[0]); bm.faces.new(V[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        objeto(nombre, bm, mats, True, angulo=45)


PIEL = ['SE_Gris']
# Trompa: el radomo en punta y el fuselaje angosto, que sigue por adentro de las tomas
TROMPA = [(7.155, .008, -.585, -.60, 2), (7.05, .075, -.50, -.665, 2), (6.85, .178, -.40, -.735, 2), (6.55, .295, -.265, -.785, 2), (6.25, .372, -.165, -.80, 2.05), (5.8, .435, -.07, -.80, 2.1), (5.3, .472, .02, -.80, 2.15), (4.7, .490, .09, -.80, 2.2), (4.0, .495, .13, -.80, 2.2), (2.6, .495, .14, -.80, 2.2)]
RADOMO = 6.36


def tramo(tabla, a, b):
    """La misma tabla, cortada entre dos lugares."""
    return [(a, *curva(tabla, a))] + [f for f in tabla if b < f[0] < a] + [(b, *curva(tabla, b))]


lofteado('Radomo', tramo(TROMPA, 7.155, RADOMO), 'SE_Radomo', pasos=26)
lofteado('Junta', [(x, a + .005, t + .005, b - .005, e) for x, a, t, b, e in tramo(TROMPA, RADOMO + .018, RADOMO - .018)], 'SE_Panza', pasos=1, cierra=False)
lofteado('Trompa', tramo(TROMPA, RADOMO, 2.6), PIEL, n=56, pasos=46)
# El cuerpo: una sola cúpula ancha que arranca en la boca de las tomas y se afina hasta la tobera; arriba la sigue el lomo
CUPULA = [(3.62, .945, .20, -.80, 2), (3.35, .953, .29, -.80, 2), (3.0, .960, .42, -.80, 2), (2.3, .968, .56, -.80, 2), (1.2, .968, .62, -.80, 2), (.0, .950, .63, -.80, 2), (-1.2, .910, .63, -.80, 2), (-2.3, .840, .61, -.80, 2), (-3.6, .715, .55, -.785, 2), (-4.8, .585, .44, -.72, 2), (-5.5, .505, .365, -.645, 2), (-5.90, .462, .325, -.592, 2)]
LOMO = [(3.40, .340, .655, -.20, 2), (2.4, .375, .665, -.20, 2), (1.2, .385, .655, -.20, 2), (-1.0, .32, .645, -.20, 2), (-2.6, .20, .625, -.20, 2), (-4.2, .07, .55, -.20, 2)]


def adentro(x, y, z):
    """Menor que cero adentro del cuerpo. Las partes se funden con un radio de 9 cm."""
    f = []
    for tabla in (TROMPA, CUPULA, LOMO):
        if tabla[-1][0] <= x <= tabla[0][0]:
            a, s, b, e = curva(tabla, x); h = (s - b) / 2
            f.append(((abs(y / a) ** e + abs((z - (s + b) / 2) / h) ** e) ** (1 / e) - 1) * min(a, h))
    r = f[0]
    for g in f[1:]:
        t = max(0, min(1, .5 + .5 * (g - r) / .09)); r = g * (1 - t) + r * t - .09 * t * (1 - t)
    return r


def orilla(f):
    a, b = 0., 1.6
    for _ in range(20):
        m = (a + b) / 2
        if f(m) < 0: a = m
        else: b = m
    return a


def piel(x, z):
    """A cuánto del medio queda la chapa a esa altura."""
    if x > 3.62:
        a, s, b, e = curva(TROMPA, x); u = min(1, abs(z - (s + b) / 2) / ((s - b) / 2)); return a * (1 - u ** e) ** (1 / e)
    return orilla(lambda y: adentro(x, y, z))


def rodaja(x, n=72):
    """Los radios de la chapa alrededor del eje, en esa cuaderna."""
    return [orilla(lambda r: adentro(x, math.cos(t) * r, EJE + math.sin(t) * r)) for t in (2 * math.pi * (k + .5) / n for k in range(n))]


EJE = -.14


def funda(nombre, filas, mat, tapa=False, angulo=42):
    bm = bmesh.new(); V = []
    for x, R in filas:
        n = len(R); V.append([bm.verts.new((x, math.cos(2 * math.pi * (k + .5) / n) * r, EJE + math.sin(2 * math.pi * (k + .5) / n) * r)) for k, r in enumerate(R)])
    for f, g in zip(V, V[1:]):
        for k in range(len(f)): bm.faces.new((f[k], f[(k + 1) % len(f)], g[(k + 1) % len(f)], g[k]))
    if tapa: bm.faces.new(V[-1])
    return objeto(nombre, bm, mat, True, angulo=angulo)


X = [3.62, 3.52, 3.401, 3.40] + [3.40 - 9.30 * k / 62 for k in range(1, 63)]
ROD = [(x, rodaja(x)) for x in X]
funda('Fuselaje', ROD, PIEL)
# La boca de las tomas: el labio redondo, el conducto oscuro y la chapa que separa el aire pegado al fuselaje
R0 = ROD[0][1]
funda('Labio', [(3.62, R0), (3.648, [r - .008 for r in R0]), (3.656, [r - .020 for r in R0]), (3.644, [r - .034 for r in R0]), (3.60, [r - .044 for r in R0])], 'SE_Gris', angulo=180)
funda('Conducto', [(3.60, [r - .044 for r in R0]), (3.2, [r - .07 for r in R0]), (2.62, [r - .16 for r in R0])], 'SE_Negro', tapa=True)
for s in (1, -1):
    bm = bmesh.new(); F = []
    for x, g in ((3.80, .004), (3.74, .012), (3.55, .014), (2.9, .014)):
        F.append([[bm.verts.new((x - .10 * abs(k / 5 - .5), s * (piel(3.8, z) + .048 + d * g), z)) for k, z in enumerate((-.60, -.48, -.34, -.18, -.04, .05))] for d in (-1, 1)])
    for A, B in zip(F, F[1:]):
        for c in (0, 1):
            for k in range(5): bm.faces.new((A[c][k], A[c][k + 1], B[c][k + 1], B[c][k]))
        for k in (0, 5): bm.faces.new((A[0][k], A[1][k], B[1][k], B[0][k]))
    for k in range(5): bm.faces.new((F[0][0][k], F[0][0][k + 1], F[0][1][k + 1], F[0][1][k]))
    objeto('Separador', bm, 'SE_Gris', True, angulo=40)
# Tobera: la chapa recocida, los gajos y lo negro de adentro
ZT, RT = -.133, .455
ult = ROD[-1][1]
funda('ColaQuemada', [(x, [r + .004 for r in rodaja(x)]) for x in (-5.66, -5.78, -5.895)], 'SE_Quemado')
funda('BordeCola', [(-5.895, [r + .004 for r in ult]), (-5.905, [r - .035 for r in ult]), (-5.6, [r - .06 for r in ult])], 'SE_Negro')
for k in range(18):
    t0, t1 = 2 * math.pi * (k + .06) / 18, 2 * math.pi * (k + .94) / 18; bm = bmesh.new(); F = []
    for x, r, g in ((-5.70, .405, .012), (-5.95, .392, .014), (-6.20, .350, .012)):
        F.append([bm.verts.new((x, math.cos(t) * q, ZT + math.sin(t) * q)) for q in (r, r - g) for t in (t0, (t0 + t1) / 2, t1)])
    for f, g in zip(F, F[1:]):
        for o in (0, 3):
            for i in (0, 1): bm.faces.new((f[o + i], f[o + i + 1], g[o + i + 1], g[o + i]))
        for i in (0, 2): bm.faces.new((f[i], f[i + 3], g[i + 3], g[i]))
    bm.faces.new((F[-1][0], F[-1][1], F[-1][4], F[-1][3])); bm.faces.new((F[-1][1], F[-1][2], F[-1][5], F[-1][4])); objeto('Gajo', bm, 'SE_Metal', True, angulo=30)
aro = lambda x, r: (x, r, ZT + r, ZT - r, 2)
lofteado('Forro', [aro(-5.60, .385), aro(-5.95, .372), aro(-6.17, .330)], 'SE_Negro', n=36, pasos=6, cierra=False)
lofteado('Fuego', [aro(-5.60, .38), aro(-5.80, .35)], 'SE_Negro', n=32, pasos=1)
ala('Ala', ALA, ALA_Z, lambda y: .135 - .105 * min(1, max(0, y - .55) / 4.2), PIEL)
ala('Timon', COLA, lambda y: COLA_Z, lambda y: .052 - .036 * y / 1.83, PIEL)
espesor = lambda z: .085 - .058 * (z - .38) / 2.12
ala('Deriva', DERIVA, None, espesor, PIEL, parada=True, espejo=False)
ala('PuntaDeriva', PUNTA_DERIVA, None, espesor, 'SE_Blanco', parada=True, espejo=False)
# La pieza que abraza la raíz del estabilizador, y el paracaídas de frenado debajo del timón
lofteado('Bulbo', [(-3.85, .01, .94, .92, 2), (-4.3, .085, 1.02, .84, 2), (-5.2, .10, 1.03, .83, 2), (-6.0, .045, .98, .88, 2), (-6.25, .008, .94, .92, 2)], PIEL, n=20, pasos=20)
lofteado('Paracaidas', [(-4.4, .05, .58, .40, 2.4), (-5.0, .13, .60, .28, 2.4), (-5.85, .15, .60, .26, 2.6), (-6.10, .13, .575, .285, 2.6), (-6.14, .10, .54, .32, 2.4)], PIEL, n=24, pasos=20)
# Cabina: el parabrisas largo, la cubierta que se mete en el lomo, y los marcos
VIDRIO = [(5.20, .03, .05, -.06, 2), (4.98, .165, .185, -.06, 2), (4.72, .255, .35, -.06, 2), (4.42, .318, .525, -.06, 2), (4.1, .345, .635, -.08, 2), (3.75, .352, .672, -.10, 2), (3.395, .343, .662, -.14, 2)]
lofteado('Cabina', VIDRIO, 'SE_Vidrio', n=40, pasos=44)


def sobre(x, t, mas=.006):
    """Un punto del vidrio: t = 0 arriba, 1 al costado."""
    a, s, b, e = curva(VIDRIO, x); m, h = (s + b) / 2, (s - b) / 2; q = t * math.pi / 2
    return (x, (a + mas) * math.sin(q), m + (h + mas) * math.cos(q))


for x in (4.42, 3.425):
    lofteado('Marco', [(x + d, a + g, s + g, b, e) for d, g in ((.032, .004), (.024, .014), (-.024, .014), (-.032, .004)) for a, s, b, e in (curva(VIDRIO, x + d),)], 'SE_Gris', n=40, pasos=9, cierra=False)
for s in (1, -1):
    tubo('Parante', [(x, y * s, z) for x, y, z in (sobre(x, .44) for x in (5.12, 4.95, 4.78, 4.6, 4.42))], .015, 'SE_Gris', 8)
    tubo('Borde', [(x, s * (piel(x, curva(TROMPA, x)[1] - .05) + .004), curva(TROMPA, x)[1] - .045) for x in (4.9, 4.6, 4.2, 3.8, 3.64)], .016, 'SE_Gris', 8)
# La caña de reabastecimiento, guardada arriba de la trompa
lofteado('Sonda', [(6.20, .03, -.09, -.15, 2), (6.15, .060, -.045, -.20, 2), (5.8, .066, .010, -.20, 2), (5.35, .066, .075, -.20, 2), (5.1, .04, .08, -.1, 2)], PIEL, n=20, pasos=14)
# Soportes, y el tanque del ala izquierda que equilibra al misil
CUELGA = 2.33
for y in (CUELGA, -CUELGA):
    lofteado('Soporte', [(-.30, .02, 0, -.25, 3), (-.7, .055, 0, -.30, 3), (-1.9, .055, 0, -.30, 3), (-2.35, .02, 0, -.24, 3)], 'SE_Panza', n=16, pasos=12, corre=Vector((0, y, -.34)))
lofteado('Tanque', [(1.7, .01, .01, -.01, 2), (1.45, .11, .11, -.11, 2), (1.0, .205, .205, -.205, 2), (.3, .275, .275, -.275, 2), (-1.5, .285, .285, -.285, 2), (-2.7, .17, .17, -.17, 2), (-3.5, .02, .02, -.02, 2)], 'SE_Panza', n=32, pasos=36, corre=Vector((0, CUELGA, -.90)))
for k in (0, 1, 2):  # Las aletas del tanque
    bm = bmesh.new(); g = Matrix.Translation((0, CUELGA, -.90)) @ Matrix.Rotation(math.radians(90 + 120 * k + 60), 4, 'X')
    R = [[bm.verts.new(g @ Vector((x, d, z))) for x, z in ((-2.45, .16), (-3.25, .06), (-3.38, .34), (-3.02, .34))] for d in (-.009, .009)]
    bm.faces.new(R[0]); bm.faces.new(R[1])
    for i in range(4): bm.faces.new((R[0][i], R[0][(i + 1) % 4], R[1][(i + 1) % 4], R[1][i]))
    objeto('AletaTanque', bm, 'SE_Panza')


def letras(nombre, texto, alto, donde, giro, mat):
    c = bpy.data.curves.new(nombre, 'FONT'); c.body = texto; c.size = alto; c.align_x = 'CENTER'; c.align_y = 'CENTER'
    o = bpy.data.objects.new(nombre, c); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.transform(bm, matrix=Matrix.Translation(donde) @ giro.to_4x4(), verts=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.subdivide_edges(bm, edges=[a for a in bm.edges if a.calc_length() > .08], cuts=2)
    for v in bm.verts: v.co.y = math.copysign(piel(v.co.x, v.co.z) + .007, donde.y)
    n = bpy.data.meshes.new(nombre); bm.to_mesh(n); n.materials.clear(); n.materials.append(bpy.data.materials[mat])
    o = bpy.data.objects.new(nombre, n); bpy.context.scene.collection.objects.link(o)
    return o


# De costado: el texto se lee parado desde afuera
babor = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))); estribor = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
for s, giro in ((1, babor), (-1, estribor)):
    for numero in ('202', '203'):
        letras('Num%s_%d' % (numero, s > 0), '3-A-' + numero, .38, Vector((-.75, s, .24)), giro, 'SE_Blanco')
        letras('Num%s_t%d' % (numero, s > 0), numero[1:], .42, Vector((5.90, s, -.38)), giro, 'SE_Blanco')
    # La bandera pintada en todo el timón, con su sol
    lejos = lambda z, u: s * (espesor(z) * grosor(u) + .004)
    for z0, z1, mat in ((1.08, 1.45, 'SE_Celeste'), (1.45, 1.82, 'SE_Blanco'), (1.82, 2.19, 'SE_Celeste')):
        bm = bmesh.new(); M = [[bm.verts.new((borde(DERIVA, z, u), lejos(z, u), z)) for u in (TIMON + .012, .82, .91, .992)] for z in (z0, (z0 + z1) / 2, z1)]
        for f, g in zip(M, M[1:]):
            for i in range(3): bm.faces.new((f[i], f[i + 1], g[i + 1], g[i]))
        objeto('Bandera', bm, mat, True)
    bm = bmesh.new(); z, u = 1.635, .868; x = borde(DERIVA, z, u); c = bm.verts.new((x, lejos(z, u) + s * .004, z))
    P = [bm.verts.new((x + math.cos(t) * r, lejos(z, .84) + s * .003, z + math.sin(t) * r)) for t, r in ((2 * math.pi * k / 32, .105 if k % 2 else .068) for k in range(32))]
    for k in range(32): bm.faces.new((c, P[k], P[(k + 1) % 32]))
    objeto('Sol', bm, 'SE_Sol')


def bola(nombre, centro, medida, mat, giro=0., u=24, v=16):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1); o = objeto(nombre, bm, mat, True, angulo=180)
    o.scale = medida; o.location = centro; o.rotation_euler.y = giro; return o


antes = set(bpy.data.objects)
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
for o in set(bpy.data.objects) - antes: o.location += Vector((.46, 0, -.335))
caja('Visor', (4.46, 0, .32), (.18, .10, .09), 'SE_Negro', .02); caja('Tablero', (4.60, 0, .17), (.22, .42, .17), 'SE_Negro', .06)
# Lo que asoma: las antenas, el gancho de apontaje, los refuerzos de los alerones, los cañones y las luces
for x, z, h, l in ((1.1, .64, .15, .20), (-1.5, .62, .11, .16)):
    bm = bmesh.new(); R = [[bm.verts.new((X, y * (.4 if Z > z + .1 else 1), Z)) for X, Z in ((x, z), (x - l, z), (x - l * 1.25, z + h), (x - l * .7, z + h))] for y in (-.014, .014)]
    bm.faces.new(R[0]); bm.faces.new(R[1])
    for i in range(4): bm.faces.new((R[0][i], R[0][(i + 1) % 4], R[1][(i + 1) % 4], R[1][i]))
    objeto('Antena', bm, 'SE_Gris')
caja('AntenaPanza', (.9, 0, -.85), (.30, .02, .16), 'SE_Negro', .006)
tubo('GanchoCola', [(-3.9, 0, -.80), (-5.3, 0, -.765), (-5.95, 0, -.74)], .034, 'SE_Panza', 10); caja('Una', (-6.0, 0, -.765), (.16, .07, .10), 'SE_Negro', .02)
for s in (1, -1):
    for y, largo in ((1.82, 1.5), (3.30, .9)):
        x = borde(ALA, y, .58); lofteado('Refuerzo', [(x, .015, .01, -.03, 2), (x - largo * .35, .060, .02, -.15, 2), (x - largo * .7, .050, .02, -.12, 2), (x - largo, .010, .01, -.02, 2)], 'SE_Panza', n=14, pasos=10, corre=Vector((0, s * y, ALA_Z(y) - .05)))
    y = piel(2.9, -.56); lofteado('Canon', [(3.30, .01, .02, -.02, 2), (3.20, .030, .040, -.040, 2), (2.7, .026, .032, -.032, 2), (1.9, .01, .01, -.01, 2)], 'SE_Negro', n=14, pasos=10, corre=Vector((0, s * (y + .004), -.56))); tubo('Cano', [(3.2, s * (y + .004), -.56), (3.42, s * (y + .004), -.56)], .022, 'SE_Metal', 10, suavizar=0)
    bola('Luz', (-3.25, s * 4.79, ALA_Z(4.8)), (.16, .030, .028), 'SE_Luz_Roja' if s > 0 else 'SE_Luz_Verde', u=12, v=8)
    # El triángulo rojo, con el canto blanco, que avisa que el asiento es eyectable
    for mat, t, mas in (('SE_Blanco', .15, .005), ('SE_Rojo', .11, .008)):
        bm = bmesh.new(); z = -.18; bm.faces.new([bm.verts.new((4.42 + x * t, s, z + zz * t)) for x, zz in ((0, -1), (-.9, .6), (.9, .6))])
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=5, use_grid_fill=True)
        for v in bm.verts: v.co.y = s * (piel(v.co.x, v.co.z) + mas)
        objeto('Aviso', bm, mat)
    for x in (.95, -.35): caja('Gancho', (-.80 + x * .6, s * CUELGA, -.66), (.10, .05, .12), 'SE_Negro', .01)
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
exocet = bpy.context.view_layer.objects.active; exocet.name = 'Exocet'; exocet.location = (-.80, -CUELGA, -.87)
exportar(sys.argv[-1])
