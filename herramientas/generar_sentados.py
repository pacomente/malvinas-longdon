"""El padre y la madre mirando el partido en el living del capítulo tres.
Uso: python generar_sentados.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [padre_living|madre_living]
Parte de padre.glb y madre.glb, que tienen que estar en la carpeta de salida."""
import math
import bpy, bmesh
from mathutils import Vector, Matrix, noise
import personajes
from personajes import SALIDA, QUIEN, importar, tela, esqueleto, girar, brazo, pierna, largo, act, sonreir, grabar

PADRE = QUIEN == 'padre_living'
ASIENTO = .425 + (.095 if PADRE else .085)      # el almohadón se hunde un poco
Vx = (1, 0, 0); Vy = (0, 1, 0); Vz = (0, 0, 1)


def sin_acciones(a):
    for t in list(a.animation_data.nla_tracks): a.animation_data.nla_tracks.remove(t)
    a.animation_data.action = None


def leer(a, nombre):
    """Postura del primer cuadro de una acción."""
    acc = next(x for x in bpy.data.actions if x.name.split('.')[0] == nombre); a.animation_data.action = acc; a.animation_data.action_slot = acc.slots[0]
    bpy.context.scene.frame_set(int(acc.frame_range[0])); act()
    r = {b.name: b.matrix_basis.copy() for b in a.pose.bones}; a.animation_data.action = None
    return r


otro, Q = importar('vecino_mayor' if PADRE else 'oficinista_a'); sin_acciones(otro)
sentado, parado = leer(otro, 'Sentado'), leer(otro, 'Quieto')
for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
for x in list(bpy.data.actions): bpy.data.actions.remove(x)
antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{SALIDA}/{"padre" if PADRE else "madre"}.glb')
for o in [o for o in bpy.data.objects if o not in antes and o.name.startswith('Icos')]: bpy.data.objects.remove(o)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); sin_acciones(arm)
for x in list(bpy.data.actions): bpy.data.actions.remove(x)
esqueleto(arm); B = personajes.B; act()
TOBILLO = arm.data.bones['foot_l'].head_local.z
LARGO = largo('thigh_l', 'calf_l') + largo('calf_l', 'foot_l') + TOBILLO
respira = lambda k, n: .5 - .5 * math.cos(2 * math.pi * k / n)
suave = lambda t: (lambda q: q * q * (3 - 2 * q))(min(1, max(0, t)))


def torso(mezcla, dobla, aire):
    """Piernas y espalda. mezcla: 0 sentado, 1 de pie. dobla: grados que se inclina hacia adelante."""
    for b in B:
        a, c = sentado[b.name], parado[b.name]
        b.matrix_basis = Matrix.LocRotScale(a.to_translation().lerp(c.to_translation(), mezcla), a.to_quaternion().slerp(c.to_quaternion(), mezcla), None)
    act()
    # De pie, la cadera queda sobre los pies; los pies no se mueven
    caida = B['pelvis'].matrix.translation.z - (B['thigh_l'].matrix.translation.z + B['thigh_r'].matrix.translation.z) / 2
    m = B['pelvis'].matrix.copy(); m.translation = Vector((0, .02, ASIENTO)).lerp(Vector((0, -.40, LARGO - .02 + caida)), mezcla); B['pelvis'].matrix = m; act()
    for s, k in (('l', 1), ('r', -1)): pierna(s, Vector((k * (.13 if PADRE else .05), -.46 + k * .025, TOBILLO)))
    for h, p in (('spine_01', .4), ('spine_02', .35), ('spine_03', .25)): girar(h, Vx, dobla * p - .9 * aire)


def rodilla(s): return B[f'calf_{s}'].matrix.translation.copy()


def cara(dx, dy, dz):
    f = B['head'].matrix @ arm.data.bones['head'].matrix_local.inverted()
    return f @ (arm.data.bones['head'].head_local + Vector((dx, dy, dz)))


def mirar(k, n=180, senala=0.):
    """Echado hacia adelante, sin perderse nada. senala: levanta la palma, como diciendo quieto."""
    aire = respira(k, n); lento = math.sin(2 * math.pi * k / n)
    if PADRE:
        torso(0, 24, aire); girar('neck_01', Vx, -8); girar('head', Vx, -9 + .8 * lento)
        c = (rodilla('l') + rodilla('r')) / 2 + Vector((0, -.055, .075))
        for s, q in (('l', 1), ('r', -1)):
            libre = c + Vector((q * .055, 0, q * .012)); hom = B[f'upperarm_{s}'].matrix.translation
            if s == 'r' and senala: libre = libre.lerp(hom + Vector((-.06, -.42, .06 + .015 * math.sin(k / n * 4 * math.pi))), senala)
            alza = senala if s == 'r' else 0
            brazo(s, libre, (q * 1., .3, -.6), Vector((-q * .75, -.62, -.12)).lerp(Vector((0, -.12, 1)), alza), Vector((-q * .3, .3, -.9)).lerp(Vector((0, -1, -.1)), alza), tuple(a * (1 - .75 * alza) for a in (34, 40, 24)), 3 + 5 * alza)
    else:
        torso(0, 8, aire); girar('head', Vx, 1 + .8 * lento); girar('head', Vz, 4)
        c = Vector((0, -.30, ASIENTO + .115))
        for s, q in (('l', 1), ('r', -1)): brazo(s, c + Vector((q * .06, .0, q * .012)), (q, .35, -.6), (-q * .85, -.45, -.08), (0, .1, -1), (20, 28, 18), 2)


def festejo(alto, k=0):
    """Papá: de pie, los brazos arriba, los puños que suben y bajan. Mamá: las manos juntas contra la boca."""
    if PADRE:
        rebote = math.sin(2 * math.pi * k / 24) * alto
        torso(suave(alto * 1.25), 24 * (1 - alto) + 26 * math.sin(math.pi * min(1, alto * 1.25)) - 5 * alto, 0); girar('neck_01', Vx, -8); girar('head', Vx, -10)
        c = (rodilla('l') + rodilla('r')) / 2 + Vector((0, -.055, .075)); sube = suave((alto - .25) / .75)
        for s, q in (('l', 1), ('r', -1)):
            hom = B[f'upperarm_{s}'].matrix.translation; meta = hom + Vector((q * .17, -.10, .40 + .045 * rebote * (1 if s == 'l' else .7)))
            bajo = hom + Vector((q * .06, -.30, -.30)) if alto > .1 else c
            brazo(s, bajo.lerp(meta, sube) if alto > .25 else (c + Vector((q * .055, 0, 0))).lerp(bajo, alto * 4), (q * 1., -.25, -.5), Vector((-q * .3, -.7, .1)).lerp(Vector((-q * .1, 0, 1)), sube), Vector((-q * .6, .3, -.5)).lerp(Vector((0, -1, 0)), sube), (62, 78, 55), 0)
    else:
        torso(0, 8 + 7 * alto, 0); girar('head', Vx, 1 + 5 * alto + 1.2 * math.sin(2 * math.pi * k / 48) * alto); girar('head', Vz, 4)
        boca = cara(0, -.13, -.055); c = Vector((0, -.30, ASIENTO + .115))
        for s, q in (('l', 1), ('r', -1)):
            brazo(s, (c + Vector((q * .06, 0, 0))).lerp(boca + Vector((q * .045, -.01, -.10)), alto), Vector((q, .35, -.6)).lerp(Vector((q * .7, -.2, -1)), alto), Vector((-q * .85, -.45, -.08)).lerp(Vector((-q * .30, .08, 1)), alto), Vector((0, .1, -1)).lerp(Vector((-q, .25, .1)), alto), (20 - 8 * alto, 28 - 10 * alto, 18), 0)


def forma_sonrisa():
    """Forma "Sonrisa" en la cara, para que el juego la suba al festejar."""
    P = {o.name.split('.')[0]: o for o in bpy.data.objects if o.type == 'MESH'}; c = P['Cuerpo']
    c.shape_key_add(name='Basis'); sonreir(P, 2.2, c.shape_key_add(name='Sonrisa', from_mix=False).data)


def mantita():
    """Manta tejida sobre la falda, atada a la cadera."""
    mirar(0); r = (rodilla('l') + rodilla('r')) / 2; ancho = .235; N = 40; M = 36
    bm = bmesh.new(); capa = bm.loops.layers.uv.verify(); V = []
    for i in range(N + 1):
        s = i / N; V.append([])
        for j in range(M + 1):
            q = j / M * 2 - 1; cae = max(0, abs(q) - .62) / .38; x = q * ancho
            if s < .62: y = -.10 + (r.y - .045 + .10) * s / .62; z = ASIENTO + .100 + (r.z + .078 - ASIENTO - .100) * s / .62
            else: a = min(1, (s - .62) / .1) * math.pi / 2; y = r.y - .045 - .045 * math.sin(a); z = r.z + .03 + .045 * math.cos(a) - max(0, s - .72) * .85
            n = noise.noise(Vector((x * 9, s * 7, 0))) * .010 + .006 * math.sin(x * 60) * max(0, s - .55)
            V[-1].append(bm.verts.new((x + math.copysign(.02, q) * cae * (1 if s < .7 else 0), y - n - .02 * (1 - q * q) * (s > .62), z + n - .13 * cae ** 1.5 * (1 if s < .62 else .35))))
    for i in range(N):
        for j in range(M):
            f = bm.faces.new((V[i][j], V[i][j + 1], V[i + 1][j + 1], V[i + 1][j])); f.smooth = True
            for l, (a, b) in zip(f.loops, ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))): l[capa].uv = (b / M * 1.6, a / N * 2.2)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.008)
    m = B['pelvis'].matrix @ arm.data.bones['pelvis'].matrix_local.inverted(); bmesh.ops.transform(bm, matrix=m.inverted(), verts=bm.verts)
    me = bpy.data.meshes.new('Mantita'); bm.to_mesh(me); bm.free(); me.materials.append(tela('mantita', 'lana_mostaza_color', 'lana_mostaza_normal', 1.)); o = bpy.data.objects.new('Mantita', me); bpy.context.scene.collection.objects.link(o)
    o.parent = arm; g = o.vertex_groups.new(name='pelvis'); g.add(range(len(me.vertices)), 1., 'REPLACE'); o.modifiers.new('Esqueleto', 'ARMATURE').object = arm


forma_sonrisa()
if not PADRE: mantita()
grabar('Mirar', 180, 15, mirar)
if PADRE: grabar('Quieto', 60, 5, lambda k: mirar(k, 60, 1.))
grabar('Gol', 30, 2, lambda k: festejo(suave(k / 28)))
grabar('Festejar', 48, 4, lambda k: festejo(1., k))
bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_image_format='AUTO')
