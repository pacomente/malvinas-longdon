"""Dibuja las chapas del Super Étendard: juntas, tapas, tornillos, alerones y la palabra ARMADA.
Uso: python generar_chapas_super_etendard.py <super_etendard_chapas.png>
R = junta (negro) · G = tono de cada chapa · B = pintura blanca. Lo lee shaders/pintura_avion.gdshader.
14,4 m por lado: de arriba para abajo, el costado derecho (4,2 m), el izquierdo (4,2 m) y media planta (5 m). La trompa queda a la derecha."""
import sys, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

N = 4096; K = N / 14.4; random.seed(202)
raya = Image.new('L', (N, N), 0); tono = Image.new('L', (N, N), 128); blanco = Image.new('L', (N, N), 0)
R, T = ImageDraw.Draw(raya), ImageDraw.Draw(tono)
costado = lambda x, z: ((x + 7.15) * K, (3.0 - z) * K)
planta = lambda x, y: ((x + 7.15) * K, (8.4 + y) * K)


def linea(f, puntos, ancho=.011, fuerza=255):
    R.line([f(*p) for p in puntos], fill=fuerza, width=max(1, round(ancho * K)), joint='curve')


def chapa(f, puntos, cuanto=None):
    T.polygon([f(*p) for p in puntos], fill=128 + (cuanto if cuanto is not None else random.randint(-34, 34)))


def tornillos(f, a, b, cada=.055, r=.0062, fuerza=150):
    largo = ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** .5; n = max(1, int(largo / cada))
    for i in range(n + 1):
        x, y = f(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n); q = r * K
        R.ellipse((x - q, y - q, x + q, y + q), fill=fuerza)


def tapa(f, x, z, ancho, alto, bordes=True, cuanto=None):
    """Una tapa de registro, con las esquinas redondas y sus tornillos."""
    a, b = f(x - ancho / 2, z - alto / 2), f(x + ancho / 2, z + alto / 2); q = (min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])); r = min(ancho, alto) * .28 * K
    T.rounded_rectangle(q, r, fill=128 + (cuanto if cuanto is not None else random.randint(-46, 30))); R.rounded_rectangle(q, r, outline=235, width=round(.010 * K))
    if bordes:
        m = .028
        for s in (-1, 1):
            tornillos(f, (x - ancho / 2 + m * 2, z + s * (alto / 2 - m)), (x + ancho / 2 - m * 2, z + s * (alto / 2 - m)), .07)


# --- El fuselaje de costado
CUADERNAS = [5.95, 5.25, 4.62, 3.98, 3.1, 2.2, 1.35, .62, -.28, -1.1, -1.92, -2.72, -3.6, -4.3, -5.02, -5.72, -6.22]
LARGUEROS = [.66, .30, -.02, -.36, -.64]
for a, b in zip([7.2] + CUADERNAS, CUADERNAS + [-7.2]):
    for c, d in zip([1.1] + LARGUEROS, LARGUEROS + [-1.2]): chapa(costado, [(a, c), (b, c), (b, d), (a, d)])
for x in CUADERNAS:
    linea(costado, [(x, .98), (x, -1.0)]); tornillos(costado, (x + .03, .95), (x + .03, -.95), fuerza=115); tornillos(costado, (x - .03, .95), (x - .03, -.95), fuerza=115)
for z in LARGUEROS:
    for a, b in zip(CUADERNAS, CUADERNAS[1:]):
        if random.random() < .78: linea(costado, [(a, z), (b, z)], .009); tornillos(costado, (a, z - .025), (b, z - .025), fuerza=100)
linea(costado, [(5.95, .5), (5.95, -.6)], .020)  # El radomo
for d in ((5.6, -.02, .46, .24), (4.9, .10, .30, .20), (4.3, -.42, .52, .26), (3.5, -.46, .40, .34), (3.42, .02, .26, .18), (1.75, .05, .56, .34), (1.0, -.38, .44, .26), (.2, .30, .50, .22), (-.7, .08, .62, .30), (-1.5, -.36, .46, .28), (-2.3, .22, .50, .34), (-2.95, -.26, .40, .24),
          (-4.65, -.12, .44, .30), (-5.35, .22, .38, .26), (-4.0, -.36, .34, .20), (2.55, .62, .26, .16), (-1.5, .62, .44, .16)): tapa(costado, *d)
# La boca del cañón, abajo de la toma, y la rejilla de ventilación
R.rounded_rectangle((*costado(1.55, -.40), *costado(2.55, -.50)), 20, fill=255)
for k in range(6): linea(costado, [(-4.62 - k * .07, .52), (-4.66 - k * .07, .34)], .022)
for k in range(5): linea(costado, [(.95 - k * .08, .66), (.91 - k * .08, .52)], .020)
# Deriva: paños, timón y su compensador
borde = lambda z, u: (lambda t: (-2.30 + (-5.35 + 2.30) * t) * (1 - u) + (-6.45 + (-7.10 + 6.45) * t) * u)((z - .55) / 2.31)
for z0, z1 in ((.98, 1.38), (1.38, 1.80), (1.80, 2.24), (2.24, 2.60), (2.60, 2.90)):
    for u0, u1 in ((0, .13), (.13, .42), (.42, .735), (.735, 1)): chapa(costado, [(borde(z0, u0), z0), (borde(z0, u1), z0), (borde(z1, u1), z1), (borde(z1, u0), z1)], random.randint(-26, 26))
    linea(costado, [(borde(z1, 0), z1), (borde(z1, .735), z1)], .009); tornillos(costado, (borde(z1, 0), z1 - .03), (borde(z1, .735), z1 - .03), fuerza=105)
for u, w in ((.13, .009), (.42, .009), (.735, .026)): linea(costado, [(borde(.98, u), .98), (borde(2.9, u), 2.9)], w); tornillos(costado, (borde(1., u) + .03, 1.), (borde(2.86, u) + .03, 2.86), fuerza=105)
linea(costado, [(borde(1.35, .735), 1.35), (borde(1.35, 1), 1.35)], .02); linea(costado, [(borde(2.52, .735), 2.52), (borde(2.52, 1), 2.52)], .02)
tapa(costado, -4.55, 1.18, .5, .2); tapa(costado, -5.35, 1.66, .36, .2)
# El otro costado: igual, corrido para abajo, con otras tapas encima
alto = round(4.2 * K)
for im in (raya, tono): im.paste(im.crop((0, 0, N, alto)), (0, alto))
izquierdo = lambda x, z: (costado(x, z)[0], costado(x, z)[1] + alto)
for d in ((5.0, -.28, .34, .18), (.6, -.05, .40, .24), (-1.9, .0, .36, .22), (-3.9, .46, .40, .16)): tapa(izquierdo, *d)


# --- La planta: el ala, el estabilizador y el lomo
def franja(y, u, raiz=(.62, 1.75, -2.55), punta=(4.80, -2.35, -3.55)):
    t = (y - raiz[0]) / (punta[0] - raiz[0]); return (raiz[1] + (punta[1] - raiz[1]) * t) * (1 - u) + (raiz[2] + (punta[2] - raiz[2]) * t) * u


Y = [.62, 1.15, 1.72, 2.30, 2.88, 3.46, 4.10, 4.80]
for a, b in zip(Y, Y[1:]):
    for u0, u1 in ((0, .12), (.12, .34), (.34, .56), (.56, .76), (.76, 1)): chapa(planta, [(franja(a, u0), a), (franja(a, u1), a), (franja(b, u1), b), (franja(b, u0), b)])
for y in Y[1:]: linea(planta, [(franja(y, .12), y), (franja(y, .76), y)], .010); tornillos(planta, (franja(y, .12), y + .03), (franja(y, .76), y + .03), fuerza=110)
for u, w in ((.12, .018), (.34, .009), (.56, .009), (.76, .026)):
    linea(planta, [(franja(.62, u), .62), (franja(4.8, u), 4.8)], w); tornillos(planta, (franja(.65, u) + .035, .65), (franja(4.75, u) + .035, 4.75), fuerza=110)
for y in (2.95, 4.35): linea(planta, [(franja(y, .76), y), (franja(y, 1), y)], .026)
linea(planta, [(franja(1.3, .62), 1.3), (franja(2.7, .62), 2.7)], .02); linea(planta, [(franja(1.3, .70), 1.3), (franja(2.7, .70), 2.7)], .02)
R.line([planta(franja(3.55, -.02), 3.55), planta(franja(3.55, .55), 3.55)], fill=255, width=round(.03 * K))  # La guía de aire
for x, y, a, b in ((-.1, 1.42, .42, .28), (-1.15, 2.05, .36, .22), (-.9, 3.15, .34, .2), (-1.9, 3.8, .3, .18), (-2.25, 1.0, .30, .22)): tapa(planta, x, y, a, b)
E = dict(raiz=(.05, -4.95, -6.75), punta=(1.72, -6.20, -7.05))
for u in (.14, .5, .8): linea(planta, [(franja(.5, u, **E), .5), (franja(1.72, u, **E), 1.72)], .012); tornillos(planta, (franja(.5, u, **E) + .03, .5), (franja(1.7, u, **E) + .03, 1.7), fuerza=105)
for y in (.95, 1.35): linea(planta, [(franja(y, .05, **E), y), (franja(y, .96, **E), y)], .010)
for x in CUADERNAS: linea(planta, [(x, 0), (x, .60)], .010); tornillos(planta, (x + .03, 0), (x + .03, .6), fuerza=110)
for a, b in zip([7.2] + CUADERNAS, CUADERNAS + [-7.2]): chapa(planta, [(a, 0), (b, 0), (b, .6), (a, .6)])
linea(planta, [(1.6, .30), (-4.3, .24)], .011); tornillos(planta, (1.6, .33), (-4.3, .27), fuerza=110)
for d in ((.9, .0, .46, .30), (-.7, .0, .56, .28), (-2.2, .0, .40, .24), (1.0, .45, .34, .16), (-1.5, .44, .40, .16)): tapa(planta, *d)

# --- ARMADA, que se lee parado de los dos lados
letra = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', round(.60 * K))
a, b, c, d = letra.getbbox('ARMADA'); cartel = Image.new('L', (c - a, d - b), 0); ImageDraw.Draw(cartel).text((-a, -b), 'ARMADA', font=letra, fill=255)
cartel = cartel.resize((round(1.62 * K), round(.33 * K)), Image.LANCZOS)
for f, da in ((costado, cartel), (izquierdo, cartel.transpose(Image.FLIP_LEFT_RIGHT))):
    x, y = f(-3.5, .40); blanco.paste(da, (round(x - da.width / 2), round(y - da.height / 2)))
# La pintura blanca también está saltada
roto = Image.effect_noise((N // 8, N // 8), 90).resize((N, N), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 62 else 150)
blanco = ImageChops.multiply(blanco, roto)
tono = tono.filter(ImageFilter.GaussianBlur(1.5))
Image.merge('RGB', (raya, tono, blanco)).resize((N // 2, N // 2), Image.LANCZOS).save(sys.argv[1], optimize=True)
