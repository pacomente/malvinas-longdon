"""Teje los guantes de los brazos en primera persona: pinta punto de lana sobre la parte de la textura que es guante y deja la manga como está.
Uso: python tejer_guantes.py (desde la raíz del proyecto). Después hay que importar."""
import numpy as np
from PIL import Image

DE = 'assets/modelos/comunes/'
A = 'assets/texturas/guante_lana_'
GUANTE = .467  # hasta qué altura de la textura llegan los guantes
PUNTO = (22, 17)  # ancho y alto de cada punto, en píxeles de una textura de 2048
LANA = np.array([.150, .118, .078])
TINTE_MANGA = np.array([.62, .54, .42])


def a_lineal(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def a_srgb(c): return np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
def guardar(x, nombre): Image.fromarray((np.clip(x, 0, 1) * 255 + .5).astype('uint8')).save(A + nombre, quality=94)


color = a_lineal(np.asarray(Image.open(DE + 'Image_0_c7d86328.jpg').convert('RGB'), 'float32') / 255)
normal = np.asarray(Image.open(DE + 'Image_2_e402fa91.jpg').convert('RGB').resize(color.shape[1::-1]), 'float32') / 127.5 - 1
alto, ancho = color.shape[:2]; k = ancho / 2048; pa, pl = PUNTO[0] * k, PUNTO[1] * k
y, x = np.mgrid[0:alto, 0:ancho].astype('float32')
rng = np.random.default_rng(4)
chico = rng.normal(size=(alto // 24 + 2, ancho // 24 + 2)).astype('float32')
onda = np.asarray(Image.fromarray(chico).resize((ancho, alto), Image.BICUBIC)); x += onda * 2.2 * k; y += np.roll(onda, 311, 1) * 2.2 * k
# Cada columna es una fila de "V": dos hebras inclinadas que se juntan abajo
u = (x / pa) % 1; lado = np.abs(u - .5) * 2
v = (y / pl + (1 - lado) * .75) % 1
hebra = np.sqrt(np.clip(1 - (2 * v - 1) ** 2, 0, 1)) * np.sqrt(np.clip(1 - (2 * lado - 1) ** 2, 0, 1)) ** .6
pelusa = np.asarray(Image.fromarray(rng.normal(size=(alto // 2, ancho // 2)).astype('float32')).resize((ancho, alto), Image.BILINEAR))
altura = hebra + pelusa * .07
dy, dx = np.gradient(altura); fuerza = 5.5 * k
es = np.clip((GUANTE - np.arange(alto, dtype='float32') / alto) * 60, 0, 1)[:, None]
lana = LANA * ((.28 + .85 * hebra) * (1 + pelusa * .16 + onda * .10))[..., None]
guardar(a_srgb(lana * es[..., None] + color * TINTE_MANGA * (1 - es[..., None])), 'color.jpg')
n = normal.copy(); n[..., 0] = normal[..., 0] * (1 - .4 * es) - dx * fuerza * es; n[..., 1] = normal[..., 1] * (1 - .4 * es) + dy * fuerza * es
n /= np.linalg.norm(n, axis=2, keepdims=True); guardar(n * .5 + .5, 'normal.jpg')
