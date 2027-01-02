"""Hace la costa de las islas que se ve desde los aviones (capítulo IV, escena 2): alturas, colores y relieve.
No es un lugar exacto: es un paisaje inventado con lo que tienen las Malvinas en invierno (pasto blanco reseco, murtilla
rojiza, crestas de cuarcita gris, ríos de piedra, turba oscura y playas claras).
Uso: python3 herramientas/generar_islas.py  ->  assets/texturas/islas_{altura.png,color.jpg,relieve.jpg}
"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, zoom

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


def erosionar(h, veces, fuerza, cada=1):
    """El agua baja por donde más cae y se lleva tierra: deja quebradas que se juntan, como en un cerro de verdad."""
    metros = LARGO / h.shape[0]
    filas, cols = h.shape
    corre = [(-1, -1, 2 ** .5), (-1, 0, 1), (-1, 1, 2 ** .5), (0, -1, 1), (0, 1, 1), (1, -1, 2 ** .5), (1, 0, 1), (1, 1, 2 ** .5)]
    va = np.array([a * cols + b for a, b, _ in corre])
    agua = None
    for v in range(veces):
        if v % cada == 0:
            p = np.pad(h, 1, constant_values=1e9)
            cae = np.stack([(h - p[1 + a:1 + a + filas, 1 + b:1 + b + cols]) / d for a, b, d in corre])
            cual = cae.argmax(0)
            cuesta_ = np.maximum(cae.max(0), 0) / metros
            sigue = (np.arange(h.size).reshape(h.shape) + va[cual]).ravel()
            sigue[cuesta_.ravel() <= 0] = -1
            a = [1.0] * h.size
            r = sigue.tolist()
            for i in np.argsort(-h, axis=None).tolist():
                if r[i] >= 0:
                    a[r[i]] += a[i]
            agua = np.array(a).reshape(h.shape)
        saca = fuerza * np.sqrt(agua * metros * metros) * cuesta_
        saca = np.minimum(saca, cuesta_ * metros * 0.45)
        h = h - np.where(h > 3, saca, 0)
        h = h * 0.94 + gaussian_filter(h, 0.8) * 0.06
    return h, agua


# Primero las quebradas grandes, después las chicas
# Un poco de desorden, para que el agua no baje en líneas derechas
desorden = (fbm(330, 4, 500) - 0.5) * 26 + (fbm(90, 3, 510) - 0.5) * 9
chico = zoom(gaussian_filter(h, 2) + desorden * sube(h, 5, 60), 0.25, order=1)
lavado, _ = erosionar(chico, 26, 0.030)
h = h + zoom(gaussian_filter(lavado - chico, 0.7), (NZ / chico.shape[0], NX / chico.shape[1]), order=3)
medio = zoom(gaussian_filter(h, 1) + desorden * 0.35 * sube(h, 5, 60), 0.5, order=1)
lavado, agua = erosionar(medio, 7, 0.022)
h = h + zoom(gaussian_filter(lavado - medio, 0.5), 2, order=1)
arroyo = zoom(gaussian_filter(np.log2(agua + 1), 0.7), 2, order=1)
# Las capas de cuarcita, paradas: costillas largas que cruzan los filos, todas para el mismo lado
def costillas(ancho, largo, semilla):
    a = 0.42
    u = (x * np.cos(a) + z * np.sin(a)) / ancho
    w = (-x * np.sin(a) + z * np.cos(a)) / largo
    g = np.random.default_rng(semilla).random((512, 512))
    return map_coordinates(g, [np.mod(u, 511), np.mod(w, 511)], order=1, mode='wrap')


tuerce = (fbm(700, 3, 400) - 0.5) * 260
x0 = x; x = x + tuerce
capas = 0.6 * costillas(46, 520, 410) + 0.4 * costillas(21, 260, 420)
x = x0
costilla = np.clip((capas - 0.52) / 0.3, 0, 1)
h += costilla * sube(h, 110, 230) * (0.35 + sube(fbm(620, 3, 430), 0.42, 0.62)) * 17
# Peñascos en los filos
pena = np.clip(fbm(210, 5, 90) - 0.52, 0, 1) * 4
filo = sube(h, 170, 300)
h += pena * filo * 34 + (fbm(120, 4, 120) - 0.5) * 9 * sube(adentro, 0, 500)
h = np.where(adentro < 0, np.maximum(adentro * 0.05, -30), np.maximum(h, np.minimum(adentro * 0.045, 9)))
h[:, -1] = -30
bordes = sube(z, 0, 1500) * (1 - sube(z, LARGO - 1500, LARGO))
h = h * bordes - 30 * (1 - bordes)
h = gaussian_filter(h, 0.5)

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
c = mezcla(c, [0.21, 0.17, 0.13], sube(hueco, 7, 22) * 0.5)
# Ríos de piedra: bajan por los huecos altos
rio = sube(hueco, 1.0, 5) * sube(h, 60, 130) * sube(fbm(340, 4, 330), 0.50, 0.60)
c = mezcla(c, [0.55, 0.54, 0.51], rio * 0.8)
# Los arroyos: pasto verde a los costados y agua oscura en el medio
c = mezcla(c, [0.36, 0.43, 0.21], sube(arroyo, 5.5, 7.5) * 0.75)
c = mezcla(c, [0.13, 0.13, 0.12], sube(arroyo, 7.6, 8.8) * (h > 2) * 0.65)
roca = np.clip(sube(cuesta, 0.52, 0.86) + sube(pena * filo, 0.14, 0.45) + costilla * sube(h, 120, 230) * sube(cuesta, 0.16, 0.36), 0, 1)
piedra = np.array([0.42, 0.41, 0.39]) * (0.72 + 0.6 * chicas[..., None])
c = c * (1 - roca[..., None]) + piedra * roca[..., None]
c = mezcla(c, [0.64, 0.58, 0.46], (1 - sube(h, 1.6, 4.0)) * (cuesta < 0.25))
c = mezcla(c, [0.90, 0.93, 0.94], (1 - sube(np.abs(h - 0.3), 0.3, 1.1)) * sube(chicas, 0.42, 0.62))
c *= 0.86 + 0.28 * chicas[..., None]
c *= (1 - np.clip(hueco / 60, -0.12, 0.35))[..., None]

# La sombra que un cerro le hace a otro, con el sol de esa mañana (el mismo de Vuelo.atardecer)
sol = np.array([-0.62, 0.36, -0.70])
va = np.hypot(sol[0], sol[2])
sube_sol = sol[1] / va
luz = np.full(h.shape, 9.0)
for d in np.concatenate([np.arange(12, 300, 12), np.arange(300, 1800, 34)]):
    zz = np.arange(NZ)[:, None] + sol[2] / va * d / mz
    xx = np.arange(NX)[None, :] + sol[0] / va * d / mx
    otro = map_coordinates(h, np.broadcast_arrays(zz, xx), order=1, mode='nearest')
    # Más lejos, borde más blando
    luz = np.minimum(luz, (h + 1.0 + d * sube_sol - otro) / (4.0 + d * 0.030))
luz = sube(luz, -0.5, 1.0)

n = np.dstack([-gx * 1.25, -gz * 1.25, np.ones_like(h)])
n /= np.linalg.norm(n, axis=2, keepdims=True)
D = 'assets/texturas/islas_'
a8 = lambda v: (np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8)
Image.fromarray(a8(c)).resize((1024, 2048), Image.LANCZOS).save(D + 'color.jpg', quality=93)
# En el azul va la sombra: el tercer lado de la normal se saca de los otros dos
rel = n * 0.5 + 0.5
rel[..., 2] = luz
Image.fromarray(a8(rel)).resize((1024, 2048), Image.LANCZOS).save(D + 'relieve.jpg', quality=95, subsampling=0)
# Altura en dos canales (alto y bajo), un punto por vértice: 513 tierra adentro y 1281 a lo largo
v = map_coordinates(gaussian_filter(h, 0.7), np.meshgrid(np.linspace(0, NZ - 1, 1281), np.linspace(0, NX - 1, 513), indexing='ij'), order=1)
q = (np.clip((v + 40) / (ALTO + 40), 0, 1) * 65535).astype(np.uint16)
Image.fromarray(np.dstack([q >> 8, q & 255, q * 0]).astype(np.uint8)).save(D + 'altura.png')
print('altura', h.min(), h.max(), 'costa', costa.min(), costa.max())
