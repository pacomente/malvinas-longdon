"""Hace la costa de las islas que se ve desde los aviones (capítulo IV, escena 2): alturas, colores y relieve.
No es un lugar exacto: es un paisaje inventado con lo que tienen las Malvinas en invierno (pasto blanco reseco, murtilla
rojiza, crestas de cuarcita gris, ríos de piedra, turba oscura y playas claras).
Uso: python3 herramientas/generar_islas.py  ->  assets/texturas/islas_{altura.png,color.jpg,relieve.jpg}
"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

LARGO, ANCHO = 20000.0, 8000.0          # metros: a lo largo del vuelo y tierra adentro
NX, NZ = 1024, 2560                      # columnas tierra adentro, filas a lo largo
ALTO = 640.0
rng = np.random.default_rng(1982)


def ruido(celda, semilla):
    """Ruido de valor suave, con celdas de ese tamaño en metros; devuelve valor y pendiente."""
    g = np.random.default_rng(semilla).random((int(LARGO / celda) + 4, int(ANCHO / celda) + 4))
    z = np.linspace(0, LARGO / celda, NZ)[:, None]
    x = np.linspace(0, ANCHO / celda, NX)[None, :]
    iz, ix = z.astype(int), x.astype(int)
    fz, fx = z - iz, x - ix
    s = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
    d = lambda t: 30 * t * t * (t * (t - 2) + 1)
    a, b, c, e = g[iz, ix], g[iz, ix + 1], g[iz + 1, ix], g[iz + 1, ix + 1]
    u, w = s(fx), s(fz)
    k = a - b - c + e
    return (a + (b - a) * u + (c - a) * w + k * u * w,
            d(fx) * ((b - a) + k * w), d(fz) * ((c - a) + k * u))


def fbm(celda, octavas, semilla, frena=0.0):
    """Suma de octavas. Con 'frena', las chicas se apagan en las laderas, como si el agua las hubiera lavado."""
    h = np.zeros((NZ, NX)); dx = h.copy(); dz = h.copy(); f = 1.0; t = 0.0
    for o in range(octavas):
        n, nx, nz = ruido(celda / 1.97 ** o, semilla + o)
        dx += nx * f; dz += nz * f
        h += f * n / (1 + frena * (dx * dx + dz * dz)); t += f; f *= 0.5
    return h / t


x = np.linspace(0, ANCHO, NX)[None, :]
z = np.linspace(0, LARGO, NZ)[:, None]
sube = lambda v, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
# Costa: entradas, bahías y puntas
costa = 900 + (fbm(3300, 5, 10) - 0.5) * 2600
adentro = x - costa
base = fbm(2600, 8, 40, 0.55)
base = (base - base.min()) / (base.max() - base.min())
cresta = 1 - np.abs(fbm(2300, 6, 70) * 2 - 1)
cresta = np.clip((cresta - 0.70) / 0.30, 0, 1) ** 1.5
fondo = sube(adentro, 100, 2300)
h = (6 + 70 * base) * sube(adentro, -30, 700) + fondo * (base ** 1.35 * 330 + cresta * 230)
# Peñascos en los filos
pena = np.clip(fbm(210, 5, 90) - 0.52, 0, 1) * 4
filo = sube(h, 170, 300)
h += pena * filo * 34 + (fbm(120, 4, 120) - 0.5) * 9 * sube(adentro, 0, 500)
h = np.where(adentro < 0, np.maximum(adentro * 0.05, -30), np.maximum(h, np.minimum(adentro * 0.045, 9)))
h[:, -1] = -30
bordes = sube(z, 0, 1500) * (1 - sube(z, LARGO - 1500, LARGO))
h = h * bordes - 30 * (1 - bordes)
h = gaussian_filter(h, 0.8)

mx, mz = ANCHO / (NX - 1), LARGO / (NZ - 1)
gz, gx = np.gradient(h, mz, mx)
cuesta = np.hypot(gx, gz)
hueco = gaussian_filter(h, 14) - h       # positivo en los bajos
manchas, medias, chicas = fbm(900, 5, 200), fbm(260, 4, 230), fbm(60, 3, 260)


def mezcla(c, otro, m):
    return c + (np.array(otro) - c) * np.clip(m, 0, 1)[..., None]


# Colores en sRGB: el pasto manda y lo demás lo interrumpe
c = np.ones((NZ, NX, 3)) * np.array([0.60, 0.53, 0.33])
c = mezcla(c, [0.70, 0.62, 0.41], sube(manchas, 0.50, 0.66))
c = mezcla(c, [0.41, 0.44, 0.25], sube(medias, 0.42, 0.70) * 0.75)
c = mezcla(c, [0.38, 0.28, 0.20], sube(fbm(480, 6, 300) + (chicas - 0.5) * 0.10, 0.47, 0.66) * 0.75)
c = mezcla(c, [0.36, 0.42, 0.24], (1 - sube(h, 12, 75)) * sube(manchas, 0.34, 0.60) * 0.7)
c = mezcla(c, [0.21, 0.17, 0.13], sube(hueco, 5, 16) * 0.8)
# Ríos de piedra: bajan por los huecos altos
rio = sube(hueco, 1.0, 5) * sube(h, 60, 130) * sube(fbm(340, 4, 330), 0.50, 0.60)
c = mezcla(c, [0.55, 0.54, 0.51], rio * 0.8)
roca = np.clip(sube(cuesta, 0.46, 0.80) + sube(pena * filo, 0.10, 0.45), 0, 1)
piedra = np.array([0.42, 0.41, 0.39]) * (0.72 + 0.6 * chicas[..., None])
c = c * (1 - roca[..., None]) + piedra * roca[..., None]
c = mezcla(c, [0.64, 0.58, 0.46], (1 - sube(h, 1.6, 4.0)) * (cuesta < 0.25))
c = mezcla(c, [0.90, 0.93, 0.94], (1 - sube(np.abs(h - 0.3), 0.3, 1.1)) * sube(chicas, 0.42, 0.62))
c *= 0.86 + 0.28 * chicas[..., None]
c *= (1 - np.clip(hueco / 60, -0.12, 0.35))[..., None]

n = np.dstack([-gx * 1.25, -gz * 1.25, np.ones_like(h)])
n /= np.linalg.norm(n, axis=2, keepdims=True)
D = 'assets/texturas/islas_'
a8 = lambda v: (np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8)
Image.fromarray(a8(c)).resize((1024, 2048), Image.LANCZOS).save(D + 'color.jpg', quality=93)
Image.fromarray(a8(n * 0.5 + 0.5)).resize((1024, 2048), Image.LANCZOS).save(D + 'relieve.jpg', quality=95)
# Altura en dos canales (alto y bajo), un punto por vértice: 256 tierra adentro y 640 a lo largo
v = zoom(gaussian_filter(h, 1.2), (640 / NZ, 256 / NX), order=1)
q = np.clip((v + 40) / (ALTO + 40), 0, 1) * 65535
q = q.astype(np.uint16)
Image.fromarray(np.dstack([q >> 8, q & 255, q * 0]).astype(np.uint8)).save(D + 'altura.png')
print('altura', h.min(), h.max(), 'costa', costa.min(), costa.max())
