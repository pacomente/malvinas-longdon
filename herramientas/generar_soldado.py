"""El soldado del campo de tiro, con el uniforme de docs/referencias/uniforme_malvinas.jpg, sin insignias: entero para verlo de afuera, y solo los brazos para la primera persona.
Uso: python generar_soldado.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [soldado|brazos_fal|brazos_pistola]
fal.glb y pistola.glb (generar_armas.py) y l1a1.glb (preparar_l1a1.py) tienen que estar en la carpeta de salida. Las armas van en huesos propios (fal, pistola y sus piezas), así los movimientos las llevan."""
import math
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
import personajes
from personajes import BASE, SALIDA, QUIEN, importar, tela, partes, solo, tejer, esqueleto, girar, apuntar, brazo, pierna, act, largo
from generar_vecinos import tenir, sin_acciones, achicar
from generar_conscriptos import uniforme, pieza, centro_ojos

CAMPERA, PANTALON, LONA = (.058, .070, .040), (.050, .054, .026), (.075, .070, .034)
CUADROS = 30
MOVILES = {'fal': ('Cargador', 'Cerrojo', 'Palanca', 'Gatillo'), 'pistola': ('Cargador', 'Corredera', 'Martillo', 'Gatillo'), 'l1a1': ('Cargador', 'Cerrojo', 'Manija', 'Traba', 'Gatillo')}
LARGAS = ('fal', 'l1a1')
suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))


# --- Ropa y equipo

def copiar_pesos(o, de):
    """Cada vértice de o se mueve como el punto más cercano de esas mallas."""
    V = [(m, v) for m in de for v in m.data.vertices]; kd = KDTree(len(V))
    for i, (m, v) in enumerate(V): kd.insert(v.co, i)
    kd.balance()
    for v in o.data.vertices:
        m, w = V[kd.find(v.co)[1]]
        for g in w.groups:
            n = m.vertex_groups[g.group].name; (o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([v.index], g.weight, 'REPLACE')


def malla(nombre, bm, mat, arm, de=None, hueso=None, uv=.3):
    capa = bm.loops.layers.uv.verify(); bm.normal_update()
    for f in bm.faces:
        e = max(range(3), key=lambda k: abs(f.normal[k]))
        for l in f.loops: c = l.vert.co; l[capa].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][0] / uv, ((c.y, c.z), (c.x, c.z), (c.x, c.y))[e][1] / uv
    if hueso: return pieza(nombre, bm, mat, arm, hueso)
    o = pieza(nombre, bm, mat, arm, 'pelvis'); o.vertex_groups.clear(); copiar_pesos(o, de)
    return o


def bulto(centro, medida, bisel, giro=0.):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=medida, verts=bm.verts); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bisel, segments=3, affect='EDGES', profile=.5)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(centro) @ Matrix.Rotation(giro, 4, 'Z'), verts=bm.verts)
    return bm


def anillo(filas, cierra=True):
    bm = bmesh.new(); F = [[bm.verts.new(p) for p in f] for f in filas]; n = len(F[0])
    for a, b in zip(F, F[1:]):
        for j in range(n if cierra else n - 1): bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
    return bm


def radio(V, z, d, c=Vector(), alto=.03):
    return max((v - c).dot(d) for v in V if abs(v.z - z) < alto)


def vestir_soldado():
    arm, P, camisa, pantalon, negro = uniforme('ema'); D = arm.data.bones
    for o, c in ((camisa, CAMPERA), (pantalon, PANTALON)): o.data.materials.clear(); o.data.materials.append(tela(o.name, None, 'lona_normal' if o is pantalon else 'camisa_normal', .95 if o is pantalon else .70, c))
    # Campera acolchada: más volumen y pliegues
    camisa.data.update(); N = [v.normal.copy() for v in camisa.data.vertices]; peso_mano = {g.index for g in camisa.vertex_groups if g.name.startswith('hand')}
    for v, n in zip(camisa.data.vertices, N):
        k = 0 if any(g.group in peso_mano and g.weight > .3 for g in v.groups) else 1
        v.co += n * (.004 + k * (.012 + .007 * noise.noise(v.co * 11) + .004 * math.sin(v.co.z * 62 + 3 * noise.noise(v.co * 5))))
    tronco = [v.co.copy() for v in camisa.data.vertices if abs(v.co.x) < .20 and v.co.z < 1.2] + [v.co.copy() for v in pantalon.data.vertices if v.co.z > .70]
    # Faldón hasta media cadera
    z0 = D['pelvis'].head_local.z + .10; filas = []
    for i in range(8):
        z = z0 - .235 * i / 7; f = []
        for j in range(48):
            a = 2 * math.pi * j / 48; d = Vector((math.cos(a), math.sin(a), 0)); f.append(d * (radio(tronco, max(z, .74), d, alto=.035) + .014 + .012 * i / 7 + .005 * math.sin(j * 1.31) * i / 7) + Vector((0, 0, z)))
        for _ in range(2): f = [(f[j - 1] + f[j] * 2 + f[(j + 1) % 48]) / 4 for j in range(48)]
        filas.append(f)
    o = pieza('Faldon', anillo(filas), camisa.data.materials[0], arm, 'pelvis'); o.vertex_groups.clear(); G = {n: o.vertex_groups.new(name=n) for n in ('pelvis', 'spine_01', 'thigh_l', 'thigh_r')}
    for v in o.data.vertices:
        t = (z0 - v.co.z) / .235; m = .60 * suave(t); l = suave(.5 + v.co.x / .16)
        a = suave(t * 1.4); G['pelvis'].add([v.index], (1 - m) * a, 'REPLACE'); G['spine_01'].add([v.index], (1 - m) * (1 - a), 'REPLACE'); G['thigh_l'].add([v.index], m * l, 'REPLACE'); G['thigh_r'].add([v.index], m * (1 - l), 'REPLACE')
    tejer(o, camisa.data.materials[0], .12, 0)
    # Cuello de corderito
    cu = D['neck_01'].head_local; bm = bmesh.new(); filas = []
    for i in range(12):
        b = 2 * math.pi * i / 12; f = []
        for j in range(36):
            a = 2 * math.pi * j / 36; atras = (1 + math.sin(a)) / 2; r = .074 + .018 * abs(math.cos(a)); c = Vector((math.cos(a) * r * 1.12, cu.y + .012 + math.sin(a) * r, cu.z - .040 + .055 * atras)); d = Vector((math.cos(a), math.sin(a), 0))
            f.append(c + d * math.cos(b) * .020 + Vector((0, 0, math.sin(b) * (.024 + .014 * atras))) + Vector((noise.noise(c * 90 + Vector((i, 0, 0))), noise.noise(c * 90 + Vector((0, i, 5))), noise.noise(c * 90 + Vector((3, 0, i))))) * .005)
        filas.append(f)
    malla('Cuello', anillo(filas + filas[:1]), tela('corderito', None, 'lana_gris_normal', 1., (.17, .15, .10)), arm, hueso='spine_03')
    # Cinturón, tirantes cruzados, cartucheras y pistolera
    lona = tela('lona_equipo', None, 'lona_normal', .9, LONA); chapa = tela('hebilla', None, None, .4, (.10, .09, .05)); ropa = [camisa, o]; todo = [v.co.copy() for m in ropa for v in m.data.vertices if abs(v.co.x) < .21]
    zc = z0 - .035; F = [[], []]
    for j in range(48):
        a = 2 * math.pi * j / 48; d = Vector((math.cos(a), math.sin(a), 0)); r = radio(todo, zc, d, alto=.03) + .003
        for i in (0, 1): F[i].append(d * r + Vector((0, 0, zc - .026 + .052 * i)))
    for i in (0, 1): F[i] = [(F[i][j - 1] + F[i][j] * 2 + F[i][(j + 1) % 48]) / 4 for j in range(48)]
    en = lambda grados: (lambda d: d * (radio(todo, zc, d) + .003))(Vector((math.sin(math.radians(grados)), -math.cos(math.radians(grados)), 0)))
    bm = anillo(F); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.005); malla('Cinturon', bm, lona, arm, hueso='spine_01')
    malla('Hebilla', bulto(en(0) + Vector((0, -.006, zc)), (.062, .010, .054), .003), chapa, arm, hueso='spine_01')
    for g in (-52, 52):
        for k, m, b in ((0, (.105, .052, .135), .012), (.040, (.110, .058, .060), .010)): malla('Cartuchera', bulto(en(g) * 1.12 + Vector((0, 0, zc - .035 + k)), m, b, math.radians(g)), lona, arm, hueso='spine_01')
    malla('Pistolera', bulto(en(-96) * 1.10 + Vector((0, 0, zc - .085)), (.105, .040, .200), .014, math.radians(-96)), tela('cuero', None, 'camisa_normal', .5, (.040, .022, .012)), arm, hueso='spine_01')
    bm = bmesh.new(); bm.from_mesh(camisa.data); bmesh.ops.triangulate(bm, faces=bm.faces); arbol = BVHTree.FromBMesh(bm); bm.free(); hombro = max(v.z for v in (p.co for p in camisa.data.vertices) if .07 < v.x < .11)
    for s in (-1, 1):
        pts = []
        for i in range(21):      # del cinturón al otro hombro, por delante
            t = i / 20; x = s * (-.115 + .205 * t); z = zc + (hombro + .02 - zc) * t; h = arbol.ray_cast(Vector((x, -.6, z)), Vector((0, 1, 0)), 1.)[0]; pts.append((h if h else Vector((x, pts[-1].y + .03, hombro))) + Vector((0, -.006, 0)))
        cima = arbol.ray_cast(Vector((s * .088, .015, 2)), Vector((0, 0, -1)), 2)[0]; pts = [p for p in pts if p.z < cima.z - .02] + [cima + Vector((0, 0, .006))]
        for i in range(20, -1, -1):
            t = i / 20; x = s * (-.03 + .118 * t); z = zc + (hombro - .01 - zc) * t; h = arbol.ray_cast(Vector((x, .6, z)), Vector((0, -1, 0)), 1.)[0]
            if h and h.y > cima.y: pts.append(h + Vector((0, .006, 0)))
        filas = []
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); q = arbol.find_nearest(p); n = q[1]; l = t.cross(n).normalized() * .019; filas.append([p - l, p + l])
        bm = anillo(filas, False); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.004); malla('Tirante', bm, lona, arm, de=[camisa])
    # Bolsillos del pantalón
    for l, s in (('l', 1), ('r', -1)):
        V = [v.co for v in pantalon.data.vertices if v.co.x * s > 0]; z = D[f'calf_{l}'].head_local.z + .14; c = D[f'thigh_{l}'].head_local.lerp(D[f'calf_{l}'].head_local, .63); d = Vector((s, .1, 0)).normalized()
        malla('Bolsillo', bulto(Vector((c.x, c.y, z)) + d * (radio(V, z, d, Vector((c.x, c.y, 0))) + .004), (.030, .125, .155), .010, math.radians(s * 5)), pantalon.data.materials[0], arm, hueso=f'thigh_{l}')
    # Casco de acero con su barbijo. Del pelo queda solo lo de abajo
    ojos = centro_ojos(P); borde = ojos.z + .040; c = Vector((0, ojos.y + .092, 0)); C = [v.co for v in P['Cuerpo'].data.vertices if v.co.z > ojos.z]; alto = max(v.z for v in C)
    filas = []
    for z, k in ((-.018, 1.300), (-.021, 1.325), (-.016, 1.332), (-.008, 1.275), (.006, 1.245), (.030, 1.225), (.054, 1.165), (.078, 1.045), (.098, .86), (.112, .62), (.120, .34), (.1225, .01)):
        f = []
        for j in range(48):
            a = 2 * math.pi * j / 48; frente = max(0, -math.sin(a)); f.append(Vector((c.x + math.cos(a) * .0860 * k, c.y - .002 + math.sin(a) * .1030 * k * (1 + (.07 * frente if z < 0 else 0)), borde + z * (alto + .040 - borde) / .1225 + (.006 * frente if z < .02 else 0) - .010 * max(0, math.sin(a)) * (z < .02))))
        filas.append(f)
    bm = anillo(filas); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.0025); malla('Casco', bm, tela('casco', None, 'camisa_normal', .78, (.040, .048, .026)), arm, hueso='head', uv=.12)
    piel = BVHTree.FromPolygons([v.co.copy() for v in P['Cuerpo'].data.vertices], [tuple(p.vertices) for p in P['Cuerpo'].data.polygons]); filas = []
    for i in range(25):      # de oreja a oreja, por abajo del mentón
        a = math.pi * i / 24; d = Vector((math.cos(a), -.10, -math.sin(a) * 1.0)); o0 = Vector((0, ojos.y + .055 - .030 * math.sin(a), ojos.z - .035)); h = piel.ray_cast(o0 + d.normalized() * .25, -d.normalized(), .25)[0] or o0 + d * .08; p = h + d.normalized() * .003
        filas.append([p + Vector((0, -.007, 0)), p + Vector((0, .007, 0))])
    filas = [[Vector((.092, ojos.y + .06 + s, borde + .012)) for s in (-.007, .007)]] + filas + [[Vector((-.092, ojos.y + .06 + s, borde + .012)) for s in (-.007, .007)]]
    bm = anillo(filas, False); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.002); malla('Barbijo', bm, lona, arm, hueso='head')
    pelo = P['Pelo']; bm = bmesh.new(); bm.from_mesh(pelo.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > borde + .004], context='VERTS'); bm.to_mesh(pelo.data); bm.free(); tenir(pelo, (.30, .21, .16)); tenir(P['Cuerpo'], (.95, .96, .98))
    # Borceguíes: cuero negro y cordones
    cuero = tela('cuero_negro', None, 'camisa_normal', .55, (.010, .010, .011))
    for o in bpy.data.objects:
        if o.type == 'MESH' and negro in o.data.materials[:]: o.data.materials.clear(); o.data.materials.append(cuero)
    for l, s in (('l', 1), ('r', -1)):
        a, b = D[f'calf_{l}'].head_local, D[f'foot_{l}'].head_local; V = [v.co for o in bpy.data.objects if o.type == 'MESH' and cuero in o.data.materials[:] for v in o.data.vertices if v.co.x * s > 0]
        for i in range(6):
            z = b.z + .045 + .024 * i; c = a.lerp(b, (a.z - z) / (a.z - b.z)); c.z = 0; malla('Cordon', bulto(c + Vector((0, -1, 0)) * (radio(V, z, Vector((0, -1, 0)), c, .036) - .008) + Vector((0, 0, z)), (.034, .006, .005), .002), tela('cordon', None, None, .8, (.03, .03, .03)), arm, hueso=f'calf_{l}')
    return arm, P, camisa


# --- Armas

def armar(arm, cuales):
    """Un hueso por arma, colgado del pecho, y uno por pieza que se mueve."""
    bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    for w in cuales:
        for n, p in [(w, 'spine_03')] + [(f'{w}_{m.lower()}', w) for m in MOVILES[w]]:
            b = arm.data.edit_bones.new(n); b.head = (0, 0, 0); b.tail = (0, .1, 0); b.roll = 0; b.parent = arm.data.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    for w in cuales:
        antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{SALIDA}/{w}.glb'); act()
        for o in [o for o in bpy.data.objects if o not in antes]:
            if o.type != 'MESH': bpy.data.objects.remove(o); continue
            g = next((m for m in MOVILES[w] if DE_LA_PIEZA(o, m)), None); o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.parent = arm
            o.vertex_groups.new(name=f'{w}_{g.lower()}' if g else w).add(range(len(o.data.vertices)), 1., 'REPLACE'); o.modifiers.new('Esqueleto', 'ARMATURE').object = arm; o.name = f'Arma_{w}_{g or "Fija"}'


DE_LA_PIEZA = lambda o, m: o.name.split('.')[0] == 'Malla' + m


def llevar(w, M, **piezas):
    """Pone el arma w en M y sus piezas, cada una con su corrimiento respecto del arma."""
    B = personajes.B; B[w].matrix = M; act()
    for m in MOVILES[w]: B[f'{w}_{m.lower()}'].matrix = M @ piezas.get(m.lower(), Matrix())
    act()


# Dónde va cada mano, en el sistema del arma: muñeca, dedos, palma y curva de los dedos
DERECHA = {'fal': (Vector((-.031, .068, .002)), Vector((.16, -.93, -.30)), Vector((1, .20, .02)), (52, 74, 48)), 'pistola': (Vector((-.028, .066, .012)), Vector((.15, -.95, -.22)), Vector((1, .18, .02)), (52, 78, 50))}
IZQUIERDA = {'fal': (Vector((.050, -.262, .030)), Vector((-.40, -.88, .16)), Vector((-.42, .10, 1)), (34, 58, 40)), 'pistola': (Vector((.052, .040, -.030)), Vector((-.52, -.82, .05)), Vector((-1, .45, .10)), (44, 62, 40))}

DERECHA['l1a1'], IZQUIERDA['l1a1'] = DERECHA['fal'], IZQUIERDA['fal']


def mano(s, M, donde, polo):
    p, d, q, c = donde; R = M.to_3x3(); brazo(s, M @ p, polo, R @ d, R @ q, c, 2)


def dedo_gatillo(aprieta=0.):
    """El índice sale del puño y se apoya en el gatillo."""
    B = personajes.B
    for k, g in ((1, -34 + 4 * aprieta), (2, -34 + 12 * aprieta), (3, -22 + 6 * aprieta)):
        n = f'index_0{k}_r'; eje = (B['index_01_r'].matrix.to_3x3() @ Vector((1, 0, 0))).normalized(); m = B['pinky_01_r'].matrix.translation - B['index_01_r'].matrix.translation; girar(n, m.normalized(), g)


def mezclar(a, b, t):
    return tuple(x.lerp(y, t) if isinstance(x, Vector) else tuple(i + (j - i) * t for i, j in zip(x, y)) for x, y in zip(a, b))


def camino(claves, t):
    """Valor suavizado entre claves (segundo, valor)."""
    for (t0, a), (t1, b) in zip(claves, claves[1:]):
        if t <= t1:
            k = suave((t - t0) / (t1 - t0)); return mezclar(a, b, k) if isinstance(a, tuple) else a.lerp(b, k) if isinstance(a, Vector) else a + (b - a) * k
    return claves[-1][1]


RECARGA = {'fal': 3.0, 'pistola': 2.2, 'l1a1': 2.7}


def recargar(w, M, t, polo_l, bolsillo, vuelco=16, sube=0.):
    """Suelta el cargador, busca otro en el cinturón, lo pone y carga. bolsillo: dónde está el cargador nuevo, en el sistema del arma."""
    apoyo = IZQUIERDA[w]; t *= {'l1a1': 3.0 / 2.7}.get(w, 1)      # el L1A1 hace lo mismo que el FAL, al ritmo de su animación en primera persona
    if w in LARGAS:
        toma = (Vector((.040, -.110, -.075)), Vector((-.45, -.55, .35)), Vector((-1, .1, .1)), (48, 60, 40)); carga = (Vector((.075, -.165, .085)), Vector((-.55, -.75, .05)), Vector((-.2, .75, -.5)), (55, 60, 30)); sale = Matrix.Rotation(math.radians(-22), 4, 'X')
        abajo = Vector((0, -.030, -.075)); atras = Vector((0, .085, 0)); T = (.0, .30, .42, .62, 1.00, 1.18, 1.62, 1.84, 2.0, 2.26, 2.40, 2.52, 3.0)
    else:
        toma = (Vector((.030, .060, -.105)), Vector((-.35, -.35, .80)), Vector((-1, .1, .1)), (44, 60, 40)); carga = (Vector((.040, .110, .072)), Vector((-.45, -.85, .1)), Vector((-.35, .05, -1)), (40, 40, 20)); sale = Matrix()
        abajo = Vector((0, .030, -.100)); atras = Vector((0, .030, 0)); T = (.0, .10, .20, .30, .62, .78, 1.10, 1.30, 1.44, 1.66, 1.74, 1.84, 2.2)
    mover = lambda h, v: (h[0] + v,) + h[1:]; lejos = bolsillo - toma[0]
    izq = camino([(T[0], apoyo), (T[1], toma), (T[2], toma), (T[3], mover(toma, abajo)), (T[4], mover(toma, lejos)), (T[5], mover(toma, lejos)), (T[6], mover(toma, abajo)), (T[7], toma), (T[8], carga), (T[9] - .12, carga), (T[9], mover(carga, atras)), (T[10], mover(carga, atras * .9)), (T[11], mover(carga, atras * .5 + Vector((.03, 0, 0)))), (T[12], apoyo)], t)
    c = camino([(0, Vector()), (T[2], Vector()), (T[3], abajo), (T[4], lejos), (T[5], lejos), (T[6], abajo), (T[7], Vector()), (T[12], Vector())], t); g = camino([(0, 0.), (T[2], 0.), (T[3], 1.), (T[6], 1.), (T[7], 0.), (T[12], 0.)], t)
    pivote = Vector((0, -.170, .015)); G = Matrix.Translation(pivote) @ Matrix.Rotation(math.radians(-24 * g if w in LARGAS else 0), 4, 'X') @ Matrix.Translation(-pivote)
    p = camino([(0, 0.), (T[8] + .10, 0.), (T[9], 1.), (T[10], 1.), (T[10] + .06, 0.), (T[12], 0.)], t) if w in LARGAS else 1. if t < T[10] else max(0., 1 - (t - T[10]) / .05)
    inclina = camino([(0, 0.), (T[2], 1.), (T[7], 1.), (T[8], .5), (T[10], .5), (T[12], 0.)], t)
    M = Matrix.Translation((0, 0, sube * inclina)) @ M @ Matrix.Rotation(math.radians(-vuelco * inclina), 4, 'Y') @ Matrix.Rotation(math.radians(-9 * inclina), 4, 'X')
    corre = Matrix.Translation(Vector((0, (.078 if w in LARGAS else .032) * p, 0))); llevar(w, M, cargador=Matrix.Translation(c) @ G, palanca=corre, cerrojo=corre, corredera=corre, martillo=Matrix())
    mano('r', M, DERECHA[w], POLO_R); dedo_gatillo(); mano('l', M, izq, polo_l)


POLO_R, POLO_L = Vector((-.75, .25, -1)), Vector((.45, .1, -1))
girado = lambda x=0., y=0., z=0.: (Matrix.Rotation(math.radians(z), 4, 'Z') @ Matrix.Rotation(math.radians(x), 4, 'X') @ Matrix.Rotation(math.radians(y), 4, 'Y'))


def empunar(w, M, polo_r=POLO_R, polo_l=POLO_L, aprieta=0., atras=0.):
    corre = Matrix.Translation(Vector((0, (.078 if w in LARGAS else .032) * atras, 0))); llevar(w, M, cerrojo=corre, corredera=corre); mano('r', M, DERECHA[w], polo_r); dedo_gatillo(aprieta); mano('l', M, IZQUIERDA[w], polo_l)


# --- Grabar

def grabar(nombre, segundos, posar, cada=2):
    """Clave de todos los huesos cada tantos cuadros, para que las piezas del arma no se atrasen."""
    arm, B = personajes.arm, personajes.B; cuadros = round(segundos * CUADROS); arm.animation_data.action = None
    if nombre in bpy.data.actions: bpy.data.actions.remove(bpy.data.actions[nombre])      # la que traía el modelo base
    a = bpy.data.actions.new(nombre); claves = []; previo = {}
    for k in sorted({*range(0, cuadros + 1, cada), cuadros}): posar(k / CUADROS); claves.append((k, {b.name: (b.matrix_basis.to_quaternion(), b.matrix_basis.to_translation()) for b in B}))
    arm.animation_data.action = a
    for k, pose in claves:
        for n, (q, l) in pose.items():
            if n in previo and previo[n].dot(q) < 0: q.negate()
            previo[n] = q; B[n].rotation_quaternion = q; B[n].location = l; B[n].keyframe_insert('rotation_quaternion', frame=k); B[n].keyframe_insert('location', frame=k)
    ACCIONES.append(nombre)


ACCIONES = []


def limpiar():
    for b in personajes.B: b.matrix_basis = Matrix()
    act()


def exportar(arm):
    for a in list(bpy.data.actions):
        if a.name not in ACCIONES: bpy.data.actions.remove(a)
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_image_format='AUTO')


def brazos(w):
    """Solo los brazos y el arma. El origen queda en los ojos, así la cámara va en cero."""
    arm, P, camisa = vestir_soldado(); ojos = centro_ojos(P) + Vector((0, -.012, 0)); g = {o: {x.index: x.name for x in o.vertex_groups} for o in (camisa, P['Cuerpo'])}
    def recortar(o, sirve):
        malos = [v.index for v in o.data.vertices if sum(x.weight for x in v.groups if sirve(g[o][x.group])) < .5]; bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[i] for i in malos], context='VERTS'); bm.to_mesh(o.data); bm.free()
    recortar(camisa, lambda n: n.startswith(('upperarm', 'lowerarm', 'hand'))); recortar(P['Cuerpo'], lambda n: n.startswith(('lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb')))
    # La manga tan cerca del ojo taparía la mira: se afina hacia el puño y deja ver la muñeca
    for v in camisa.data.vertices:
        l = 'l' if v.co.x > 0 else 'r'; c, m = arm.data.bones[f'lowerarm_{l}'].head_local, arm.data.bones[f'hand_{l}'].head_local; e = (m - c).normalized(); t = (v.co - c).dot(e) / (m - c).length; q = c + e * min(t, .90 if t > .90 else t) * (m - c).length; r = v.co - c - e * (v.co - c).dot(e); v.co = q + r * (1 - .38 * suave(t / .8))
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o not in (camisa, P['Cuerpo']): bpy.data.objects.remove(o)
    armar(arm, [w]); esqueleto(arm); sin_acciones(arm); achicar(1024)
    O = Vector((-.115, -.30, ojos.z - .225)) if w in LARGAS else Vector((-.075, -.43, ojos.z - .165)); quieta = Matrix.Translation(O) @ girado(z=1.5 if w in LARGAS else 1); bolsillo = Vector((.10, .20, -.34)) if w in LARGAS else Vector((.12, .28, -.32))
    polo_r, polo_l = (Vector((-.9, .3, -.9)), Vector((.7, .1, -1))) if w in LARGAS else (Vector((-.35, 0, -1)), Vector((.45, 0, -1)))
    def cuerpo_listo():
        limpiar(); girar('spine_03', (0, 0, 1), -34 if w in LARGAS else 0); girar('clavicle_l', (0, 0, 1), -14); act()
    def quieto(t): cuerpo_listo(); empunar(w, quieta, polo_r, polo_l)
    dura = .30 if w in LARGAS else .22
    def tiro(t): cuerpo_listo(); empunar(w, quieta, polo_r, polo_l, 1 - suave(t / dura), max(0, 1 - abs(t - .05) / .05) if t < .1 else 0)
    def recarga(t): cuerpo_listo(); recargar(w, quieta, t, polo_l, bolsillo, 34, .10 if w in LARGAS else .07)
    def corre(t): cuerpo_listo(); empunar(w, Matrix.Translation(O + Vector((.035, .06, -.02))) @ girado(-28 if w in LARGAS else 18, 12 if w in LARGAS else 0, 34 if w in LARGAS else 8), polo_r, polo_l)
    grabar('Quieto', .2, quieto); grabar('Disparar', dura, tiro, 1); grabar('Recargar', RECARGA[w], recarga); grabar('Correr', .2, corre)
    arm.location = -ojos; exportar(arm)


def soldado():
    arm, P, camisa = vestir_soldado(); armar(arm, ['fal', 'pistola', 'l1a1']); esqueleto(arm); sin_acciones(arm); achicar(1024); B = personajes.B; act()
    # Copias que se ven cuando el arma no está en la mano: el FAL en la espalda y la pistola en su funda
    alto_pie = arm.data.bones['foot_l'].head_local.z; H = largo('thigh_l', 'calf_l') + largo('calf_l', 'foot_l') + alto_pie; hombros = arm.data.bones['upperarm_r'].head_local
    ESPALDA = Matrix.Translation((-.045, .200, 1.06)) @ Matrix.Rotation(math.radians(30), 4, 'Y') @ girado(-86, 0, 0) @ girado(0, 90, 0)
    bm = bmesh.new(); bm.from_mesh(camisa.data); bmesh.ops.triangulate(bm, faces=bm.faces); arbol = BVHTree.FromBMesh(bm); bm.free(); a, b = ESPALDA @ Vector((0, -.560, .054)), ESPALDA @ Vector((0, .262, -.030)); pts = [a]
    for i in range(17):
        t = i / 16; h = arbol.ray_cast(Vector((.115 - .27 * t, -.6, hombros.z + .055 - .34 * t)), Vector((0, 1, 0)), .65)[0]
        if h and h.y < .03: pts.append(h + Vector((0, -.012, 0)))
    cima = arbol.ray_cast(Vector((.118, .02, 2)), Vector((0, 0, -1)), 2)[0]; pts.insert(1, cima + Vector((0, .02, .010))); pts += [Vector((-radio([v.co for v in camisa.data.vertices if v.co.x > -.20], pts[-1].z, Vector((-1, 0, 0))) - .012, .03, pts[-1].z - .02)), b]; filas = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); l = t.cross(arbol.find_nearest(p)[1]).normalized() * .015; filas.append([p - l, p + l])
    bm = anillo(filas, False); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003); o = malla('FalEspalda_Correa', bm, tela('correa', None, 'lona_normal', .9, (.045, .042, .022)), arm, de=[camisa])
    for v in o.data.vertices:
        if arbol.find_nearest(v.co)[3] > .045:
            for g in o.vertex_groups: g.remove([v.index])
            (o.vertex_groups.get('spine_03') or o.vertex_groups.new(name='spine_03')).add([v.index], 1., 'REPLACE')
    for n, w, hueso, M in (('FalEspalda', 'fal', 'spine_03', ESPALDA),):
        for o in [o for o in bpy.data.objects if o.name.startswith(f'Arma_{w}')]:
            c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); c.name = f'{n}_{o.name.split("_")[-1]}'; c.data.transform(M); c.vertex_groups.clear(); c.vertex_groups.new(name=hueso).add(range(len(c.data.vertices)), 1., 'REPLACE')
    def caminata(nombre):
        a = bpy.data.actions[nombre]; arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]; r = []
        for k in range(int(a.frame_range[0]), int(a.frame_range[1]) + 1): bpy.context.scene.frame_set(k); act(); r.append({b.name: b.matrix_basis.copy() for b in B})
        arm.animation_data.action = None; return r
    pasos = {n: caminata(n) for n in ('Caminar', 'Trotar')}

    def cadera(z, y=0., x=0., inclina=0.):
        m = B['pelvis'].matrix.copy(); caida = m.translation.z - (B['thigh_l'].matrix.translation.z + B['thigh_r'].matrix.translation.z) / 2; m.translation = Vector((x, y, z + caida)); B['pelvis'].matrix = m; act()
        if inclina: girar('pelvis', (1, 0, 0), inclina)
    def pies(l, r):
        for s, (p, g) in (('l', l), ('r', r)): pierna(s, p + Vector((0, 0, alto_pie))); girar(f'foot_{s}', (1, 0, 0), g)
    # Posturas del cuerpo, de la cintura para abajo
    def firme(t):
        limpiar(); r = math.sin(2 * math.pi * t / 3.2); cadera(H - .045 + .002 * r, .02); pies((Vector((.125, -.13, 0)), 0), (Vector((-.135, .15, 0)), 0)); girar('spine_01', (1, 0, 0), 3); girar('spine_02', (1, 0, 0), 3 + .4 * r)
    def andar(nombre):
        P_ = pasos[nombre]; n = len(P_) - 1
        def f(t):
            limpiar()
            for b, m in P_[round(t * CUADROS) % n].items():
                if b in B: B[b].matrix_basis = m
            act()
        return f, n / CUADROS
    def marcha(z, medio, sube, ciclo, inclina, eje):
        """Paso hecho a mano: el pie apoyado va parejo para atrás y el otro vuelve por el aire."""
        def f(t):
            limpiar(); u = t / ciclo; cadera(z + .012 * math.cos(4 * math.pi * u), .03, .018 * math.sin(2 * math.pi * u), inclina); X = []
            for s, fase in ((1, 0.), (-1, .5)):
                k = (u + fase) % 1
                if k < .6: a, h, g = -1 + 2 * k / .6, 0, 12 * suave((k - .42) / .18)
                else: q = (k - .6) / .4; a, h, g = 1 - 2 * suave(q), sube * math.sin(math.pi * q), 14 * (1 - q)
                X.append((Vector((s * .125, .01, h)) + eje * medio * a, g))
            pies(*X)
            for h, k in (('spine_01', .25), ('spine_02', .25)): girar(h, (1, 0, 0), -inclina * k)
        return f
    def rodilla(t):
        limpiar(); r = math.sin(2 * math.pi * t / 3.2); cadera(.475 + .002 * r, .05, 0, 6); pies((Vector((.13, -.27, 0)), 0), (Vector((-.13, .345, .075)), 62)); girar('spine_01', (1, 0, 0), 4 + .4 * r)
    def tierra(t, u=None):
        """Panza al suelo, con el pecho levantado sobre los codos. u: por dónde va el arrastre."""
        limpiar(); r = math.sin(2 * math.pi * t / 3.2); s_ = math.sin(2 * math.pi * u) if u is not None else 0.
        m = Matrix.Translation((.0, .62, .135)) @ Matrix.Rotation(math.radians(6 * s_), 4, 'Z') @ Matrix.Rotation(math.radians(86), 4, 'X') @ Matrix.Rotation(math.radians(5 * s_), 4, 'Z'); b = B['pelvis']; q = b.bone.matrix_local.copy(); q.translation = Vector(); b.matrix = m @ q; act()
        for h, g in (('spine_01', -11), ('spine_02', -13), ('spine_03', -13 - .5 * r), ('neck_01', -14), ('head', -24)): girar(h, (1, 0, 0), g)
        for l, s in (('l', 1), ('r', -1)):
            k = max(0, s * s_); th = B[f'thigh_{l}'].matrix.translation; meta = Vector((s * (.24 + .13 * k), 1.36 - .30 * k, .085)); v = meta - th; l1, l2 = largo(f'thigh_{l}', f'calf_{l}'), largo(f'calf_{l}', f'foot_{l}'); D_ = min(v.length, l1 + l2 - .002); n = v.normalized(); a = (l1 ** 2 - l2 ** 2 + D_ ** 2) / (2 * D_); p = Vector((s, 0, -.12)); p = (p - n * p.dot(n)).normalized()
            apuntar(f'thigh_{l}', f'calf_{l}', th + n * a + p * math.sqrt(max(0, l1 ** 2 - a * a))); apuntar(f'calf_{l}', f'foot_{l}', th + n * D_); girar(f'foot_{l}', (1, 0, 0), 0)
    def arrastre(t): tierra(0, t / 1.4)
    grabar('Quieto', 3.2, firme, 6)
    for n in ('Caminar', 'Trotar'): f, d = andar(n); grabar(n, d, f)
    grabar('Lateral', .62, marcha(H - .05, .13, .05, .62, 3, Vector((-1, 0, 0)))); grabar('Agachado', 3.2, rodilla, 6); grabar('AgachadoCaminar', 1.0, marcha(.60, .28, .09, 1.0, 30, Vector((0, 1, 0)))); grabar('Tierra', 3.2, tierra, 6); grabar('Arrastrarse', 1.4, arrastre)

    # Del pecho para arriba, para cada arma. Con el FAL el pecho gira y el hombro izquierdo va adelante; la cabeza lo compensa y se acuesta sobre la culata
    pecho = lambda: B['spine_03'].matrix.translation.copy(); GIRO = {'fal': 40, 'pistola': 6, 'l1a1': 40}; Z = (0, 0, 1)
    def torcer(w, k=1., apunta=True):
        g = GIRO[w] * k; girar('spine_03', Z, -g); girar('clavicle_l', Z, -14 * k if w in LARGAS else -8 * k); girar('clavicle_r', Z, 0 if w in LARGAS else 8 * k); girar('neck_01', Z, g * .5); girar('head', Z, g * .5)
        if apunta: girar('neck_01', (1, 0, 0), 14 if w in LARGAS else 3)
        if apunta and w in LARGAS: girar('neck_01', (0, 1, 0), -8); girar('head', (0, 1, 0), -9); girar('head', (1, 0, 0), 2)
    for w in ('fal', 'pistola', 'l1a1'):
        c = 'fal' if w in LARGAS else w; ESP = {'fal': Vector((-.095, -.335, hombros.z + .035)), 'pistola': Vector((-.030, -.44, hombros.z + .085))}[c]; bolsa = {'fal': Vector((.13, .22, -.36)), 'pistola': Vector((.12, .34, -.36))}[c]
        def lugar(): p = pecho(); return Vector((ESP.x + p.x, ESP.y + p.y, ESP.z + p.z - arm.data.bones['spine_03'].head_local.z))
        def apunta(t): firme(0); torcer(w); empunar(w, Matrix.Translation(lugar()))
        def baja(t): firme(t); torcer(w, .8, False); empunar(w, Matrix.Translation(lugar() + (Vector((.03, .04, -.17)) if w in LARGAS else Vector((.0, .10, -.24)))) @ girado(24 if w in LARGAS else 38, 0, 14 if w in LARGAS else 0))
        def corre(t): firme(0); torcer(w, .4, False); empunar(w, Matrix.Translation(pecho() + (Vector((-.10, -.235, .02)) if w in LARGAS else Vector((-.07, -.30, .06)))) @ (girado(-38, 0, 52) if w in LARGAS else girado(-35, 0, 10)))
        def recarga(t): firme(0); torcer(w, .8, False); recargar(w, Matrix.Translation(lugar() + Vector((.0, .03, -.09))), t, POLO_L, bolsa)
        suelo = {'fal': Vector((-.085, -.12, .245)), 'pistola': Vector((-.02, -.235, .245))}[c]; ancho = Vector((-1, -.15, -.75)), Vector((1, -.15, -.75))
        def echado(t): tierra(0); torcer(w, .6, False); empunar(w, Matrix.Translation(suelo), *ancho)
        def echado_recarga(t): tierra(0); torcer(w, .6, False); recargar(w, Matrix.Translation(suelo + Vector((0, 0, .03))), t, ancho[1], Vector((.20, .10, -.12)))
        def repta(t): tierra(0); torcer(w, .6, False); u = math.sin(2 * math.pi * t / 1.4); empunar(w, Matrix.Translation(suelo + Vector((.02, -.05 * u, .015 + .015 * abs(u)))) @ girado(0, 14 * u, 10 * u), *ancho)
        def golpea(t):
            k = camino([(0, 0.), (.18, 1.), (.38, 1.), (.68, 0.)], t); firme(0); torcer(w, 1 - .5 * k, False); empunar(w, Matrix.Translation(lugar() + Vector((.09, -.13, -.05)) * k) @ girado(-20 * k, 0, 62 * k))
        if w == 'l1a1': grabar('l1a1_Golpe', .7, golpea)
        for n, d, f in (('Apuntar', .2, apunta), ('Bajo', 3.2, baja), ('Correr', .2, corre), ('Recargar', RECARGA[w], recarga), ('Tierra', .2, echado), ('TierraRecargar', RECARGA[w], echado_recarga), ('Arrastrar', 1.4, repta)): grabar(f'{w}_{n}', d, f, 6 if d == 3.2 else 2)
    equipo = [o for o in bpy.data.objects if o.name.startswith(('Cordon', 'Cartuchera', 'Bolsillo', 'Tirante', 'Barbijo', 'Hebilla', 'Cinturon', 'Pistolera'))]; bpy.ops.object.select_all(action='DESELECT')
    for o in equipo: o.select_set(True)
    bpy.context.view_layer.objects.active = equipo[0]; bpy.ops.object.join(); equipo[0].name = 'Equipo'      # una sola pieza: menos para dibujar
    exportar(arm)


if __name__ == '__main__': soldado() if QUIEN == 'soldado' else brazos(QUIEN[7:])
