"""La gente del fondo del festejo: tres figuras simples, sin cara ni huesos, que el juego repite muchas veces.
Uso: python generar_siluetas.py <carpeta con los vecinos> <carpeta de salida>"""
import sys
import bpy, bmesh

VECINOS, SALIDA = sys.argv[-2:]
TRIANGULOS = 420
bpy.ops.wm.read_factory_settings(use_empty=True)
figuras = []
for n, accion, cuadro in ((1, 'Saltar', 6), (5, 'Cantar', 8), (8, 'Palmas', 8)):
    antes = set(bpy.data.objects); acciones = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=f'{VECINOS}/vecino_{n}.glb'); nuevos = [o for o in bpy.data.objects if o not in antes]
    arm = next(o for o in nuevos if o.type == 'ARMATURE')
    for t in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(t)
    a = next(x for x in bpy.data.actions if x not in acciones and x.name.startswith(accion)); arm.animation_data.action = a; arm.animation_data.action_slot = a.slots[0]
    bpy.context.scene.frame_set(cuadro); bpy.context.view_layer.update(); ver = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for o in nuevos:
        if o.type != 'MESH' or o.name.split('.')[0] in ('Ojos', 'Pestanas', 'Cejas', 'Icosphere'): continue
        e = o.evaluated_get(ver); me = e.to_mesh(); me.transform(o.matrix_world); bm.from_mesh(me); e.to_mesh_clear()
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004); bmesh.ops.triangulate(bm, faces=bm.faces)
    for c in list(bm.loops.layers.uv): bm.loops.layers.uv.remove(c)
    me = bpy.data.meshes.new(f'Silueta{len(figuras) + 1}'); total = len(bm.faces); bm.to_mesh(me); bm.free()
    for o in nuevos: bpy.data.objects.remove(o)
    o = bpy.data.objects.new(me.name, me); bpy.context.scene.collection.objects.link(o); figuras.append(o)
    bpy.context.view_layer.objects.active = o; r = o.modifiers.new('Cascara', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = .022; bpy.ops.object.modifier_apply(modifier=r.name); total = 2 * len(me.polygons)
    m = o.modifiers.new('Simple', 'DECIMATE'); m.ratio = TRIANGULOS / total; o.select_set(True); bpy.ops.object.modifier_apply(modifier=m.name)
    me.materials.clear(); me.shade_smooth(); print(o.name, len(me.polygons))
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
bpy.ops.export_scene.gltf(filepath=f'{SALIDA}/siluetas.glb', export_format='GLB', export_yup=True, export_animations=False)
