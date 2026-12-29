"""Revela la foto de la familia: copia en papel de 1976, con marco blanco, gastada de ir en un bolsillo. Y su dorso, escrito con birome.
Uso: python revelar_familia.py <familia.png> <foto_familia.jpg> <foto_familia_dorso.jpg>. La letra es Cedarville Cursive (Kimberly Geswein, OFL 1.1)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H, MARCO = 1240, 900, 44
DORSO = ('Martín, papá y yo.', 'Marzo de 1976.')
rng = np.random.default_rng(1976)


def manchas(lado, fuerza):
    x = Image.fromarray((rng.random((H // lado + 2, W // lado + 2)) * 255).astype('uint8')).resize((W, H), Image.BICUBIC)
    return ((np.asarray(x) / 255 - .5) * fuerza)[..., None]


def gastar(a, papel):
    """Los dobleces de cuatro años de bolsillo, las puntas comidas y la humedad."""
    y, x = np.mgrid[0:H, 0:W].astype('f4')
    for eje, largo, donde in ((x, W, .425), (y, H, .49)):
        e = eje - largo * donde - 3 * np.sin((x + y) / 90)
        a = a * (1 - .20 * np.exp(-((e - 5) / 6) ** 2))[..., None]
        pelado = (np.exp(-(e / 1.8) ** 2) * (.35 + .65 * (rng.random((H, W)) > .45)))[..., None]
        a = a * (1 - pelado * .75) + papel * pelado * .75
    punta = np.minimum(np.hypot(x, H - y), np.minimum(np.hypot(W - x, y), np.minimum(np.hypot(x, y), np.hypot(W - x, H - y))))
    a = a * (1 - .30 * np.exp(-(punta / 46) ** 2))[..., None]
    agua = np.hypot((x - W * .93) / 210, (y - H * .95) / 170)[..., None]
    a = a * (1 - .10 * np.clip(1 - agua, 0, 1) ** .4 - .14 * np.exp(-((agua - 1) / .035) ** 2))
    return np.clip(a + manchas(150, .05) + manchas(22, .03) + rng.normal(0, .010, (H, W, 1)), 0, 1)


im = Image.open(sys.argv[1]).convert('RGB'); w, h = W - 2 * MARCO, H - 2 * MARCO
corte = (150, 92, 1050, 92 + int(900 * h / w))
im = im.crop(corte).resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.2))
a = np.asarray(im, 'f4') / 255
# Película en color de los setenta: rojos que quedaron, azules que se fueron, negros lavados
g = a.mean(2, keepdims=True); a = g + (a - g) * .80
a = np.array([.13, .095, .085]) + np.clip(a, 0, 1) ** 1.05 * np.array([.84, .73, .60])
y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]; a *= (1 - .20 * np.clip(np.hypot(x, y) - .4, 0, None) ** 1.5)[..., None]
papel = np.array([.86, .82, .72]); hoja = np.ones((H, W, 3)) * papel
hoja[MARCO:-MARCO, MARCO:-MARCO] = a
Image.fromarray((gastar(hoja, papel) * 255).astype('uint8')).save(sys.argv[2], quality=93)

tinta = Image.new('L', (W, H), 0); t = ImageDraw.Draw(tinta); letra = ImageFont.truetype(str(Path(__file__).parent / 'texturas_base/cedarville_cursive.ttf'), 104)
for i, renglon in enumerate(DORSO): t.text((150 + 40 * i, 360 + 190 * i), renglon, font=letra, fill=255, anchor='ls', stroke_width=1)
m = np.asarray(tinta.rotate(2.2, center=(0, H // 2), resample=Image.BICUBIC), 'f4')[..., None] / 255 * np.clip(.80 + manchas(40, .5), 0, 1)
hoja = np.ones((H, W, 3)) * papel * .97; hoja = hoja * (1 - m) + np.array([.13, .17, .40]) * m
Image.fromarray((gastar(hoja, papel) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(.6)).save(sys.argv[3], quality=93)
