"""La gente del fondo del festejo: cada vecino congelado en medio de un salto o un aplauso, con pocos triángulos y su propia ropa.
Uso: python3 generar_gente_lejos.py <carpeta con los vecinos ya convertidos> <salida.glb>"""
import sys
import bpy

ENTRA, SALE = sys.argv[-2:]
POSES = {2: ('Cantar', 14), 3: ('Palmas', 20), 4: ('Saltar', 8), 5: ('Cantar', 40), 6: ('Cantar', 60), 7: ('Palmas', 45), 8: ('Cantar', 25), 9: ('Saltar', 12), 10: ('Saltar', 5), 12: ('Cantar', 70)}
TRIANGULOS = {'Cuerpo': 1500, 'Cara': 520, 'Pelo': 400}

bpy.ops.wm.read_factory_settings(use_empty=True); hechas = []
for n, (accion, cuadro) in POSES.items():
    antes, acciones = set(bpy.data.objects), set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=f'{ENTRA}/vecino_{n}.glb'); nuevos = [o for o in bpy.data.objects if o not in antes]
    arm = next(o for o in nuevos if o.type == 'ARMATURE'); a = next(x for x in bpy.data.actions if x not in acciones and x.name.startswith(accion)); d = arm.animation_data or arm.animation_data_create()
    for t in d.nla_tracks: t.mute = True
    d.action = a; d.action_slot = a.slots[0]; bpy.context.scene.frame_set(cuadro); partes = []
    for o in [o for o in nuevos if o.type == 'MESH' and o.name.startswith(tuple(TRIANGULOS))]:
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = bpy.data.meshes.new_from_object(e); me.transform(o.matrix_world); q = bpy.data.objects.new('p', me); bpy.context.scene.collection.objects.link(q)
        me.calc_loop_triangles(); m = q.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, TRIANGULOS[o.name.split('.')[0]] / len(me.loop_triangles)); q.data = bpy.data.meshes.new_from_object(q.evaluated_get(bpy.context.evaluated_depsgraph_get())); q.modifiers.clear(); partes.append(q)
    for o in nuevos: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in partes]; bpy.context.view_layer.objects.active = partes[0]; bpy.ops.object.join(); partes[0].name = f'Lejos{n}'; partes[0].data.polygons.foreach_set('use_smooth', [True] * len(partes[0].data.polygons)); hechas.append(partes[0])
for x in list(bpy.data.actions): bpy.data.actions.remove(x)
bpy.ops.export_scene.gltf(filepath=SALE, export_format='GLB', export_yup=True, export_animations=False, export_image_format='AUTO'); print([(o.name, len(o.data.polygons)) for o in hechas])
