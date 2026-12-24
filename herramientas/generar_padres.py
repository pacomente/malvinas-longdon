"""Viste y sienta a la madre y al padre a partir de personajes CC0 (MakeHuman).
Uso: python generar_padres.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [padre|madre]
Los modelos de base (vecino_mayor, oficinista_a, empleada) vienen de Bahía Brava, del mismo autor del proyecto."""
import sys, math, os
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from personajes import BASE, SALIDA, QUIEN, importar, tela, partes, solo, tejer, esqueleto, girar, brazo, act

PADRE = QUIEN == 'padre'
CUADROS, PASO = 180, 15      # respiración: 6 segundos a 30 cuadros


arm, P = importar('vecino_mayor' if PADRE else 'oficinista_a')


ropa = P.pop('Ropa'); arriba, abajo = partes(ropa)[:2]
if PADRE:
    camisa = solo(ropa, arriba, 'Camisa'); chaleco = solo(ropa, arriba, 'Chaleco'); pantalon = solo(ropa, abajo, 'Pantalon')
    # El chaleco es la camisa sin mangas ni cuello, con escote en V, un poco más afuera
    bm = bmesh.new(); bm.from_mesh(chaleco.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    HOMBRO, SISA, CUELLO, PICO, PENDIENTE = .158, 1.215, 1.43, 1.17, 2.5
    for punto, n in (((HOMBRO, 0, 0), (1, 0, 0)), ((-HOMBRO, 0, 0), (1, 0, 0)), ((0, 0, SISA), (0, 0, 1)), ((0, 0, CUELLO), (0, 0, 1)),
                     ((0, 0, PICO), (PENDIENTE, 0, -1)), ((0, 0, PICO), (-PENDIENTE, 0, -1))):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=punto, plane_no=n)
    def sobra(c):
        manga = (abs(c.x) > HOMBRO and c.z > SISA) or abs(c.x) > .215
        return manga or c.z > CUELLO or (c.y < -.02 and c.z > PICO + abs(c.x) * PENDIENTE)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if sobra(f.calc_center_median())], context='FACES'); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004); bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.to_mesh(chaleco.data); bm.free()
    g2 = {i.index: i.name for i in camisa.vertex_groups}; bm = bmesh.new(); bm.from_mesh(camisa.data); d = bm.verts.layers.deform.verify(); bm.normal_update()
    def tapada(v):
        brazo = sum(w for i, w in v[d].items() if g2[i].startswith(('upperarm', 'lowerarm', 'hand')))
        return brazo < .45 and v.co.z < 1.41
    # La parte de abajo del chaleco se mete para adentro, así no asoma
    for v, n in [(v, v.normal.copy()) for v in bm.verts if tapada(v)]: v.co -= n * .008
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < .97 and tapada(v)], context='VERTS')      # el faldón va adentro del pantalón
    bm.to_mesh(camisa.data); bm.free()
    tejer(camisa, tela('camisa', 'camisa_color', 'camisa_normal'), .25, .002)
    tejer(chaleco, tela('chaleco', 'lana_gris_color', 'lana_gris_normal', 1.), .16, .014)
    tejer(pantalon, tela('pantalon', None, 'camisa_normal', .95, (.035, .034, .04)), .2, .002)
    s = chaleco.modifiers.new('borde', 'SOLIDIFY'); s.thickness = .009; s.offset = -1
    prendas = [camisa, chaleco, pantalon]
else:
    saco = solo(ropa, arriba, 'Saco'); pollera = solo(ropa, abajo, 'Pollera')
    tejer(saco, tela('saco', 'lana_bordo_color', 'lana_bordo_normal', 1.), .15, .007)
    tejer(pollera, tela('vestido', 'vestido_color', None, .9), .3, .003)
    prendas = [saco, pollera]
bpy.data.objects.remove(ropa)

if not PADRE:
    # Pelo recogido: el de la empleada sin la cola, más un rodete
    otro, Q = importar('empleada'); pelo = Q['Pelo']; bpy.data.objects.remove(P.pop('Pelo'))
    corre = arm.data.bones['head'].head_local - otro.data.bones['head'].head_local
    quedan = [i for grupo in partes(pelo) if min(pelo.data.vertices[k].co.z for k in grupo) > 1.33 and max(pelo.data.vertices[k].co.y for k in grupo) < .085 for i in grupo]
    pelo2 = solo(pelo, quedan, 'PeloMadre'); pelo2.data.materials.append(tela('rodete', None, None, .5, (.018, .013, .011)))
    bm = bmesh.new(); bm.from_mesh(pelo2.data)
    cen = Vector((0, -.03, 1.50))
    for v in bm.verts: v.co = cen + (v.co - cen) * 1.028 + corre
    capa = bm.loops.layers.uv.verify(); c = Vector((0, .066, 1.472)) + corre
    # Rodete: tres mechones enroscados
    d = bm.verts.layers.deform.verify(); gi = pelo2.vertex_groups['head'].index
    uvs = [l[capa].uv.copy() for f in bm.faces for l in f.loops]; um = Vector((float(np.median([u.x for u in uvs])), float(np.median([u.y for u in uvs]))))
    for vuelta in range(3):
        N, L = 72, 12; filas = []
        for i in range(N):
            a = 2 * math.pi * i / N; R = .027 + .005 * math.sin(3 * a + vuelta * 2.1); q = .025 + .003 * math.sin(2 * a + vuelta)
            eje = c + Vector((math.cos(a) * R, .012 * math.sin(3 * a + vuelta * 2.1) + .012 * (vuelta - 1), math.sin(a) * R)); fila = []
            for k in range(L):
                b = 2 * math.pi * k / L; rad = Vector((math.cos(a), 0, math.sin(a))) * math.cos(b) + Vector((0, 1, 0)) * math.sin(b)
                v = bm.verts.new(eje + rad * q * (1 + .06 * math.sin(k * 3 + i * .5))); v[d][gi] = 1.; fila.append(v)
            filas.append(fila)
        for i in range(N):
            for k in range(L):
                f = bm.faces.new((filas[i][k], filas[(i + 1) % N][k], filas[(i + 1) % N][(k + 1) % L], filas[i][(k + 1) % L])); f.smooth = True; f.material_index = 1
                for l, (u, w) in zip(f.loops, ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1))): l[capa].uv = um + Vector((w / L * .06, u / N * .12))
    bm.to_mesh(pelo2.data); bm.free()
    if 'custom_normal' in pelo2.data.attributes: pelo2.data.attributes.remove(pelo2.data.attributes['custom_normal'])
    pelo2.parent = arm
    for m in pelo2.modifiers:
        if m.type == 'ARMATURE': m.object = arm
    P['Pelo'] = pelo2
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)

# Colores de la época: piel menos naranja, pelo oscuro
for o, k in ((P['Cuerpo'], (.86, .90, .93)), (P['Pelo'], (.20, .145, .12) if not PADRE else (.5, .43, .38)), (P['Zapatillas'], (.35, .33, .33))):
    for n in o.data.materials[0].node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image.colorspace_settings.name != 'Non-Color':
            px = np.empty(len(n.image.pixels), 'f4'); n.image.pixels.foreach_get(px); px = px.reshape(-1, 4); px[:, :3] *= k
            n.image.pixels.foreach_set(px.ravel()); n.image.update(); n.image.pack()

# ---------- Pose ----------
sentado = next(a for a in bpy.data.actions if a.name.split('.')[0] == 'Sentado')
for t in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(t)
arm.animation_data.action = sentado
if sentado.slots: arm.animation_data.action_slot = sentado.slots[0]
bpy.context.scene.frame_set(int(sentado.frame_range[0]))
B = arm.pose.bones; inicial = {b.name: b.matrix_basis.copy() for b in B}
arm.animation_data.action = None
esqueleto(arm)
ASIENTO = .46 + (.095 if PADRE else .085)
MESA = .745
info = {}


def pose(t):
    """t de 0 a 1 dentro del ciclo."""
    for n, m in inicial.items(): B[n].matrix_basis = m
    act()
    b = B['pelvis']; m = b.matrix.copy(); m.translation = Vector((0, .02, ASIENTO)); b.matrix = m; act()
    aire = .5 - .5 * math.cos(2 * math.pi * t); lento = math.sin(2 * math.pi * t)
    x = (1, 0, 0); y = (0, 1, 0); z = (0, 0, 1)
    if PADRE:
        for h, a in (('spine_01', 7), ('spine_02', 7 - .9 * aire), ('spine_03', 6 - .7 * aire)): girar(h, x, a)
        girar('neck_01', x, 14); girar('head', x, 13 + .8 * aire); girar('head', y, 3 + .4 * lento)
        for s in 'lr': girar(f'clavicle_{s}', y, (-1 if s == 'l' else 1) * (3 + 1.2 * aire))
        c = B['head'].matrix.copy(); f = c @ arm.data.bones['head'].matrix_local.inverted()   # reposo -> pose
        frente = f @ (arm.data.bones['head'].head_local + Vector((-.045, -.115, .095)))
        e = brazo('r', frente + Vector((-.02, -.045, -.125)), (-.45, -.35, -1), (.42, .45, 1), (.35, 1, -.1), (10, 22, 18), 3)
        info['codo_r'] = e
        i_ = brazo('l', Vector((.06, -.50, MESA + .035)), (1, .25, -.55), (-.95, -.25, -.04), (0, 0, -1), (8, 14, 10), 2)
        info['codo_l'] = i_
    else:
        for h, a in (('spine_01', 7), ('spine_02', 7 - .9 * aire), ('spine_03', 6 - .7 * aire)): girar(h, x, a)
        girar('neck_01', x, 9); girar('head', x, 9 + .7 * aire); girar('head', z, 5 + .6 * lento); girar('head', y, -4)
        for s in 'lr': girar(f'clavicle_{s}', y, (-1 if s == 'l' else 1) * (2 + 1.1 * aire))
        f = B['head'].matrix @ arm.data.bones['head'].matrix_local.inverted()
        boca = f @ (arm.data.bones['head'].head_local + Vector((.03, -.125, -.025)))
        e = brazo('l', boca + Vector((.03, -.03, -.12)), (.4, -.3, -1), (-.25, .28, 1), (-.45, 1, 0), (16, 28, 22), 2)
        info['codo_l'] = e
        i_ = brazo('r', Vector((.05, -.44, MESA + .035)), (-1, .25, -.55), (.95, -.2, -.04), (0, 0, -1), (10, 16, 12), 2)
        info['codo_r'] = i_
    info['cabeza'] = B['head'].matrix.translation.copy()


accion = bpy.data.actions.new('Escuchar'); arm.animation_data.action = accion; previo = {}
for k in range(0, CUADROS + 1, PASO):
    pose((k % CUADROS) / CUADROS)
    for b in B:
        q = b.rotation_quaternion.copy()
        if b.name in previo and previo[b.name].dot(q) < 0: q.negate()
        previo[b.name] = q; b.rotation_quaternion = q; b.keyframe_insert('rotation_quaternion', frame=k); b.keyframe_insert('location', frame=k)
print(QUIEN, {k: tuple(round(c, 3) for c in v) for k, v in info.items()})
for a in list(bpy.data.actions):
    if a is not accion: bpy.data.actions.remove(a)
bpy.context.scene.frame_start, bpy.context.scene.frame_end = 0, CUADROS

for o in bpy.data.objects:
    if o.type != 'MESH': continue
    o.parent = arm
    s = next((m for m in o.modifiers if m.type == 'SOLIDIFY'), None)
    if s:   # el grosor va antes del esqueleto
        bpy.context.view_layer.objects.active = o
        for m in o.modifiers:
            if m.type == 'ARMATURE': m.show_viewport = False
        bpy.ops.object.modifier_move_to_index(modifier=s.name, index=0); bpy.ops.object.modifier_apply(modifier=s.name)
        for m in o.modifiers: m.show_viewport = True
bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{QUIEN}.glb', export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIVE_ACTIONS', export_force_sampling=True, export_image_format='AUTO')
