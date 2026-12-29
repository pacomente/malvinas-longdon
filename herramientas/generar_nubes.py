"""El ruido de las nubes del capítulo IV: un cubo de 64 lados que se repite sin costura, cortado en 64 rebanadas (8 x 8).
Rojo: nubes gordas y redondas. Verde: el detalle deshilachado de los bordes. Uso: python3 generar_nubes.py assets/texturas/nubes_volumen.png"""
import sys
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

N = 64; rng = np.random.default_rng(1982)
eje = (np.arange(N) + .5) / N
P = np.stack(np.meshgrid(eje, eje, eje, indexing='ij'), -1).reshape(-1, 3)


def bolas(c):
    """Worley que se repite: 1 en el centro de cada bola, 0 entre bolas."""
    q = (np.stack(np.meshgrid(*[np.arange(c)] * 3, indexing='ij'), -1).reshape(-1, 3) + rng.random((c ** 3, 3))) / c
    d = cKDTree(q % 1.0, boxsize=1.0).query(P)[0] * c
    return (1 - np.clip(d, 0, 1)).reshape(N, N, N)


def liso(c):
    """Ruido de valores suave, también sin costura."""
    g = rng.random((c, c, c)); f = np.fft.fftn(g)
    G = np.zeros((N, N, N), complex); k = (np.fft.fftfreq(c) * c).astype(int)
    G[np.ix_(k, k, k)] = f
    x = np.fft.ifftn(G).real
    return (x - x.min()) / (x.max() - x.min())


def a_todo(x):
    a, b = np.percentile(x, (1, 99)); return np.clip((x - a) / (b - a), 0, 1)


gordas = a_todo(.42 * liso(5) + .34 * bolas(5) + .16 * bolas(10) + .08 * bolas(20))
finas = a_todo(.5 * bolas(8) + .3 * bolas(16) + .2 * bolas(30))
hoja = np.zeros((8 * N, 8 * N, 3), np.uint8)
for z in range(N):
    f, c = divmod(z, 8)
    hoja[f * N:(f + 1) * N, c * N:(c + 1) * N, 0] = gordas[z] * 255
    hoja[f * N:(f + 1) * N, c * N:(c + 1) * N, 1] = finas[z] * 255
Image.fromarray(hoja).save(sys.argv[1])
