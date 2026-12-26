"""Saca el L1A1 de un soldado de Longdon y lo deja solo, en una malla, para colgárselo a los de la columna (scripts/caminante.gd). El origen es la empuñadura, igual que en el hueso "fal".
Uso: python3 sacar_fusil.py <beto_longdon.glb> <fusil.glb>"""
import sys
import bpy

bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[-2])
piezas = [o for o in bpy.data.objects if o.name.startswith('Arma_l1a1_')]
for o in piezas: o.modifiers.clear(); o.parent = None; o.matrix_world.identity(); o.vertex_groups.clear()
for o in list(bpy.data.objects):
    if o not in piezas: bpy.data.objects.remove(o)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
for o in piezas: o.select_set(True)
bpy.context.view_layer.objects.active = piezas[0]; bpy.ops.object.join(); piezas[0].name = 'Fusil'
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format='GLB', export_yup=True, export_tangents=True, export_animations=False)
print('caras', len(piezas[0].data.polygons), list(piezas[0].dimensions))
