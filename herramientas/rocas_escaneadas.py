"""Rocas escaneadas (preparar_escaneados.py) para los terrenos modelados: elige cuál va en cada lugar, deja su choque y escribe dónde va cada una para que Pedregal las ponga en el juego.
Lo usan generar_monte.py y generar_huella.py."""
import json, math, random
import bpy, bmesh
from mathutils import Vector, Matrix

ROCAS, PUESTAS = {}, []


def cargar(carpeta):
    ROCAS.update(json.loads((carpeta / 'rocas.json').read_text()))


def roca(medida, semilla, M):
    """Elige la roca escaneada, parada o acostada, que menos hay que estirar para que mida eso. Anota dónde va y deja su choque."""
    r = random.Random(semilla); mejor = None
    for nombre, d in ROCAS.items():
        for vuelta in (Matrix(), Matrix.Rotation(math.pi / 2, 4, 'Z'), Matrix.Rotation(math.pi / 2, 4, 'X'), Matrix.Rotation(math.pi / 2, 4, 'Y'), Matrix.Rotation(math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'X'), Matrix.Rotation(math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'Y')):
            m = [abs(x) for x in vuelta @ Vector(d['media'])]; k = [a / b for a, b in zip(medida, m)]; feo = max(k) / min(k) + r.random() * 1.1
            if not mejor or feo < mejor[0]: mejor = (feo, nombre, vuelta, k)
    _, nombre, vuelta, k = mejor; medio = sorted(k)[1]; k = [max(min(x, medio * 1.5), medio / 1.5) * 1.06 for x in k]
    T = M @ Matrix.Diagonal((*k, 1)) @ vuelta; PUESTAS.append((nombre, T)); bm = bmesh.new(); V = [bm.verts.new(T @ Vector(p)) for p in ROCAS[nombre]['puntos']]
    for c in ROCAS[nombre]['caras']:
        try: bm.faces.new([V[i] for i in c])
        except ValueError: pass
    return bm


def escribir(archivo, crateres):
    """De Blender (Z arriba) a Godot (Y arriba): cada roca con sus doce números, base por columnas y lugar."""
    G = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))); salida = {}
    for nombre, T in PUESTAS:
        M = G @ T @ G.inverted(); salida.setdefault(nombre, []).append([round(M[i][j], 4) for j in range(4) for i in range(3)])
    archivo.write_text(json.dumps({'rocas': salida, 'crateres': crateres})); print('rocas', {k: len(v) for k, v in salida.items()})
