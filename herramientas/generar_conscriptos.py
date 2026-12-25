"""La gente del cuartel, capítulo cuatro: Beto, Ramón, dos conscriptos de la fila, Sosa, el peluquero y Martín en el sillón.
Uso: python generar_conscriptos.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [beto|ramon|fila_1|fila_2|sosa|peluquero|martin_81]"""
import math
import bpy, bmesh
from mathutils import Vector, Matrix, noise
import personajes
from personajes import QUIEN, importar, tela, partes, solo, tejer, esqueleto, girar, brazo, pararse, grabar, act, sonreir
from generar_vecinos import vestir, tenir, sin_acciones, acampanar, acomodar, achicar, exportar

VERDE = (.052, .062, .030)      # verde oliva del boceto del uniforme (docs/referencias/uniforme_malvinas.jpg)
CAMINAN = ('Quieto', 'Hablar', 'Caminar')


def pieza(nombre, bm, mat, arm, hueso):
    """Malla nueva atada entera a un hueso."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free(); me.materials.append(mat); me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(40))
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); o.parent = arm
    o.vertex_groups.new(name=hueso).add(range(len(me.vertices)), 1., 'REPLACE'); o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    return o


def centro_ojos(P): return sum((v.co for v in P['Ojos'].data.vertices), Vector()) / len(P['Ojos'].data.vertices)


def uniforme(quien):
    """Camisa y pantalón verde oliva metido en los borceguíes, sobre el cuerpo de quien."""
    otro, Q = importar('vecino_mayor'); arm, P = importar(quien); sin_acciones(arm); sin_acciones(otro)
    A, D = otro.data.bones, arm.data.bones; k = D['head'].head_local.z / A['head'].head_local.z
    ropa = Q['Ropa']; nombres = {g.index: g.name for g in ropa.vertex_groups}
    for v in ropa.data.vertices:
        p = Vector(); t = 0
        for g in v.groups:
            h = nombres[g.group]
            if h in A and h in D: p += (D[h].head_local + (v.co - A[h].head_local) * k) * g.weight; t += g.weight
        v.co = p / t
    ropa.data.update(); ropa.parent = arm
    for m in ropa.modifiers:
        if m.type == 'ARMATURE': m.object = arm
    bpy.data.objects.remove(P.pop('Ropa')); Q.pop('Ropa')
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        if a.name.endswith('.001'): bpy.data.actions.remove(bpy.data.actions[a.name[:-4]]); a.name = a.name[:-4]
    arriba, abajo = partes(ropa)[:2]; camisa = solo(ropa, arriba, 'Camisa'); pantalon = solo(ropa, abajo, 'Pantalon'); bpy.data.objects.remove(ropa)
    # El pantalón se junta en el tobillo, adentro del borceguí
    for v in pantalon.data.vertices:
        for l in 'lr':
            b = D[f'calf_{l}']; q = D[f'foot_{l}'].head_local
            if (v.co.x > 0) == (l == 'l') and v.co.z < q.z + .24:
                t = min(1, (q.z + .24 - v.co.z) / .10); eje = q.lerp(b.head_local, max(0, (v.co.z - q.z) / (b.head_local.z - q.z))); f = 1 + .10 * math.sin(math.pi * min(1, t * 1.2)) - .42 * t
                v.co.x = eje.x + (v.co.x - eje.x) * f; v.co.y = eje.y + (v.co.y - eje.y) * f; v.co.z = max(v.co.z, q.z + .06)
    tejer(camisa, tela('uniforme', None, 'lona_normal', .95, VERDE), .5, .006); tejer(pantalon, tela('uniforme_abajo', None, 'lona_normal', .95, tuple(c * .85 for c in VERDE)), .5, .005)
    negro = tela('borcegui', None, 'camisa_normal', .42, (.012, .011, .010)); q = D['foot_l'].head_local
    for l, s in (('l', 1), ('r', -1)):
        bm = bmesh.new(); f = D[f'foot_{l}'].head_local; filas = []
        for z, r in ((-.02, .052), (.03, .050), (.08, .055), (.13, .064), (.19, .070), (.193, .062)):
            c = D[f'calf_{l}'].head_local; e = f.lerp(c, z / (c.z - f.z))
            filas.append([bm.verts.new((e.x + r * .92 * math.cos(a), e.y + .006 + r * 1.12 * math.sin(a), f.z + z)) for a in (2 * math.pi * i / 24 for i in range(24))])
        for i in range(5):
            for j in range(24): bm.faces.new((filas[i][j], filas[i][(j + 1) % 24], filas[i + 1][(j + 1) % 24], filas[i + 1][j]))
        pieza('Cana', bm, negro, arm, f'calf_{l}')
    tenir(P['Zapatillas'], (.10, .09, .08))
    return arm, P, camisa, pantalon, negro


def sosa():
    """Suboficial, con cinturón y gorra. Sin insignias ni nombre de fuerza."""
    arm, P, camisa, pantalon, negro = uniforme('oficinista'); D = arm.data.bones
    # Cinturón y gorra
    z = D['pelvis'].head_local.z + .075; V = [v.co for v in camisa.data.vertices if abs(v.co.z - z) < .03] + [v.co for v in pantalon.data.vertices if abs(v.co.z - z) < .03]; bm = bmesh.new(); filas = [[], []]
    for j in range(40):
        d = Vector((math.cos(2 * math.pi * j / 40), math.sin(2 * math.pi * j / 40), 0)); r = max(d.x * v.x + d.y * (v.y - .0) for v in V if abs(v.x) < .24) + .004
        for i in (0, 1): filas[i].append(bm.verts.new((d.x * r, d.y * r, z - .022 + .044 * i)))
    for j in range(40): bm.faces.new((filas[0][j], filas[0][(j + 1) % 40], filas[1][(j + 1) % 40], filas[1][j]))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.005); pieza('Cinturon', bm, negro, arm, 'pelvis')
    ojos = centro_ojos(P); C = [v.co for v in P['Cuerpo'].data.vertices if v.co.z > ojos.z + .02] + [v.co for v in P['Pelo'].data.vertices if v.co.z > ojos.z + .02]; c = Vector((0, ojos.y + .09, 0)); bm = bmesh.new(); filas = []
    borde = ojos.z + .052
    def r_en(d, z): return max(((v.x - c.x) * d.x + (v.y - c.y) * d.y) for v in C if abs(v.z - z) < .02) + .006
    alto = max(v.z for v in C)
    for z, k, sube in ((borde, 1, 0), (borde + .012, 1.03, 0), (borde + .045, 1.04, 0), (alto + .008, .98, 1), (alto + .020, .80, 1), (alto + .022, .35, 1), (alto + .018, .02, 1)):
        fila = []
        for j in range(40):
            d = Vector((math.cos(2 * math.pi * j / 40), math.sin(2 * math.pi * j / 40), 0)); r = r_en(d, borde + .012) * k
            fila.append(bm.verts.new((c.x + d.x * r, c.y + d.y * r, z - .012 * d.y * (0 if sube == 0 else 1) + .004 * noise.noise(Vector((d.x * 3, d.y * 3, z * 20))))))
        filas.append(fila)
    for i in range(len(filas) - 1):
        for j in range(40): bm.faces.new((filas[i][j], filas[i][(j + 1) % 40], filas[i + 1][(j + 1) % 40], filas[i + 1][j]))
    v0 = []; rr = r_en(Vector((0, -1, 0)), borde + .012)
    for i in range(5):
        t = i / 4; v0.append([bm.verts.new((math.sin(a) * (r_en(Vector((math.sin(a), -math.cos(a), 0)), borde + .012) + .055 * t * math.cos(a * 1.15)), c.y - math.cos(a) * (r_en(Vector((math.sin(a), -math.cos(a), 0)), borde + .012) + .062 * t * math.cos(a * 1.15)), borde + .006 - .020 * t - .012 * (a / 1.1) ** 2 * t)) for a in (-1.15 + 2.3 * j / 20 for j in range(21))])
    vis = [bm.faces.new((v0[i][j], v0[i][j + 1], v0[i + 1][j + 1], v0[i + 1][j])) for i in range(4) for j in range(20)]
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003); g = pieza('Gorra', bm, tela('gorra', None, 'lona_normal', .95, VERDE), arm, 'head'); tejer(g, g.data.materials[0], .4, 0.)
    pelo = P['Pelo']; bm = bmesh.new(); bm.from_mesh(pelo.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > borde + .012], context='VERTS'); bm.to_mesh(pelo.data); bm.free()
    acomodar(arm); achicar(1024); exportar(arm, CAMINAN)


def maquina(mano, c, apunta):
    """Máquina de cortar el pelo, en la mano del peluquero."""
    bm = bmesh.new(); q = Vector((0, 0, 1)).rotation_difference(Vector(apunta)).to_matrix().to_4x4()
    for z, r in ((0, .021),):
        bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=.017, radius2=.022, depth=.13)
    n = len(bm.verts); bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation((0, 0, .078)) @ Matrix.Diagonal((.046, .012, .030, 1)))
    bmesh.ops.transform(bm, matrix=mano.inverted() @ Matrix.Translation(c) @ q, verts=bm.verts)
    return bm


# Dónde queda la cabeza de Martín, en el sistema del peluquero: él está parado detrás del sillón
CABEZA = Vector((0, -.43, 1.285))


def peluquero():
    arm, P = importar('cocinero'); sin_acciones(arm); ropa = P.pop('Ropa'); a, b = sorted(partes(ropa)[:2], key=lambda I: -sum(ropa.data.vertices[i].co.z for i in I) / len(I))
    remera = solo(ropa, a, 'Remera'); mono = solo(ropa, b, 'Mono'); bpy.data.objects.remove(ropa)
    tejer(remera, tela('remera', None, 'camisa_normal', .95, (.62, .60, .55)), .12, .004); tejer(mono, tela('mono', None, 'lona_normal', .95, VERDE), .5, .004); tenir(P['Zapatillas'], (.10, .09, .08)); tenir(P['Pelo'], (.35, .3, .27))
    acomodar(arm); esqueleto(arm); B = personajes.B; q = bpy.data.actions['Quieto']; arm.animation_data.action = q; arm.animation_data.action_slot = q.slots[0]; bpy.context.scene.frame_set(0); act()
    parado = {x.name: x.matrix_basis.copy() for x in B}; arm.animation_data.action = None
    def pose(k, n=60):
        """La derecha pasa la máquina de la nuca a la frente; la izquierda sostiene la cabeza."""
        for m, x in parado.items(): B[m].matrix_basis = x
        act(); pararse(.13, .04, -.02)
        for h, p in (('spine_01', 3), ('spine_02', 3), ('spine_03', 3)): girar(h, (1, 0, 0), p)
        girar('neck_01', (1, 0, 0), 5); girar('head', (1, 0, 0), 16); girar('head', (0, 0, 1), -6)
        t = k / n; pasa = min(1, t / .72); pasa = pasa * pasa * (3 - 2 * pasa); ang = math.radians(55 - 112 * pasa); vuelve = max(0, (t - .72) / .28); vuelve = vuelve * vuelve * (3 - 2 * vuelve); alza = math.sin(math.pi * vuelve) * .06
        if t > .72: ang = math.radians(-57 + 112 * vuelve)
        n = Vector((0, math.sin(ang), math.cos(ang))); avanza = Vector((0, -math.cos(ang), math.sin(ang))); punto = CABEZA + Vector((-.035, 0, 0)) + n * (.106 + alza)
        # El puño agarra la máquina desde arriba, con el pulgar para adelante
        eje = (avanza * .92 - n * .38).normalized(); centro = punto - eje * .095; arriba = (n - eje * n.dot(eje)).normalized(); lado = Vector((1, 0, 0))
        dedos = (lado * .45 - arriba * .9).normalized(); palma = (lado * .9 + arriba * .45).normalized()
        brazo('r', centro - palma * .030 - dedos * .105, (-1, .25, -.25), dedos, palma, (58, 62, 40))
        brazo('l', CABEZA + Vector((.150, .055, .010)), (1, .3, -.6), (-.25, -.85, .35), (-1, 0, .05), (10, 14, 10), 4)
        return centro, eje
    centro, eje = pose(20); mano = B['hand_r'].matrix @ arm.data.bones['hand_r'].matrix_local.inverted()
    pieza('Maquina', maquina(mano, centro, eje), tela('maquina', None, None, .3, (.05, .05, .055)), arm, 'hand_r')
    grabar('Cortar', 60, 3, pose); achicar(1024); exportar(arm, ('Quieto', 'Cortar'))


def rapar(P):
    """Rapado: la piel debajo del pelo, apenas por afuera, con el borde esfumado en el color de vértice."""
    cuerpo, pelo = P['Cuerpo'], P['Pelo']; ojos = centro_ojos(P); from mathutils.kdtree import KDTree
    kd = KDTree(len(pelo.data.vertices))
    for i, v in enumerate(pelo.data.vertices): kd.insert(v.co, i)
    kd.balance()
    def cubre(p):
        """1 donde hay pelo; 0 en la cara, las orejas y el cuello."""
        frente = (p.z - (ojos.z + .062 + max(0, .020 - abs(p.y - ojos.y)) * .2)) / .012 if p.y < ojos.y + .055 else (p.z - (ojos.z - .010)) / .016 if p.y < ojos.y + .075 else (p.z - (ojos.z + .022)) / .014 if p.y < ojos.y + .115 else (p.z - (ojos.z - .050)) / .020
        return max(0, min(1, frente)) * max(0, min(1, (.034 - kd.find(p)[2]) / .012))
    idx = [v.index for v in cuerpo.data.vertices if cubre(v.co) > 0]
    vecinos = {i for e in cuerpo.data.edges for i in e.vertices if set(e.vertices) & set(idx)}
    r = solo(cuerpo, vecinos, 'Rapado'); bm = bmesh.new(); bm.from_mesh(r.data); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True); bm.normal_update(); capa = bm.verts.layers.float_color.new('Color')
    for v in bm.verts: k = cubre(v.co); v[capa] = (k, k, k, 1)
    for v in bm.verts: v.co += v.normal * .0016
    bm.to_mesh(r.data); bm.free(); r.data.materials.clear(); r.data.materials.append(tela('rapado', None, None, .9, (.05, .04, .03))); r.data.shade_smooth()
    r.data.color_attributes.active_color = r.data.color_attributes['Color']; r.data.color_attributes.render_color_index = 0


ASIENTO = .50


def martin():
    """Martín a los 18, sentado y con la capa blanca. Solo se lo ve en el espejo."""
    arm, P = importar('ema'); sin_acciones(arm); tenir(P['Pelo'], (.30, .21, .16)); tenir(P['Cuerpo'], (.88, .91, .94))
    otro, Q = importar('vecino_mayor'); sin_acciones(otro); a = next(x for x in bpy.data.actions if x.name.split('.')[0] == 'Sentado')
    otro.animation_data.action = a; otro.animation_data.action_slot = a.slots[0]; bpy.context.scene.frame_set(int(a.frame_range[0])); act()
    base = {b.name: Matrix.LocRotScale(None, b.matrix_basis.to_quaternion(), None) for b in otro.pose.bones}
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
    cuerpo, pelo = P['Cuerpo'], P['Pelo']; ojos = centro_ojos(P); rapar(P)
    # Segunda UV del pelo: por dónde va la máquina. U = de oreja a oreja; V = de la frente a la nuca
    corte = pelo.data.uv_layers.new(name='Corte'); eje_pelo = Vector((0, ojos.y + .085, ojos.z + .015))
    for l in pelo.data.loops:
        v = pelo.data.vertices[l.vertex_index].co - eje_pelo; corte.data[l.index].uv = (min(.999, max(0, (v.x + .095) / .19)), 1 - min(1, max(0, (math.degrees(math.atan2(v.y, v.z)) + 100) / 240)))
    esqueleto(arm); B = personajes.B
    def pose(k, n=120):
        for m, x in base.items(): B[m].matrix_basis = x
        act(); aire = .5 - .5 * math.cos(2 * math.pi * k / n)
        m = B['pelvis'].matrix.copy(); m.translation = Vector((0, 0, ASIENTO + .10)); B['pelvis'].matrix = m; act()
        # La espalda contra el respaldo y la cara derecha
        d = B['head'].matrix.translation - B['pelvis'].matrix.translation; inc = math.degrees(math.atan2(-d.y, d.z)); girar('spine_01', (1, 0, 0), -inc + 3 - .5 * aire)
        f = (B['head'].matrix @ arm.data.bones['head'].matrix_local.inverted()).to_3x3() @ Vector((0, -1, 0)); girar('head', (1, 0, 0), math.degrees(math.atan2(f.z, -f.y)) + 0)
    pose(0); act()
    # La capa: cae desde el cuello por afuera de todo el cuerpo
    ver = bpy.context.evaluated_depsgraph_get(); pts = []
    for n in ('Cuerpo', 'Ropa'):
        e = P[n].evaluated_get(ver); me = e.to_mesh(); pts += [P[n].matrix_world @ v.co for v in me.vertices]; e.to_mesh_clear()
    cuello = B['neck_01'].matrix.translation.copy(); eje = Vector((0, cuello.y - .02, 0)); arriba = cuello.z + .045; N, M = 72, 26; bm = bmesh.new(); filas = []; antes = [0.] * N
    pts = [p for p in pts if p.z < cuello.z + .02]
    cubierto = {v.index for v in cuerpo.data.vertices if (B['head'].matrix @ arm.data.bones['head'].matrix_local.inverted() @ v.co).z < cuello.z + .014 or v.co.z < arm.data.bones['neck_01'].head_local.z - .03}
    resto = bmesh.new(); resto.from_mesh(cuerpo.data); bmesh.ops.delete(resto, geom=[v for v in resto.verts if v.index in cubierto], context='VERTS'); resto.to_mesh(cuerpo.data); resto.free()
    for n in ('Ropa', 'Zapatillas'): bpy.data.objects.remove(P.pop(n))
    # Tela tirante de los hombros a las rodillas: la envolvente del cuerpo sentado, vista desde el cuello
    from mathutils.bvhtree import BVHTree
    casco = bmesh.new()
    for p in pts[::3]:
        if p.z < cuello.z - .02: casco.verts.new(p)
    bmesh.ops.convex_hull(casco, input=casco.verts); arbol = BVHTree.FromBMesh(casco)
    for i in range(M + 1):
        z = arriba - (arriba - .36) * (i / M) ** 1.25; fila = []
        for j in range(N):
            a = 2 * math.pi * j / N; d = Vector((math.cos(a), math.sin(a), 0)); toca = arbol.ray_cast(eje + Vector((0, 0, z)) + d * 2, -d, 2)[0]
            fila.append(max(antes[j] - .002, .066 + .05 * i / M, (toca - eje).dot(d) + .018 if toca else 0)); antes[j] = fila[-1]
        for _ in range(4): fila = [(fila[j - 1] + 2 * fila[j] + fila[(j + 1) % N]) / 4 for j in range(N)]
        filas.append([bm.verts.new((eje.x + math.cos(2 * math.pi * j / N) * (r + .013 * (i / M) * math.sin(j * 1.05 + .5 * math.sin(j * .3))), eje.y + math.sin(2 * math.pi * j / N) * (r + .013 * (i / M) * math.sin(j * 1.05 + .5 * math.sin(j * .3))), z)) for j, r in enumerate(fila)])
    for i in range(M):
        for j in range(N): bm.faces.new((filas[i][j], filas[i][(j + 1) % N], filas[i + 1][(j + 1) % N], filas[i + 1][j]))
    inv = (B['spine_03'].matrix @ arm.data.bones['spine_03'].matrix_local.inverted()).inverted(); bmesh.ops.transform(bm, matrix=inv, verts=bm.verts)
    t = pieza('Capa', bm, tela('capa', None, 'camisa_normal', .9, (.66, .66, .64)), arm, 'spine_03'); tejer(t, t.data.materials[0], .12, 0.)
    ojo = B['head'].matrix @ arm.data.bones['head'].matrix_local.inverted() @ ojos; print('OJOS', [round(v, 3) for v in ojo])
    grabar('Sentado81', 120, 6, pose); achicar(2048); exportar(arm, ('Sentado81',))


if QUIEN == 'beto': vestir('lucho', 'lana_bordo', (.04, .045, .06), pelo=(.55, .45, .4), ancho=1.35, sonrisa=.7, largas=True, acciones=CAMINAN)
elif QUIEN == 'ramon': vestir('pibe', 'lana_gris', (.085, .07, .05), pelo=(.5, .45, .42), piel=(.66, .60, .56), ancho=1.2, largas=True, acciones=CAMINAN)
elif QUIEN == 'fila_1': vestir('pibe', 'lana_azul', (.05, .05, .06), 'ema', 1.03, pelo=(.35, .25, .18), ancho=1.3, largas=True, acciones=CAMINAN)
elif QUIEN == 'fila_2': vestir('ema', 'lana_mostaza', (.03, .05, .1), 'cocinero', .97, pelo=(.4, .35, .3), ancho=1.4, acciones=CAMINAN)
elif QUIEN == 'sosa': sosa()
elif QUIEN == 'peluquero': peluquero()
elif QUIEN == 'martin_81': martin()
