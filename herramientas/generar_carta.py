"""Dibuja la carta que le mandan a Ramón: hoja de cuaderno rayada, doblada en tres y escrita con birome azul.
Uso: python generar_carta.py <carta.jpg>. La letra es Cedarville Cursive (Kimberly Geswein, OFL 1.1)."""
import random, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H, GRANDE = 1184, 1600, 2
RENGLON, ARRIBA, MARGEN = 104, 196, 150
TEXTO = ('Hijo, acá todos bien.', 'La perra tuvo cría', 'y te guardamos uno.', 'Volvé pronto.')
random.seed(1981); rng = np.random.default_rng(1981)


def manchas(lado, fuerza):
    """Ruido suave del tamaño de la hoja."""
    x = Image.fromarray((rng.random((H // lado + 2, W // lado + 2)) * 255).astype('uint8')).resize((W, H), Image.BICUBIC)
    return (np.asarray(x) / 255 - .5) * fuerza


hoja = Image.new('RGB', (W, H), (229, 219, 192)); d = ImageDraw.Draw(hoja)
for i in range(16):
    y = ARRIBA + i * RENGLON
    if y < H - 20: d.line((0, y, W, y + 2), fill=(166, 182, 190), width=3)
d.line((MARGEN - 34, 0, MARGEN - 37, H), fill=(206, 146, 136), width=3)

tinta = Image.new('L', (W * GRANDE, H * GRANDE), 0); letra = ImageFont.truetype(str(Path(__file__).parent / 'texturas_base/cedarville_cursive.ttf'), 98 * GRANDE)
for i, renglon in enumerate(TEXTO):
    x = (MARGEN + random.randint(0, 16)) * GRANDE; base = (ARRIBA + RENGLON * (2 * i + 1) - 3) * GRANDE; tira = Image.new('L', tinta.size, 0); t = ImageDraw.Draw(tira)
    for palabra in renglon.split(' '):
        t.text((x, base + random.randint(-6, 6) * GRANDE), palabra, font=letra, fill=255, anchor='ls', stroke_width=3); x += t.textlength(palabra + ' ', font=letra) * random.uniform(.93, 1.0)
    tinta.paste(255, mask=tira.rotate(random.uniform(-.3, .9), center=(0, base)))
presion = np.clip(.86 + manchas(60, .5) + manchas(9, .25), 0, 1)
m = np.asarray(tinta.resize((W, H), Image.LANCZOS)) / 255 * presion

p = np.asarray(hoja).astype('f4'); p = p * (1 - m[..., None]) + np.array((30, 42, 112), 'f4') * m[..., None]
luz = 1 + manchas(300, .10) + manchas(40, .05) + manchas(3, .03)
for y in (H / 3, 2 * H / 3):      # los dobleces: de un lado más claro y del otro más oscuro
    e = np.arange(H) - y; luz += (.10 * np.exp(-((e + 5) / 5) ** 2) - .16 * np.exp(-((e - 4) / 5) ** 2) - .05 * np.exp(-(e / 40) ** 2))[:, None]
borde = np.minimum.reduce([np.tile(np.arange(W), (H, 1)), np.tile(np.arange(W)[::-1], (H, 1)), np.tile(np.arange(H)[:, None], (1, W)), np.tile(np.arange(H)[::-1, None], (1, W))])
luz -= .16 * np.exp(-borde / 26)
Image.fromarray(np.clip(p * luz[..., None], 0, 255).astype('uint8')).filter(ImageFilter.GaussianBlur(.6)).save(sys.argv[1], quality=93)
