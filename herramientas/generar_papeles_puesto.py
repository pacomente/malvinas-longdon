"""Dibuja el croquis de la mesa y la escala del receptor de "La radio". Los cerros están en su lugar aproximado; las curvas de nivel son inventadas, y por eso dice croquis.
Uso: python3 herramientas/generar_papeles_puesto.py assets/texturas"""
import math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SALE = sys.argv[-1]; L = '/usr/share/fonts/truetype/liberation/'
fuente = lambda n, t: ImageFont.truetype(f'{L}Liberation{n}.ttf', t)
W, H = 1280, 890; r = np.random.default_rng(1982); LON0, LON1, LAT0, LAT1 = -58.20, -57.72, -51.62, -51.805
x = lambda lon: (lon - LON0) / (LON1 - LON0) * W
y = lambda lat: (lat - LAT0) / (LAT1 - LAT0) * H
CERROS = [('Mte. Kent', -58.115, -51.668, 1.5), ('Mte. Dos Hermanas', -58.030, -51.690, 1.05), ('Mte. Longdon', -57.975, -51.668, .8), ('Mte. Tumbledown', -57.965, -51.698, .95), ('Mte. Harriet', -58.015, -51.712, .95), ('Wireless Ridge', -57.925, -51.670, .55), ('Mte. William', -57.955, -51.712, .75), ('Mte. Challenger', -58.120, -51.715, 1.1), ('Sapper Hill', -57.890, -51.708, .55)]
Y, X = np.mgrid[0:H, 0:W].astype(float)
def manchas(paso, s): a = Image.fromarray(np.random.default_rng(s).random((H // paso + 3, W // paso + 3)).astype('f4')).resize((W, H), Image.BICUBIC); return np.asarray(a) - .5
alto = .16 + .30 * manchas(190, 1) + .16 * manchas(70, 2) + .05 * manchas(28, 3)
for _, lo, la, a in CERROS: dx, dy = (X - x(lo)) / 86, (Y - y(la)) / 46; alto += a * np.exp(-(dx * dx + dy * dy)) * .9 + a * .35 * np.exp(-(dx * dx + dy * dy) / 5)
# La costa: el mar al este y al sur, la bahía larga de Puerto Argentino y el estuario del Murrell al norte
mar = np.maximum(0, (X - x(-57.775)) / 90) + np.maximum(0, (Y - y(-51.745) - 30 * np.sin(X / 130)) / 90) * 1.2
mar += 1.5 * np.exp(-((Y - y(-51.6855)) / 13) ** 2) / (1 + np.exp(-(X - x(-57.925)) / 14)) + 1.4 * np.exp(-((Y - y(-51.640) + 14 * np.sin(X / 60)) / 17) ** 2) / (1 + np.exp(-(X - x(-57.905)) / 20))
alto -= mar; agua = alto < 0
papel = np.array((226, 216, 186)) + 14 * manchas(9, 5)[..., None] + 26 * manchas(240, 6)[..., None] + r.normal(0, 3, (H, W, 1))
verde = np.array((203, 205, 158)); c = papel * .55 + verde * .45 * (papel / 215); c = np.where(agua[..., None], papel * np.array((.72, .86, .93)), c)
sombra = np.clip((np.roll(alto, 2, 1) - np.roll(alto, -2, 1) + np.roll(alto, 2, 0) - np.roll(alto, -2, 0)) * 5, -1, 1); c = c * (1 - .16 * np.where(agua, 0, sombra))[..., None]
for k in range(1, 22):
    n = k * .085; linea = np.abs(alto - n) / (np.hypot(*np.gradient(alto)) + 1e-6); g = 1.25 if k % 5 == 0 else .75; f = np.clip(g + .4 - linea, 0, 1)[..., None] * (.75 if k % 5 == 0 else .5); c = c * (1 - f) + np.array((126, 84, 48)) * f
costa = np.clip(2.1 - np.abs(alto) / (np.hypot(*np.gradient(alto)) + 1e-6), 0, 1)[..., None]; c = c * (1 - costa) + np.array((36, 66, 88)) * costa
im = Image.fromarray(np.clip(c, 0, 255).astype('u1')); d = ImageDraw.Draw(im)
for k in range(13): d.line([(k * W / 12, 0), (k * W / 12, H)], fill=(92, 104, 112)); d.text((k * W / 12 + 4, 26), f'{38 + k}', font=fuente('Sans-Regular', 15), fill=(80, 90, 100))
for k in range(9): d.line([(0, k * H / 8), (W, k * H / 8)], fill=(92, 104, 112)); d.text((26, k * H / 8 + 3), f'{78 - k}', font=fuente('Sans-Regular', 15), fill=(80, 90, 100))
P = (x(-57.868), y(-51.696))
camino = [P, (x(-57.90), y(-51.694)), (x(-57.925), y(-51.689)), (x(-57.965), y(-51.680)), (x(-58.01), y(-51.679)), (x(-58.08), y(-51.694)), (x(-58.2), y(-51.70))]; d.line(camino, fill=(150, 46, 36), width=3, joint='curve')
d.line([(x(-57.89), y(-51.699)), (x(-57.95), y(-51.722)), (x(-58.06), y(-51.728)), (x(-58.2), y(-51.735))], fill=(150, 46, 36), width=3, joint='curve')
for _ in range(36): a, b = P[0] + r.normal(0, 26), P[1] + r.normal(0, 7); d.rectangle((a, b, a + r.uniform(4, 9), b + 5), fill=(44, 38, 36))
for n, lo, la, a in CERROS: q = (x(lo), y(la)); d.polygon([(q[0] - 6, q[1] + 5), (q[0] + 6, q[1] + 5), (q[0], q[1] - 6)], fill=(40, 34, 28)); d.text((q[0] + 10, q[1] - 13), n, font=fuente('Serif-Italic', 21), fill=(34, 28, 24))
d.text((P[0] - 40, P[1] + 14), 'PUERTO ARGENTINO', font=fuente('Serif-Bold', 21), fill=(34, 28, 24)); d.text((x(-57.80), y(-51.765)), 'Mar Argentino', font=fuente('Serif-Italic', 28), fill=(44, 84, 112))
d.rectangle((40, H - 118, 372, H - 34), fill=(228, 219, 192), outline=(50, 44, 38), width=2); d.text((54, H - 110), 'ISLAS MALVINAS', font=fuente('Serif-Bold', 25), fill=(34, 28, 24)); d.text((54, H - 76), 'Croquis de la zona. Sin escala.', font=fuente('Serif-Italic', 20), fill=(34, 28, 24))
# El lápiz de Sosa: un círculo, un par de flechas y lo que va anotando
lapiz = Image.new('L', (W, H), 0); l = ImageDraw.Draw(lapiz); q = (x(-57.975), y(-51.668))
for k in range(3): l.arc((q[0] - 52 - k, q[1] - 40 + k, q[0] + 54 + k, q[1] + 38 - k), 10 * k, 350 + 8 * k, fill=190, width=3)
for a, b in (((q[0] + 62, q[1] + 20), (P[0] - 60, P[1] - 8)),): l.line([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - 20), b], fill=190, width=4, joint='curve'); l.line([(b[0] - 18, b[1] - 15), b, (b[0] - 20, b[1] + 7)], fill=190, width=4)
m = np.asarray(lapiz.filter(ImageFilter.GaussianBlur(.8))).astype(float)[..., None] / 255 * (.75 + .5 * manchas(3, 9)[..., None]); c = np.asarray(im).astype(float); c = c * (1 - m) + np.array((38, 48, 96)) * m
# Los dobleces, una mancha de mate y la mugre de los bordes
for k in (1, 2, 3): e = np.abs(X - W * k / 4 - 2 * np.sin(Y / 70)); c *= (1 - .22 * np.exp(-(e / 2.2) ** 2) + .10 * np.exp(-((e - 5) / 3) ** 2))[..., None]
e = np.abs(Y - H / 2 - 2 * np.sin(X / 90)); c *= (1 - .22 * np.exp(-(e / 2.2) ** 2) + .10 * np.exp(-((e - 5) / 3) ** 2))[..., None]
e = np.hypot(X - 1010, Y - 700); c *= (1 - .20 * np.exp(-((e - 74) / 5) ** 2) - .06 * (e < 74))[..., None] * np.array((1, .985, .95)) ** (np.exp(-((e - 74) / 6) ** 2))[..., None]
b = np.minimum(np.minimum(X, W - X), np.minimum(Y, H - Y)); c *= (1 - .32 * np.exp(-b / 26) * (.6 + manchas(40, 8)))[..., None]
Image.fromarray(np.clip(c, 0, 255).astype('u1')).filter(ImageFilter.GaussianBlur(.5)).save(f'{SALE}/croquis_malvinas.jpg', quality=84)

# --- La escala del dial: 27 por 8,5 cm
W, H = 1080, 340; Y, X = np.mgrid[0:H, 0:W]; c = np.array((236, 214, 158)) + np.random.default_rng(3).normal(0, 3, (H, W, 1)) - 46 * np.clip(np.hypot((X - W / 2) / W, (Y - H / 2) / H)[..., None] - .25, 0, 1); im = Image.fromarray(np.clip(c, 0, 255).astype('u1')); d = ImageDraw.Draw(im)
for fila, (titulo, y0, desde, hasta, paso) in enumerate((('ONDA MEDIA  kHz', 62, 500, 1600, 100), ('ONDA CORTA  MHz', 182, 3, 14, 1))):
    d.line([(70, y0), (W - 70, y0)], fill=(40, 30, 22), width=4)
    for k in range(111):
        a = 70 + (W - 140) * k / 110; largo = 34 if k % 10 == 0 else 22 if k % 5 == 0 else 12; d.line([(a, y0), (a, y0 + largo)], fill=(40, 30, 22), width=4 if k % 10 == 0 else 2)
        if k % 10 == 0: t = str(desde + (hasta - desde) * k // 110); f = fuente('Sans-Bold', 29); d.text((a - d.textlength(t, f) / 2, y0 + 38), t, font=f, fill=(40, 30, 22))
    d.text((70, y0 - 42), titulo, font=fuente('Sans-Bold', 25), fill=(146, 40, 26))
d.line([(70, 290), (W - 70, 290)], fill=(146, 40, 26), width=3); im.save(f'{SALE}/escala_receptor.jpg', quality=88)
