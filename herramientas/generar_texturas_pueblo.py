"""Texturas propias del pueblo, capítulo siete: tabla pintada, chapa ondulada, calle mojada y cielo gris rosado.
Uso: python generar_texturas_pueblo.py <carpeta de salida>. La calle y el cielo los lee Godot; el resto va adentro de pueblo.glb."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt

SALIDA = sys.argv[1]; os.makedirs(SALIDA, exist_ok=True); rng = np.random.default_rng(1982)


def ruido(alto, ancho, sy, sx, octavas=4):
    """Ruido suave que se repite en los bordes, de 0 a 1. sy y sx: tamaño de las manchas en cada sentido."""
    t = np.zeros((alto, ancho), np.float32)
    for o in range(octavas): c = gaussian_filter(rng.standard_normal((alto, ancho)).astype(np.float32), (max(sy / 2 ** o, .6), max(sx / 2 ** o, .6)), mode='wrap'); t += c / c.std() / 2 ** o
    t -= t.min(); return t / t.max()


def guardar(nombre, a, calidad=92): Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).save(f'{SALIDA}/{nombre}.jpg', quality=calidad)


def normal(nombre, h, fuerza):
    n = np.dstack([-(np.roll(h, -1, 1) - np.roll(h, 1, 1)) * fuerza, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * fuerza, np.ones_like(h)]); guardar(nombre, n / np.linalg.norm(n, axis=2, keepdims=True) * .5 + .5, 94)


paso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def tabla():
    """Tablas solapadas de 16 cm, pintadas de blanco: 8 por vuelta de 1,28 m."""
    N, T = 1024, 128; y, x = np.mgrid[0:N, 0:N].astype(np.float32); t = (y % T) / T; veta = ruido(N, N, 1.2, 60); mancha = ruido(N, N, 90, 70); chorro = ruido(N, N, 120, 5)
    cual = (y // T).astype(int); tono = rng.uniform(.95, 1.03, 8)[cual]; junta = np.ones((N, N), np.float32)
    for k in range(8): c = rng.integers(0, N); junta[cual == k] *= (1 - .55 * np.exp(-((((x - c + N / 2) % N) - N / 2) / 1.6) ** 2))[cual == k]
    abajo = paso(.93, .985, t); sucio = paso(.35, .9, mancha) * .10 + paso(.62, .95, chorro) * .13 + .10 * paso(.55, 1., t) * mancha
    c = np.ones((N, N, 3), np.float32) * np.array([.86, .86, .84]); c *= (tono * (.96 + .05 * veta) * junta)[..., None]; c *= 1 - sucio[..., None] * np.array([.8, .9, 1.2]); c *= (1 - .72 * abajo)[..., None]; guardar('tabla_pintada_color', c)
    normal('tabla_pintada_normal', (t * .9 * (1 - paso(.95, .99, t)) + .05 * veta - .10 * (1 - junta)) * 1., 3.0); guardar('tabla_pintada_rugosidad', np.dstack([.42 + .18 * mancha + .2 * abajo] * 3))


def chapa():
    """Chapa ondulada pintada, 16 ondas en 1,22 m, con el solape de las hojas, los clavos y algo de óxido."""
    N = 1024; y, x = np.mgrid[0:N, 0:N].astype(np.float32); onda = .5 + .5 * np.cos(x / N * 16 * 2 * np.pi); chorro = ruido(N, N, 90, 4); mancha = ruido(N, N, 40, 40); solape = np.exp(-((y - 900) / 3.) ** 2); clavos = np.zeros((N, N), np.float32)
    for k in range(0, 16, 2): d = np.hypot(x - (k * 64), y - 915); d = np.minimum(d, np.hypot(x - (k * 64) - N, y - 915)); clavos = np.maximum(clavos, 1 - paso(4, 7, d))
    oxido = paso(.60, .92, chorro) * paso(.35, .8, mancha); c = np.ones((N, N, 3), np.float32) * .80 * (.80 + .20 * onda + .10 * (mancha - .5))[..., None]; c = c * (1 - oxido[..., None] * .55) + oxido[..., None] * .55 * np.array([.42, .24, .15]); c *= (1 - .55 * solape - .3 * clavos)[..., None]
    guardar('chapa_techo_color', c); normal('chapa_techo_normal', onda * 9 + clavos * 2 - paso(896, 902, y) * 1.5 * (y < 1000), .55); guardar('chapa_techo_rugosidad', np.dstack([.34 + .22 * mancha + .3 * oxido] * 3))


def calle():
    """Calle de hormigón: 7,2 m de ancho por 14,4 de largo. En alfa de la rugosidad no va nada; azul = charco (0 seco, 1 agua)."""
    W, H = 1024, 2048; y, x = np.mgrid[0:H, 0:W].astype(np.float32); m = W / 7.2; grano = ruido(H, W, 1.5, 1.5, 2); mancha = ruido(H, W, 70, 45); gris = ruido(H, W, 220, 120)
    im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im)
    for k in range(3):      # juntas cada 4,8 m y la del medio
        yy = (k + .5) * 4.8 * m; d.line([(0, yy), (W, yy)], fill=255, width=3)
    d.line([(W / 2, 0), (W / 2, H)], fill=255, width=3); grietas = Image.new('L', (W, H), 0); g = ImageDraw.Draw(grietas)
    for q in range(9):      # grietas que caminan torcidas y se abren en dos
        p = np.array([(q * 5 % 9 + rng.random()) * W / 9, (q + rng.random()) * (H - 500) / 9]); a = rng.uniform(-.5, .5) + np.pi / 2; ramas = [(p, a, int(rng.integers(40, 90)))]
        while ramas:
            p, a, n = ramas.pop(); pts = [tuple(p)]
            for i in range(n):
                a += rng.normal(0, .28); a += (np.pi / 2 - a) * .06; p = p + 9 * np.array([np.cos(a), np.sin(a)]); pts.append(tuple(p))
                if rng.random() < .018 and n > 14: ramas.append((p.copy(), a + rng.choice([-1, 1]) * .9, n // 3))
            g.line(pts, fill=230, width=2)
    j = gaussian_filter(np.asarray(im, np.float32) / 255, 1.1); r = gaussian_filter(np.asarray(grietas, np.float32) / 255, .8); parche = paso(.62, .66, ruido(H, W, 60, 60, 2)) * .5
    losa = rng.uniform(.88, 1.08, (4, 2))[np.clip(((y / m + 2.4) // 4.8).astype(int) % 3, 0, 3), (x > W / 2).astype(int)]
    c = np.ones((H, W, 3), np.float32) * np.array([.33, .325, .32]); c *= (losa * (.80 + .22 * gris + .16 * mancha + .16 * (grano - .5)))[..., None]; c *= (1 - .75 * np.clip(j + r, 0, 1))[..., None]; c *= (1 - .22 * parche)[..., None]
    huella = np.exp(-((np.abs(x / m - 3.6) - 1.75) / .38) ** 2); agua = np.clip(paso(.44, .66, .62 * gris + .38 * mancha + .10 * huella) - .35 * grano * (1 - mancha), 0, 1); agua = np.maximum(agua, .7 * np.clip(j + r, 0, 1) * paso(.3, .6, mancha)); orilla = 1 - paso(0, .45, np.minimum(x / m, 7.2 - x / m)); agua = np.maximum(agua, orilla * .95)
    guardar('calle_color', c); normal('calle_normal', gaussian_filter(grano, .7, mode='wrap') * 1.1 - 2.2 * np.clip(j + r, 0, 1) + parche * .8, .9); guardar('calle_agua', np.dstack([agua] * 3))


def cielo():
    """Cielo cubierto del amanecer, en panorama: gris lila arriba, rosado en el horizonte."""
    W, H = 2048, 1024; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); alt = np.pi / 2 - (Y + .5) / H * np.pi; az = (X + .5) / W * 2 * np.pi
    # Las nubes son una capa plana: hacia el horizonte se aplastan
    N = 2048; capa = ruido(N, N, 60, 110, 6); fina = ruido(N, N, 14, 40, 4); d = 1 / np.maximum(np.sin(np.maximum(alt, .035)), .035); u = (np.cos(az) * d * 95 + 700).astype(int) % N; v = (np.sin(az) * d * 95 + 300).astype(int) % N
    n = .72 * capa[v, u] + .28 * fina[v, u]; n = gaussian_filter(n, (1.2, 1.2), mode='wrap'); n = .5 + (n - n.mean()) / n.std() * .16; t = np.clip(alt / (np.pi / 2), 0, 1); borra = paso(.02, .20, t); n = .5 + (n - .5) * borra
    claves = np.array([0, .05, .14, .30, .60, 1.]); C = np.array([[.80, .70, .73], [.86, .74, .77], [.80, .72, .79], [.68, .65, .74], [.56, .565, .655], [.50, .515, .60]]); c = np.dstack([np.interp(t, claves, C[:, k]) for k in range(3)])
    lado = .5 + .5 * np.cos(az - np.pi * 1.5); c *= (1 + .10 * lado * np.exp(-t * 5))[..., None]; c += np.dstack([.05 * lado * np.exp(-t * 7), 0 * t, 0 * t]); c *= (.80 + .40 * n)[..., None]; c += ((n - .5) * .10)[..., None] * np.array([1.2, .7, .8])
    suelo = np.clip(-alt * 6, 0, 1); c = c * (1 - suelo[..., None]) + suelo[..., None] * np.array([.20, .20, .19]); guardar('cielo_malvinas', c + rng.normal(0, .004, c.shape), 95)


tabla(); chapa(); calle(); cielo()
