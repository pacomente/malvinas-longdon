"""El uniforme y el equipo del soldado argentino, sin insignias. Sigue las siete imágenes que mandó el autor (docs/referencias/soldado_argentino_*.jpg) y los colores de docs/referencias/uniforme_malvinas.jpg.
Lo usa generar_soldado.py. La mochila es una malla aparte, 'Mochila', para poder sacársela."""
import math
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
from personajes import tela, tejer
from generar_vecinos import tenir
from generar_conscriptos import uniforme, pieza, centro_ojos

CAMPERA, PANTALON, LONA, MOCHILA = (.058, .070, .040), (.052, .058, .030), (.080, .074, .040), (.066, .066, .034)
# Metros que ocupa la textura de los pliegues
TELA = .55
suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))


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


def arruga(p, a, s, semilla, fino=1.):
    """De 0 a 1: pliegues con el lomo marcado. a: vuelta alrededor del miembro; s: metros a lo largo."""
    r = 0
    for k, (f, peso) in enumerate(((13, .65), (27, .35))):
        n = noise.noise(Vector((math.cos(a) * 1.1 + semilla, math.sin(a) * 1.1 + k * 7, s * f * fino + 1.3 * noise.noise(p * 6 + Vector((semilla, k, 0)))))); r += peso * (1 - min(1, abs(n) * 2.6)) ** 1.6
    return r


def drapear(o, arm, miembros, cuerpo, base):
    """Más vértices, volumen y pliegues. miembros: (hueso, punta, cuánto se arruga en el medio y en las puntas)."""
    D = arm.data.bones; bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True, smooth=.6); bm.to_mesh(o.data); bm.free(); o.data.update()
    grupos = {g.index: g.name for g in o.vertex_groups}; N = [v.normal.copy() for v in o.data.vertices]; P = []
    for v, n in zip(o.data.vertices, N):
        w = {grupos[g.group]: g.weight for g in v.groups}; mejor = max(w, key=w.get) if w else ''; e = 0
        if mejor.startswith('hand'): P.append(v.co + n * .003); continue
        for h, punta, medio, extremo in miembros:
            if mejor != h: continue
            a, b = D[h].head_local, D[punta].head_local; d = b - a; L = d.length; d.normalize(); s = (v.co - a).dot(d); q = v.co - a - d * s; u = d.orthogonal().normalized(); ang = math.atan2(q.dot(d.cross(u)), q.dot(u)); t = abs(s / L - .5) * 2; e = arruga(v.co, ang, s, len(h) + ord(h[-1]) % 7, 1.) * (medio + (extremo - medio) * suave(t)); break
        else: e = arruga(v.co, math.atan2(v.co.y, v.co.x), v.co.z * .8 + v.co.x * .35, 3, .8) * cuerpo
        P.append(v.co + n * (base + e))
    for v, p in zip(o.data.vertices, P): v.co = p
    o.data.update()


def marco(centro, hacia, arriba=Vector((0, 0, 1))):
    """Ejes de algo pegado al cuerpo: X a lo ancho, Y hacia afuera, Z hacia arriba."""
    y = Vector(hacia).normalized(); x = y.cross(arriba).normalized(); z = x.cross(y); return Matrix.Translation(centro) @ Matrix((x, y, z)).transposed().to_4x4()


def redondeada(medida, n=4., cortes=9, blando=.004, semilla=0., cae=.05):
    """Caja de tela llena: bordes redondos, un poco más ancha abajo y con bollos."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cortes, use_grid_fill=True)
    for v in bm.verts:
        p = v.co / (abs(v.co.x) ** n + abs(v.co.y) ** n + abs(v.co.z) ** n) ** (1 / n); p = Vector((p.x * medida[0] / 2 * (1 - cae * p.z), p.y * medida[1] / 2 * (1 - cae * 1.6 * p.z), p.z * medida[2] / 2)); s = Vector((semilla, 0, 0)); d = p.normalized()
        v.co = p + d * blando * (1.4 * noise.noise(p * 16 + s) + 1.6 * (1 - min(1, abs(noise.noise(Vector((p.x * 9, p.y * 9, p.z * 26)) + s)) * 3)) ** 2)
    return bm


def unir(destino, bm):
    me = bpy.data.meshes.new('t'); bm.to_mesh(me); bm.free(); destino.from_mesh(me); bpy.data.meshes.remove(me)


def bolsa(medida, tapa=.42, n=4., correa=1, semilla=0., blando=.003, vivo=.0035):
    """Bolsillo o cartuchera con su tapa, la correa que la cierra y la hebilla. Mira hacia +Y, con el origen en el medio de la espalda."""
    w, d, h = medida; bm = redondeada(medida, n, 8, blando, semilla); t = redondeada((w * 1.05 + .003, d * 1.10 + .004, h * 1.03 + .003), n, 12, blando, semilla)
    borde = lambda x: h * (.5 - tapa) - .10 * h * (1 - (2 * x / w) ** 2)
    bmesh.ops.delete(t, geom=[v for v in t.verts if v.co.z < borde(v.co.x) or v.co.y < -d * .30], context='VERTS'); bmesh.ops.solidify(t, geom=t.faces[:], thickness=vivo); unir(bm, t)
    for x in ([0] if correa == 1 else [-w * .24, w * .24] if correa == 2 else []):
        t = bmesh.new(); F = []
        for i in range(9):
            z = h * .46 - h * (tapa + .22) * i / 8; y = d / 2 * (1 - abs(2 * z / h) ** n) ** (1 / n) * 1.06 + .0055; F.append([t.verts.new((x + s * .0095, y, z)) for s in (-1, 1)])
        for a, b in zip(F, F[1:]): t.faces.new((a[0], a[1], b[1], b[0]))
        bmesh.ops.solidify(t, geom=t.faces[:], thickness=.0025); unir(bm, t); t = bulto(Vector((x, d / 2 + .009, borde(x) - h * .05)), (.027, .006, .017), .0015); unir(bm, t)
    bmesh.ops.translate(bm, vec=(0, d / 2, 0), verts=bm.verts); return bm


def poner(nombre, bm, M, mat, arm, **k):
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts); return malla(nombre, bm, mat, arm, **k)


def cinta(nombre, pts, arbol, ancho, grosor, mat, arm, de=None, hueso=None):
    """Correa que apoya sobre la ropa, pasando por esos puntos."""
    filas = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); l = t.cross(arbol.find_nearest(p)[1]).normalized() * ancho / 2; filas.append([p - l, p - l * .33, p + l * .33, p + l])
    for _ in range(2): filas = [filas[0]] + [[(a + b * 2 + c) / 4 for a, b, c in zip(*tres)] for tres in zip(filas, filas[1:], filas[2:])] + [filas[-1]]
    bm = anillo(filas, False); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=grosor); return malla(nombre, bm, mat, arm, de=de, hueso=hueso)


def bvh(*mallas):
    bm = bmesh.new()
    for o in mallas: bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces); a = BVHTree.FromBMesh(bm); bm.free(); return a


def vestir_soldado(base='ema', cabeza='casco', piel=(.95, .96, .98), pelo=(.30, .21, .16), abrigado=False):
    """cabeza: 'casco', 'casco_liso' (sin red), 'gorro' de lana, 'boina' o 'quepi' (la gorra de visera de los que mandan), sin insignias. abrigado: como después de dos meses en el monte, con la campera larga, la capucha recogida, bufanda y la cara sucia."""
    arm, P, camisa, pantalon, negro = uniforme(base); D = arm.data.bones; tela_campera = tela('Camisa', None, 'pliegues_normal', .93, CAMPERA); tela_pantalon = tela('Pantalon', None, 'pliegues_normal', .95, PANTALON)
    drapear(camisa, arm, [(f'{h}_{l}', f'{q}_{l}', m, x) for l in 'lr' for h, q, m, x in (('upperarm', 'lowerarm', .010, .017), ('lowerarm', 'hand', .013, .018))], .010, .011 if abrigado else .004)
    drapear(pantalon, arm, [(f'{h}_{l}', f'{q}_{l}', m, x) for l in 'lr' for h, q, m, x in (('thigh', 'calf', .009, .017), ('calf', 'foot', .012, .012))], .006, .009)
    tejer(camisa, tela_campera, TELA, 0); tejer(pantalon, tela_pantalon, TELA, 0)
    tronco = [v.co.copy() for v in camisa.data.vertices if abs(v.co.x) < .20 and v.co.z < 1.2] + [v.co.copy() for v in pantalon.data.vertices if v.co.z > .70]
    # Faldón corto, que asoma abajo del cinturón
    z0 = D['pelvis'].head_local.z + .10; LARGO_F = .29 if abrigado else .175; filas = []
    for i in range(9):
        z = z0 - LARGO_F * i / 8; f = []
        for j in range(64):
            a = 2 * math.pi * j / 64; d = Vector((math.cos(a), math.sin(a), 0)); f.append(d * (radio(tronco, max(z, .74), d, alto=.035) + .010 + (.014 + .012 * noise.noise(Vector((math.cos(a) * 4, math.sin(a) * 4, 2)))) * suave((i - 1) / 7)) + Vector((0, 0, z)))
        for _ in range(2): f = [(f[j - 1] + f[j] * 2 + f[(j + 1) % 64]) / 4 for j in range(64)]
        filas.append(f)
    faldon = pieza('Faldon', anillo(filas), tela_campera, arm, 'pelvis'); faldon.vertex_groups.clear(); G = {n: faldon.vertex_groups.new(name=n) for n in ('pelvis', 'spine_01', 'thigh_l', 'thigh_r')}
    for v in faldon.data.vertices:
        t = (z0 - v.co.z) / (.30 if abrigado else .235); m = (.82 if abrigado else .60) * suave(t); l = suave(.5 + v.co.x / .16); a = suave(t * 1.4); G['pelvis'].add([v.index], (1 - m) * a, 'REPLACE'); G['spine_01'].add([v.index], (1 - m) * (1 - a), 'REPLACE'); G['thigh_l'].add([v.index], m * l, 'REPLACE'); G['thigh_r'].add([v.index], m * (1 - l), 'REPLACE')
    tejer(faldon, tela_campera, TELA, 0)
    # El pantalón se infla sobre la caña del borceguí. Lo que quedaría adentro se saca
    bajo = D['foot_l'].head_local.z + .19; bm = bmesh.new(); bm.from_mesh(pantalon.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < bajo], context='VERTS'); bm.to_mesh(pantalon.data); bm.free()
    for l, s in (('l', 1), ('r', -1)):
        a, b = D[f'foot_{l}'].head_local, D[f'calf_{l}'].head_local; V = [v.co.copy() for v in pantalon.data.vertices if v.co.x * s > 0]; filas = []; N_ = 15
        for i in range(N_):
            t = i / (N_ - 1); z = a.z + .150 + .190 * t; c = a.lerp(b, (z - a.z) / (b.z - a.z)); c.z = 0; f = []
            for j in range(40):
                g = 2 * math.pi * j / 40; d = Vector((math.cos(g), math.sin(g), 0)); r = radio(V, a.z + .340, d, c, .02); adentro = .062
                R_ = r + .012 * math.sin(math.pi * min(1, t * 1.1)) - .012 * suave((t - .80) / .20) if t > .22 else adentro + (r + .008 - adentro) * math.sin(math.pi / 2 * t / .22) ** .7
                f.append(c + d * (R_ + .011 * arruga(c + d * .05, g, z, 5 + s, .9) * math.sin(math.pi * min(1, .15 + t))) + Vector((0, 0, z - (.010 * noise.noise(Vector((math.cos(g) * 2, math.sin(g) * 2, s))) if t < .4 else 0))))
            filas.append(f)
        malla('Bombacha', anillo(filas), tela_pantalon, arm, hueso=f'calf_{l}', uv=TELA)
    lona = tela('lona_equipo', None, 'lona_normal', .95, LONA); chapa = tela('hebilla', None, None, .45, (.05, .05, .035)); ropa = [camisa, faldon]; todo = [v.co.copy() for m in ropa for v in m.data.vertices if abs(v.co.x) < .21]; arbol = bvh(camisa)
    # Cinturón
    zc = z0 - .035; F = [[], [], []]
    for j in range(64):
        a = 2 * math.pi * j / 64; d = Vector((math.cos(a), math.sin(a), 0)); r = radio(todo, zc, d, alto=.03) + .003
        for i in range(3): F[i].append(d * r + Vector((0, 0, zc - .028 + .028 * i)))
    for i in range(3): F[i] = [(F[i][j - 1] + F[i][j] * 2 + F[i][(j + 1) % 64]) / 4 for j in range(64)]
    rumbo = lambda g: Vector((math.sin(math.radians(g)), -math.cos(math.radians(g)), 0)); en = lambda g, z=0.: rumbo(g) * (radio(todo, zc, rumbo(g)) + .006) + Vector((0, 0, zc + z))
    bm = anillo(F); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.005); malla('Cinturon', bm, lona, arm, hueso='spine_01'); malla('Hebilla', bulto(en(0) + Vector((0, -.004, 0)), (.066, .010, .058), .003), chapa, arm, hueso='spine_01')
    # Lo que cuelga del cinturón: cartucheras, bolsitas, cantimplora y el rollo de atrás
    for k, (g, z, m, t, n, c) in enumerate(((36, -.030, (.112, .054, .150), .40, 5., 2), (-36, -.030, (.112, .054, .150), .40, 5., 2), (73, -.018, (.090, .048, .110), .45, 5., 1), (108, -.040, (.128, .070, .150), .38, 2.7, 1), (-112, -.022, (.095, .050, .115), .45, 5., 1))):
        poner('Cartuchera', bolsa(m, t, n, c, k * 5.), marco(en(g, z), rumbo(g)), lona, arm, hueso='spine_01')
    poner('Pistolera', bolsa((.100, .034, .215), .40, 5., 1, 9., .0015), marco(en(-76, -.075), rumbo(-76)), tela('cuero', None, 'camisa_normal', .55, (.030, .018, .011)), arm, hueso='spine_01')
    y_atras = max(en(g).y for g in (150, 180, 210)); L_ = .33; R_ = .066; filas = []
    for i in range(19):
        x = -L_ / 2 + L_ * i / 18; borde = min(1, (1 - abs(2 * x / L_)) * 9 + .35); f = []
        for j in range(28):
            g = 2 * math.pi * j / 28; r = R_ * borde ** .5 * (1 - .10 * math.exp(-((abs(x) - .10) / .012) ** 2)) + .007 * arruga(Vector((x, g, 0)), g, x, 2, .7); f.append(Vector((x, y_atras + .052 + math.cos(g) * r * .92, zc - .038 + math.sin(g) * r)))
        filas.append(f)
    bm = anillo(filas); [bm.faces.new(bm.verts[k:k + 28]) for k in (0, 18 * 28) if not bm.verts.ensure_lookup_table()]; malla('Rollo', bm, tela('rollo', None, 'pliegues_normal', .95, MOCHILA), arm, hueso='spine_01', uv=TELA)
    for x in (-.10, .10):
        filas = [[Vector((x + s * .013, y_atras + .052 + math.cos(g) * (R_ + .003) * .92, zc - .038 + math.sin(g) * (R_ + .003))) for g in (2 * math.pi * j / 28 for j in range(28))] for s in (-1, 1)]; bm = anillo(filas); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003); malla('Tirante', bm, lona, arm, hueso='spine_01')
    # Correaje: dos cintas anchas que suben derecho por el pecho y bajan por la espalda, con pasadores
    def toca(x, z, lado, sep=.005):
        h, n, *_ = arbol.ray_cast(Vector((x, lado * .6, z)), Vector((0, -lado, 0)), 1.); return (h + n * sep, n) if h else (None, None)
    for s in (-1, 1):
        cima, _n, *_ = arbol.ray_cast(Vector((s * .098, .015, 2)), Vector((0, 0, -1)), 2); frente = []; espalda = []
        for i in range(26):
            z = zc + .02 + (cima.z - .015 - zc) * i / 25; t = i / 25; f = toca(s * (.078 + .022 * t), z, -1)[0]; e = toca(s * (.070 + .026 * t), z, 1)[0]
            if f and f.y < cima.y - .01: frente.append(f)
            if e and e.y > cima.y + .01: espalda.append(e)
        cinta('Tirante', frente + [cima + Vector((0, 0, .006))] + espalda[::-1], arbol, .046, .005, lona, arm, de=[camisa])
        for k in range(8):
            z = zc + .075 + k * .036
            for lado, x in ((-1, .078 + .022 * k / 9), (1, .070 + .026 * k / 9)):
                p, n = toca(s * x, z, lado, .009)
                if not p: continue
                gordo = lado == -1 and s == 1 and 1 <= k <= 6      # del lado izquierdo lleva una hilera de bolsitas chicas
                if gordo: poner('Pasador', bolsa((.050, .020, .034), .5, 5., 0, k * 3., .001, .002), marco(p - n * .003, Vector((n.x, n.y, 0))), lona, arm, de=[camisa])
                else: poner('Pasador', bulto(Vector(), (.050, .005, .011), .002), marco(p, n), lona, arm, de=[camisa])
    for z in (.60, .74):      # une las dos cintas por atrás
        Z = zc + (D['neck_01'].head_local.z - zc) * z; cinta('Tirante', [toca(-.085 + .17 * i / 12, Z, 1)[0] for i in range(13)], arbol, .030, .004, lona, arm, de=[camisa])
    p, n = toca(.020, zc + .175, -1); poner('Granada', bolsa((.066, .042, .098), .42, 3.4, 1, 21.), marco(p, Vector((n.x, n.y, 0))), lona, arm, de=[camisa])
    p, n = toca(-.082, zc + .215, -1, .008); poner('Granada', bolsa((.070, .034, .110), .42, 4., 1, 24.), marco(p, Vector((n.x, n.y, 0))), lona, arm, de=[camisa])
    # Charreteras y bolsillos de las mangas
    for l, s in (('l', 1), ('r', -1)):
        c, n, *_ = arbol.ray_cast(Vector((s * .140, .012, 2)), Vector((0, 0, -1)), 2); poner('Charretera', bulto(Vector(), (.042, .005, .080), .002), marco(c + n * .001, n, Vector((s, 0, -.35))), tela_campera, arm, de=[camisa])
        a, b = D[f'upperarm_{l}'].head_local, D[f'lowerarm_{l}'].head_local; e = (b - a).normalized(); d = Vector((s, 0, .0)); d = (d - e * d.dot(e)).normalized(); q = a.lerp(b, .56); h, n, *_ = arbol.ray_cast(q + d * .4, -d, .5); poner('BolsilloManga', bolsa((.086, .018, .108), .34, 5., 0, 30. + s, .002), marco(h - d * .004, d, -e), tela_campera, arm, hueso=f'upperarm_{l}')
    # Bolsillos del pantalón
    for l, s in (('l', 1), ('r', -1)):
        V = [v.co for v in pantalon.data.vertices if v.co.x * s > 0]; z = D[f'calf_{l}'].head_local.z + .165; c = D[f'thigh_{l}'].head_local.lerp(D[f'calf_{l}'].head_local, .60); d = Vector((s, .12, 0)).normalized()
        poner('Bolsillo', bolsa((.155, .034, .190), .32, 5., 0, 40. + s, .004), marco(Vector((c.x, c.y, z)) + d * (radio(V, z, d, Vector((c.x, c.y, 0)), .05) - .006), d), tela_pantalon, arm, hueso=f'thigh_{l}')
    # Casco de acero con su barbijo. Del pelo queda solo lo de abajo
    ojos = centro_ojos(P); borde = ojos.z + .034; c = Vector((0, ojos.y + .092, 0)); C = [v.co for v in P['Cuerpo'].data.vertices if v.co.z > ojos.z]; alto = max(v.z for v in C)
    if cabeza.startswith('casco'): borde = poner_casco(arm, P, ojos, borde, c, alto, lona)
    elif cabeza == 'quepi': borde = poner_quepi(arm, P, ojos, c, alto)
    else: borde = poner_gorro(arm, P, ojos, c, alto, cabeza)
    melena = P['Pelo']; bm = bmesh.new(); bm.from_mesh(melena.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > borde + .004], context='VERTS'); bm.to_mesh(melena.data); bm.free(); tenir(melena, pelo); tenir(P['Cuerpo'], piel)
    # Borceguíes: caña con pliegues, cordones, puntera y suela
    cuero = tela('cuero_negro', None, 'camisa_normal', .50, (.013, .012, .012)); suela = tela('suela', None, None, .9, (.012, .011, .010)); cordon = tela('cordon', None, None, .8, (.035, .033, .030))
    for o in list(bpy.data.objects):
        if o.name.startswith('Cana'): bpy.data.objects.remove(o)
    P['Zapatillas'].data.materials.clear(); P['Zapatillas'].data.materials.append(cuero)
    for v, n in [(v, v.normal.copy()) for v in P['Zapatillas'].data.vertices]: v.co += Vector((n.x, n.y, max(0, n.z))) * .006
    Z_ = [v.co.copy() for v in P['Zapatillas'].data.vertices]
    for l, s in (('l', 1), ('r', -1)):
        a, b = D[f'calf_{l}'].head_local, D[f'foot_{l}'].head_local; filas = []
        for i in range(12):
            z = -.022 + .205 * i / 11; e = b.lerp(a, z / (a.z - b.z)); f = []
            for j in range(32):
                g = 2 * math.pi * j / 32; r = .049 + .012 * suave(z / .19); f.append(Vector((e.x + math.cos(g) * r * .94, e.y + .004 + math.sin(g) * r * (1.14 - .06 * i / 11), b.z + z)) + Vector((math.cos(g), math.sin(g), 0)) * .0045 * arruga(e, g, z, 8 + s, 1.6) * math.sin(math.pi * i / 11))
            filas.append(f)
        malla('Cana', anillo(filas), cuero, arm, hueso=f'calf_{l}'); arbol_b = BVHTree.FromPolygons([p for f in filas for p in f], [(i * 32 + j, i * 32 + (j + 1) % 32, (i + 1) * 32 + (j + 1) % 32, (i + 1) * 32 + j) for i in range(11) for j in range(32)])
        for i in range(8):
            z = b.z + .020 + .021 * i
            for k in (-1, 1):
                h, n, *_ = arbol_b.ray_cast(Vector((b.x, b.y - .3, z)), Vector((0, 1, 0)), .5)
                if h: poner('Cordon', bulto(Vector(), (.040, .005, .0045), .0015), marco(h + n * .002, n) @ Matrix.Rotation(k * .32, 4, 'Y'), cordon, arm, hueso=f'calf_{l}')
        pie = [p for p in Z_ if p.x * s > 0]; suelo = min(p.z for p in pie)
        # Contorno de la planta: el punto más lejano en cada dirección, desde dos centros
        planta = [p for p in pie if p.z < suelo + .035]; y0, y1 = min(p.y for p in planta), max(p.y for p in planta); borde = []
        for i in range(24):
            y = y0 + (y1 - y0) * (.5 - .5 * math.cos(math.pi * i / 23)); C = [p.x for p in planta if abs(p.y - y) < .014]; borde.append((y, min(C), max(C)))
        borde = [(y, (x0 + x1) / 2, (x1 - x0) / 2 * min(1, .50 + .5 * math.sin(math.pi * min(i, 23 - i) / 8) if min(i, 23 - i) < 4 else 1) + .003) for i, (y, x0, x1) in enumerate(borde)]
        contorno = [(x - w, y) for y, x, w in borde] + [(x + w, y) for y, x, w in borde[::-1]]; bm = anillo([[Vector((x, y, suelo + z_)) for x, y in contorno] for z_ in (-.004, .016)])
        bm.verts.ensure_lookup_table(); bm.faces.new(bm.verts[:48]); bm.faces.new(bm.verts[48:]); malla('Suela', bm, suela, arm, hueso=f'foot_{l}')
    vestir_mochila(arm, camisa, arbol, zc)
    if abrigado: abrigar(arm, P, camisa, tela_campera, cabeza == 'casco', .026 if cabeza == 'quepi' else 0)
    return arm, P, camisa


def abrigar(arm, P, camisa, tela_campera, con_casco, baja=0.):
    """La capucha de la campera, recogida atrás; la bufanda; la red del casco, y la mugre de la cara."""
    D = arm.data.bones; cuello = D['neck_01'].head_local; V = [v.co.copy() for v in camisa.data.vertices if v.co.z > cuello.z - .12]; C = [v.co.copy() for v in P['Cuerpo'].data.vertices if abs(v.co.x) < .10]
    def rosca(n, alto, gordo, grosor, sale, semilla, vueltas=1., pliegue=.20):
        """Un rollo de tela alrededor del cuello. alto, gordo, grosor y sale dependen de cuánto está atrás (de 0 a 1)."""
        filas = []
        for i in range(n):
            a = 2 * math.pi * i / n; d = Vector((math.cos(a), math.sin(a), 0)); atras = suave(.5 + .62 * math.sin(a)); z = cuello.z + alto(atras); c = Vector((0, cuello.y + (.012 if atras > .5 else 0), 0))
            r = radio(C, z, d, c, .035) + sale(atras); f = []
            for j in range(26):
                g = 2 * math.pi * j / 26; p = Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, g)); k = 1 + .16 * noise.noise(p * 1.3 + Vector((semilla, 0, 0))) - pliegue * (1 - min(1, abs(math.sin(g * 2 * vueltas + a * 1.5 + semilla + 1.4 * noise.noise(p))) * 2.4))
                f.append(c + d * (r + grosor(atras) * (1 + math.cos(g) * k)) + Vector((0, 0, z + math.sin(g) * gordo(atras) * k)))
            filas.append(f)
        return anillo(filas + [filas[0]])
    mezcla = lambda a, b: lambda t: a + (b - a) * t
    bm = rosca(72, mezcla(-.020, .000), mezcla(.030, .068), mezcla(.016, .044), mezcla(.012, .004), 3.); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); malla('Capucha', bm, tela_campera, arm, hueso='spine_03', uv=TELA)
    lana = tela('bufanda', None, 'lana_gris_normal', 1., (.085, .070, .045))
    bm = rosca(96, mezcla(.004 - baja, .046 - baja), mezcla(.031, .032), mezcla(.013, .012), mezcla(.001, .002), 9., 1.5, .55); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); malla('Bufanda', bm, lana, arm, hueso='neck_01', uv=.12)
    if con_casco: enredar(next(o for o in bpy.data.objects if o.name.startswith('Casco')))
    ensuciar(P['Cuerpo'])


def enredar(casco, lado=512):
    """Funda de lona con la red de camuflaje atada arriba."""
    azar = np.random.default_rng(3); y, x = np.mgrid[0:lado, 0:lado] / lado; f = np.fft.fftfreq(lado) * lado; fx, fy = np.meshgrid(f, f); n = np.fft.ifft2(np.fft.fft2(azar.normal(size=(lado, lado))) * np.exp(-(np.hypot(fx, fy) / 5) ** 2)).real; n /= n.std()
    c = np.where((n > .5)[..., None], (.17, .13, .08), (.15, .17, .095)) * (1 + .12 * azar.normal(size=(lado, lado, 1)).clip(-1, 1)); q = 9; m = np.minimum(abs((x * q + y * q + .06 * n) % 1 - .5), abs((x * q - y * q + .06 * n) % 1 - .5)); hilo = np.clip((.105 - m) / .04, 0, 1)[..., None]; sombra = np.clip((.22 - m) / .10, 0, 1)[..., None]
    c = c * (1 - .55 * sombra) * (1 - hilo) + np.array((.24, .22, .14)) * hilo
    im = bpy.data.images.new('red_casco', lado, lado); im.pixels.foreach_set(np.dstack([c.clip(0, 1), np.ones((lado, lado))]).astype('f4').ravel()); im.file_format = 'JPEG'; im.pack()
    nt = casco.data.materials[0].node_tree; t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); nt.links.new(t.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = 1.


def ensuciar(cuerpo):
    """Tierra y humo sobre la piel: manchas anchas, chorreadas, que no tapan los ojos ni la boca."""
    for n in cuerpo.data.materials[0].node_tree.nodes:
        if n.type != 'TEX_IMAGE' or n.image.colorspace_settings.name == 'Non-Color': continue
        w, h = n.image.size; px = np.empty(w * h * 4, 'f4'); n.image.pixels.foreach_get(px); px = px.reshape(h, w, 4); azar = np.random.default_rng(8); f = np.fft.fftfreq(256) * 256; fx, fy = np.meshgrid(f, f); capa = 0
        for finas, peso in ((14, 1.), (34, .6), (90, .3)): m = np.fft.ifft2(np.fft.fft2(azar.normal(size=(256, 256))) * np.exp(-((np.hypot(fx * 1.3, fy * .8) - finas) / (finas * .6)) ** 2)).real; capa = capa + peso * m / m.std()
        capa = np.clip((capa + .55) / 2.6, 0, 1) * .55; y = np.linspace(0, 255.99, h).astype(int); x = np.linspace(0, 255.99, w).astype(int); k = capa[y][:, x][..., None]
        px[..., :3] = px[..., :3] * (1 - k) + (px[..., :3] * .25 + np.array((.045, .036, .028))) * k; n.image.pixels.foreach_set(px.ravel()); n.image.update(); n.image.pack()


def poner_casco(arm, P, ojos, borde, c, alto, lona):
    filas = []
    for z, k in ((-.018, 1.285), (-.021, 1.305), (-.016, 1.310), (-.008, 1.270), (.006, 1.245), (.030, 1.205), (.054, 1.125), (.078, .985), (.098, .795), (.112, .565), (.120, .31), (.1225, .01)):
        f = []
        for j in range(48):
            a = 2 * math.pi * j / 48; frente = max(0, -math.sin(a)); f.append(Vector((c.x + math.cos(a) * .0860 * k, c.y - .002 + math.sin(a) * .1030 * k * (1 + (.07 * frente if z < 0 else 0)), borde + z * (alto + .046 - borde) / .1225 + (.006 * frente if z < .02 else 0) - .022 * suave(.5 + .9 * math.sin(a)) * suave((.055 - z) / .05))))
        filas.append(f)
    bm = anillo(filas); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.0025); malla('Casco', bm, tela('casco', None, 'camisa_normal', .78, (.040, .048, .026)), arm, hueso='head', uv=.12)
    piel = BVHTree.FromPolygons([v.co.copy() for v in P['Cuerpo'].data.vertices], [tuple(p.vertices) for p in P['Cuerpo'].data.polygons]); filas = []
    for i in range(25):      # de oreja a oreja, por abajo del mentón
        a = math.pi * i / 24; d = Vector((math.cos(a), -.10, -math.sin(a) * 1.0)); o0 = Vector((0, ojos.y + .055 - .030 * math.sin(a), ojos.z - .035)); h = piel.ray_cast(o0 + d.normalized() * .25, -d.normalized(), .25)[0] or o0 + d * .08; p = h + d.normalized() * .003
        filas.append([p + Vector((0, -.007, 0)), p + Vector((0, .007, 0))])
    filas = [[Vector((.092, ojos.y + .06 + s, borde + .012)) for s in (-.007, .007)]] + filas + [[Vector((-.092, ojos.y + .06 + s, borde + .012)) for s in (-.007, .007)]]
    bm = anillo(filas, False); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.002); malla('Barbijo', bm, lona, arm, hueso='head')
    return borde


def poner_gorro(arm, P, ojos, c, alto, cual):
    """Gorro de lana con la vuelta doblada, o boina volcada hacia un costado. Devuelve la altura del borde."""
    boina = cual == 'boina'; V = [v.co for o in (P['Cuerpo'], P['Pelo']) for v in o.data.vertices if v.co.z > ojos.z + .01]; borde = ojos.z + (.052 if boina else .030); filas = []
    for z, k, sale in (((0, 1, .004), (.004, 1, .010), (.022, 1, .010), (.026, 1, .008), (.046, 1.16, .012), (.060, 1.20, .010), (.074, 1.02, 0), (.080, .60, 0), (.082, .02, 0)) if boina else ((-.004, 1, .003), (.002, 1, .011), (.024, 1, .013), (.044, 1, .011), (.050, 1, .007), (.080, 1, .008), (.105, .98, .008), (.128, .86, .008), (.146, .60, .008), (.154, .28, .006), (.156, .02, 0))):
        f = []
        for j in range(48):
            a = 2 * math.pi * j / 48; d = Vector((math.cos(a), math.sin(a), 0)); h = borde + z * (alto + .010 - borde) / (.082 if boina else .150); r = max((v - c).dot(d) for v in V if abs(v.z - min(h, borde + .030)) < .022) * k + sale
            p = c + d * r; p.z = h - .020 * suave(.5 + .9 * math.sin(a)) * suave((.055 - z) / .05)
            if boina and z > .03: p += Vector((-.018, .006, .010 * math.cos(a) - .012)) + d * .004 * noise.noise(p * 30)
            f.append(p)
        filas.append(f)
    bm = anillo(filas); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003)
    malla('Casco', bm, tela('gorro', None, 'lana_gris_normal', 1., (.020, .030, .018) if boina else (.050, .054, .034)), arm, hueso='head', uv=.10); return borde


def poner_quepi(arm, P, ojos, c, alto):
    """Gorra de campaña verde con visera y las orejeras forradas, dobladas para arriba. Devuelve la altura del borde."""
    V = [v.co for o in (P['Cuerpo'], P['Pelo']) for v in o.data.vertices if v.co.z > ojos.z + .01]; borde = ojos.z + .040; techo = alto + .014; paño = tela('gorro', None, 'pliegues_normal', .95, (.034, .044, .024)); N_ = 64
    ancho = lambda a, h: max((v - c).dot(Vector((math.cos(a), math.sin(a), 0))) for v in V if abs(v.z - min(h, borde + .030)) < .022)
    def vuelta(z, k, sale, atras=0.):
        f = []
        for j in range(N_):
            a = 2 * math.pi * j / N_; d = Vector((math.cos(a), math.sin(a), 0)); h = borde + (techo - borde) * z; p = c + d * (ancho(a, h) * k + sale + .003 * noise.noise(Vector((d.x * 3, d.y * 3, z * 6)))); p.z = h - .012 * suave(.5 + .9 * math.sin(a)) * (1 - z) + .010 * z * -math.sin(a); f.append(p)
        return f
    bm = anillo([vuelta(z, k, s) for z, k, s in ((-.02, 1, .003), (0, 1, .008), (.30, 1, .009), (.34, 1.0, .006), (.70, 1.02, .006), (.93, 1.0, .004), (1.0, .93, 0), (1.02, .55, 0), (1.02, .02, 0))]); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003); malla('Casco', bm, paño, arm, hueso='head', uv=TELA)
    # Las orejeras dan la vuelta por los costados y por atrás
    filas = []
    for z, s in ((-.05, .006), (-.04, .014), (.30, .017), (.58, .015), (.62, .008)):
        f = []
        for j in range(41):
            a = math.radians(-38 + 256 * j / 40); d = Vector((math.cos(a), math.sin(a), 0)); h = borde + (techo - borde) * z * (.72 + .28 * abs(math.cos(a))); p = c + d * (ancho(a, h) + s); p.z = h - .012 * suave(.5 + .9 * math.sin(a)); f.append(p)
        filas.append(f)
    bm = anillo(filas, False); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.004); malla('Casco', bm, tela('corderito', None, 'lana_gris_normal', 1., (.062, .046, .026)), arm, hueso='head', uv=.08)
    filas = []
    for i in range(9):      # la visera
        t = i / 8; f = []
        for j in range(25):
            a = math.radians(-90 - 52 + 104 * j / 24); d = Vector((math.cos(a), math.sin(a), 0)); r = ancho(a, borde) + .006 + .062 * t * max(0, math.cos((a + math.pi / 2) * 1.55)) ** .5; p = c + d * r; p.z = borde + .004 - .024 * t - .016 * abs(math.cos(a)) * t; f.append(p)
        filas.append(f)
    bm = anillo(filas, False); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003); malla('Casco', bm, paño, arm, hueso='head', uv=TELA); return borde


def linea_de_la_boca(cuerpo, ojos):
    """Altura donde se juntan los labios: el labio de arriba termina mirando para abajo y el otro empieza mirando para arriba."""
    V = sorted((v for v in cuerpo.data.vertices if abs(v.co.x) < .0015 and -.095 < v.co.z - ojos.z < -.055 and v.co.y < ojos.y + .015 and v.normal.y < .2), key=lambda v: -v.co.z)
    return next((a.co.z + b.co.z) / 2 for a, b in zip(V, V[1:]) if a.normal.z < -.25 and b.normal.z > .4)


def bigote(arm, P, color, ancho=.029):
    """Pelo tupido entre la nariz y el labio, sobre la piel."""
    cuerpo = P['Cuerpo']; ojos = centro_ojos(P); boca = linea_de_la_boca(cuerpo, ojos); piel = BVHTree.FromPolygons([v.co.copy() for v in cuerpo.data.vertices], [tuple(p.vertices) for p in cuerpo.data.polygons]); bm = bmesh.new()
    for i in range(420):
        k = noise.random() * 2 - 1; q = noise.random(); x = k * ancho; z = boca + .0075 + .0085 * (1 - .75 * abs(k)) * q - .0055 * abs(k) ** 2; h, n, *_ = piel.ray_cast(Vector((x, ojos.y - .10, z)), Vector((0, 1, 0)), .2)
        if not h: continue
        l = .0065 + .004 * noise.random(); d = (Vector((k * .8, -.15, -1)) + n * .25).normalized(); w = d.cross(n).normalized() * .0009; p = h + n * .0006; m = p + d * l * .5 + n * .0022; f = p + d * l + n * .0010
        v = [bm.verts.new(x) for x in (p - w, p + w, m + w, m - w, f)]; bm.faces.new(v[:4]); bm.faces.new((v[3], v[2], v[4]))
    m = tela('bigote', None, None, .8, color); m.use_backface_culling = False; return malla('Bigote', bm, m, arm, hueso='head')


def forma_boca(P, cuanto=9.):
    """Forma "Boca" en la cara: baja la mandíbula y separa los labios. El juego la mueve con la voz."""
    cuerpo = P['Cuerpo']; ojos = centro_ojos(P); boca = linea_de_la_boca(cuerpo, ojos); N = [v.normal.copy() for v in cuerpo.data.vertices]
    if not cuerpo.data.shape_keys: cuerpo.shape_key_add(name='Basis')
    clave = cuerpo.shape_key_add(name='Boca', from_mix=False); clave.value = 0.; forma = clave.data; eje = Vector((0, ojos.y + .078, boca + .030))
    for v, n, f in zip(cuerpo.data.vertices, N, forma):
        p = v.co; dz = p.z - boca
        if dz > .012 or dz < -.085: continue
        abajo = suave(-dz / .004 + .5) if abs(dz) > .004 else float(n.z > 0)
        peso = abajo * suave((eje.y - .012 - p.y) / .055) * suave((dz + .085) / .045) * (1 - .55 * suave((abs(p.x) - .018) / .030))
        if peso <= 0: continue
        a = math.radians(cuanto) * peso; q = p - eje; f.co = eje + Vector((q.x * (1 - .06 * peso), q.y * math.cos(a) - q.z * math.sin(a), q.y * math.sin(a) + q.z * math.cos(a)))


def vestir_mochila(arm, camisa, arbol, zc):
    """Mochila grande de lona: cuerpo redondo, tapa que cae, faja en el medio y cuatro bolsillos con correas."""
    mat = tela('mochila', None, 'pliegues_normal', .96, MOCHILA); lona = bpy.data.materials['lona_equipo']; cuello = arm.data.bones['neck_01'].head_local; antes = set(bpy.data.objects); W, F_, H_ = .45, .25, .43; z = zc + .060 + H_ / 2
    espalda = max(v.co.y for v in camisa.data.vertices if abs(v.co.x) < .15 and v.co.z > zc); C = Vector((0, espalda + F_ / 2 - .022, z)); lugar = lambda x, y, h: Matrix.Translation(C + Vector((x, y, h)))
    poner('M', redondeada((W, F_, H_), 2.9, 15, .0045, 3., .10), lugar(0, 0, 0), mat, arm, hueso='spine_03', uv=TELA)
    t = redondeada((W * 1.035, F_ * 1.06, H_ * 1.025), 2.9, 23, .0045, 3., .10); caida = lambda x: H_ * (.13 - .30 * (1 - min(1, abs(x) / (W * .5)) ** 2) ** .8 * .55)
    bmesh.ops.delete(t, geom=[v for v in t.verts if v.co.z < caida(v.co.x) or v.co.y < -F_ * .36], context='VERTS'); bmesh.ops.solidify(t, geom=t.faces[:], thickness=.005); poner('M', t, lugar(0, 0, 0), mat, arm, hueso='spine_03', uv=TELA)
    # Faja del medio, de arriba abajo
    superficie = redondeada((W, F_, H_), 2.9, 15, .0045, 3., .10); bmesh.ops.triangulate(superficie, faces=superficie.faces[:]); arbol_m = BVHTree.FromBMesh(superficie); superficie.free()
    for x, ancho in ((0, .046), (-.135, .020), (.135, .020)):
        filas = []
        for i in range(17):
            a = math.radians(78 - 146 * i / 16); d = Vector((0, math.cos(a), math.sin(a))); f = []
            for s in (-1, 1): h, n, *_ = arbol_m.ray_cast(Vector((x + s * ancho / 2, 0, 0)) + d * .6, -d, 1.); f.append(h + n * (.016 if x == 0 else .013))
            filas.append(f)
        t = anillo(filas, False); bmesh.ops.recalc_face_normals(t, faces=t.faces); bmesh.ops.solidify(t, geom=t.faces[:], thickness=.004); poner('M', t, lugar(0, 0, 0), mat if x == 0 else lona, arm, hueso='spine_03')
    for x in (-.108, .108): poner('M', bolsa((.150, .078, .200), .36, 4., 2, 50. + x * 9, .006, .004), lugar(x, F_ * .425, -.095) @ Matrix.Rotation(-x * 1.4, 4, 'Z') @ Matrix.Rotation(-.05, 4, 'X'), mat, arm, hueso='spine_03', uv=TELA)
    for s in (-1, 1): poner('M', bolsa((.150, .070, .200), .36, 4., 1, 60. + s, .006, .004), marco(C + Vector((s * W * .435, .008, -.095)), Vector((s, .10, 0))), mat, arm, hueso='spine_03', uv=TELA)
    # Breteles: de arriba de la mochila, por el hombro y la axila, de vuelta abajo
    for s in (-1, 1):
        pts = [C + Vector((s * .115, -F_ * .30, H_ * .40))]
        cima, n, *_ = arbol.ray_cast(Vector((s * .128, .02, 2)), Vector((0, 0, -1)), 2); pts += [cima + Vector((0, .045, .018)), cima + Vector((0, 0, .014))]
        for i in range(1, 11):
            h, n, *_ = arbol.ray_cast(Vector((s * (.128 + .012 * i / 10), -.6, cima.z - .02 - .026 * i)), Vector((0, 1, 0)), .9)
            if h: pts.append(h + n * .013)
        for g in (62, 78, 94, 112, 130):
            d = Vector((s * math.sin(math.radians(g)), -math.cos(math.radians(g)), 0)); zz = pts[12 if len(pts) > 12 else -1].z if g == 62 else zz - .020; h, n, *_ = arbol.ray_cast(Vector((0, .02, zz)), d, .5)
            if h: pts.append(h + d * .012)
        pts.append(C + Vector((s * .15, -F_ * .28, -H_ * .33))); cinta('M', pts, arbol, .048, .009, lona, arm, hueso='spine_03')
    todas = [o for o in bpy.data.objects if o not in antes]; bpy.ops.object.select_all(action='DESELECT')
    for o in todas: o.select_set(True)
    bpy.context.view_layer.objects.active = todas[0]; bpy.ops.object.join(); todas[0].name = 'Mochila'
