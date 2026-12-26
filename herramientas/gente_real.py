"""Cambia el cuerpo de un soldado ya generado por uno de la biblioteca Rocketbox de Microsoft (MIT), sobre el mismo esqueleto: las armas, el equipo y los movimientos siguen sirviendo.
Antes hay que correr ropa_real.py, que hace las texturas, y movimientos_reales.py, que deja movimientos.npz en la misma carpeta.
Uso: python3 gente_real.py <carpeta Assets de Rocketbox> <carpeta de texturas> <modelo.glb> <salida.glb> <quién>"""
import math
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from gente_comun import *
from gente_comun import ROCKET, TEX, ENTRA, SALE, QUIEN

P_, A_ = 'Professions/', 'Adults/'
# De quién es la cara, el tono de las manos y si usa gorra
GENTE = {'teniente': (P_ + 'Military_Male_05', 'claro', True), 'sargento': (P_ + 'Medical_Male_03', 'trigo', True), 'beto': (P_ + 'Sports_Male_04', 'claro', False), 'ramon': (P_ + 'Business_Male_05', 'trigo', False), 'sosa': (A_ + 'Male_Adult_20', 'claro', False),
         'monte_1': (P_ + 'Business_Male_03', 'claro', False), 'monte_2': (A_ + 'Male_Adult_08', 'claro', False), 'monte_3': (P_ + 'Police_Male_06', 'claro', False), 'monte_4': (P_ + 'Medical_Male_01', 'claro', False), 'monte_5': (A_ + 'Male_Adult_07', 'trigo', False), 'ingles': (A_ + 'Male_Adult_16', 'ingles', False)}
CUERPO = P_ + 'Military_Male_05'
MANDO, POR_CUAL = QUIEN in ('teniente', 'sargento'), sum(map(ord, QUIEN)) % 3

cara_de, tono, con_gorra = GENTE[QUIEN]
# El cuerpo, con la ropa
a, m, juntas, ojos_, nuevos = traer(CUERPO); sale, deltas, pesos, matriz = calzar(m, juntas); matriz_cuerpo = matriz; cabeza = next(i for i, x in enumerate(m.data.materials) if 'head' in x.name); ropa = [p.index for p in m.data.polygons if p.material_index != cabeza]
tela = material('tela_uniforme', f'uniforme_{tono}', 'uniforme_normal', .92, 1.3); cuerpo = malla('Cuerpo', m, sale, None, pesos, ropa, [tela], lambda c: 0)
if con_gorra:      # la gorra está pegada en la textura de la cara: se reconoce por su lugar en la hoja
    uv = m.data.uv_layers.active.data; en = lambda c: np.mean([uv[l].uv[:] for l in m.data.polygons[c].loop_indices], 0); gorra = [p.index for p in m.data.polygons if p.material_index == cabeza and en(p.index)[1] < .56 and en(p.index)[0] > .30 and min(sale[i][2] for i in p.vertices) > J['head'].z + .06]; print('gorra', len(gorra)); ojos_gorra = sum((matriz('head') @ o for o in ojos_), Vector()) / 2
    if QUIEN != 'teniente': malla('Gorra', m, sale, None, pesos, gorra, [material('gorra', 'cara_teniente', 'cara_teniente_normal', .92)], lambda c: 0)
if cara_de != CUERPO:
    otros = nuevos; a, m, juntas, ojos_, nuevos = traer(cara_de); sale, deltas, pesos, matriz = calzar(m, juntas); [bpy.data.objects.remove(o) for o in otros]
ojos = sum((matriz('head') @ o for o in ojos_), Vector()) / 2; print('ojos', [round(x, 3) for x in ojos], 'cabeza', [round(x, 3) for x in J['head']])
caras = [p.index for p in m.data.polygons if 'head' in m.data.materials[p.material_index].name]; ojo_de = {g.index for g in m.vertex_groups if g.name in ('Bip01 REye', 'Bip01 LEye')}; es_ojo = {v.index for v in m.data.vertices if sum(g.weight for g in v.groups if g.group in ojo_de) > .5}
piel = material('piel', f'cara_{QUIEN}', f'cara_{QUIEN}_normal', .62); ojo = material('ojos', f'cara_{QUIEN}', None, .12); rostro = malla('Cara', m, sale, deltas, pesos, caras, [piel, ojo], lambda c: 1 if all(i in es_ojo for i in m.data.polygons[c].vertices) else 0)
for o in nuevos: bpy.data.objects.remove(o)

# --- El equipo: se queda, corrido hasta apoyar sobre la ropa nueva ---
LONAS = {'lona_equipo', 'mochila', 'poncho', 'rollo', 'frazada_rollo', 'casco', 'bufanda', 'cuero', 'marmita'}
SACAR = {'Camisa', 'Pantalon', 'cuero_negro', 'cordon', 'suela', 'bigote', 'gorro', 'corderito', 'piel', 'ojos', 'pelo', 'cejas', 'pestanas'}
eje = lambda z: J['spine_01'].lerp(J['spine_03'], max(-.5, min(1.6, (z - J['spine_01'].z) / (J['spine_03'].z - J['spine_01'].z))))
def juntar(objs, mats=None):
    """Una sola malla con esos objetos; con mats, solo las caras de esos materiales."""
    bm = bmesh.new()
    for o in objs:
        t = o.data.copy(); t.transform(o.matrix_world); solo = bmesh.new(); solo.from_mesh(t)
        if mats: bmesh.ops.delete(solo, geom=[f for f in solo.faces if nombre_mat(o.data.materials[f.material_index]) not in mats], context='FACES')
        solo.to_mesh(t); solo.free(); bm.from_mesh(t); bpy.data.meshes.remove(t)
    return bm
def contorno(bm):
    """A qué distancia del eje del torso queda la tela, por ángulo y altura."""
    bmesh.ops.triangulate(bm, faces=bm.faces); arbol = BVHTree.FromBMesh(bm); R = np.full((60, 72), np.nan); z0, z1 = J['pelvis'].z - .30, J['neck_01'].z + .02
    for i in range(60):
        z = z0 + (z1 - z0) * i / 59; c = eje(z); c.z = z
        for j in range(72):
            g = 2 * math.pi * j / 72; d = Vector((math.cos(g), math.sin(g), 0)); h = arbol.ray_cast(c + d * .27, -d, .27)[0]
            if h and abs(h.x) < .21: R[i, j] = (h - c).length
    return R, z0, z1
Rv, z0, z1 = contorno(juntar(viejas, {'Camisa', 'Pantalon'})); Rn, _, _ = contorno(juntar([cuerpo])); dif = Rn - Rv; dif = np.where(np.isnan(dif), np.nanmedian(dif), dif).clip(-.09, .06)
for _ in range(5): dif = (np.roll(dif, 1, 1) + dif * 2 + np.roll(dif, -1, 1)) / 4; q = np.pad(dif, ((1, 1), (0, 0)), mode='edge'); dif = (q[:-2] + q[1:-1] * 2 + q[2:]) / 4
print('corrimiento', round(float(dif.min()), 3), round(float(dif.max()), 3))
TORSO = {'pelvis', 'spine_01', 'spine_02', 'spine_03'}; ojos_viejos = [v.co for o in viejas if o.name.startswith('Ojos') for v in [type('v', (), {'co': o.matrix_world @ x.co}) for x in o.data.vertices]]; ojos_viejos = sum(ojos_viejos, Vector()) / len(ojos_viejos)
for o in viejas:
    if o.name.startswith(('Arma', 'Malla')) or any(nombre_mat(x).startswith(('Mag_FAL', 'L1A1')) for x in o.data.materials) or not o.data.materials: continue
    fuera = {i for i, x in enumerate(o.data.materials) if nombre_mat(x) in SACAR}; bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in fuera], context='FACES'); grupos = {g.index: g.name for g in o.vertex_groups}; capa = bm.verts.layers.deform.active; W = o.matrix_world; Wi = W.inverted()
    if not bm.faces: bm.free(); bpy.data.objects.remove(o); continue
    for v in bm.verts:
        w = {grupos[g]: x for g, x in v[capa].items()} if capa else {}; h = max(w, key=w.get) if w else ''; p = W @ v.co
        if h == 'head': p = ojos + (p - ojos_viejos); p = p + (Vector((p.x * .035, (p.y - ojos.y - .09) * .05, 0)))
        elif h in TORSO:
            c = eje(p.z); q = Vector((p.x - c.x, p.y - c.y, 0)); i = (p.z - z0) / (z1 - z0) * 59; j = (math.atan2(q.y, q.x) / (2 * math.pi) * 72) % 72; i0 = max(0, min(58, int(i))); fi = max(0, min(1, i - i0)); j0 = int(j) % 72; fj = j - int(j); f = lambda a_, b_: dif[a_, b_ % 72]
            e = (f(i0, j0) * (1 - fj) + f(i0, j0 + 1) * fj) * (1 - fi) + (f(i0 + 1, j0) * (1 - fj) + f(i0 + 1, j0 + 1) * fj) * fi; p = p + q.normalized() * (e + .004)
        v.co = Wi @ p
    bm.to_mesh(o.data); bm.free()
for m_ in list(bpy.data.meshes):
    if not m_.users: bpy.data.meshes.remove(m_)
for m_ in bpy.data.materials:      # al equipo se le da su tela; antes era un color liso
    n, nt = nombre_mat(m_), m_.node_tree; b = next((x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED'), None) if nt else None
    if n == 'hebilla' and b: b.inputs['Base Color'].default_value = (.035, .034, .026, 1); b.inputs['Metallic'].default_value = .6; b.inputs['Roughness'].default_value = .55
    if not b or n not in LONAS or (n == 'casco' and any(l.to_socket.name == 'Base Color' for l in nt.links)): continue
    for l in [l for l in nt.links if l.to_socket == b.inputs['Base Color']]: nt.links.remove(l)
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{TEX}/{n}.jpg', check_existing=True); nt.links.new(t.outputs[0], b.inputs['Base Color'])
arm.data.pose_position = 'POSE'

preparar_movimientos('movimientos.npz', matriz_cuerpo)


def aplastar():
    """Cuerpo a tierra: el pecho pegado al suelo y no levantado, temblando."""
    T0 = vieja('CuerpoATierra'); poses = []
    for f in range(60):
        T = dict(T0); tiembla = .5 * math.sin(f * 2 * math.pi / 60) + .35 * math.sin(f * 2 * math.pi / 12)
        for h, g in (('spine_01', 13 + .3 * tiembla), ('spine_03', 13 + .3 * tiembla), ('neck_01', -9)):
            c, x = T[h][:3, 3].copy(), math.radians(g); R = np.eye(4); R[:3, :3] = ((1, 0, 0), (0, math.cos(x), -math.sin(x)), (0, math.sin(x), math.cos(x))); R[:3, 3] = c - R[:3, :3] @ c
            for r in ramas(h): T[r] = R @ T[r]
        for h in ('foot_l', 'foot_r'):      # los pies estirados para atrás: de punta se clavaban en el suelo
            c, x = T[h][:3, 3].copy(), math.radians(58); R = np.eye(4); R[:3, :3] = ((1, 0, 0), (0, math.cos(x), -math.sin(x)), (0, math.sin(x), math.cos(x))); R[:3, 3] = c - R[:3, :3] @ c
            for r in ramas(h): T[r] = R @ T[r]
        poses.append(T)
    grabar('CuerpoATierra', poses)


def respirar(nombre):
    """La misma postura, con el pecho que sube y baja y el brazo que no está del todo firme."""
    T0 = vieja(nombre); poses = []
    for f in range(96):
        T = dict(T0); u = f * 2 * math.pi / 96
        for h, g in (('spine_02', 1.1 * math.sin(u)), ('spine_03', .9 * math.sin(u + .4)), ('neck_01', -1.6 * math.sin(u + .3)), ('clavicle_r', .5 * math.sin(3 * u))):
            c, x = T[h][:3, 3].copy(), math.radians(g); R = np.eye(4); R[:3, :3] = ((1, 0, 0), (0, math.cos(x), -math.sin(x)), (0, math.sin(x), math.cos(x))); R[:3, 3] = c - R[:3, :3] @ c
            for r in ramas(h): T[r] = R @ T[r]
        poses.append(T)
    grabar(nombre, poses)


FIJOS = {n: vieja(n) for n in ('Parado', 'ParadoCorrea', 'Formado') if n in bpy.data.actions}
for b in arm.pose.bones: b.rotation_mode = 'QUATERNION'; b.matrix_basis = Matrix()
if MANDO:
    for n in ('MarchaCorrea', 'MarchaSin', 'ParadoCorrea', 'ParadoSin', 'Arenga', 'Grita'): bpy.data.actions.remove(bpy.data.actions[n])
    for i, c in enumerate(('gestic_talk_angry_01', 'gestic_talk_self_assured_01', 'gestic_talk_excited_01', 'gestic_talk_self_assured_02')): actuar(f'Arenga_{i + 1}', c)
    for i, c in enumerate(('gestic_talk_angry_02', 'gestic_talk_excited_02', 'gestic_talk_angry_01')): actuar(f'Grita_{i + 1}', c)
    actuar('Parado', 'idle_angry_01'); actuar('Escucha', 'gestic_listen_angry_01'); actuar('Marcha', 'walk_neutral_01', paso=1.1); actuar('Correr', 'run_neutral_01', paso=2.9)
    if 'Pistola' in bpy.data.actions: respirar('Pistola')
    cuantas = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=ENTRA.rsplit('/', 1)[0] + '/monte_1.glb')      # tirarse al suelo: la misma postura que la tropa
    [bpy.data.objects.remove(o) for o in set(bpy.data.objects) - cuantas]; [bpy.data.actions.remove(a) for a in list(bpy.data.actions) if a.name.endswith('.001') or a.name in ('CuatroPatas', 'Formado', 'Viva', 'MarchaCorrea', 'MarchaSin', 'ParadoCorrea', 'ParadoSin', 'Gatear')]
elif 'Marcha' in bpy.data.actions:
    P, C = FIJOS['Parado'], FIJOS['ParadoCorrea']; quieto = ('idle_neutral_03', 'idle_neutral_05', 'idle_breathe_02')[POR_CUAL]; anda = ('walk_neutral_01', 'walk_neutral_02', 'walk_neutral_01')[POR_CUAL]
    actuar('Parado', quieto, {'r': P}, 'mano', 5); actuar('ParadoCorrea', quieto, {'r': C, 'l': C}, 'mano', 5); actuar('Marcha', anda, {'r': P}, 'mano', 6, paso=1.1); actuar('MarchaCorrea', anda, {'r': C, 'l': C}, 'mano', 6, paso=1.1); actuar('Correr', 'run_neutral_01', {'r': P}, 'mano', 6, paso=2.9)
    actuar('ParadoSin_1', 'idle_nervous_01'); actuar('ParadoSin_2', 'idle_neutral_05'); actuar('Escucha', 'gestic_listen_nervous_01'); actuar('Llora', 'gestic_listen_sad_01'); actuar('MarchaSin', 'walk_bruised' if POR_CUAL == 0 else 'walk_slow_01', paso=1.1); bpy.data.actions.remove(bpy.data.actions['ParadoSin'])
    if 'Formado' in FIJOS:
        F = FIJOS['Formado']; bpy.data.actions.remove(bpy.data.actions['Formado']); bpy.data.actions.remove(bpy.data.actions['Viva'])
        for i, c in enumerate((quieto, 'idle_nervous_01', 'idle_look_around_01')): actuar(f'Formado_{i + 1}', c, {'r': F}, 'espalda', 3)
        desde = (4, 158, 8)[POR_CUAL]; actuar('Viva', 'cheer_02', {'r': F}, 'espalda', desde=desde, hasta=desde + 104)
elif 'Caminar' in bpy.data.actions:      # los de Longdon: del pecho para arriba mandan las posturas con el fusil, así que solo cambian las piernas y la cintura
    B = {n: vieja(n) for n in ('l1a1_Bajo',)}['l1a1_Bajo']
    actuar('Quieto', ('idle_neutral_03', 'idle_neutral_05', 'idle_breathe_02')[POR_CUAL], {'r': B, 'l': B}); actuar('Caminar', 'walk_neutral_01', {'r': B, 'l': B}, paso=1.15); actuar('Trotar', 'run_neutral_01', {'r': B, 'l': B}, paso=2.9)
if 'CuerpoATierra' in bpy.data.actions: aplastar()
# El casco baja un poco en la nuca: derecho como estaba, desde atrás se le veía el hueco
for o in bpy.data.objects:
    if o.type != 'MESH': continue
    v = {i for p in o.data.polygons if o.data.materials and o.data.materials[p.material_index] and nombre_mat(o.data.materials[p.material_index]).startswith('casco') for i in p.vertices}
    if not v: continue
    P = np.array([o.data.vertices[i].co[:] for i in v]); eje = Vector((0, P[:, 1].min() + .03, P[:, 2].min())); G = Matrix.Translation(eje) @ Matrix.Rotation(math.radians(-10), 4, 'X') @ Matrix.Diagonal((1, .95, 1, 1)) @ Matrix.Translation(-eje)
    for i in v:
        o.data.vertices[i].co = G @ o.data.vertices[i].co
    if o.data.shape_keys:
        for k in o.data.shape_keys.key_blocks:
            for i in v: k.data[i].co = G @ k.data[i].co
    print('casco', o.name, len(v))
# Las otras copias de mallas y huesos no van
bpy.ops.export_scene.gltf(filepath=SALE, export_format='GLB', export_animation_mode='ACTIONS', export_yup=True, export_morph=True, export_morph_normal=False, export_image_format='AUTO', export_force_sampling=True)
print('hecho', QUIEN)
