"""Simula una explosión: aire, calor, humo y combustible en una grilla 3D. La mira de costado y guarda dos hojas de 6 x 6 cuadros con transparencia.
fuego.png: la bola de fuego que se vuelve humo negro. humo.png: la misma nube, clara, para teñirla de tierra o de bruma.
Uso: python simular_explosion.py <carpeta de salida> [semilla]"""
import sys
from pathlib import Path
import numpy as np
from scipy import ndimage as nd, fft
from PIL import Image

SALIDA = Path(sys.argv[1]); SEMILLA = int(sys.argv[2]) if len(sys.argv) > 2 else 5
N, ALTO, CUADROS, LADO, DT = 96, 112, 36, 256, .5
azar = np.random.default_rng(SEMILLA); forma = (N, N, ALTO); np.seterr(all='ignore'); X, Y, Z = np.meshgrid(*[np.arange(n, dtype='f4') for n in forma], indexing='ij')
ruido = lambda s: nd.gaussian_filter(azar.standard_normal(forma).astype('f4'), s, mode='wrap') * s ** 1.5 * 3.4
u, v, w = (np.zeros(forma, 'f4') for _ in range(3)); humo, calor, nafta = (np.zeros(forma, 'f4') for _ in range(3))
kx, ky, kz = np.meshgrid(*[2 * np.pi * fft.fftfreq(n) for n in (N, N)], 2 * np.pi * fft.rfftfreq(2 * ALTO), indexing='ij'); k2 = (kx ** 2 + ky ** 2 + kz ** 2).astype('f4'); k2[0, 0, 0] = 1

def presion(estalla):
    """Saca lo que comprime el aire, salvo donde el fuego lo infla. El suelo es un espejo: nada baja de ahí."""
    global u, v, w
    doble = lambda a, s: fft.rfftn(np.concatenate([a, s * a[:, :, ::-1]], 2), workers=4); U, V, W = doble(u, 1), doble(v, 1), doble(w, -1); D = (kx * U + ky * V + kz * W + 1j * doble(estalla, 1)) / k2
    u, v, w = (fft.irfftn(A - k * D, s=(N, N, 2 * ALTO), workers=4)[:, :, :ALTO].astype('f4') for A, k in ((U, kx), (V, ky), (W, kz)))

def llevar(campos):
    P = [X - u * DT, Y - v * DT, np.maximum(Z - w * DT, 0)]; return [nd.map_coordinates(c, P, order=1, mode='constant') for c in campos]

# Varios focos que salen disparados hacia arriba y a los costados, como un proyectil que entra en la tierra
for i in range(13):
    a = azar.uniform(0, 6.283); abre = azar.uniform(0, 1); d = np.array([np.cos(a) * abre, np.sin(a) * abre, azar.uniform(.55, 1.3)]); c = (N / 2 + d[0] * 5, N / 2 + d[1] * 5, 5 + d[2] * 5); r = azar.uniform(4, 7.5)
    g = np.exp(-((X - c[0]) ** 2 + (Y - c[1]) ** 2 + (Z - c[2]) ** 2) / r ** 2); fuerza = azar.uniform(5, 11); u += g * d[0] * fuerza; v += g * d[1] * fuerza; w += g * d[2] * fuerza; nafta += g * azar.uniform(.8, 1.7); calor += g * 1.6; humo += g * .5
grueso, fino = ruido(5), ruido(2); nafta *= np.clip(.7 + 2.2 * fino + 1.6 * grueso, 0, 4); humo *= np.clip(1 + .8 * fino, 0, 2.5)
torbellino = [ruido(3.2) + ruido(1.6) * .7 for _ in range(3)]; imagenes = {'fuego': [], 'humo': []}
for paso in range(CUADROS * 3):
    quema = np.minimum(nafta, .045 * (calor > .12)); nafta -= quema; calor += quema * 4.2; humo += quema * 2.6; empuje = quema * 3.1
    w += DT * (calor * .20 - humo * .022)
    ox, oy, oz = np.gradient(w, axis=1) - np.gradient(v, axis=2), np.gradient(u, axis=2) - np.gradient(w, axis=0), np.gradient(v, axis=0) - np.gradient(u, axis=1)
    m = np.sqrt(ox ** 2 + oy ** 2 + oz ** 2); nx, ny, nz = np.gradient(m); q = 1 / (np.sqrt(nx ** 2 + ny ** 2 + nz ** 2) + 1e-4); nx *= q; ny *= q; nz *= q; e = .62 * DT
    if paso < 60 and paso % 4 == 0: vivo = np.clip(humo * 3, 0, 1) * 1.7 * .97 ** paso; u += vivo * np.roll(torbellino[0], azar.integers(0, 90, 3), (0, 1, 2)); v += vivo * np.roll(torbellino[1], azar.integers(0, 90, 3), (0, 1, 2)); w += vivo * np.roll(torbellino[2], azar.integers(0, 90, 3), (0, 1, 2))
    u += e * (ny * oz - nz * oy); v += e * (nz * ox - nx * oz); w += e * (nx * oy - ny * ox); w[:, :, 0] = 0; presion(nd.gaussian_filter(empuje, .8))
    u, v, w, humo, calor, nafta = llevar([u, v, w, humo, calor, nafta]); u *= .985; v *= .985; w *= .985; calor *= .945; calor -= .008; calor = np.clip(calor, 0, 3); humo *= .997
    if paso % 3: continue
    # Mirada de costado, de adelante hacia atrás. La luz del humo baja desde arriba y a la izquierda
    dens = np.clip(humo - .012, 0, 4); sombra = np.exp(-.16 * np.cumsum(nd.shift(dens, (0, 0, 0))[:, :, ::-1], 2)[:, :, ::-1]); lado = np.exp(-.07 * np.cumsum(dens, 0)); luz = .16 + .55 * sombra + .45 * lado
    t = np.clip(calor / 1.5, 0, 1.4); llama = np.clip((t - .20) / .8, 0, 1.3); color = np.stack([np.clip(llama * 1.9, 0, 1), np.clip(llama * 1.02 - .12, 0, 1) ** 1.25, np.clip(llama * .85 - .42, 0, 1) ** 1.6], -1)
    for cual, opaco in (('fuego', .17), ('humo', .16)):
        a = 1 - np.exp(-opaco * (dens + (llama * 1.4 if cual == 'fuego' else 0))); pasa = np.concatenate([np.ones((N, 1, ALTO), 'f4'), np.cumprod(1 - a, 1)[:, :-1]], 1); peso = pasa * a; A = peso.sum(1)
        if cual == 'fuego': mezcla = np.clip(llama * 3, 0, 1)[..., None]; C = (peso[..., None] * (color * mezcla + (1 - mezcla) * np.array([.105, .092, .080]) * luz[..., None] * 1.7)).sum(1)
        else: C = np.repeat((peso * luz).sum(1)[..., None], 3, -1)
        C = C / np.maximum(A, 1e-3)[..., None]; borde = np.clip(np.minimum.reduce([X[:, 0], N - 1 - X[:, 0], ALTO - 1 - Z[:, 0]]) / 8, 0, 1); A = A * borde; rr = np.hypot((X[:, 0] - N / 2) / (N / 2), (Z[:, 0] - ALTO * .46) / (ALTO * .52)); A = A * (1 - np.clip((rr - .72) / .26, 0, 1) ** 1.5 * min(1, paso / 50))
        f = np.concatenate([np.clip(C, 0, 1), np.clip(A, 0, 1)[..., None]], -1)[:, ::-1].transpose(1, 0, 2)
        imagenes[cual].append(Image.fromarray((f * 255).astype('u1'), 'RGBA').resize((LADO, LADO), Image.BICUBIC))
for cual, L in imagenes.items():
    o = Image.new('RGBA', (LADO * 6, LADO * 6)); [o.paste(q, (i % 6 * LADO, i // 6 * LADO)) for i, q in enumerate(L)]; o.save(SALIDA / f'{cual}.png')
