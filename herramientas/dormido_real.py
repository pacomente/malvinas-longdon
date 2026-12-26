"""Le pone una cabeza nueva a uno de los que duermen en la cuadra: solo se le ve la cabeza, así que la cama y el cuello de la camisa quedan como estaban.
Uso: python3 dormido_real.py <dormido viejo.glb> <beto_cuadra viejo.glb> <recluta ya convertido.glb> <salida.glb>"""
import sys
import numpy as np
import bpy
from mathutils import Matrix

CAMA, PARADO, NUEVO, SALE = sys.argv[-4:]


def abrir(archivo):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=archivo); return [o for o in bpy.data.objects if o not in antes]


def puntos(objetos, nombre):
    """Dónde está cada punto de la cabeza, por su lugar en la hoja de la textura."""
    o = next(o for o in objetos if o.name.startswith(nombre)); uv = o.data.uv_layers[0].data; return {(round(uv[l.index].uv.x, 4), round(uv[l.index].uv.y, 4)): o.matrix_world @ o.data.vertices[l.vertex_index].co for l in o.data.loops}


bpy.ops.wm.read_factory_settings(use_empty=True); b = puntos(abrir(CAMA), 'Rapado'); bpy.ops.wm.read_factory_settings(use_empty=True); a = puntos(abrir(PARADO), 'Rapado'); comunes = sorted(a.keys() & b.keys()); print('puntos', len(comunes)); a, b = (np.array([x[k] for k in comunes]) for x in (a, b))
# El movimiento que lleva la cabeza parada a la dormida (Kabsch)
ca, cb = a.mean(0), b.mean(0); u, _, v = np.linalg.svd((a - ca).T @ (b - cb)); d = np.sign(np.linalg.det(v.T @ u.T)); R = v.T @ np.diag([1, 1, d]) @ u.T; print('error', np.median(np.abs((a - ca) @ R.T + cb - b)))
bpy.ops.wm.read_factory_settings(use_empty=True); abrir(CAMA); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type == 'MESH' and o.name.startswith(('Cejas', 'Cuerpo', 'Ojos', 'Rapado'))]
nuevos = abrir(NUEVO); cara = next(o for o in nuevos if o.name.startswith('Cara')); llaves = cara.data.shape_keys.key_blocks; W = cara.matrix_world.copy(); p = np.array([W @ (k.co + (llaves['Parpadeo'].data[i].co - k.co)) for i, k in enumerate(llaves[0].data)])
cara.shape_key_clear(); cara.modifiers.clear(); cara.parent = None; cara.matrix_world = Matrix()
for i, q in enumerate((p - ca) @ R.T + cb): cara.data.vertices[i].co = q
for o in nuevos:
    if o != cara: bpy.data.objects.remove(o)
for x in list(bpy.data.actions): bpy.data.actions.remove(x)
bpy.ops.export_scene.gltf(filepath=SALE, export_format='GLB', export_yup=True, export_image_format='AUTO', export_animations=False); print('hecho')
