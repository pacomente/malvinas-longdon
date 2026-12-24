"""Personajes de pie de los capítulos dos y tres: Laura, Martín (solo para la foto), los padres, Elvira y los hombres del auto.
Uso: python generar_vecinos.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [laura|martin|padre_camara|padre_pie|madre_pie|elvira|hombre|zapato]
Los modelos de base (empleada, brisa, ema, vecino_mayor) vienen de Bahía Brava. padre_camara, padre_pie, madre_pie y elvira parten de padre.glb y madre.glb, y zapato de laura.glb, que tienen que estar en la carpeta de salida."""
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


def exportar(arm, acciones):
    for a in list(bpy.data.actions):
        if a.name not in acciones: bpy.data.actions.remove(a)
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_image_format='AUTO')


def vestir(base, lana, pantalon, pelo_de=None, escala=1., pelo=(1, 1, 1), piel=(.88, .91, .94), ancho=1., sonrisa=0., acciones=('Quieto', 'Hablar', 'Foto', 'Caminar')):
    arm, P = importar(base); sin_acciones(arm)
    ropa = P.pop('Ropa'); arriba, abajo = partes(ropa)[:2]
    pulover = solo(ropa, arriba, 'Pulover'); jean = solo(ropa, abajo, 'Pantalon'); bpy.data.objects.remove(ropa)
    tejer(pulover, tela('pulover', lana + '_color', lana + '_normal', 1.), .15, .006)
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


def importar_de(archivo):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=archivo); nuevos = [o for o in bpy.data.objects if o not in antes and not o.name.startswith('Icos')]
    for o in [o for o in bpy.data.objects if o.name.startswith('Icos')]: bpy.data.objects.remove(o)
    return next(o for o in nuevos if o.type == 'ARMATURE'), {o.name.split('.')[0]: o for o in nuevos if o.type == 'MESH'}


if QUIEN == 'laura': vestir('empleada', 'lana_mostaza', (.030, .050, .105), 'brisa', 1.035, (.42, .27, .19), ancho=1.55, sonrisa=1.)
elif QUIEN == 'martin': vestir('ema', 'lana_azul', (.075, .055, .04), pelo=(.30, .21, .16), ancho=1.35, sonrisa=.8)
elif QUIEN == 'padre_pie': de_pie('vecino_mayor', 'padre')
elif QUIEN == 'madre_pie': de_pie('oficinista_a', 'madre')
elif QUIEN == 'elvira': vestir('vecina_mayor', 'lana_gris', (.045, .035, .035), 'madre', 1.09, pelo=(1.9, 1.8, 1.7), piel=(.93, .93, .93), acciones=('Quieto', 'Hablar', 'Caminar'))
elif QUIEN == 'hombre': hombre()
elif QUIEN == 'zapato': zapato()
else: padre_camara()
