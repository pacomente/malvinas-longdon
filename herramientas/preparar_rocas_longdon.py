"""Junta las rocas escaneadas de Poly Haven (CC0) que se parecen a las de Longdon: crestas grises y partidas, lajas y bloques. Quedan paradas como en la naturaleza: no se estiran ni se dan vuelta.
Uso: python preparar_rocas_longdon.py <carpeta con los .gltf de Poly Haven> <carpeta de salida>
Salen rocas_longdon.glb, rocas_longdon.json (medidas y choque, para generar_trinchera.py) y trastos.glb (la pala y el bidón), que va en herramientas/texturas_base. Después, compartir_texturas.py assets/escaneados/rocas_longdon.glb."""
import sys, json
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix

DE, SALIDA = Path(sys.argv[-2]), Path(sys.argv[-1])
# modelo, nombre en el juego, caras a la vista, caras del choque
ROCAS = [('namaqualand_cliff_02', 'Cresta', 24000, 900), ('namaqualand_cliff_01', 'Farallon', 15000, 500), ('rock_face_01', 'Estratos', 11000, 300), ('rock_face_02', 'Colmillo', 9000, 220), ('namaqualand_boulder_02', 'Grupo', 4500, 220),
         ('namaqualand_boulder_03', 'Bloque', 4500, 160), ('namaqualand_boulder_04', 'Penasco', 4500, 160), ('boulder_01', 'Canto', 2800, 120), ('namaqualand_boulder_05', 'Laja', 1500, 90), ('namaqualand_boulder_06', 'Cuna', 1500, 90),
         ('namaqualand_boulder_05', 'Cascote', 420, 40), ('namaqualand_boulder_06', 'Astilla', 420, 40), ('namaqualand_rocks_01', 'Piedra', 500, 40)]


def traer(modelo):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(DE / modelo / f'{modelo}.gltf')); bpy.context.view_layer.update()
    lista = [o for o in bpy.data.objects if o not in antes and o.type == 'MESH']
    for o in lista: o.data = o.data.copy(); o.data.transform(o.matrix_world)
    for o in lista: o.parent = None; o.matrix_world = Matrix()
    return lista


def aflojar(o, caras):
    # Las costuras de la textura parten la malla: primero se sueldan, si no al sacar caras se abren grietas
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(o.data); bm.free()
    if len(o.data.polygons) <= caras: return
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = caras / sum(len(p.vertices) - 2 for p in o.data.polygons)
    for x in bpy.data.objects: x.select_set(x == o)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='d')


def centrar(o):
    """El origen queda en el medio de la planta y al ras del pie."""
    P = [v.co for v in o.data.vertices]; a = Vector([min(p[i] for p in P) for i in range(3)]); b = Vector([max(p[i] for p in P) for i in range(3)])
    o.data.transform(Matrix.Translation(-Vector(((a.x + b.x) / 2, (a.y + b.y) / 2, a.z)))); return [round(x, 3) for x in b - a]


def guardar(archivo, lista):
    for o in bpy.data.objects: o.select_set(o in lista)
    bpy.ops.export_scene.gltf(filepath=str(SALIDA / archivo), export_format='GLB', use_selection=True, export_yup=True, export_tangents=True, export_image_format='JPEG', export_jpeg_quality=88, export_animations=False)
    print(archivo, [(o.name, len(o.data.polygons)) for o in lista])


bpy.ops.wm.read_factory_settings(use_empty=True); lista, medidas = [], {}
for modelo, nombre, ver, _ in ROCAS:
    piezas = traer(modelo)
    for i, o in enumerate(piezas):
        aflojar(o, ver); o.name = nombre + (chr(65 + i) if len(piezas) > 1 else ''); o.data.shade_smooth(); medidas[o.name] = centrar(o); lista.append(o)
guardar('rocas_longdon.glb', lista); choque = {}
caras = {n: c for _, n, _, c in ROCAS}
for o in lista:
    aflojar(o, caras.get(o.name) or caras[o.name[:-1]]); choque[o.name] = {'mide': medidas[o.name], 'puntos': [[round(x, 3) for x in v.co] for v in o.data.vertices], 'caras': [list(p.vertices) for p in o.data.polygons]}
(SALIDA / 'rocas_longdon.json').write_text(json.dumps(choque, separators=(',', ':')))

bpy.ops.wm.read_factory_settings(use_empty=True); trastos = []
for modelo, nombre, caras in (('rusted_spade_01', 'Pala', 1800), ('metal_jerrycan_green', 'Bidon', 3000)):
    piezas = traer(modelo)
    for x in bpy.data.objects: x.select_set(x in piezas)
    bpy.context.view_layer.objects.active = piezas[0]
    if len(piezas) > 1: bpy.ops.object.join()
    o = piezas[0]; o.name = nombre; aflojar(o, caras); o.data.shade_smooth(); centrar(o); trastos.append(o)
guardar('trastos.glb', trastos)
