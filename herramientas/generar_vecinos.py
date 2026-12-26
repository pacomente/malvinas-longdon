"""Personajes de pie de los capítulos dos y tres: Laura, Martín (solo para la foto), los padres, Elvira y los hombres del auto.
Uso: python generar_vecinos.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [laura|martin|padre_camara|padre_pie|madre_pie|elvira|elvira_panuelo|hombre|zapato|vecino_1 a vecino_12]
Los modelos de base (empleada, brisa, ema, vecino_mayor) vienen de Bahía Brava. padre_camara, padre_pie, madre_pie y elvira parten de padre.glb y madre.glb, elvira_panuelo de elvira.glb y zapato de laura.glb, que tienen que estar en la carpeta de salida."""
import math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
import personajes
from personajes import BASE, SALIDA, QUIEN, importar, tela, partes, solo, tejer, esqueleto, girar, brazo, act, pararse, sonreir, grabar


def tenir(o, k):
    """Multiplica el color de la textura."""
    for n in o.data.materials[0].node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image.colorspace_settings.name != 'Non-Color':
            px = np.empty(len(n.image.pixels), 'f4'); n.image.pixels.foreach_get(px); px = px.reshape(-1, 4); px[:, :3] *= k
            n.image.pixels.foreach_set(px.ravel()); n.image.update(); n.image.pack()


def sin_acciones(arm):
    for t in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(t)
    arm.animation_data.action = None


def acampanar(o, arm, ruedo, ancho):
    """Pantalón de los setenta: se abre desde la rodilla y llega hasta el zapato."""
    H = arm.data.bones; z0 = H['calf_l'].head_local.z + .02; abajo = min(v.co.z for v in o.data.vertices)
    for v in o.data.vertices:
        if v.co.z >= z0: continue
        t = (z0 - v.co.z) / (z0 - abajo); lado = 'l' if v.co.x > 0 else 'r'
        eje = H[f'calf_{lado}'].head_local.lerp(H[f'foot_{lado}'].head_local, t) + Vector((0, -.012 * t, 0))
        k = 1 + (ancho - 1) * t ** 1.4
        v.co = (eje.x + (v.co.x - eje.x) * k, eje.y + (v.co.y - eje.y) * k, z0 + (ruedo - z0) * t)


def pasar_pelo(arm, P, dueno, escala=1.):
    """Le pone a este personaje el pelo de otro."""
    otro, Q = importar_de(f'{SALIDA}/madre.glb') if dueno == 'madre' else importar(dueno)
    corre = arm.data.bones['head'].head_local - otro.data.bones['head'].head_local
    if 'PeloMadre' in Q: Q['Pelo'] = Q.pop('PeloMadre'); corre += Vector((0, -.004, .006))
    c = otro.data.bones['head'].head_local
    bpy.data.objects.remove(P.pop('Pelo')); pelo = Q.pop('Pelo')
    for v in pelo.data.vertices: v.co = c + (v.co - c) * escala + corre
    pelo.parent = arm
    for m in pelo.modifiers:
        if m.type == 'ARMATURE': m.object = arm
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
    P['Pelo'] = pelo


def mangas(P, mat, medida):
    """Mangas largas: copia los brazos del cuerpo hasta la muñeca, un poco más gruesos."""
    c = P['Cuerpo']; g = {x.index: x.name[:-2] for x in c.vertex_groups}; de = lambda v, n: sum(x.weight for x in v.groups if g[x.group] == n or (n == 'dedos' and g[x.group][:-3] in ('index', 'middle', 'ring', 'pinky', 'thumb')))
    I = [v.index for v in c.data.vertices if de(v, 'upperarm') + de(v, 'lowerarm') + de(v, 'clavicle') > .5 and de(v, 'hand') + de(v, 'dedos') < .35]
    if not I: return
    m = solo(c, I, 'Mangas'); tejer(m, mat, medida, .0075); P['Mangas'] = m


def exportar(arm, acciones):
    for a in list(bpy.data.actions):
        if a.name not in acciones: bpy.data.actions.remove(a)
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_image_format='AUTO')


def vestir(base, lana, pantalon, pelo_de=None, escala=1., pelo=(1, 1, 1), piel=(.88, .91, .94), ancho=1., sonrisa=0., largas=False, acciones=('Quieto', 'Hablar', 'Foto', 'Caminar')):
    arm, P = importar(base); sin_acciones(arm)
    ropa = P.pop('Ropa'); arriba, abajo = sorted(partes(ropa)[:2], key=lambda I: -sum(ropa.data.vertices[i].co.z for i in I) / len(I))
    pulover = solo(ropa, arriba, 'Pulover'); jean = solo(ropa, abajo, 'Pantalon'); bpy.data.objects.remove(ropa)
    tejer(pulover, tela('pulover', lana + '_color', lana + '_normal', 1.), .15, .006)
    if largas: mangas(P, pulover.data.materials[0], .15)
    if ancho > 1: acampanar(jean, arm, .035, ancho)
    tejer(jean, tela('pantalon', None, 'camisa_normal', .95, pantalon), .12, .004)
    if pelo_de: pasar_pelo(arm, P, pelo_de, escala)
    tenir(P['Pelo'], pelo); tenir(P['Cuerpo'], piel); tenir(P['Zapatillas'], (.5, .4, .34))
    sonreir(P, sonrisa)
    acomodar(arm)
    exportar(arm, acciones)


def acomodar(arm):
    """Rehace los movimientos de base con los pies juntos y las manos flojas. Los importados del otro cuerpo llevan número y no se usan."""
    esqueleto(arm); B = personajes.B; base = {}
    for n in [n for n in ('Quieto', 'Hablar') if n in bpy.data.actions]:
        a = bpy.data.actions[n]; arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]; base[n] = []
        for k in range(0, int(a.frame_range[1]) + 1, 4):
            bpy.context.scene.frame_set(k); act(); base[n].append({b.name: b.matrix_basis.copy() for b in B})
        a.name = 'Base' + n
    arm.animation_data.action = None

    def manos(lados):
        for s in lados:
            k = 1 if s == 'l' else -1; h = B[f'upperarm_{s}'].matrix.translation
            brazo(s, Vector((h.x + k * .065, h.y - .035, h.z - .475)), (k * .35, 1, 0), (0, -.14, -1), (-k, .15, 0), (24, 30, 20), -5)

    def poner(n, i):
        for b, m in base[n][i % len(base[n])].items(): B[b].matrix_basis = m
        act(); pararse(.095, .035, .012)
    def quieto(k): poner('Quieto', k // 4); manos('lr')
    def hablar(k): poner('Hablar', k // 4)
    def foto(k):
        """Mirando a la cámara, derecha, con la cabeza apenas inclinada."""
        poner('Quieto', k // 4); manos('lr'); girar('head', (0, 1, 0), 5)
    grabar('Quieto', (len(base['Quieto']) - 1) * 4, 4, quieto)
    if 'Hablar' in base: grabar('Hablar', (len(base['Hablar']) - 1) * 4, 4, hablar)
    grabar('Foto', 48, 4, foto)


def padre_camara():
    """El padre ya vestido, de pie, con una cámara instantánea: la sostiene en el pecho y después la lleva al ojo."""
    otro, Q = importar('vecino_mayor'); sin_acciones(otro); a = bpy.data.actions['Quieto']
    otro.animation_data.action = a; otro.animation_data.action_slot = a.slots[0]; bpy.context.scene.frame_set(0)
    parado = {b.name: b.matrix_basis.copy() for b in otro.pose.bones}
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
    for x in list(bpy.data.actions): bpy.data.actions.remove(x)
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{SALIDA}/padre.glb')
    for o in [o for o in bpy.data.objects if o not in antes and o.name.startswith('Icos')]: bpy.data.objects.remove(o)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); sin_acciones(arm)
    for x in list(bpy.data.actions): bpy.data.actions.remove(x)
    esqueleto(arm); B = personajes.B; act()

    # La cámara va atada a la mano derecha: se arma en su lugar definitivo, frente al ojo
    def pose(arriba, aire):
        for n, m in parado.items(): B[n].matrix_basis = m
        act()
        pararse(.11, .03, -.01)
        for h, k in (('spine_02', -.8), ('spine_03', -.6)): girar(h, (1, 0, 0), k * aire)
        girar('head', (1, 0, 0), 4 + 14 * (1 - arriba))
        f = B['head'].matrix @ arm.data.bones['head'].matrix_local.inverted()
        ojo = f @ (arm.data.bones['head'].head_local + Vector((0, -.155, .055)))
        pecho = Vector((0, -.27, B['spine_03'].matrix.translation.z + .02))
        c = pecho.lerp(ojo + Vector((0, -.05, 0)), arriba)
        brazo('r', c + Vector((-.105, .055, -.045)), (-.8, .1, -1), (.45, -.55, .55), (1, .25, .1), (22, 30, 20), 3)
        brazo('l', c + Vector((.105, .055, -.045)), (.8, .1, -1), (-.45, -.55, .55), (-1, .25, .1), (22, 30, 20), 3)
        return c

    c = pose(1., 0.); mano = B['hand_r'].matrix @ arm.data.bones['hand_r'].matrix_local.inverted()
    mats = {n: tela(n, None, None, r, k) for n, r, k in (('camara_negra', .45, (.015, .015, .016)), ('camara_marfil', .5, (.55, .50, .40)), ('camara_vidrio', .08, (.02, .025, .03)))}
    piezas = []
    def pieza(mat, centro, medida, redondo=False):
        bm = bmesh.new()
        if redondo: bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=medida[0], radius2=medida[0], depth=medida[1], matrix=Matrix.Rotation(math.pi / 2, 4, 'X'))
        else:
            bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=medida, verts=bm.verts); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.006, segments=2, affect='EDGES')
        bmesh.ops.translate(bm, vec=c + Vector(centro), verts=bm.verts); bmesh.ops.transform(bm, matrix=mano.inverted(), verts=bm.verts)
        me = bpy.data.meshes.new('Camara'); bm.to_mesh(me); bm.free(); me.materials.append(mats[mat]); o = bpy.data.objects.new('Camara', me); bpy.context.scene.collection.objects.link(o); piezas.append(o)
    pieza('camara_negra', (0, .0, -.035), (.135, .075, .07)); pieza('camara_marfil', (0, .0, .025), (.125, .07, .06))
    pieza('camara_negra', (0, -.05, -.02), (.031, .04), True); pieza('camara_vidrio', (0, -.071, -.02), (.021, .004), True)
    pieza('camara_vidrio', (.038, -.037, .03), (.03, .006, .022)); pieza('camara_marfil', (0, -.045, -.066), (.12, .03, .014))
    bpy.ops.object.select_all(action='DESELECT')
    for o in piezas: o.select_set(True)
    bpy.context.view_layer.objects.active = piezas[0]; bpy.ops.object.join(); cam = piezas[0]; cam.parent = arm
    g = cam.vertex_groups.new(name='hand_r'); g.add(range(len(cam.data.vertices)), 1., 'REPLACE'); cam.modifiers.new('Esqueleto', 'ARMATURE').object = arm

    alto = lambda t: min(1, t * 3.2) if t < .8 else max(0, (1 - t) * 5)
    grabar('Esperar', 120, 5, lambda k: pose(0., .5 - .5 * math.cos(2 * math.pi * k / 120)))
    grabar('Foto', 100, 5, lambda k: pose(alto(k / 100) ** 2 * (3 - 2 * alto(k / 100)), .5 - .5 * math.cos(2 * math.pi * k / 100)))
    exportar(arm, ('Esperar', 'Foto'))


def de_pie(base, vestido):
    """El padre o la madre ya vestidos, con los movimientos de su cuerpo de base."""
    otro, Q = importar(base); sin_acciones(otro)
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
    propias, antes = set(bpy.data.actions), set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{SALIDA}/{vestido}.glb')
    for o in [o for o in bpy.data.objects if o not in antes and o.name.startswith('Icos')]: bpy.data.objects.remove(o)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); sin_acciones(arm)
    for x in [x for x in bpy.data.actions if x not in propias]: bpy.data.actions.remove(x)
    acomodar(arm); exportar(arm, ('Quieto', 'Hablar', 'Caminar'))


def hombre():
    """Uno de los tres: saco y pantalón oscuros. En el juego es siempre una silueta, sin cara."""
    arm, P = importar('oficinista'); sin_acciones(arm)
    for n, k in (('Ropa', .5), ('Cuerpo', .10), ('Pelo', .3), ('Zapatillas', .2)): tenir(P[n], (k, k, k))
    for n in ('Ojos', 'Pestanas', 'Cejas'): bpy.data.objects.remove(P.pop(n))
    acomodar(arm); exportar(arm, ('Quieto', 'Caminar'))


def zapato():
    """Un zapato de Laura, solo."""
    arm, P = importar_de(f'{SALIDA}/laura.glb'); z = P['Zapatillas']; uno = solo(z, [v.index for v in z.data.vertices if v.co.x > 0], 'Zapato')
    for o in list(P.values()) + [arm]: bpy.data.objects.remove(o)
    uno.modifiers.clear(); uno.vertex_groups.clear(); uno.parent = None; uno.matrix_world = Matrix(); V = uno.data.vertices
    c = Vector([sum(v.co[k] for v in V) / len(V) for k in (0, 1)] + [min(v.co.z for v in V)])
    for v in V: v.co -= c
    # Sin la media
    bm = bmesh.new(); bm.from_mesh(uno.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, .078), plane_no=(0, -.25, 1), clear_outer=True); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.004)
    bajo = min(v.co.z for v in bm.verts); bmesh.ops.translate(bm, vec=(0, 0, -bajo), verts=bm.verts); bm.to_mesh(uno.data); bm.free()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/zapato.glb', export_format='GLB', export_yup=True, export_animations=False)


def achicar(lado):
    """Texturas más chicas: la gente del festejo se ve de noche y hay muchos a la vez."""
    for i in bpy.data.images:
        if i.size[0] > lado: i.scale(lado, max(1, i.size[1] * lado // i.size[0])); i.pack()


# base, tela de arriba, medida del tejido, pantalón
FESTEJANTES = {
    1: ('ema', 'rayas', .30, (.030, .050, .105)), 2: ('vecino_mayor', 'lana_bordo', .15, (.05, .045, .04)), 3: ('lucho', 'rayas', .30, (.075, .055, .04)),
    4: ('pibe', 'lana_azul', .15, (.10, .085, .06)), 5: ('vecina_mayor', 'lana_mostaza', .15, (.030, .050, .105)), 6: ('cocinero', 'lana_gris', .15, (.06, .05, .045)),
    7: ('mirta', 'lana_bordo', .15, (.04, .04, .05)), 8: ('empleada', 'rayas', .30, (.05, .035, .06)), 9: ('oficinista', 'lana_azul', .15, (.04, .042, .05)),
    10: ('lucho', 'lana_gris', .15, (.085, .03, .03)), 11: ('oficinista_a', 'lana_mostaza', .15, (.045, .045, .04)), 12: ('vecina_mayor', 'lana_azul', .15, (.05, .04, .045))}


def festejante(n):
    """Un vecino de la cuadra la noche de la final."""
    base, lana, medida, pantalon = FESTEJANTES[n]; arm, P = importar(base); sin_acciones(arm)
    ropa = P.pop('Ropa'); piezas = partes(ropa); arriba, abajo = sorted(piezas[:2], key=lambda I: -sum(ropa.data.vertices[i].co.z for i in I) / len(I))
    pulover = solo(ropa, arriba, 'Pulover'); jean = solo(ropa, abajo, 'Pantalon'); bpy.data.objects.remove(ropa)
    tejer(pulover, tela('pulover', lana + '_color', 'lana_gris_normal', 1.), medida, .006); mangas(P, pulover.data.materials[0], medida)
    if n == 5: pasar_pelo(arm, P, 'brisa', 1.05); tenir(P['Pelo'], (.16, .12, .10))
    if n not in (11,): acampanar(jean, arm, .035, 1.3)
    tejer(jean, tela('pantalon', None, 'camisa_normal', .95, pantalon), .12, .004)
    if base == 'ema': tenir(P['Pelo'], (.30, .21, .16))
    tenir(P['Cuerpo'], (.88, .91, .94)); tenir(P['Zapatillas'], (.4, .35, .3)); sonreir(P, 1.)
    acomodar(arm); festejos(arm, n); achicar(1024 if n in (2, 4) else 512)
    exportar(arm, ('Quieto', 'Saltar', 'Cantar', 'Palmas') + {2: ('Abrazo',), 3: ('Bombo',), 4: ('Bandera',)}.get(n, ()))


def festejos(arm, n):
    B = personajes.B; a = bpy.data.actions['Quieto']; arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]; bpy.context.scene.frame_set(0); act()
    parado = {b.name: b.matrix_basis.copy() for b in B}; arm.animation_data.action = None
    onda = lambda k, n, f=0.: math.sin(2 * math.pi * (k / n + f))
    def base(salto=0., dobla=0., lado=0.):
        for m, x in parado.items(): B[m].matrix_basis = x
        act(); pararse(.11, .03, .02 * lado)
        for h, p in (('spine_01', .4), ('spine_02', .35), ('spine_03', .25)): girar(h, (1, 0, 0), dobla * p); girar(h, (0, 1, 0), lado * 6 * p)
        if salto:
            # El cuerpo entero sube; los pies quedan apenas atrás
            m = B['pelvis'].matrix.copy(); m.translation.z += salto; B['pelvis'].matrix = m; act()
            for s in 'lr': girar(f'calf_{s}', (1, 0, 0), 90 * salto); girar(f'foot_{s}', (1, 0, 0), 160 * salto)
    def arriba(s, x, y, z, puno=True):
        k = 1 if s == 'l' else -1; h = B[f'upperarm_{s}'].matrix.translation
        brazo(s, h + Vector((k * x, y, z)), (k, -.3, -.4), (k * .15, -.1, 1), (0, -1, 0), (62, 78, 55) if puno else (8, 12, 8), 0 if puno else 5)
    def saltar(k):
        t = k / 20; aire = max(0, math.sin(2 * math.pi * t)); base(.13 * aire, 4 - 6 * aire); girar('head', (1, 0, 0), -8)
        for s in 'lr': arriba(s, .16, -.10, .38 + .07 * onda(k, 20, -.1))
    def cantar(k):
        """El brazo va y viene al compás, como en la cancha."""
        base(.0, 2, onda(k, 40)); girar('head', (1, 0, 0), -7)
        v = onda(k, 20); arriba('r', .10, -.22 - .16 * v, .40 - .10 * max(0, v), False)
        h = B['upperarm_l'].matrix.translation; brazo('l', h + Vector((.10, -.06, -.46)), (.5, 1, 0), (.1, -.2, -1), (-1, .15, 0), (24, 30, 20), -3)
    def palmas(k):
        base(0, 3, onda(k, 32)); girar('head', (1, 0, 0), -5); abre = .5 - .5 * math.cos(2 * math.pi * k / 16); c = Vector((0, -.34, B['spine_03'].matrix.translation.z + .13))
        for s, q in (('l', 1), ('r', -1)): brazo(s, c + Vector((q * (.035 + .13 * abre), 0, 0)), (q, .2, -.8), (-q * .15, -.5, .85), (-q, -.1, 0), (6, 8, 6), 2)
    def abrazo(k):
        base(0, 6, .4 * onda(k, 48)); girar('head', (1, 0, 0), 2)
        for s, q in (('l', 1), ('r', -1)):
            h = B[f'upperarm_{s}'].matrix.translation; brazo(s, h + Vector((q * .30, -.36, .02 + .02 * onda(k, 48))), (q, .3, -.8), (q * .25, -1, .15), (-q * .8, -.3, .4), (10, 14, 10), 5)
    def bombo(k):
        """El bombo cuelga del hombro; la derecha pega y la izquierda lo sostiene."""
        base(0, -3, .5 * onda(k, 48)); girar('head', (1, 0, 0), -5); g = (k % 24) / 24; golpe = max(0, 1 - abs(g - .5) * 3.2)
        z = B['pelvis'].matrix.translation.z + .16
        brazo('r', Vector((-.44 + .12 * golpe, -.34, z + .16 - .10 * golpe)), (-.8, .6, -.6), (.75, -.35, -.35 + .2 * golpe), (0, .3, -1), (62, 78, 55))
        brazo('l', Vector((.20, -.42, z + .27)), (.9, .3, -.4), (-.4, -.7, -.2), (0, 0, -1), (14, 18, 12))
    def bandera(k):
        base(0, 0, onda(k, 48)); girar('head', (1, 0, 0), -7); v = onda(k, 48)
        arriba('r', .05 - .10 * v, -.20, .33); arriba('l', -.12 + .10 * v, -.30, .02)
    grabar('Saltar', 20, 2, saltar); grabar('Cantar', 40, 2, cantar); grabar('Palmas', 32, 2, palmas)
    if n == 2: grabar('Abrazo', 48, 4, abrazo)
    if n == 3: grabar('Bombo', 48, 2, bombo)
    if n == 4: grabar('Bandera', 48, 4, bandera)


def elvira_panuelo():
    """Elvira con el pañuelo blanco y la foto de Laura contra el pecho."""
    arm, P = importar_de(f'{SALIDA}/elvira.glb'); sin_acciones(arm)
    for a in list(bpy.data.actions): a.name = a.name.split('.')[0]
    pelo = P.get('Pelo') or P['PeloMadre']; H = arm.data.bones['head'].head_local; ojos = sum((v.co for v in P['Ojos'].data.vertices), Vector()) / len(P['Ojos'].data.vertices)
    # El pañuelo: una cáscara alrededor de la cabeza y del pelo, abierta en la cara, con el nudo abajo del mentón
    puntos = [v.co for v in P['Cuerpo'].data.vertices if v.co.z > ojos.z - .06] + [v.co for v in pelo.data.vertices if v.co.y < ojos.y + .19]
    c = Vector((0, ojos.y + .085, ojos.z + .015)); N, M = 48, 30
    bm = bmesh.new(); V = []
    def radio(d):
        r = max((((p - c).dot(d)) for p in puntos if (p - c).normalized().dot(d) > .955), default=.09)
        return r
    dirs = [[None] * (N + 1) for _ in range(M + 1)]; R = np.zeros((M + 1, N + 1))
    for i in range(M + 1):
        for j in range(N + 1):
            # j rodea la cara: del borde del pañuelo hacia la nuca; i va de un lado del mentón al otro por arriba
            a = math.radians(-128 + 256 * i / M); t = math.radians(47 + 133 * j / N)
            d = Vector((math.sin(a) * math.sin(t), -math.cos(t), math.cos(a) * math.sin(t))); dirs[i][j] = d; R[i, j] = radio(d)
    for _ in range(4): R[1:-1, 1:-1] = (R[1:-1, 1:-1] * 2 + R[:-2, 1:-1] + R[2:, 1:-1] + R[1:-1, :-2] + R[1:-1, 2:]) / 6
    from mathutils import noise
    for i in range(M + 1):
        V.append([])
        for j in range(N + 1):
            d = dirs[i][j]; r = R[i, j] + .010 + .004 * noise.noise(d * 7) + .0022 * math.sin(i * 1.3 + j * .35)
            p = c + d * r
            if d.z < -.35: p.z = max(p.z, c.z - .150)
            V[-1].append(bm.verts.new(p))
    for i in range(M):
        for j in range(N): bm.faces.new((V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1])).smooth = True
    menton = Vector((0, ojos.y + .012, ojos.z - .128))
    for s in (1, -1):      # las puntas que se atan
        e = V[M if s > 0 else 0]; tira = [e[k].co.copy() for k in (0, 5, 10)]; q = []
        for t in range(7):
            k = t / 6; q.append([bm.verts.new(p.lerp(menton + Vector((s * .012, -.012 - .004 * m, -.006 * m)), k ** .9) + Vector((0, -.006 * math.sin(math.pi * k), -.010 * math.sin(math.pi * k)))) for m, p in enumerate(tira)])
        for t in range(6):
            for m in range(2): bm.faces.new((q[t][m], q[t + 1][m], q[t + 1][m + 1], q[t][m + 1])).smooth = True
        punta = [[bm.verts.new(menton + Vector((s * (.006 + .034 * k + w * .010), -.018 - .012 * k, -.004 - .062 * k + w * .009 * (1 + k)))) for w in (-1, 0, 1)] for k in (0, .33, .66, 1)]
        for t in range(3):
            for m in range(2): bm.faces.new((punta[t][m], punta[t + 1][m], punta[t + 1][m + 1], punta[t][m + 1])).smooth = True
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=.013, matrix=Matrix.Translation(menton + Vector((0, -.018, -.002))))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.003)
    me = bpy.data.meshes.new('Panuelo'); bm.to_mesh(me); bm.free(); me.materials.append(tela('panuelo', None, 'camisa_normal', .95, (.80, .79, .76))); me.shade_smooth()
    o = bpy.data.objects.new('Panuelo', me); bpy.context.scene.collection.objects.link(o); tejer(o, me.materials[0], .10, 0.); o.parent = arm
    o.vertex_groups.new(name='head').add(range(len(o.data.vertices)), 1., 'REPLACE'); o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    bm = bmesh.new(); bm.from_mesh(pelo.data)      # el pelo que asoma por afuera se saca
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > ojos.y + .045 or v.co.z < ojos.z - .02], context='VERTS'); bm.to_mesh(pelo.data); bm.free()

    esqueleto(arm); B = personajes.B; base = {}
    for n in ('Quieto', 'Hablar'):
        a = bpy.data.actions[n]; arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]; base[n] = []
        for k in range(0, int(a.frame_range[1]) + 1, 4):
            bpy.context.scene.frame_set(k); act(); base[n].append({b.name: b.matrix_basis.copy() for b in B})
        a.name = 'Base' + n
    arm.animation_data.action = None
    def pose(n, i, foto=1., baja=0.):
        for b, m in base[n][i % len(base[n])].items(): B[b].matrix_basis = m
        act(); pararse(.09, .02, .01); girar('head', (1, 0, 0), 26 * baja)
        c = Vector((0, -.235 - .10 * baja, B['spine_03'].matrix.translation.z + .02 + .03 * baja))
        for s, q in (('l', 1), ('r', -1)):
            if n == 'Hablar' and s == 'r': continue
            brazo(s, c + Vector((q * .125, .035, -.075)), (q, .5, -.7), (-q * .8, -.45, .45), (-q * .3, .8, .1), (26, 34, 22), 2)
        return c
    c = pose('Quieto', 0); mano = B['hand_l'].matrix @ arm.data.bones['hand_l'].matrix_local.inverted()
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); a, h = .075, .092; inclina = Matrix.Rotation(math.radians(-12), 4, 'X')
    q = [bm.verts.new(mano.inverted() @ (c + Vector((0, -.035, 0)) + inclina @ Vector((x * a, 0, z * h)))) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = bm.faces.new(q)
    for l, u in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))): l[capa].uv = u
    me = bpy.data.meshes.new('Foto'); bm.to_mesh(me); bm.free(); me.materials.append(tela('foto_en_mano', None, None, .4, (.6, .6, .6))); f = bpy.data.objects.new('Foto', me); bpy.context.scene.collection.objects.link(f); f.parent = arm
    f.vertex_groups.new(name='hand_l').add(range(4), 1., 'REPLACE'); f.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    grabar('Quieto', (len(base['Quieto']) - 1) * 4, 4, lambda k: pose('Quieto', k // 4))
    grabar('Hablar', (len(base['Hablar']) - 1) * 4, 4, lambda k: pose('Hablar', k // 4))
    grabar('Mirar', (len(base['Quieto']) - 1) * 4, 4, lambda k: pose('Quieto', k // 4, 1., 1.))
    achicar(1024); exportar(arm, ('Quieto', 'Hablar', 'Mirar'))


def importar_de(archivo):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=archivo); nuevos = [o for o in bpy.data.objects if o not in antes and not o.name.startswith('Icos')]
    for o in [o for o in bpy.data.objects if o.name.startswith('Icos')]: bpy.data.objects.remove(o)
    return next(o for o in nuevos if o.type == 'ARMATURE'), {o.name.split('.')[0]: o for o in nuevos if o.type == 'MESH'}


if __name__ == '__main__':
    if QUIEN == 'laura': vestir('empleada', 'lana_mostaza', (.030, .050, .105), 'brisa', 1.035, (.42, .27, .19), ancho=1.55, sonrisa=1.)
    elif QUIEN == 'martin': vestir('ema', 'lana_azul', (.075, .055, .04), pelo=(.30, .21, .16), ancho=1.35, sonrisa=.8)
    elif QUIEN == 'padre_pie': de_pie('vecino_mayor', 'padre')
    elif QUIEN == 'madre_pie': de_pie('oficinista_a', 'madre')
    elif QUIEN == 'elvira': vestir('vecina_mayor', 'lana_gris', (.045, .035, .035), 'madre', 1.09, pelo=(1.9, 1.8, 1.7), piel=(.93, .93, .93), largas=True, acciones=('Quieto', 'Hablar', 'Caminar'))
    elif QUIEN == 'hombre': hombre()
    elif QUIEN == 'zapato': zapato()
    elif QUIEN == 'elvira_panuelo': elvira_panuelo()
    elif QUIEN.startswith('vecino_'): festejante(int(QUIEN[7:]))
    else: padre_camara()
