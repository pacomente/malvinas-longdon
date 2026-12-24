"""Genera las texturas propias de la cocina.  Uso: python generar_texturas.py <carpeta de salida>"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates

SALIDA = sys.argv[1]
os.makedirs(SALIDA, exist_ok=True)
rng = np.random.default_rng(1976)


def ruido(n, escala, octavas=4):
    """Ruido suave que se repite en los bordes, entre 0 y 1."""
    total = np.zeros((n, n))
    for o in range(octavas):
        s = max(escala / 2 ** o, .6)
        capa = gaussian_filter(rng.standard_normal((n, n)), s, mode='wrap')
        total += capa / capa.std() / 2 ** o
    total -= total.min()
    return total / total.max()


def guardar(nombre, a, calidad=92):
    a = np.clip(a, 0, 1)
    Image.fromarray((a * 255).astype('uint8')).save(f'{SALIDA}/{nombre}.jpg', quality=calidad)


def normal(nombre, alto, fuerza):
    dx = (np.roll(alto, -1, 1) - np.roll(alto, 1, 1)) * fuerza
    dy = (np.roll(alto, -1, 0) - np.roll(alto, 1, 0)) * fuerza
    n = np.dstack([-dx, dy, np.ones_like(alto)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    guardar(nombre, n * .5 + .5, 94)


def color(*c):
    return np.array(c, float) / 255


def azulejos():
    """4 x 4 azulejos crema de 15 cm; uno tiene un ramito."""
    N, T = 2048, 512
    y, x = np.mgrid[0:N, 0:N]
    borde = np.minimum(np.minimum(x % T, T - 1 - x % T), np.minimum(y % T, T - 1 - y % T)).astype(float)
    junta = np.clip((borde - 4) / 4, 0, 1)
    tono = rng.uniform(.93, 1.03, (4, 4))[y // T, x // T]
    manchas = ruido(N, 60)
    base = color(214, 203, 176) * (tono * (.93 + .1 * manchas))[..., None]
    suciedad = np.exp(-np.maximum(borde - 6, 0) / 22) * ruido(N, 25)
    base *= 1 - .35 * suciedad[..., None] * color(120, 150, 190)
    dibujo = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(dibujo)
    for cx, cy in ((256 + 512, 256 + 1024), (256 + 1536, 256)):
        ramo(d, cx, cy + 20, 105)
    dib = np.asarray(dibujo.filter(ImageFilter.GaussianBlur(1.6)), float) / 255
    a = dib[..., 3:] * .75
    base = base * (1 - a) + dib[..., :3] * a
    lechada = color(120, 108, 88) * (.7 + .5 * ruido(N, 8))[..., None]
    guardar('azulejo_color', base * junta[..., None] + lechada * (1 - junta[..., None]))
    alto = np.clip(borde / 16, 0, 1) ** .5 + .05 * ruido(N, 45)
    normal('azulejo_normal', alto, 3.2)
    guardar('azulejo_rugosidad', np.where(junta > .5, .16 + .16 * manchas + .3 * suciedad, .9))


def ramo(d, cx, cy, r):
    for ang in (-60, -90, -120):
        a = np.radians(ang)
        d.line([cx, cy + r * .9, cx + np.cos(a) * r * .8, cy + np.sin(a) * r * .5], fill=(95, 98, 50, 255), width=6)
    for dx, dy, e in ((-.55, -.1, .42), (.55, -.1, .42), (0, -.55, .5)):
        flor(d, cx + dx * r, cy + dy * r, r * e, (178, 96, 40, 255), (92, 46, 24, 255), 6)


def flor(d, cx, cy, r, petalo, centro, n=7, giro=0.):
    for k in range(n):
        a = giro + 2 * np.pi * k / n
        px, py, q = cx + np.cos(a) * r * .58, cy + np.sin(a) * r * .58, r * .42
        d.ellipse([px - q, py - q, px + q, py + q], fill=petalo)
    q = r * .3
    d.ellipse([cx - q, cy - q, cx + q, cy + q], fill=centro)


def hule():
    """Mantel de hule con flores naranjas y marrones. Se repite cada 45 cm."""
    N = 2048
    fondo = Image.new('RGB', (N, N), (212, 189, 148))
    d = ImageDraw.Draw(fondo)
    for k in range(0, N, 128):
        d.line([k, 0, k, N], fill=(203, 178, 134), width=5)
        d.line([0, k, N, k], fill=(203, 178, 134), width=5)
    tonos = [((196, 98, 34), (84, 40, 20)), ((150, 66, 28), (214, 150, 60)), ((214, 142, 48), (110, 50, 22))]
    puestos = []
    for paso, (r0, r1, cuantos) in enumerate(((175, 215, 13), (90, 120, 22), (45, 60, 40))):
        hechos = 0
        for _ in range(4000):
            if hechos >= cuantos:
                break
            r = rng.uniform(r0, r1); x, y = rng.uniform(0, N, 2)
            if any(np.hypot(min(abs(x - a), N - abs(x - a)), min(abs(y - b), N - abs(y - b))) < (r + c) * 1.04 for a, b, c in puestos):
                continue
            puestos.append((x, y, r)); hechos += 1
            p, c = tonos[rng.integers(3)]; g = rng.uniform(0, 6)
            for ox in (-N, 0, N):
                for oy in (-N, 0, N):
                    if paso == 0:
                        for h in (g, g + 2.2):
                            hx, hy = x + ox + np.cos(h) * r * 1.02, y + oy + np.sin(h) * r * 1.02
                            d.ellipse([hx - r * .3, hy - r * .16, hx + r * .3, hy + r * .16], fill=(112, 104, 48))
                        flor(d, x + ox, y + oy, r, tuple(int(v * .72) for v in p), c, 7, g)
                    flor(d, x + ox, y + oy, r * .9, p, c, 7, g)
    a = np.asarray(fondo.filter(ImageFilter.GaussianBlur(1.2)), float) / 255
    trama = .97 + .03 * np.sin(np.arange(N) * np.pi / 4)[None, :] * np.sin(np.arange(N) * np.pi / 4)[:, None]
    guardar('hule_color', a * (trama * (.88 + .15 * ruido(N, 90)))[..., None])
    guardar('hule_rugosidad', .2 + .22 * ruido(N, 40) + .08 * ruido(N, 4))
    normal('hule_normal', ruido(N, 160, 3) * 6 + ruido(N, 30, 2) * .5, 1.6)


def madera(nombre, claro, oscuro, brillo):
    N = 1024
    y, x = np.mgrid[0:N, 0:N].astype(float)
    onda = ruido(N, 120, 3) * 90
    veta = np.sin((x + onda + 14 * np.sin(y / N * 2 * np.pi)) * 2 * np.pi / 64) * .5 + .5
    fibra = gaussian_filter(rng.standard_normal((N, N)), (40, .8), mode='wrap')
    fibra = (fibra - fibra.min()) / np.ptp(fibra)
    m = np.clip(.45 * veta ** 2 + .75 * fibra, 0, 1)[..., None]
    guardar(nombre + '_color', color(*claro) * (1 - m) + color(*oscuro) * m)
    guardar(nombre + '_rugosidad', brillo + .25 * fibra)
    normal(nombre + '_normal', fibra, 1.4)


def piso():
    """2 x 2 baldosas de granito reconstituido de 30 cm."""
    N, T = 2048, 1024
    y, x = np.mgrid[0:N, 0:N]
    base = np.ones((N, N, 3)) * color(112, 74, 56)
    im = Image.fromarray((base * 255).astype('uint8')); d = ImageDraw.Draw(im)
    for _ in range(9000):
        px, py = rng.integers(0, N, 2); r = rng.gamma(2., 2.6)
        c = [(168, 142, 118), (62, 42, 36), (140, 98, 76), (196, 182, 160)][rng.integers(4)]
        a = rng.uniform(0, 6, 5); a.sort()
        d.polygon([(px + np.cos(t) * r * 1.6, py + np.sin(t) * r) for t in a], fill=c)
    a = np.asarray(im, float) / 255
    borde = np.minimum(np.minimum(x % T, T - 1 - x % T), np.minimum(y % T, T - 1 - y % T)).astype(float)
    junta = np.clip((borde - 3) / 3, 0, 1)[..., None]
    gasto = ruido(N, 130)
    a = a * (.72 + .35 * gasto)[..., None]
    guardar('piso_color', a * junta + color(48, 38, 32) * (1 - junta))
    guardar('piso_rugosidad', .3 + .35 * gasto)
    normal('piso_normal', junta[..., 0] + .15 * ruido(N, 60), 1.5)


def tejido(nombre, c1, c2):
    """Punto de lana en V."""
    N = 1024; P = 32
    y, x = np.mgrid[0:N, 0:N].astype(float)
    u = (x % P) / P - .5
    v = ((y + np.abs(u) * P * 1.1) % P) / P - .5
    alto = np.sqrt(np.clip(1 - (v / .5) ** 2, 0, 1)) * np.clip(1 - np.abs(np.abs(u) - .25) / .27, 0, 1) ** .5
    pelusa = ruido(N, 3, 2)
    m = (alto * .8 + pelusa * .35)[..., None]
    guardar(nombre + '_color', (color(*c1) * (1 - m) + color(*c2) * m) * (.85 + .25 * ruido(N, 80))[..., None])
    normal(nombre + '_normal', alto + pelusa * .3, 1.8)


def vestido():
    """Tela estampada de florcitas para la madre."""
    N = 1024
    im = Image.new('RGB', (N, N), (52, 50, 68)); d = ImageDraw.Draw(im)
    for _ in range(330):
        x, y = rng.uniform(0, N, 2); r = rng.uniform(14, 34)
        p = [(178, 92, 78), (206, 188, 160), (120, 132, 150), (150, 62, 60)][rng.integers(4)]
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                flor(d, x + ox, y + oy, r, p, (208, 170, 92), 5, x)
    guardar('vestido_color', np.asarray(im, float) / 255 * (.85 + .2 * ruido(N, 3, 2))[..., None])


def camisa():
    N = 512
    y, x = np.mgrid[0:N, 0:N]
    t = .95 + .05 * ((x // 2 + y // 2) % 2)
    guardar('camisa_color', color(196, 186, 166) * (t * (.88 + .14 * ruido(N, 60)))[..., None])
    normal('camisa_normal', ruido(N, 26, 3) * 2 + t, 1.5)


def radio():
    """Tela del parlante y dial con las frecuencias."""
    N = 512
    y, x = np.mgrid[0:N, 0:N]
    hilo = (np.sin(x * np.pi / 4) * np.sin(y * np.pi / 4)) * .5 + .5
    guardar('parlante_color', (color(150, 112, 66) * (.45 + .6 * hilo)[..., None]) * (.8 + .3 * ruido(N, 50))[..., None])
    normal('parlante_normal', hilo, 1.5)
    W, H = 1024, 256
    im = Image.new('RGB', (W, H), (255, 214, 140)); d = ImageDraw.Draw(im)
    f = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', 44)
    g = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf', 30)
    for i, n in enumerate((55, 60, 70, 80, 100, 120, 140, 160)):
        X = 90 + i * 120
        d.text((X, 52), str(n), font=f, fill=(66, 28, 10), anchor='mm')
        d.line([X, 92, X, 128], fill=(66, 28, 10), width=6)
    for X in range(90, 940, 24):
        d.line([X, 104, X, 128], fill=(120, 62, 28), width=3)
    d.line([60, 132, 964, 132], fill=(66, 28, 10), width=4)
    d.text((90, 190), 'ONDA LARGA', font=g, fill=(120, 40, 16), anchor='lm')
    d.text((934, 190), 'kHz x 10', font=g, fill=(120, 40, 16), anchor='rm')
    d.rectangle([396, 24, 404, 216], fill=(190, 24, 10))
    a = np.asarray(im, float) / 255
    X = np.linspace(-1, 1, W)[None, :]; Y = np.linspace(-1, 1, H)[:, None]
    guardar('dial_color', a * (1 - .45 * np.clip(X ** 2 * .8 + Y ** 2 * .35, 0, 1))[..., None])


def cuadro():
    """Paisaje pintado: rancho, árboles y laguna."""
    W, H = 1024, 720
    y, x = np.mgrid[0:H, 0:W].astype(float)
    t = (y / H)[..., None]
    a = color(150, 158, 150) * (1 - t) + color(206, 176, 128) * t
    im = Image.fromarray((a * 255).astype('uint8')); d = ImageDraw.Draw(im)
    d.polygon([(0, 430), (200, 380), (460, 410), (760, 370), (W, 400), (W, H), (0, H)], fill=(96, 104, 84))
    d.polygon([(0, 480), (W, 450), (W, H), (0, H)], fill=(124, 116, 66))
    d.polygon([(380, H), (520, 520), (560, 520), (640, H)], fill=(172, 146, 104))
    d.rectangle([470, 420, 640, 510], fill=(198, 184, 156)); d.polygon([(450, 425), (510, 350), (610, 350), (662, 425)], fill=(134, 66, 44))
    d.rectangle([540, 455, 566, 510], fill=(64, 44, 32))
    for cx, base, r in ((180, 520, 130), (300, 505, 90), (800, 510, 150), (930, 540, 120)):
        d.rectangle([cx - 9, base - r, cx + 9, base], fill=(58, 44, 32))
        for _ in range(150):
            px, py = rng.normal(cx, r * .42), rng.normal(base - r * 1.15, r * .36); q = rng.uniform(8, 26)
            v = rng.uniform(.6, 1.1); d.ellipse([px - q, py - q * .7, px + q, py + q * .7], fill=(int(62 * v), int(76 * v), int(42 * v)))
    a = np.asarray(im, float) / 255
    ox, oy = (gaussian_filter(rng.standard_normal((H, W)), 5) * 38 for _ in range(2))
    a = np.dstack([map_coordinates(a[..., c], [y + oy, x + ox], order=1, mode='nearest') for c in range(3)])
    pincel = gaussian_filter(rng.standard_normal((H, W)), (1.2, 6)); pincel /= pincel.std()
    guardar('cuadro_color', (a + pincel[..., None] * .022) * color(200, 180, 140) * 1.05)


def frazada():
    """Frazada de lana a cuadros."""
    N = 1024; y, x = np.mgrid[0:N, 0:N]
    base = np.ones((N, N, 3)) * color(112, 62, 40)
    for eje in (x, y):
        for ini, fin, c in ((0, 150, (54, 40, 44)), (330, 380, (188, 146, 88)), (420, 440, (188, 146, 88)), (660, 860, (74, 44, 34))):
            m = ((eje >= ini) & (eje < fin))[..., None] * .5
            base = base * (1 - m) + color(*c) * m
    pelo = ruido(N, 2.5, 2)
    guardar('frazada_color', base * (.7 + .5 * pelo)[..., None] * (.88 + .2 * ruido(N, 70))[..., None])
    normal('frazada_normal', pelo + .25 * ((x + y) % 8 < 4), 1.6)


def reloj():
    """Cara del despertador: cinco y cuarto."""
    N = 256; im = Image.new('RGB', (N, N), (212, 200, 170)); d = ImageDraw.Draw(im); c = N / 2
    f = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', 26)
    for h in range(1, 13):
        a = np.radians(h * 30 - 90); d.text((c + np.cos(a) * 96, c + np.sin(a) * 96), str(h), font=f, fill=(30, 26, 22), anchor='mm')
    for grados, largo, ancho in ((157.5, 50, 9), (90, 78, 6)):
        a = np.radians(grados - 90); d.line([c, c, c + np.cos(a) * largo, c + np.sin(a) * largo], fill=(24, 20, 18), width=ancho)
    guardar('reloj_color', np.asarray(im, float) / 255)


def yerba():
    N = 256
    guardar('yerba_color', color(98, 104, 44) * (.4 + .9 * ruido(N, 3, 2))[..., None])


def vainillas():
    """Baldosas de vereda: 2 x 2 de 20 cm, cada una con sus acanaladuras cruzadas a la de al lado."""
    N, T = 1024, 512
    y, x = np.mgrid[0:N, 0:N].astype(float)
    par = ((x // T) + (y // T)) % 2
    u = np.where(par == 0, x, y) % T
    canal = np.clip(np.abs(((u / T * 5) % 1) - .5) / .5 * 6, 0, 1)
    borde = np.minimum(np.minimum(x % T, T - 1 - x % T), np.minimum(y % T, T - 1 - y % T))
    junta = np.clip((borde - 4) / 5, 0, 1)
    alto = junta * (.45 + .55 * canal)
    gasto, grano = ruido(N, 120), ruido(N, 2, 2)
    tono = np.zeros((N, N))
    for i in range(2):
        for j in range(2): tono[i * T:(i + 1) * T, j * T:(j + 1) * T] = rng.uniform(-.05, .05)
    base = color(168, 152, 118) * (.74 + tono + .3 * gasto + .16 * grano)[..., None]
    guardar('vainillas_color', base * (.5 + .5 * alto)[..., None])
    guardar('vainillas_rugosidad', .82 + .14 * grano)
    normal('vainillas_normal', gaussian_filter(alto, 1.2, mode='wrap') + .1 * grano, 2.2)


def camion():
    """Pintura verde oliva gastada, lona engomada y goma embarrada."""
    N = 1024; sucio, fino, mancha = ruido(N, 90), ruido(N, 3, 3), ruido(N, 28)
    barro = color(92, 74, 50); base = color(62, 66, 40) * (.72 + .35 * sucio + .12 * fino)[..., None]
    k = (np.clip(mancha * 1.5 - .78, 0, 1) * .55 + np.clip(fino - .72, 0, 1) * .8)[..., None]
    a = base * (1 - k) + barro * k; roto = np.clip((ruido(N, 7, 3) - .80) * 14, 0, 1)[..., None]
    guardar('pintura_color', a * (1 - roto) + color(74, 44, 28) * roto); guardar('pintura_rugosidad', .46 + .3 * sucio + .25 * k[..., 0])
    y, x = np.mgrid[0:N, 0:N]; trama = .5 + .25 * np.sin(x * 2 * np.pi / 4) + .25 * np.sin(y * 2 * np.pi / 4); arruga = np.abs(ruido(N, 60, 5) - .5) * 2
    guardar('lona_color', color(84, 82, 56) * (.55 + .4 * sucio + .1 * trama + .12 * arruga)[..., None]); normal('lona_normal', trama * .25 + arruga * 1.6, 2.)
    guardar('goma_color', color(40, 38, 35) * (.7 + .4 * fino)[..., None] * (1 - .5 * sucio[..., None]) + color(96, 80, 58) * .55 * sucio[..., None])


def living():
    """Empapelado de los setenta, tapizado y tejido al crochet de la carpetita."""
    N = 1024; y, x = np.mgrid[0:N, 0:N] / N; sucio, fino = ruido(N, 80), ruido(N, 2, 2)
    a = np.ones((N, N, 3)) * color(176, 150, 104)
    for dx, dy in ((0, 0), (.5, .5), (0, 1), (1, 0), (1, 1)):
        d = np.sqrt(((x - dx) / .46) ** 2 + ((y - dy) / .5) ** 2)
        for r0, r1, c in ((.80, .92, (134, 84, 40)), (.50, .72, (158, 106, 52)), (.0, .34, (116, 74, 38))):
            k = (np.clip((d - r0) * 90, 0, 1) if r0 else 1) * np.clip((r1 - d) * 90, 0, 1); a = a * (1 - k[..., None] * .75) + color(*c) * k[..., None] * .75
    guardar('empapelado_color', a * (.80 + .22 * sucio + .06 * fino)[..., None])
    trama = .5 + .25 * np.sin(x * 2 * np.pi * 160) * np.sin(y * 2 * np.pi * 160) + .3 * fino
    guardar('tapizado_color', color(74, 78, 46) * (.7 + .3 * sucio + .3 * trama)[..., None]); normal('tapizado_normal', trama, 2.)


azulejos(); hule(); piso(); radio(); cuadro(); vestido(); camisa(); yerba(); frazada(); reloj()
madera('madera_radio', (128, 66, 32), (48, 20, 10), .18)
madera('madera_silla', (92, 56, 32), (38, 20, 12), .4)
tejido('lana_gris', (22, 23, 26), (62, 62, 64))
tejido('lana_bordo', (54, 34, 40), (122, 84, 90))
tejido('lana_mostaza', (112, 66, 14), (206, 146, 52))
tejido('lana_azul', (22, 30, 48), (66, 84, 116))
vainillas()
camion()
living()


def rayas():
    """Tejido a rayas celestes y blancas, sin escudo ni marca. Usa el punto de lana_gris como relieve."""
    N = 1024; y, x = np.mgrid[0:N, 0:N].astype(float)
    franja = np.clip((np.abs((x / N * 4) % 1 - .5) - .25) * 60 + .5, 0, 1)
    u = (x % 32) / 32 - .5; v = ((y + np.abs(u) * 35) % 32) / 32 - .5; alto = np.sqrt(np.clip(1 - (v / .5) ** 2, 0, 1))
    guardar('rayas_color', (color(196, 194, 186) * franja[..., None] + color(74, 128, 172) * (1 - franja[..., None])) * (.72 + .28 * alto + .1 * ruido(N, 80))[..., None])


rayas()
