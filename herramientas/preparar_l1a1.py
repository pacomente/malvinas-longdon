"""Pasa el fusil L1A1 animado de Sketchfab (autores y licencia en docs/CREDITOS.md) a lo que usa el campo de tiro.
Uso: python preparar_l1a1.py <l1a1_slr_-_animated.glb> <carpeta de salida>
Salen dos archivos: l1a1.glb, el fusil solo en piezas sueltas y con el mismo sistema que fal.glb (el caño apunta a -Y, el origen es la empuñadura), que usa generar_soldado.py;
y brazos_l1a1.glb, los brazos y el fusil para la primera persona, con las animaciones originales. El origen queda en los ojos.
El original no está en el repositorio porque pesa 107 MB. Lo que se cambia: tamaño real (1,143 m), texturas más chicas y la manga del color de nuestra campera."""
import sys, math
import bpy
import numpy as np
from mathutils import Vector, Matrix

ORIGINAL, SALIDA = sys.argv[-2:]
LARGO, LARGO_ORIGINAL = 1.143, 1.3672
K = LARGO / LARGO_ORIGINAL
EMPUNADURA = Vector((0, -.125, -.009))      # en el original
LUGAR = Vector((-.110, -.30, -.200))      # de la empuñadura respecto del ojo, parecido al del FAL
CAMPERA = (.058, .070, .040)
# Cuadros de cada movimiento dentro de la animación original
MOVIMIENTOS = {'Quieto': (200, 229), 'Apuntar': (1, 1), 'Disparar': (1, 8), 'RecargarVacio': (9, 89), 'Recargar': (90, 151), 'Guardar': (152, 163), 'Sacar': (163, 199), 'Golpe': (230, 250)}
PIEZAS = {'base': 'Fija', 'bolt': 'Cerrojo', 'handle': 'Manija', 'magazine': 'Cargador', 'magrelease': 'Traba', 'trigger': 'Gatillo'}
MEDIA_VUELTA = Matrix.Rotation(math.pi, 4, 'Z')


def importar():
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = 30
    bpy.ops.import_scene.gltf(filepath=ORIGINAL); bpy.context.scene.frame_set(1); return bpy.context.scene


def achicar(tope):
    for i in bpy.data.images:
        if i.size[0] > tope: i.scale(tope, tope)


def pintar_manga(imagen):
    """La mitad de abajo de la textura es la manga: conserva sus pliegues con el verde de la campera. Los guantes quedan como estaban."""
    w, h = imagen.size; p = np.array(imagen.pixels[:], np.float32).reshape(h, w, 4); n = int(h * .535); m = p[:n, :, :3]
    luz = m.mean(2, keepdims=True); luz = np.clip(luz / np.median(luz[: , : w * 2 // 3]), .55, 1.8); srgb = np.array([1.055 * c ** (1 / 2.4) - .055 for c in CAMPERA], np.float32)
    p[:n, :, :3] = np.clip(srgb * .74 * luz ** .7, 0, 1); imagen.pixels[:] = p.ravel(); imagen.update()


def sueltas():
    """Las piezas del fusil: nombre y mallas."""
    return {n: [o for o in bpy.data.objects if o.type == 'MESH' and o.parent and o.parent.name == f'L1A1_SLR_{k}'] for k, n in PIEZAS.items()}


def hornear(o, matriz, nombre):
    """Copia la malla con esa matriz aplicada, sin padre ni animación."""
    d = o.data.copy(); d.transform(matriz); d.name = nombre; c = bpy.data.objects.new(nombre, d); bpy.context.scene.collection.objects.link(c)
    for g in o.vertex_groups: c.vertex_groups.new(name=g.name)
    return c


def juntar(objetos, nombre):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objetos: o.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]
    if len(objetos) > 1: bpy.ops.object.join()
    objetos[0].name = nombre; return objetos[0]


def dejar_solo(quedan):
    for o in list(bpy.data.objects):
        if o not in quedan: bpy.data.objects.remove(o)
    for a in list(bpy.data.actions):
        if a.name not in MOVIMIENTOS and a.name != 'Correr': bpy.data.actions.remove(a)


def exportar(nombre, animado):
    bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/{nombre}.glb', export_format='GLB', export_yup=True, export_animations=animado, export_animation_mode='ACTIONS', export_force_sampling=True, export_image_format='JPEG', export_image_quality=93)


A_MODELO = Matrix.Scale(K, 4) @ MEDIA_VUELTA @ Matrix.Translation(-EMPUNADURA)


def fusil():
    importar(); achicar(1024)
    quedan = [juntar([hornear(o, A_MODELO @ o.matrix_world, 'Malla' + n) for o in mallas], 'Malla' + n) for n, mallas in sueltas().items()]
    dejar_solo(quedan); exportar('l1a1', False)


def brazos():
    escena = importar(); achicar(2048); OJO = Matrix.Translation(LUGAR) @ A_MODELO; adentro = OJO.inverted()
    viejo = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); piel = next(o for o in bpy.data.objects if o.type == 'MESH' and any(m.type == 'ARMATURE' for m in o.modifiers))
    color = next(n.image for n in piel.data.materials[0].node_tree.nodes if n.type == 'TEX_IMAGE' and any(l.to_socket.name == 'Base Color' for l in n.outputs[0].links)); pintar_manga(color)
    usados = {piel.vertex_groups[g.group].name for v in piel.data.vertices for g in v.groups if g.weight > 0}
    reposo = {b.name: viejo.matrix_world @ b.matrix_local for b in viejo.data.bones if b.name in usados}; mallas = sueltas(); padres = {n: o[0].parent for n, o in mallas.items()}; base = {n: p.matrix_world.copy() for n, p in padres.items()}
    # Un esqueleto nuevo, sin jerarquía: cada hueso lleva su movimiento en el sistema del ojo
    arm = bpy.data.objects.new('Esqueleto', bpy.data.armatures.new('Esqueleto')); escena.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    hueso_de = {n: 'l1a1' if n == 'Fija' else 'l1a1_' + n.lower() for n in mallas}
    for n in hueso_de.values(): b = arm.data.edit_bones.new(n); b.head = (0, 0, 0); b.tail = (0, .1, 0); b.roll = 0
    for n, m in reposo.items(): b = arm.data.edit_bones.new(n); b.head = (OJO @ m).translation; b.tail = b.head + Vector((0, .03, 0)); b.roll = 0
    bpy.ops.object.mode_set(mode='OBJECT')
    o = hornear(piel, OJO @ piel.matrix_world, 'Brazos'); quedan = [o]
    for n, l in mallas.items():
        p = juntar([hornear(x, A_MODELO @ x.matrix_world, n) for x in l], f'Arma_l1a1_{n}'); p.vertex_groups.clear(); p.vertex_groups.new(name=hueso_de[n]).add(range(len(p.data.vertices)), 1., 'REPLACE'); quedan.append(p)
    for x in quedan: x.parent = arm; x.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    B = arm.pose.bones
    for b in B: b.rotation_mode = 'QUATERNION'
    quietos = {b.name: b.bone.matrix_local.copy() for b in B}; a_modelo_inv = A_MODELO.inverted()

    def leer(cuadro):
        """Dónde está cada hueso en ese cuadro del original."""
        escena.frame_set(cuadro); r = {}
        for n, m in reposo.items(): r[n] = OJO @ (viejo.matrix_world @ viejo.pose.bones[n].matrix) @ m.inverted() @ adentro @ quietos[n]
        for n, p in padres.items(): r[hueso_de[n]] = OJO @ p.matrix_world @ base[n].inverted() @ a_modelo_inv @ quietos[hueso_de[n]]
        return r
    poses = {k: leer(k) for k in range(1, 251)}
    centro = Matrix.Translation(LUGAR); g = math.radians
    corre = Matrix.Translation(Vector((.035, .06, -.04))) @ centro @ Matrix.Rotation(g(34), 4, 'Z') @ Matrix.Rotation(g(-28), 4, 'X') @ Matrix.Rotation(g(12), 4, 'Y') @ centro.inverted()
    tomas = {n: [poses[k] for k in range(a, b + 1)] for n, (a, b) in MOVIMIENTOS.items()}; tomas['Correr'] = [{n: corre @ m for n, m in poses[1].items()}]; tomas['Apuntar'] *= 2; tomas['Correr'] *= 2
    arm.animation_data_create()
    for nombre, cuadros in tomas.items():
        arm.animation_data.action = bpy.data.actions.new(nombre); previo = {}
        for k, pose in enumerate(cuadros):
            for b in B:
                m = quietos[b.name].inverted() @ pose[b.name]; l, q, e = m.decompose()
                if b.name in previo and previo[b.name].dot(q) < 0: q.negate()
                previo[b.name] = q; b.location, b.rotation_quaternion = l, q; b.keyframe_insert('location', frame=k); b.keyframe_insert('rotation_quaternion', frame=k)
                if max(abs(x - 1) for x in e) > .01: print('escala rara', nombre, k, b.name, e[:])
    # Cuánto se mueve el fusil en la espera y en el disparo
    for n in ('Quieto', 'Disparar'): print(n, [tuple(round(x * 1000, 1) for x in (c['l1a1'].translation - poses[1]['l1a1'].translation)) + (round(math.degrees((c['l1a1'].to_3x3() @ poses[1]['l1a1'].to_3x3().inverted()).to_quaternion().angle), 2),) for c in tomas[n][::3]])
    print('cerrojo al disparar', [round((c['l1a1'].inverted() @ c['l1a1_cerrojo']).translation.y * 1000) for c in tomas['Disparar']]); print('cerrojo en RecargarVacio', [round((c['l1a1'].inverted() @ c['l1a1_cerrojo']).translation.y * 1000) for c in tomas['RecargarVacio'][::3]]); print('cerrojo en Sacar', [round((c['l1a1'].inverted() @ c['l1a1_cerrojo']).translation.y * 1000) for c in tomas['Sacar'][::3]])
    for n in ('Recargar', 'RecargarVacio'): print('cargador en', n, [round((c['l1a1'].inverted() @ c['l1a1_cargador']).translation.length * 1000) for c in tomas[n][::2]])
    arm.animation_data.action = None; dejar_solo(quedan + [arm]); exportar('brazos_l1a1', True)


fusil(); brazos()
