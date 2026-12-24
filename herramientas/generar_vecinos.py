"""Personajes de pie del capítulo dos: Laura, Martín (solo para la foto) y el padre con la cámara.
Uso: python generar_vecinos.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [laura|martin|padre_camara]
Los modelos de base (empleada, brisa, ema, vecino_mayor) vienen de Bahía Brava. padre_camara parte de padre.glb, que tiene que estar en la carpeta de salida."""
import math
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
import personajes
from personajes import BASE, SALIDA, QUIEN, importar, tela, partes, solo, tejer, esqueleto, girar, brazo, act, pararse, grabar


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
    otro, Q = importar(dueno); corre = arm.data.bones['head'].head_local - otro.data.bones['head'].head_local; c = otro.data.bones['head'].head_local
    bpy.data.objects.remove(P.pop('Pelo')); pelo = Q.pop('Pelo')
    for v in pelo.data.vertices: v.co = c + (v.co - c) * escala + corre
    pelo.parent = arm
    for m in pelo.modifiers:
        if m.type == 'ARMATURE': m.object = arm
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
    P['Pelo'] = pelo


def sonreir(P, cuanto):
    """Sonrisa leve: sube las comisuras y apenas los cachetes. Se ubica a partir de los ojos."""
    V = [v.co for v in P['Ojos'].data.vertices]; ojos = sum(V, Vector()) / len(V)
    for v in P['Cuerpo'].data.vertices:
        if v.co.y > ojos.y + .03: continue
        for lado in (-1, 1):
            for dx, dz, radio, mueve in ((.024, -.071, .011, (.0022, .0012, .0046)), (.036, -.045, .014, (.0010, -.0012, .0022))):
                d2 = (v.co.x - lado * dx) ** 2 + (v.co.z - ojos.z - dz) ** 2
                k = cuanto * math.exp(-d2 / (2 * radio ** 2)); v.co += Vector((lado * mueve[0], mueve[1], mueve[2])) * k


def exportar(arm, acciones):
    for a in list(bpy.data.actions):
        if a.name not in acciones: bpy.data.actions.remove(a)
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_image_format='AUTO')


def vestir(base, lana, pantalon, pelo_de=None, escala=1., pelo=(1, 1, 1), piel=(.88, .91, .94), ancho=1., sonrisa=0.):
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
    exportar(arm, ('Quieto', 'Hablar', 'Foto'))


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


if QUIEN == 'laura': vestir('empleada', 'lana_mostaza', (.030, .050, .105), 'brisa', 1.035, (.42, .27, .19), ancho=1.55, sonrisa=1.)
elif QUIEN == 'martin': vestir('ema', 'lana_azul', (.075, .055, .04), pelo=(.30, .21, .16), ancho=1.35, sonrisa=.8)
else: padre_camara()
