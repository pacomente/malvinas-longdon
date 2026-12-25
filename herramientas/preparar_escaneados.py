"""Junta en un modelo las rocas y los pastos escaneados de Poly Haven (CC0), con menos caras y centrados, listos para repetir por el monte.
Uso: python preparar_escaneados.py <carpeta con los .gltf de Poly Haven> <carpeta de salida>
Salen rocas.glb, matas.glb y cajones.glb. rocas.json guarda lo que mide cada roca, para generar_monte.py."""
import sys, json, math
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix

DE, SALIDA = Path(sys.argv[-2]), Path(sys.argv[-1])


def traer(nombre):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(DE / nombre / f'{nombre}.gltf'))
    return [o for o in bpy.data.objects if o not in antes and o.type == 'MESH']


def aflojar(o, caras):
    """Deja la malla con esa cantidad de caras, en metros y con el origen en el medio (o en el pie, si es una mata)."""
    bpy.context.view_layer.update(); o.data = o.data.copy(); o.data.transform(o.matrix_world); o.parent = None; o.matrix_world = Matrix(); n = len(o.data.polygons)
    if n > caras:
        bpy.context.view_layer.objects.active = o; m = o.modifiers.new('d', 'DECIMATE'); m.ratio = caras / n
        for x in bpy.data.objects: x.select_set(x == o)
        bpy.ops.object.modifier_apply(modifier='d')


def centrar(o, pie=False):
    P = [v.co for v in o.data.vertices]; a = Vector([min(p[i] for p in P) for i in range(3)]); b = Vector([max(p[i] for p in P) for i in range(3)]); c = (a + b) / 2
    if pie: c.z = a.z
    o.data.transform(Matrix.Translation(-c)); return tuple((b - a) / 2)


def guardar(archivo, lista):
    for o in bpy.data.objects: o.select_set(o in lista)
    bpy.ops.export_scene.gltf(filepath=str(SALIDA / archivo), export_format='GLB', use_selection=True, export_yup=True, export_tangents=True, export_image_format='JPEG', export_jpeg_quality=88, export_animations=False)
    print(archivo, [(o.name, len(o.data.polygons)) for o in lista])


bpy.ops.wm.read_factory_settings(use_empty=True)
rocas = traer('rock_moss_set_01') + traer('rock_moss_set_02'); medidas = {}
for i, o in enumerate(rocas): aflojar(o, 5200); o.name = f'Roca{i:02d}'; medidas[o.name] = centrar(o)
guardar('rocas.glb', rocas); choque = {}
for o in rocas:
    aflojar(o, 150); choque[o.name] = {'media': medidas[o.name], 'puntos': [[round(x, 4) for x in v.co] for v in o.data.vertices], 'caras': [list(p.vertices) for p in o.data.polygons]}
(SALIDA / 'rocas.json').write_text(json.dumps(choque))

bpy.ops.wm.read_factory_settings(use_empty=True)
matas = [o for o in traer('grass_medium_02') if o.name[-1] in 'bcde'] + [o for o in traer('wild_rooibos_bush') if o.name[-1] in 'cd']
for o in matas:
    aflojar(o, 620 if 'grass' in o.name else 4300); centrar(o, True); o.name = ('Pasto_' if 'grass' in o.name else 'Arbusto_') + o.name[-1]
guardar('matas.glb', matas)

bpy.ops.wm.read_factory_settings(use_empty=True); cajas = []
for modelo, nombre, caras in (('old_military_crate', 'Cajon', 5000), ('ammo_box', 'Lata', 1800)):
    piezas = traer(modelo); grupos = {}
    for o in piezas: grupos.setdefault('Abierto' if o.name.endswith('_b') and modelo[0] == 'o' else '', []).append(o)
    for clave, L in grupos.items():
        for o in L: aflojar(o, 10 ** 9)
        for x in bpy.data.objects: x.select_set(x in L)
        bpy.context.view_layer.objects.active = L[0]; bpy.ops.object.join(); L[0].name = nombre + clave; aflojar(L[0], caras); centrar(L[0], True); cajas.append(L[0])
guardar('cajones.glb', cajas)
