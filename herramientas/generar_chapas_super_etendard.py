"""Dibuja las chapas del Super Étendard: juntas, tapas, tornillos, alerones y la palabra ARMADA.
Uso: python generar_chapas_super_etendard.py <super_etendard_chapas.png>
R = junta (negro) · G = tono de cada chapa · B = pintura blanca. Lo lee shaders/pintura_avion.gdshader.
14,4 m por lado: de arriba para abajo, el costado derecho (4,2 m), el izquierdo (4,2 m) y media planta (5 m). La trompa queda a la derecha."""
import sys, random
from medidas_super_etendard import ALA, COLA, DERIVA, TIMON, borde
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
CUADERNAS = [5.52, 4.95, 4.15, 3.28, 2.45, 1.62, .85, -.02, -.85, -1.68, -2.5, -3.3, -4.05, -4.8, -5.4]
LARGUEROS = [.46, .14, -.16, -.44, -.66]
for a, b in zip([7.2] + CUADERNAS, CUADERNAS + [-7.2]):
    for c, d in zip([.8] + LARGUEROS, LARGUEROS + [-.95]): chapa(costado, [(a, c), (b, c), (b, d), (a, d)])
for x in CUADERNAS:
    linea(costado, [(x, .70), (x, -.85)]); tornillos(costado, (x + .03, .68), (x + .03, -.8), fuerza=115); tornillos(costado, (x - .03, .68), (x - .03, -.8), fuerza=115)
for z in LARGUEROS:
    for a, b in zip(CUADERNAS, CUADERNAS[1:]):
        if random.random() < .78: linea(costado, [(a, z), (b, z)], .009); tornillos(costado, (a, z - .025), (b, z - .025), fuerza=100)
for d in ((5.25, -.52, .36, .20), (4.62, -.55, .40, .18), (4.72, -.06, .24, .16), (5.22, -.16, .20, .14), (2.86, .02, .30, .18), (2.05, -.30, .50, .26), (1.25, .28, .40, .20), (.42, -.42, .44, .22), (-.45, -.02, .40, .18), (-1.25, .0, .46, .20), (-2.1, .28, .46, .22), (-2.5, -.30, .34, .20),
          (-3.68, .33, .36, .20), (-4.42, -.32, .42, .22), (-5.1, .08, .34, .22), (-4.45, .24, .30, .14)): tapa(costado, *d)
# Las rejillas de ventilación
for k in range(6): linea(costado, [(-4.90 - k * .07, -.34), (-4.94 - k * .07, -.50)], .022)
for k in range(5): linea(costado, [(1.95 - k * .08, .36), (1.91 - k * .08, .22)], .020)
R.ellipse((*costado(-2.62, .08), *costado(-2.46, -.08)), outline=255, width=round(.014 * K))
# Deriva: paños, timón y su compensador
en = lambda z, u: borde(DERIVA, z, u)
ALTOS = [.62, .98, 1.34, 1.68, 2.00, 2.30]
for z0, z1 in zip(ALTOS, ALTOS[1:]):
    for u0, u1 in ((0, .15), (.15, .44), (.44, TIMON), (TIMON, 1)): chapa(costado, [(en(z0, u0), z0), (en(z0, u1), z0), (en(z1, u1), z1), (en(z1, u0), z1)], random.randint(-26, 26))
    linea(costado, [(en(z1, 0), z1), (en(z1, TIMON), z1)], .009); tornillos(costado, (en(z1, 0), z1 - .03), (en(z1, TIMON), z1 - .03), fuerza=105)
for u, w in ((.15, .010), (.44, .009), (TIMON, .028)): linea(costado, [(en(.62, u), .62), (en(2.3, u), 2.3)], w); tornillos(costado, (en(.66, u) + .03, .66), (en(2.27, u) + .03, 2.27), fuerza=105)
linea(costado, [(en(1.06, TIMON), 1.06), (en(1.06, 1), 1.06)], .022); linea(costado, [(en(2.21, TIMON), 2.21), (en(2.21, 1), 2.21)], .022)
tapa(costado, -3.95, .80, .5, .16); tapa(costado, -4.95, 1.42, .36, .18)
# El otro costado: igual, corrido para abajo, con otras tapas encima
alto = round(4.2 * K)
for im in (raya, tono): im.paste(im.crop((0, 0, N, alto)), (0, alto))
izquierdo = lambda x, z: (costado(x, z)[0], costado(x, z)[1] + alto)
for d in ((5.62, -.62, .30, .14), (.5, .02, .40, .20), (-2.0, -.32, .36, .22), (-3.7, -.35, .36, .20)): tapa(izquierdo, *d)


# --- La planta: el ala, el estabilizador y el lomo
def larga(tabla, u, desde, hasta, ancho):
    """Una junta que corre a lo largo del ala, con sus tornillos."""
    P = [(borde(tabla, desde + (hasta - desde) * k / 40, u), desde + (hasta - desde) * k / 40) for k in range(41)]
    linea(planta, P, ancho)
    for p, q in zip(P[::4], P[4::4]): tornillos(planta, (p[0] + .035, p[1]), (q[0] + .035, q[1]), fuerza=110)


ala = lambda y, u: borde(ALA, y, u)
Y = [.60, 1.10, 1.68, 2.30, 2.72, 3.09, 3.70, 4.28, 4.66]
for a, b in zip(Y, Y[1:] ):
    for u0, u1 in ((0, .12), (.12, .34), (.34, .56), (.56, .76), (.76, 1)): chapa(planta, [(ala(a, u0), a), (ala(a, u1), a), (ala(b, u1), b), (ala(b, u0), b)])
for y in Y[1:]: linea(planta, [(ala(y, .12), y), (ala(y, .76), y)], .010); tornillos(planta, (ala(y, .12), y + .03), (ala(y, .76), y + .03), fuerza=110)
for u, w in ((.12, .020), (.34, .009), (.56, .009), (.76, .028)): larga(ALA, u, .60, 4.66, w)
# Donde se pliega el ala, el corte entre flap y alerón, y los frenos de arriba
linea(planta, [(ala(3.09, -.02), 3.09), (ala(3.09, 1), 3.09)], .030); tornillos(planta, (ala(3.16, .05), 3.16), (ala(3.16, .74), 3.16), .07, fuerza=170); tornillos(planta, (ala(3.02, .05), 3.02), (ala(3.02, .74), 3.02), .07, fuerza=170)
linea(planta, [(ala(4.66, 0), 4.66), (ala(4.66, 1), 4.66)], .018)
larga(ALA, .62, 1.45, 2.85, .022); larga(ALA, .70, 1.45, 2.85, .022)
for x, y, a, b in ((-.35, 1.38, .42, .24), (-1.35, 2.0, .36, .22), (-1.55, 2.95, .30, .18), (-2.6, 3.9, .3, .18), (-1.7, 1.25, .30, .22)): tapa(planta, x, y, a, b)
for u in (.16, .5, .78): larga(COLA, u, .30, 1.74, .014)
for y in (.72, 1.18, 1.60): linea(planta, [(borde(COLA, y, .05), y), (borde(COLA, y, .96), y)], .010)
for x in CUADERNAS: linea(planta, [(x, 0), (x, .60)], .010); tornillos(planta, (x + .03, 0), (x + .03, .6), fuerza=110)
for a, b in zip([7.2] + CUADERNAS, CUADERNAS + [-7.2]): chapa(planta, [(a, 0), (b, 0), (b, .6), (a, .6)])
linea(planta, [(3.2, .34), (-3.4, .24)], .011); tornillos(planta, (3.2, .37), (-3.4, .27), fuerza=110)
for d in ((2.5, .0, .50, .30), (.45, .0, .46, .30), (-.6, .0, .50, .28), (1.2, .47, .34, .14), (-1.3, .44, .40, .14)): tapa(planta, *d)

# --- ARMADA, que se lee parado de los dos lados
letra = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', round(.60 * K))
a, b, c, d = letra.getbbox('ARMADA'); cartel = Image.new('L', (c - a, d - b), 0); ImageDraw.Draw(cartel).text((-a, -b), 'ARMADA', font=letra, fill=255)
cartel = cartel.resize((round(1.62 * K), round(.33 * K)), Image.LANCZOS)
for f, da in ((costado, cartel), (izquierdo, cartel.transpose(Image.FLIP_LEFT_RIGHT))):
    x, y = f(-3.62, .03); blanco.paste(da, (round(x - da.width / 2), round(y - da.height / 2)))
# La pintura blanca también está saltada
roto = Image.effect_noise((N // 8, N // 8), 90).resize((N, N), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 62 else 150)
blanco = ImageChops.multiply(blanco, roto)
tono = tono.filter(ImageFilter.GaussianBlur(1.5))
Image.merge('RGB', (raya, tono, blanco)).resize((N // 2, N // 2), Image.LANCZOS).save(sys.argv[1], optimize=True)
