"""Convierte la captura "polaroid" en la foto instantánea del inventario: colores gastados y marco blanco.
Uso: python revelar_foto.py <polaroid.png> <foto_laura.jpg>"""
import sys
import numpy as np
from PIL import Image, ImageFilter

rng = np.random.default_rng(1977)
im = Image.open(sys.argv[1]).convert('RGB'); n = min(im.size); L = 860
im = im.crop(((im.width - n) // 2, 0, (im.width + n) // 2, n)).resize((L, L), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.1))
a = np.asarray(im, float) / 255
# Película instantánea: poco contraste, negros verdosos, luces amarillentas y bordes más oscuros
a = np.clip(a * 1.5, 0, None) ** .82; g = a.mean(2, keepdims=True); a = g + (a - g) * .74
a = np.array([.10, .105, .09]) + a * np.array([.84, .77, .63])
y, x = np.mgrid[-1:1:L * 1j, -1:1:L * 1j]; a *= (1 - .22 * np.clip(np.hypot(x, y) - .35, 0, None) ** 1.6)[..., None]
a += np.array([.05, .02, -.01]) * np.clip(x + y - .6, 0, 1)[..., None] + rng.normal(0, .012, (L, L, 1))
marco = np.ones((1180, 1000, 3)) * np.array([.90, .875, .81]) + rng.normal(0, .006, (1180, 1000, 1))
marco *= (1 - .05 * np.clip(np.hypot(*np.mgrid[-1:1:1180j, -1:1:1000j]) - .8, 0, 1))[..., None]
marco[66:74 + L, 66:74 + L] *= .82; marco[70:70 + L, 70:70 + L] = a
Image.fromarray((np.clip(marco, 0, 1) * 255).astype('uint8')).save(sys.argv[2], quality=93)
