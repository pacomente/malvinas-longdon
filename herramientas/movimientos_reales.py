"""Junta los movimientos captados de actores de la biblioteca Rocketbox (MIT) que usa el juego, como giros respecto de la postura de reposo.
Uso: python3 movimientos_reales.py <carpeta Assets de Rocketbox> <salida.npz> [civil | carrera]"""
import glob, sys
import numpy as np
import bpy
from mathutils import Matrix

CIVIL, CARRERA = sys.argv[-1] == 'civil', sys.argv[-1] == 'carrera'; ROCKET, SALE = sys.argv[-3:-1] if CIVIL or CARRERA else sys.argv[-2:]
CLIPS = """gestic_talk_angry_01 gestic_talk_angry_02 gestic_talk_excited_01 gestic_talk_excited_02 gestic_talk_self_assured_01 gestic_talk_self_assured_02 gestic_talk_nervous_01 gestic_talk_sad_01
gestic_listen_angry_01 gestic_listen_nervous_01 gestic_listen_sad_01 gestic_listen_neutral_01 idle_angry_01 idle_neutral_01 idle_neutral_03 idle_neutral_05 idle_breathe_01 idle_breathe_02 idle_nervous_01 idle_nervous_02 idle_look_around_01
cheer_01 cheer_02 cheer_03 walk_neutral_01 walk_neutral_02 walk_slow_01 walk_bruised run_neutral_01""".split()
if CIVIL: CLIPS = [g + c for g in ('m_', 'f_') for c in 'idle_neutral_01 idle_neutral_03 idle_breathe_01 gestic_talk_neutral_01 gestic_talk_neutral_02 gestic_talk_nervous_01 walk_neutral_01 walk_neutral_02 cheer_01 cheer_02 cheer_03 claphands_01 claphands_02'.split()]
if CARRERA: CLIPS = ['run_fast_01', 'run_fast_02', 'run_neutral']
MAXIMO = 240 if CIVIL else 330


def limpio(): bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = 30
def giro(M): return np.array(M.to_3x3().normalized())


limpio(); bpy.ops.import_scene.fbx(filepath=f'{ROCKET}/Avatars/Professions/Military_Male_05/Export/Military_Male_05_facial.fbx'); a = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); HUESOS = [b.name for b in a.data.bones if b.name.split(' ')[-1][0].isupper() and 'Eye' not in b.name and not any(x in b.name for x in ('Jaw', 'Lip', 'lip', 'Mouth', 'Masseter', 'Caninus', 'Cheek', 'brow', 'Nose', 'Tongue'))]
QUIETO = {h: a.matrix_world @ a.data.bones[h].matrix_local for h in HUESOS}; D = {'huesos': np.array([h[6:] for h in HUESOS])}; print(len(HUESOS))
for c in CLIPS:
    limpio(); bpy.ops.import_scene.fbx(filepath=sorted(glob.glob(f'{ROCKET}/Animations/*/{c if CIVIL else 'm_' + c}.max.fbx'))[0], use_anim=True); a = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); f0, f1 = (int(x) for x in a.animation_data.action.frame_range); f1 = min(f1, f0 + MAXIMO); R = np.empty((f1 - f0 + 1, len(HUESOS), 3, 3), 'f4'); P = np.empty((f1 - f0 + 1, 3), 'f4'); Q = [giro(QUIETO[h].inverted()) for h in HUESOS]
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f); W = a.matrix_world
        for k, h in enumerate(HUESOS): R[f - f0, k] = giro(W @ a.pose.bones[h].matrix) @ Q[k]
        P[f - f0] = (W @ a.pose.bones['Bip01 Pelvis'].matrix).translation - QUIETO['Bip01 Pelvis'].translation
    if 'walk' in c or 'run' in c: t = np.arange(len(P)); P[:, :2] -= np.outer(t - t.mean(), (P[-1, :2] - P[0, :2]) / (len(P) - 1)) + P[:, :2].mean(0)      # camina en el lugar
    D[c + '_r'], D[c + '_p'] = R, P; print(c, f1 - f0 + 1, 'pelvis', P.mean(0).round(3), 'cierra', round(float(np.abs(R[0] - R[-1]).max()), 2))
np.savez_compressed(SALE, **D)
