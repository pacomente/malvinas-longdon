"""Lo que comparten gente_real.py (soldados) y civil_real.py (los demás): traer a una persona de la biblioteca Rocketbox de Microsoft (MIT), llevarla a nuestro esqueleto y grabarle movimientos de actores.
Los últimos argumentos del programa son: <carpeta Assets de Rocketbox> <carpeta de texturas> <modelo.glb> <salida.glb> <quién>"""
import math, sys
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ROCKET, TEX, ENTRA, SALE, QUIEN = sys.argv[-5:]
# Los gestos de la cara que usa el juego: nombre nuestro, y de qué formas sale
GESTOS = {'A': {'AA_VI_10_aa': 1.}, 'E': {'AA_VI_11_E': 1.}, 'I': {'AA_VI_12_I': 1.}, 'O': {'AA_VI_13_O': 1.}, 'U': {'AA_VI_14_U': 1.}, 'M': {'AA_VI_01_PP': 1.}, 'F': {'AA_VI_02_FF': 1.}, 'S': {'AA_VI_07_SS': 1.}, 'L': {'AA_VI_08_nn': 1.}, 'Abierta': {'AK_25_JawOpen': 1.},
          'Parpadeo': {'AK_09_EyeBlinkLeft': 1., 'AK_10_EyeBlinkRight': 1.}, 'Enojo': {'AU_04_BrowLowerer': 1., 'AU_09_NoseWrinkler': .5, 'AU_07_LidTightener': .5}, 'Miedo': {'AU_01_InnerBrowRaiser': 1., 'AU_05_UpperLidRaiser': .8, 'AU_20_LipStretcher': .5}, 'Triste': {'AU_01_InnerBrowRaiser': .9, 'AU_15_LipCornerDepressor': 1., 'AU_41_LidDroop': .5}, 'Frio': {'AK_19_EyeSquintLeft': .8, 'AK_20_EyeSquintRight': .8, 'AU_24_LipPressor': .8}}
DEDOS = dict(zip('01234', ('thumb', 'index', 'middle', 'ring', 'pinky')))
MAPA = {'Pelvis': 'pelvis', 'Spine': 'spine_01', 'Spine1': 'spine_02', 'Spine2': 'spine_03', 'Neck': 'neck_01', 'Head': 'head'}
for l, s in (('L', 'l'), ('R', 'r')):
    MAPA |= {f'{l} {a}': f'{b}_{s}' for a, b in (('Clavicle', 'clavicle'), ('UpperArm', 'upperarm'), ('Forearm', 'lowerarm'), ('Hand', 'hand'), ('Thigh', 'thigh'), ('Calf', 'calf'), ('Foot', 'foot'), ('Toe0', 'ball'))}
    MAPA |= {f'{l} Finger{d}{k}': f'{n}_0{i + 1}_{s}' for d, n in DEDOS.items() for i, k in enumerate(('', '1', '2'))}
SIGUE = {'pelvis': 'spine_01', 'spine_01': 'spine_02', 'spine_02': 'spine_03', 'spine_03': 'neck_01', 'neck_01': 'head'}
for s in 'lr': SIGUE |= {f'clavicle_{s}': f'upperarm_{s}', f'upperarm_{s}': f'lowerarm_{s}', f'lowerarm_{s}': f'hand_{s}', f'hand_{s}': f'middle_01_{s}', f'thigh_{s}': f'calf_{s}', f'calf_{s}': f'foot_{s}', f'foot_{s}': f'ball_{s}'} | {f'{n}_0{k}_{s}': f'{n}_0{k + 1}_{s}' for n in DEDOS.values() for k in (1, 2)}
suave = lambda t: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., t)))

bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=ENTRA)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); D = arm.data.bones; J = {b.name: arm.matrix_world @ b.head_local for b in D}
if arm.animation_data: arm.animation_data.action = None
arm.data.pose_position = 'REST'; bpy.context.view_layer.update()
viejas = [o for o in bpy.data.objects if o.type == 'MESH' and len(o.data.materials)]; nombre_mat = lambda m: (m.name if m else '').split('.')[0]


def traer(quien):
    """El modelo de Rocketbox en metros, con los pies en el suelo y mirando para donde miran los nuestros (-Y)."""
    antes = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=f'{ROCKET}/Avatars/{quien}/Export/{quien.split("/")[1]}_facial.fbx'); nuevos = [o for o in bpy.data.objects if o not in antes]
    a = next(o for o in nuevos if o.type == 'ARMATURE'); m = max((o for o in nuevos if o.type == 'MESH'), key=lambda o: len(o.data.vertices)); a.data.pose_position = 'REST'; bpy.context.view_layer.update()
    juntas = {MAPA[b.name[6:]]: a.matrix_world @ b.head_local for b in a.data.bones if b.name[6:] in MAPA}; ojos = [a.matrix_world @ a.data.bones[f'Bip01 {l}Eye'].head_local for l in 'LR']
    return a, m, juntas, ojos, nuevos


A_DONDE = J


def calzar(m, juntas, cuello=False):
    """Lleva cada parte del cuerpo al lugar que tiene en nuestro esqueleto. Con cuello, el cuello conserva su largo: el de nuestro esqueleto es más largo."""
    alto = (A_DONDE['head'].z - A_DONDE['foot_l'].z) / (juntas['head'].z - juntas['foot_l'].z); M = {}; J = dict(A_DONDE)
    if cuello: d = J['head'] - J['neck_01']; J['neck_01'] = J['neck_01'] - Vector((0, 0, .022)); J['head'] = J['neck_01'] + d.normalized() * (juntas['head'] - juntas['neck_01']).length * alto * 1.08
    def matriz(h):
        if h in M: return M[h]
        a, b = juntas[h], J[h]; padre = {v: k for k, v in SIGUE.items()}.get(h)
        if h in ('pelvis', 'head') or h not in SIGUE: G = M[h] = Matrix.Translation(b) @ (Matrix.Scale(alto, 4) if h in ('pelvis', 'head') or not padre else (lambda R: R)(matriz(padre).to_3x3().to_4x4())) @ Matrix.Translation(-a); return G
        d0, d1 = juntas[SIGUE[h]] - a, J[SIGUE[h]] - b; q = d0.rotation_difference(d1); e = d1.normalized(); k = d1.length / d0.length; S = Matrix.Scale(alto, 4) @ Matrix.Scale(k / alto, 4, d0.normalized()); M[h] = Matrix.Translation(b) @ q.to_matrix().to_4x4() @ S @ Matrix.Translation(-a); return M[h]
    grupos = {g.index: MAPA.get(g.name[6:], 'head') for g in m.vertex_groups if g.name.startswith('Bip01 ')}; W = m.matrix_world; formas = m.data.shape_keys.key_blocks; base = np.empty(len(m.data.vertices) * 3, 'f4'); formas[0].data.foreach_get('co', base); base = base.reshape(-1, 3)
    pesos = []; sale = np.empty_like(base); giro = np.empty((len(base), 3, 3), 'f4')
    for v in m.data.vertices:
        w = {}
        for g in v.groups:
            if g.group in grupos and g.weight > 0: w[grupos[g.group]] = w.get(grupos[g.group], 0) + g.weight
        t = sum(w.values()) or 1; w = {k: x / t for k, x in w.items()} or {'pelvis': 1.}; p = W @ Vector(base[v.index]); T = Matrix(((0,) * 4,) * 4)
        for h, x in w.items(): T += matriz(h) * x
        sale[v.index] = (T @ p); giro[v.index] = np.array((T @ W).to_3x3()); pesos.append(w)
    deltas = {}
    for n, mezcla in GESTOS.items():
        d = np.zeros_like(base)
        for f, x in mezcla.items(): c = np.empty(base.size, 'f4'); formas[f].data.foreach_get('co', c); d += x * (c.reshape(-1, 3) - base)
        deltas[n] = np.einsum('nij,nj->ni', giro, d)
    return sale, deltas, pesos, matriz


def malla(nombre, m, sale, deltas, pesos, caras, mats, de_cara):
    """Objeto nuevo con esas caras, sus pesos y sus gestos."""
    usados = sorted({i for c in caras for i in m.data.polygons[c].vertices}); nuevo = {i: k for k, i in enumerate(usados)}; me = bpy.data.meshes.new(nombre); me.from_pydata([sale[i].tolist() for i in usados], [], [[nuevo[i] for i in m.data.polygons[c].vertices] for c in caras])
    uv = me.uv_layers.new(name='UVMap'); de = m.data.uv_layers.active.data; k = 0
    for c, p in zip(caras, me.polygons):
        p.use_smooth = True; p.material_index = de_cara(c)
        for l in m.data.polygons[c].loop_indices: uv.data[k].uv = de[l].uv; k += 1
    for x in mats: me.materials.append(x)
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o)
    for i in usados:
        for h, x in pesos[i].items(): (o.vertex_groups.get(h) or o.vertex_groups.new(name=h)).add([nuevo[i]], x, 'REPLACE')
    if deltas:
        o.shape_key_add(name='Basis')
        for n, d in deltas.items():
            if abs(d[usados]).max() < 1e-4: continue
            f = o.shape_key_add(name=n); f.data.foreach_set('co', (sale[usados] + d[usados]).astype('f4').ravel())
    o.parent = arm; o.matrix_parent_inverse = arm.matrix_world.inverted(); mod = o.modifiers.new('Esqueleto', 'ARMATURE'); mod.object = arm; return o


def material(nombre, color, normal, rug, fuerza=1.):
    m = bpy.data.materials.new(nombre); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Roughness'].default_value = rug
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{TEX}/{color}.jpg', check_existing=True); nt.links.new(t.outputs[0], b.inputs['Base Color'])
    if normal:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{TEX}/{normal}.jpg', check_existing=True); t.image.colorspace_settings.name = 'Non-Color'; n = nt.nodes.new('ShaderNodeNormalMap'); n.inputs['Strength'].default_value = fuerza; nt.links.new(t.outputs[0], n.inputs['Color']); nt.links.new(n.outputs[0], b.inputs['Normal'])
    return m


def piezas(m, caras):
    """Grupos de caras que se tocan (por posición, no por costura)."""
    padre = {}; F = lambda i: i if padre.setdefault(i, i) == i else F(padre[i]); lugar = {}
    sys.setrecursionlimit(100000)
    for c in caras:
        V = [lugar.setdefault(tuple(round(x, 3) for x in m.data.vertices[i].co), i) for i in m.data.polygons[c].vertices]
        for v in V[1:]: padre[F(v)] = F(V[0])
    G = {}
    for c in caras: G.setdefault(F(lugar[tuple(round(x, 3) for x in m.data.vertices[m.data.polygons[c].vertices[0]].co)]), []).append(c)
    return sorted(G.values(), key=len, reverse=True)


# --- Los movimientos de actores, sobre nuestro esqueleto ---
PADRE = {b.name: b.parent.name if b.parent else None for b in D}; ORDEN = []
def bajar(b): ORDEN.append(b.name); [bajar(c) for c in b.children]
[bajar(b) for b in D if not b.parent]
A0 = np.array(arm.matrix_world); REPOSO = {b.name: A0 @ np.array(b.matrix_local) for b in D}; INV = {k: np.linalg.inv(v) for k, v in REPOSO.items()}
ramas = lambda h: [h] + [x for b in D[h].children for x in ramas(b.name)]; BRAZO = {l: ramas(f'clavicle_{l}') for l in 'lr'}; FAL = [h for h in ORDEN if h.startswith('fal')]


def preparar_movimientos(archivo, matriz):
    """matriz: la que devolvió calzar() con el cuerpo."""
    global MOV, RB, Q, ALTO
    MOV = np.load(f'{TEX}/{archivo}'); RB = [MAPA.get(h) for h in MOV['huesos']]; Q = {h: np.array(matriz(h).to_3x3().normalized()) for h in SIGUE | {k: '' for k in MAPA.values()}}; ALTO = matriz('pelvis').to_scale().z


def vieja(nombre, seg=0.):
    """La postura completa de un movimiento anterior, en ese segundo."""
    a = bpy.data.actions[nombre]; ad = arm.animation_data; ad.action = a; ad.action_slot = a.slots[0]; bpy.context.scene.frame_set(int(seg * 30)); bpy.context.view_layer.update(); r = {b.name: A0 @ np.array(b.matrix) for b in arm.pose.bones}; ad.action = None; return r


def grabar(nombre, poses, ritmo=1.):
    """Guarda como movimiento una lista de posturas completas, una por cuadro, y cierra el ciclo con la primera."""
    claves = {}; antes = {}; n = len(poses)
    for T in poses:
        for h in ORDEN:
            pa = PADRE[h]; L = (INV[pa] @ REPOSO[h]) if pa else REPOSO[h]; B = np.linalg.inv((T[pa] if pa else np.eye(4)) @ L) @ T[h]; q = Matrix(B[:3, :3].tolist()).normalized().to_quaternion()
            if h in antes and antes[h].dot(q) < 0: q.negate()
            antes[h] = q; claves.setdefault(h, []).append((q, B[:3, 3].copy()))
    if nombre in bpy.data.actions: bpy.data.actions.remove(bpy.data.actions[nombre])
    a = bpy.data.actions.new(nombre); ranura = a.slots.new('OBJECT', arm.name); tira = a.layers.new('Capa').strips.new(type='KEYFRAME'); bolsa = tira.channelbag(ranura, ensure=True); cuadros = np.arange(n + 1) * ritmo
    for h, K in claves.items():
        K = K + [K[0]] if K[0][0].dot(K[-1][0]) >= 0 else K + [(-K[0][0], K[0][1])]; q = np.array([k[0][:] for k in K]); p = np.array([k[1] for k in K]); vias = [('rotation_quaternion', i, q[:, i]) for i in range(4)] + ([('location', i, p[:, i]) for i in range(3)] if h == 'pelvis' or h in FAL or h == 'pistola' else [])
        for via, i, v in vias:
            c = bolsa.fcurves.new(f'pose.bones["{h}"].{via}', index=i); c.keyframe_points.add(n + 1); c.keyframe_points.foreach_set('co', np.column_stack([cuadros, v]).ravel())
            c.keyframe_points.foreach_set('interpolation', [1] * (n + 1))


def bucle(R, P, n=14):
    """Funde el final con el comienzo, para que se repita sin salto."""
    if np.abs(R[0] - R[-1]).max() < .12: return R[:-1], P[:-1]
    R, P = R.copy(), P.copy(); m = len(R) - n
    for k in range(n):
        t = 1 - suave((k + 1) / n); U = R[k] * (1 - t) + R[m + k] * t; u, _, v = np.linalg.svd(U); R[k] = u @ v; P[k] = P[k] * (1 - t) + P[m + k] * t
    return R[:m], P[:m]


def actuar(nombre, clip, brazos={}, fal=None, inclina=0., desde=0, hasta=None, paso=0.):
    """Graba un movimiento. brazos: {'r': postura vieja de donde sale ese brazo}; fal: 'mano', 'espalda' o None (enterrado); inclina: grados hacia adelante por el peso; paso: a cuántos metros por segundo tiene que pisar."""
    R, P = bucle(MOV[clip + '_r'][desde:hasta], MOV[clip + '_p'][desde:hasta]); n = len(R); poses = []; pies = []
    for f in range(n):
        G = {h: R[f, k] for k, h in enumerate(RB) if h}; T = {}
        for h in ORDEN:
            pa = PADRE[h]; libre = (T[pa] @ INV[pa] @ REPOSO[h]) if pa else REPOSO[h].copy()
            if h in G:
                M = libre.copy(); g = G[h] @ Q[h].T
                if inclina and h not in ('pelvis',) and not h.startswith(('thigh', 'calf', 'foot', 'ball')): x = math.radians(inclina * {'spine_01': .4, 'spine_02': .8, 'neck_01': .5, 'head': .1}.get(h, 1.)); g = np.array(((1, 0, 0), (0, math.cos(x), -math.sin(x)), (0, math.sin(x), math.cos(x)))) @ g
                M[:3, :3] = g @ REPOSO[h][:3, :3]
                if h == 'pelvis': M[:3, 3] = REPOSO[h][:3, 3] + ALTO * P[f]
                T[h] = M
            else: T[h] = libre
        for l, v in brazos.items():
            S = T['spine_03'] @ np.linalg.inv(v['spine_03'])
            for h in BRAZO[l]: T[h] = S @ v[h]
        if FAL:
            v = brazos.get('r')
            for h in FAL: T[h] = (T['hand_r'] @ np.linalg.inv(v['hand_r']) if fal == 'mano' else T['spine_03'] @ np.linalg.inv(v['spine_03'])) @ v[h] if fal else np.array(Matrix.Translation((0, 0, -4))) @ REPOSO[h]
        pies.append((T['foot_l'][:3, 3], T['foot_r'][:3, 3]))
        poses.append(T)
    ritmo = 1.
    if paso:
        y = np.array(pies)[..., 1]; z = np.array(pies)[..., 2]; d = (np.roll(y, -1, 0) - y) * 30; ritmo = float(np.median(d[z < z.min(0) + .018])) / paso; print(nombre, 'pisa a', round(ritmo * paso, 2), 'y pasa a', paso)
    grabar(nombre, poses, ritmo)
