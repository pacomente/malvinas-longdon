"""La gente de la cuadra, capítulo cuatro, de noche: Ramón sentado en el borde de la cama, Beto acostado que se asoma, los que duermen y las manos de Martín con un papel.
Uso: python generar_gente_cuadra.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [ramon_cuadra|beto_cuadra|dormido_1|dormido_2|dormido_3|cama_hecha|manos_papel|borcegos]
En los acostados el origen es el medio del colchón, arriba; la cabecera queda hacia +Y y el frente de Beto hacia +X."""
import math, random
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
import personajes
from personajes import BASE, SALIDA, QUIEN, importar, tela, tejer, solo, esqueleto, girar, brazo, pierna, act, largo, sonreir
from generar_vecinos import tenir, achicar, sin_acciones
from generar_conscriptos import uniforme, rapar, pieza, centro_ojos
from generar_soldado import grabar, exportar, limpiar, suave

LARGO, ANCHO = 1.88, .78
FRISA = (.50, .47, .39)
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
random.seed(QUIEN)


# --- Vestir

def de_noche(base, piel, sonrisa=0.):
    """Camiseta clara, pantalón de fajina y zapatillas oscuras, sin borceguíes. Rapado."""
    arm, P, camisa, pantalon, _ = uniforme(base)
    for o in [o for o in bpy.data.objects if o.name.startswith('Cana')]: bpy.data.objects.remove(o)
    camisa.data.materials.clear(); camisa.data.materials.append(tela('frisa', None, 'camisa_normal', 1., FRISA)); tejer(camisa, camisa.data.materials[0], .12, 0.)
    rapar(P); bpy.data.objects.remove(P.pop('Pelo')); tenir(P['Cuerpo'], piel); P['Camisa'], P['Pantalon'] = camisa, pantalon
    cuerpo = P['Cuerpo']; grupos = {g.index: g.name for g in cuerpo.vertex_groups}; bm = bmesh.new(); bm.from_mesh(cuerpo.data); bm.verts.ensure_lookup_table(); fuera = []
    for v in cuerpo.data.vertices:
        h = grupos[max(v.groups, key=lambda g: g.weight).group] if v.groups else ''; mano = arm.data.bones['hand_l' if v.co.x > 0 else 'hand_r'].head_local
        if h.startswith(('upperarm', 'lowerarm')) and (v.co - mano).length > .075: fuera.append(bm.verts[v.index])
    bmesh.ops.delete(bm, geom=fuera, context='VERTS'); bm.to_mesh(cuerpo.data); bm.free()
    if sonrisa: P['Cuerpo'].shape_key_add(name='Basis'); sonreir(P, sonrisa, P['Cuerpo'].shape_key_add(name='Sonrisa', from_mix=False).data)
    esqueleto(arm); sin_acciones(arm); achicar(1024); act()
    return arm, P


def acostar(roll, y_cabeza=.70, hunde=.035):
    """El cuerpo entero acostado. roll: 0 boca arriba, 90 de costado mirando a +X, -90 mirando a -X, 180 boca abajo."""
    limpiar(); b = personajes.B['pelvis']; cab = personajes.arm.data.bones['head'].head_local
    R = Matrix.Rotation(math.radians(roll), 4, 'Y') @ Matrix.Rotation(-math.pi / 2, 4, 'X')
    m = b.matrix.copy(); b.matrix = R @ Matrix.Translation(-Vector((0, cab.y, cab.z))) @ m; act()
    m = b.matrix.copy(); m.translation += Vector((0, y_cabeza - personajes.B['head'].matrix.translation.y, 0)); b.matrix = m; act()


def puntos(P, nombres=('Cuerpo', 'Camisa', 'Pantalon', 'Zapatillas')):
    """Triángulos del cuerpo en la postura de ahora."""
    ver = bpy.context.evaluated_depsgraph_get(); V, T = [], []
    for n in nombres:
        e = P[n].evaluated_get(ver); me = e.to_mesh(); me.calc_loop_triangles(); k = len(V); V += [P[n].matrix_world @ v.co for v in me.vertices]; T += [tuple(k + i for i in t.vertices) for t in me.loop_triangles]; e.to_mesh_clear()
    return V, T


def apoyar(P, hunde=.03):
    """Lo baja hasta que se hunde un poco en el colchón."""
    z = min(v.z for v in puntos(P)[0]); b = personajes.B['pelvis']; m = b.matrix.copy(); m.translation.z -= z + hunde; b.matrix = m; act()


# --- Ropa de cama

def malla_suelta(nombre, bm, mat):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free(); me.materials.append(mat); me.shade_smooth()
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); return o


def almohada(cx, cy, apoyo=None, alta=1.):
    """apoyo: (x, y) donde se hunde la cabeza."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=9, use_grid_fill=True); f = random.uniform(0, 50)
    for v in bm.verts:
        x, y, z = v.co; r = (1 - abs(x) ** 4) * (1 - abs(y) ** 4); q = Vector((cx + x * .31 * (1 - .06 * y * y), cy + y * .19 * (1 - .06 * x * x), .004 + alta * .052 * (1 + z * (.10 + .90 * max(0, r) ** .45))))
        q.z += .010 * noise.noise(Vector((q.x * 9, q.y * 9, f))) * max(0, z)
        if apoyo and z > 0: q.z = max(.02, q.z - .055 * math.exp(-((q.x - apoyo[0]) ** 2 + (q.y - apoyo[1]) ** 2) / .012))
        v.co = q
    capa = bm.loops.layers.uv.verify()
    for c in bm.faces:
        for l in c.loops: l[capa].uv = (l.vert.co.x / .14, l.vert.co.y / .14)
    return malla_suelta('Almohada', bm, tela('funda', None, 'camisa_normal', 1., (.50, .49, .44)))


def frazada(cuerpo, tope, arruga=1.):
    """Frazada gris metida bajo el colchón, con la sábana doblada arriba. cuerpo: (vértices, triángulos) o None. tope: hasta dónde llega hacia la cabecera; puede ser una función de X."""
    tope_en = tope if callable(tope) else lambda x: tope
    NX, NY = 44, 76; arbol = BVHTree.FromPolygons(*cuerpo) if cuerpo else None; f = random.uniform(0, 50); abajo = -LARGO / 2 - .01
    xs = np.linspace(-ANCHO / 2, ANCHO / 2, NX + 1); H = np.zeros((NX + 1, NY + 1)); yy = np.zeros_like(H)
    for i, x in enumerate(xs):
        for j in range(NY + 1):
            y = abajo + (tope_en(x) - abajo) * j / NY; yy[i, j] = y
            if arbol:
                t = arbol.ray_cast(Vector((x, y, 1.2)), Vector((0, 0, -1)))[0]; H[i, j] = max(0, t.z) if t else 0
    # La tela no sigue cada hueco: queda tirante entre lo que la levanta
    toca = H + .010; h = toca.copy(); h[0] = h[-1] = .004
    for _ in range(260):
        m = h.copy(); m[1:-1, 1:-1] = (h[:-2, 1:-1] + h[2:, 1:-1] + h[1:-1, :-2] + h[1:-1, 2:]) / 4 - .0005; m[1:-1, -1] = m[1:-1, -2]; m[1:-1, 0] = .004; h = np.maximum(m, toca)
    for _ in range(3): h[1:-1, 1:-1] = (h[1:-1, 1:-1] * 2 + h[:-2, 1:-1] + h[2:, 1:-1] + h[1:-1, :-2] + h[1:-1, 2:]) / 6
    cae = 4; filas = list(range(-cae, NX + 1 + cae))
    def punto(i, j, alza=0.):
        k = min(max(i, 0), NX); fuera = max(0, -i, i - NX); s = -1 if i < 0 else 1; x, y = xs[k], yy[k, j]
        p = Vector((x * 2.2, y * 2.2, f)); z = h[k, j] + alza + arruga * .012 * (abs(noise.noise(p)) + .5 * abs(noise.noise(p * 2.6))) * min(1, (ANCHO / 2 - abs(x)) / .08)
        if fuera: x += s * (.012 + alza + .006 * math.sin(y * 17 + f)); z = z - .034 * fuera + .008
        return Vector((x, y, z))
    def armar(nombre, j0, j1, alza, mat, uv):
        bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); V = [[bm.verts.new(punto(i, j, alza)) for j in range(j0, j1 + 1)] for i in filas]
        for a in range(len(filas) - 1):
            for b in range(j1 - j0):
                c = bm.faces.new((V[a][b], V[a + 1][b], V[a + 1][b + 1], V[a][b + 1])); c.smooth = True
                for l, (u, v) in zip(c.loops, ((a, b), (a + 1, b), (a + 1, b + 1), (a, b + 1))): l[capa].uv = (u * ANCHO / NX / uv, (v + j0) * LARGO / NY / uv)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if sum(c.normal.z for c in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.007); me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free(); me.materials.append(mat); me.shade_smooth(); o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); return o
    armar('Frazada', 0, NY - 2, 0., tela('frazada', None, 'lona_normal', 1., (.105, .115, .105)), .45); armar('Sabana', NY - 6, NY, .007, tela('sabana', None, 'camisa_normal', 1., (.52, .51, .46)), .14)


def guardar_quieto():
    """Aplica la postura y exporta sin esqueleto."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        if any(m.type == 'ARMATURE' for m in o.modifiers):
            o.shape_key_clear(); o.select_set(True); bpy.context.view_layer.objects.active = o
            for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
            M = o.matrix_world.copy(); o.parent = None; o.matrix_world = M; o.select_set(False)
    for o in [o for o in bpy.data.objects if o.type == 'ARMATURE']: bpy.data.objects.remove(o)
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=False, export_image_format='AUTO')


def recortar(P, y, posturas=(lambda: None,)):
    """Tira lo que en todas las posturas queda tapado, más abajo de y."""
    for n in ('Cuerpo', 'Camisa'):
        o = P[n]; asoma = set()
        for posar in posturas: posar(); asoma |= {i for i, v in enumerate(puntos(P, (n,))[0]) if v.y > y}
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in asoma], context='VERTS'); bm.to_mesh(o.data); bm.free()


def dormido(base, piel, roll, corrido, pierna_doblada, tope):
    """Acostado, tapado hasta el hombro y con los ojos cerrados."""
    arm, P = de_noche(base, piel); B = personajes.B; acostar(roll); k = math.radians(roll)
    frente = Vector((math.sin(k), 0, math.cos(k))); eje = Vector((math.cos(k), 0, -math.sin(k)))      # hacia dónde mira y su izquierda
    for s, q in (('l', 1), ('r', .8)): girar(f'thigh_{s}', eje, -pierna_doblada * q); girar(f'calf_{s}', eje, pierna_doblada * 1.5 * q)
    for h, g in (('spine_01', 5), ('spine_02', 6), ('spine_03', 6), ('neck_01', 6), ('head', 4)): girar(h, eje, g * (1 if abs(roll) > 40 else 0))
    if abs(roll) <= 40: girar('head', Y, 28)
    pecho = B['spine_03'].matrix.translation
    for s, q in (('l', 1), ('r', -1)): brazo(s, pecho + frente * .26 + eje * q * .10 - Vector(Y) * (.10 + .05 * q), eje * q - Vector(Y), Vector(Y) * .7 - eje * q * .4, -frente, (20, 30, 20))
    m = B['pelvis'].matrix.copy(); m.translation.x += corrido - B['spine_02'].matrix.translation.x; B['pelvis'].matrix = m; act(); apoyar(P)
    # La cabeza queda sobre la almohada
    for _ in range(4):
        c = B['head'].matrix.translation + Vector(Y) * .06; baja = (.085 if abs(roll) <= 40 else .12) - min(v.z for v in puntos(P, ('Cuerpo',))[0] if v.y > c.y - .02)
        if baja > 0: girar('neck_01', X, 150 * baja)
        else: girar('spine_03', X, 70 * baja); girar('neck_01', X, 90 * baja)
    c = B['head'].matrix.translation + Vector(Y) * .06; print('cabeza', tuple(round(v, 2) for v in c), 'falta', round(baja, 3))
    if tope is None: tope = B['neck_01'].matrix.translation.y - .035
    frazada(puntos(P), tope); almohada(c.x * .6, c.y + .02, (c.x, c.y), 1 if abs(roll) <= 40 else 1.45); recortar(P, tope - .07)
    # Ojos cerrados: el globo toma el color del párpado
    piel_ojo = tela('parpado', None, None, .7, tuple(v * .8 for v in (.36 * piel[0], .19 * piel[1], .13 * piel[2]))); o = P['Ojos']; o.data.materials.clear(); o.data.materials.append(piel_ojo)
    e = centro_ojos(P)
    for l in (1, -1):
        I = [v for v in o.data.vertices if v.co.x * l > 0]; d = sum((v.co for v in I), Vector()) / len(I)
        for v in I: v.co = d + (v.co - d) * 1.045
    if 'Pestanas' in P: bpy.data.objects.remove(P.pop('Pestanas'))
    for n in ('Pantalon', 'Zapatillas'): bpy.data.objects.remove(P.pop(n))
    print(sorted(P)); guardar_quieto()


# --- Ramón

def papel(nombre, ancho, alto, comba=.012, n=14):
    """Hoja con la textura entera, apenas combada y con la marca de los dobleces. De pie, de frente a -Y."""
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); V = []
    for i in range(n + 1):
        for j in range(n + 1):
            u, v = i / n, j / n; pliegue = .004 * (abs((v * 3) % 1 - .5) * 2) ** 3; V.append(bm.verts.new(((u - .5) * ancho, comba * (4 * (u - .5) ** 2) - pliegue, (v - .5) * alto)))
    for i in range(n):
        for j in range(n):
            q = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)); c = bm.faces.new([V[a * (n + 1) + b] for a, b in q]); c.smooth = True
            for l, (a, b) in zip(c.loops, q): l[capa].uv = (a / n, b / n)
    m = bpy.data.materials.new('papel'); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (.62, .60, .52, 1); b.inputs['Roughness'].default_value = .9
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free(); me.materials.append(m); o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o); return o


ALTO_CAMA = .50


def ramon():
    """Sentado en el borde, con la carta. El origen está en el piso, justo debajo del borde de la cama; mira a -Y."""
    arm, P = de_noche('pibe', (.66, .60, .56)); B = personajes.B; tobillo = arm.data.bones['foot_l'].head_local.z
    def sentado(t, dobla, dura=4.0):
        limpiar(); aire = .5 - .5 * math.cos(2 * math.pi * t / dura); m = B['pelvis'].matrix.copy(); m.translation = Vector((0, .10, ALTO_CAMA + .085)); B['pelvis'].matrix = m; act(); girar('pelvis', X, -4)
        for s, k in (('l', 1), ('r', -1)): pierna(s, Vector((k * .13, -.40 + k * .05, tobillo)))
        for h, p in (('spine_01', .4), ('spine_02', .35), ('spine_03', .25)): girar(h, X, dobla * p - 1.1 * aire * (h == 'spine_02'))
        return math.sin(2 * math.pi * t / dura)
    rod = lambda s: B[f'calf_{s}'].matrix.translation.copy()
    CARTA = {}
    def izquierda_en_la_rodilla(): c = rod('l'); brazo('l', c + Vector((.0, .10, .125)), (1, .4, 0), (-.25, -.9, -.25), (0, .15, -1), (16, 24, 16), 4)
    def carta_a(centro, dedos=(.55, -.55, .45), palma=(.55, .3, -.6)):
        """La derecha sostiene la hoja de un costado."""
        brazo('r', centro + Vector((-.10, .10, -.09)), (-.8, .3, -1), dedos, palma, (38, 46, 26), 2)
    def espera(t):
        w = sentado(t, 24); izquierda_en_la_rodilla(); carta_a(Vector((-.03, -.33, .92))); girar('neck_01', X, 8); girar('head', X, 14 + 1.2 * w); girar('head', Z, -5)
    def ofrece(t):
        w = sentado(t, 27); izquierda_en_la_rodilla(); carta_a(Vector((.0, -.56, 1.0 + .003 * w))); girar('head', X, -10 + .8 * w)
    def escucha(t):
        """Los antebrazos en las piernas y las manos juntas, sin moverse."""
        w = sentado(t, 30, 5.0); c = (rod('l') + rod('r')) / 2 + Vector((0, -.05, .06))
        for s, k in (('l', 1), ('r', -1)): brazo(s, c + Vector((k * .05, 0, k * .012)), (k, .35, -.6), (-k * .75, -.62, -.12), (-k * .3, .3, -.9), (34, 42, 26), 2)
        girar('neck_01', X, -4); girar('head', X, -4 + 1.0 * w)
    def guarda(t):
        """La carta contra el pecho, con la mano encima."""
        w = sentado(t, 16, 5.0); izquierda_en_la_rodilla(); c = B['spine_03'].matrix.translation + Vector((.02, -.235, .05)); brazo('r', c + Vector((-.10, -.012, -.045)), (-1, .2, -.8), (1, -.05, .25), (.05, 1, .05), (10, 14, 10), 3); girar('neck_01', X, 10); girar('head', X, 12 + w)
    # La hoja va en la mano derecha: se arma en la postura en que la espera
    espera(0); mano = B['hand_r'].matrix @ arm.data.bones['hand_r'].matrix_local.inverted(); dedo = (B['index_03_r'].matrix.translation + B['thumb_03_r'].matrix.translation) / 2
    o = papel('Carta', .148, .20, .008); o.data.transform(Matrix.Translation(dedo + Vector((.055, -.01, .045))) @ Matrix.Rotation(math.radians(180), 4, 'Z') @ Matrix.Rotation(math.radians(38), 4, 'X') @ Matrix.Rotation(math.radians(8), 4, 'Y')); o.data.transform(mano.inverted()); o.parent = arm; o.vertex_groups.new(name='hand_r').add(range(len(o.data.vertices)), 1., 'REPLACE'); o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    guarda(0); mano = B['hand_r'].matrix @ arm.data.bones['hand_r'].matrix_local.inverted(); o = papel('CartaDoblada', .148, .068, .0); o.data.transform(Matrix.Translation(B['middle_01_r'].matrix.translation + Vector((.0, .028, .0))) @ Matrix.Rotation(math.radians(-14), 4, 'Y')); o.data.transform(mano.inverted()); o.parent = arm; o.vertex_groups.new(name='hand_r').add(range(len(o.data.vertices)), 1., 'REPLACE'); o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    grabar('Espera', 4.0, espera, 8); grabar('Ofrece', 4.0, ofrece, 8); grabar('Escucha', 5.0, escucha, 10); grabar('Guarda', 5.0, guarda, 10); exportar(arm)


# --- Beto

def beto():
    """De costado en la cama de arriba, mirando a +X. Primero acostado; después, apoyado en el codo."""
    arm, P = de_noche('lucho', (.88, .91, .94), 1.6); B = personajes.B
    def base(alza, t=0., dura=4.0):
        """alza: 0 acostado, 1 apoyado en el codo."""
        acostar(88, .62); w = math.sin(2 * math.pi * t / dura); m = B['pelvis'].matrix.copy(); m.translation.x += .04; m.translation.z = .135; B['pelvis'].matrix = m; act()
        for s, q in (('l', 18), ('r', 26)): girar(f'thigh_{s}', (0, 0, 1), q); girar(f'calf_{s}', (0, 0, 1), -q * 1.7)
        for h, g in (('spine_01', 17), ('spine_02', 17), ('spine_03', 12)): girar(h, X, g * alza + 1.0 * w * (h == 'spine_02') * .8)
        girar('spine_03', Y, 14 * alza); girar('neck_01', X, 4 * alza + 8 * (1 - alza)); girar('head', X, -18 * alza + 6 * (1 - alza)); girar('head', Y, 26 * alza)
        return w
    def cachete(): return B['head'].matrix @ arm.data.bones['head'].matrix_local.inverted() @ (centro_ojos(P) + Vector((.060, .035, -.085)))
    def brazos(alza):
        h = B['upperarm_l'].matrix.translation; tendido = Vector((h.x + .30, h.y + .16, .055)); c = cachete(); apoyado = c + Vector((.03, .015, -.075))
        # Se apoya con el codo en el colchón y la mano contra el cachete
        brazo('l', tendido.lerp(apoyado, alza), Vector((.3, -1, .25)).lerp(Vector((.35, .55, -1)), alza), Vector((.8, .5, 0)).lerp(Vector((-.15, .25, 1)), alza), Vector((0, 0, 1)).lerp(Vector((-.4, -.7, .35)), alza), (24, 34, 22), 4)
        h = B['upperarm_r'].matrix.translation; brazo('r', Vector((.30, h.y - .24, .055)), (.3, -.6, .8), (.25, .75, -.10), (0, 0, -1), (14, 22, 14), 5)
    def acostado(t): base(0, t); brazos(0)
    def asomado(t): w = base(1, t); girar('head', X, .8 * w); brazos(1)
    def hablar(t): w = math.sin(2 * math.pi * t / 1.2); base(1); girar('head', X, 2.4 * w); girar('head', Y, 2 * math.sin(2 * math.pi * t / 2.4)); brazos(1)
    def asomarse(t): k = suave(t / 1.4); base(k); brazos(k)
    def recostarse(t): k = 1 - suave(t / 1.8); base(k); brazos(k)
    asomado(0); print('codo', tuple(round(v, 3) for v in B['lowerarm_l'].matrix.translation), 'hombro', tuple(round(v, 3) for v in B['upperarm_l'].matrix.translation), 'cabeza', tuple(round(v, 3) for v in B['head'].matrix.translation))
    a = puntos(P, ('Pantalon', 'Camisa', 'Zapatillas')); acostado(0); b = puntos(P, ('Pantalon', 'Camisa', 'Zapatillas')); n = len(a[0]); tope = B['spine_02'].matrix.translation.y - .06
    recortar(P, tope - .12, (lambda: acostado(0), lambda: asomado(0))); frazada((a[0] + b[0], a[1] + [tuple(i + n for i in t) for t in b[1]]), lambda x: tope - .10 * max(0, x) / .39); almohada(.02, .70, (.0, .68))
    for n in ('Pantalon', 'Zapatillas'): bpy.data.objects.remove(P.pop(n))
    grabar('Acostado', 4.0, acostado, 8); grabar('Asomarse', 1.4, asomarse, 3); grabar('Asomado', 4.0, asomado, 8); grabar('Hablar', 2.4, hablar, 4); grabar('Recostarse', 1.8, recostarse, 3); exportar(arm)


# --- Las manos de Martín con una hoja

def manos():
    """Las dos manos sosteniendo la hoja de abajo. El origen es el medio de la hoja; Martín la mira desde +Y."""
    arm, P = de_noche('ema', (.88, .91, .94)); B = personajes.B; limpiar(); W, H = .148, .20
    c = Vector((0, -.42, 1.28))
    for s, k in (('l', 1), ('r', -1)):
        # La esquina de abajo queda entre el pulgar, de este lado, y el índice, del otro
        meta = c + Vector((k * (W / 2 - .016), 0, -H / 2 + .028)); m = meta + Vector((k * .08, .10, -.08))
        for _ in range(6): brazo(s, m, (k * .9, .3, -1), (-k * .40, -.50, .78), (-k * .62, .35, .55), (26, 26, 16), 3); m += meta - (B[f'index_03_{s}'].matrix.translation + B[f'thumb_03_{s}'].matrix.translation) / 2
        print('codo', s, [round(v, 3) for v in meta - (B[f'index_03_{s}'].matrix.translation + B[f'thumb_03_{s}'].matrix.translation) / 2], [round(v, 3) for v in B[f'thumb_03_{s}'].matrix.translation - meta])
    for o in [o for o in bpy.data.objects if o.type == 'MESH' and o not in (P['Cuerpo'], P['Camisa'])]: bpy.data.objects.remove(o)
    for n in ('Cuerpo', 'Camisa'):
        o = P[n]; g = {x.index: x.name for x in o.vertex_groups}
        for s, lado in (('l', 'Izquierda'), ('r', 'Derecha')):
            brazo_ = [v.index for v in o.data.vertices if sum(x.weight for x in v.groups if g[x.group].endswith('_' + s) and g[x.group].startswith(('lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb'))) > .5]
            solo(o, brazo_, ('Mano' if n == 'Cuerpo' else 'Puno') + lado)
        bpy.data.objects.remove(o)
    arm.location = -c; act(); guardar_quieto()


def borcegos():
    """Un par de borceguíes vacíos, al pie de la cama."""
    arm, P, camisa, pantalon, negro = uniforme('ema'); limpiar_de = [o for o in bpy.data.objects if o.type == 'MESH' and not o.name.startswith(('Cana', 'Zapatillas'))]
    for o in limpiar_de: bpy.data.objects.remove(o)
    for o in bpy.data.objects:
        if o.type == 'MESH' and o.name.startswith('Zapatillas'): tejer(o, negro, .3, .002)
    esqueleto(arm); limpiar(); guardar_quieto()


if QUIEN == 'ramon_cuadra': ramon()
elif QUIEN == 'beto_cuadra': beto()
elif QUIEN == 'dormido_1': dormido('ema', (.86, .84, .82), 8, .0, 6, None)
elif QUIEN == 'dormido_2': dormido('cocinero', (.80, .80, .80), 60, -.05, 38, None)
elif QUIEN == 'dormido_3': dormido('pibe', (.80, .76, .72), -56, .05, 26, None)
elif QUIEN == 'cama_hecha': frazada(None, .60, .35); almohada(0, .74); guardar_quieto()
elif QUIEN == 'manos_papel': manos()
elif QUIEN == 'borcegos': borcegos()
