"""Beto, Ramón y Sosa en Longdon: la cara de cada uno, con el uniforme, el equipo y los movimientos del soldado. Llevan el mismo fusil que Martín.
Uso: python generar_companeros.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [beto_longdon|ramon_longdon|sosa_longdon]
l1a1.glb (preparar_l1a1.py) tiene que estar en la carpeta de salida."""
import bpy
from personajes import QUIEN, importar, esqueleto, act
from generar_vecinos import sin_acciones, achicar
from uniforme_soldado import vestir_soldado
from generar_soldado import armar, animar, juntar_equipo, exportar

# Cuerpo, lo que lleva en la cabeza, piel y pelo: los mismos que tienen en los otros capítulos
GENTE = {'beto_longdon': ('lucho', 'casco', (.88, .91, .94), (.30, .21, .16)), 'ramon_longdon': ('pibe', 'gorro', (.66, .60, .56), (.20, .16, .14)), 'sosa_longdon': ('oficinista', 'casco', (.85, .85, .85), (.16, .13, .11))}

base, cabeza, piel, pelo = GENTE[QUIEN]
arm, P, camisa = vestir_soldado(base, cabeza, piel, pelo)
for o in list(bpy.data.objects):
    if o.name.startswith(('Mochila', 'Pestanas')): bpy.data.objects.remove(o)
if 'Trotar' not in bpy.data.actions:      # solo algunos modelos de base lo traen; los huesos son los mismos
    otro, Q = importar('ema'); sin_acciones(otro)
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
armar(arm, ['l1a1']); esqueleto(arm); sin_acciones(arm); achicar(1024); act()
animar(arm, ('l1a1',)); equipo = juntar_equipo()
for o, k in ((equipo, .45), (next(o for o in bpy.data.objects if o.name.startswith('Camisa')), .7)):
    bpy.context.view_layer.objects.active = o; d = o.modifiers.new('Menos', 'DECIMATE'); d.ratio = k; bpy.ops.object.modifier_move_to_index(modifier='Menos', index=0); bpy.ops.object.modifier_apply(modifier='Menos')
print('caras', sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons))
exportar(arm)
