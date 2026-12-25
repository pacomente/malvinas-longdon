"""Beto, Ramón y Sosa en Longdon: la cara de cada uno, con el uniforme, el equipo y los movimientos del soldado. Llevan el mismo fusil que Martín.
Uso: python generar_companeros.py <carpeta de personajes> <carpeta de texturas> <carpeta de salida> [beto_longdon|ramon_longdon|sosa_longdon]
l1a1.glb (preparar_l1a1.py) tiene que estar en la carpeta de salida."""
import math
import bpy
from mathutils import Vector, Matrix
import personajes
from personajes import QUIEN, importar, esqueleto, act, girar, apuntar, brazo, largo
from generar_vecinos import sin_acciones, achicar
from uniforme_soldado import vestir_soldado
from generar_soldado import armar, llevar, girado, grabar, limpiar, animar, juntar_equipo, exportar

# Cuerpo, lo que lleva en la cabeza, piel y pelo: los mismos que tienen en los otros capítulos
GENTE = {'beto_longdon': ('lucho', 'casco', (.88, .91, .94), (.30, .21, .16)), 'ramon_longdon': ('pibe', 'gorro', (.66, .60, .56), (.20, .16, .14)), 'sosa_longdon': ('oficinista', 'casco', (.85, .85, .85), (.16, .13, .11))}



def malherido(arm, m):
    """Para el que no puede seguir solo: sentado en el suelo, agarrándose la pierna, y del hombro de otro, que va a su derecha."""
    B = personajes.B
    def pata(l, tobillo, polo):
        th = B[f'thigh_{l}'].matrix.translation.copy(); v = tobillo - th; l1, l2 = largo(f'thigh_{l}', f'calf_{l}'), largo(f'calf_{l}', f'foot_{l}'); D = min(v.length, l1 + l2 - .002); n = v.normalized(); a = (l1 ** 2 - l2 ** 2 + D * D) / (2 * D); p = Vector(polo); p = (p - n * p.dot(n)).normalized()
        apuntar(f'thigh_{l}', f'calf_{l}', th + n * a + p * math.sqrt(max(0, l1 ** 2 - a * a))); apuntar(f'calf_{l}', f'foot_{l}', th + n * D)
    def sentado(t):
        u = math.sin(2 * math.pi * t / 3.2); limpiar(); b = B['pelvis']; q = b.bone.matrix_local.copy(); q.translation = Vector(); b.matrix = Matrix.Translation((0, .10, .14)) @ girado(-16, 0, 0) @ q; act()
        pata('l', Vector((.16, -.74, .085)), (.25, 0, 1)); pata('r', Vector((-.20, -.42, .09)), (-.35, 0, 1))
        girar('spine_02', (1, 0, 0), 14 + 1.5 * u); girar('spine_03', (1, 0, 0), 12); girar('neck_01', (1, 0, 0), 6 - 2 * u); girar('head', (0, 0, 1), -14 + 5 * u); act()
        llevar('l1a1', Matrix.Translation((-.62, -.05, .05)) @ girado(4, 88, 12)); r = B['thigh_l'].matrix.translation.lerp(B['calf_l'].matrix.translation, .62)
        brazo('l', r + Vector((.075, .03, .055)), (1, .6, -.1), (-.45, -.75, -.3), (-.5, .1, -1), curva=(30, 40, 28)); brazo('r', r + Vector((-.055, .06, .085)), (-1, .5, -.1), (.55, -.7, -.35), (.2, .1, -1), curva=(30, 40, 28))
    def colgado(t):
        u = math.sin(2 * math.pi * t / 3.2); m.firme(t); girar('spine_03', (1, 0, 0), 19 + u); girar('spine_03', (0, 1, 0), -7); girar('neck_01', (1, 0, 0), 10); girar('head', (1, 0, 0), 8 + 2 * u); girar('head', (0, 0, 1), -10); act()
        p = B['spine_03'].matrix.translation.copy(); h = B['upperarm_r'].matrix.translation.copy()
        llevar('l1a1', Matrix.Translation(p + Vector((.02, .20, -.10))) @ girado(-62, 0, 90))
        brazo('r', h + Vector((-.44, .16, .04)), (0, .5, -1), (-.8, -.5, -.3), (0, -.6, -1), curva=(26, 36, 24)); brazo('l', p + Vector((.06, -.24, -.30)), (1, .3, -.5), (-1, -.1, -.1), (0, 1, 0), curva=(26, 36, 24))
    grabar('Herido', 3.2, sentado, 6); grabar('l1a1_DelHombro', 3.2, colgado, 6)


base, cabeza, piel, pelo = GENTE[QUIEN]
arm, P, camisa = vestir_soldado(base, cabeza, piel, pelo)
for o in list(bpy.data.objects):
    if o.name.startswith(('Mochila', 'Pestanas')): bpy.data.objects.remove(o)
if 'Trotar' not in bpy.data.actions:      # solo algunos modelos de base lo traen; los huesos son los mismos
    otro, Q = importar('ema'); sin_acciones(otro)
    for o in list(Q.values()) + [otro]: bpy.data.objects.remove(o)
armar(arm, ['l1a1']); esqueleto(arm); sin_acciones(arm); achicar(1024); act()
m = animar(arm, ('l1a1',)); QUIEN == 'ramon_longdon' and malherido(arm, m); equipo = juntar_equipo()
for o, k in ((equipo, .45), (next(o for o in bpy.data.objects if o.name.startswith('Camisa')), .7)):
    bpy.context.view_layer.objects.active = o; d = o.modifiers.new('Menos', 'DECIMATE'); d.ratio = k; bpy.ops.object.modifier_move_to_index(modifier='Menos', index=0); bpy.ops.object.modifier_apply(modifier='Menos')
print('caras', sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons))
exportar(arm)
