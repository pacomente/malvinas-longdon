"""Graba la corrida de combate, que comparten todos los soldados de Longdon: las piernas y la cintura son de un actor de Rocketbox (MIT). El torso con el fusil lo inclina y lo hamaca scripts/punteria.gd.
Uso: python3 carrera_real.py <carpeta Assets de Rocketbox> <carpeta con carrera.npz> <britanico.glb> <carrera.glb> soldado"""
import gente_comun as g
from gente_comun import *

a, m, juntas, ojos, nuevos = traer('Professions/Military_Male_05'); matriz = calzar(m, juntas)[3]
B = vieja('l1a1_Bajo'); arm.data.pose_position = 'POSE'
for x in list(bpy.data.actions): bpy.data.actions.remove(x)
preparar_movimientos('carrera.npz', matriz)
for nombre, clip in (('Correr', 'run_fast_01'), ('Correr2', 'run_fast_02'), ('Correr3', 'run_neutral')): actuar(nombre, clip, {'r': B, 'l': B}, paso=4.6)
for o in list(bpy.data.objects):
    if o != arm: bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=g.SALE, export_format='GLB', export_animation_mode='ACTIONS', export_yup=True, export_force_sampling=True)
