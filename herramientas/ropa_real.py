"""Texturas del uniforme y de las caras a partir de la biblioteca Rocketbox de Microsoft (MIT).
Saca el camuflaje, las banderas y los nombres; deja las costuras, los bolsillos y las arrugas, y tiñe de verde oliva.
Uso: python3 ropa_real.py <carpeta Assets/Avatars de Rocketbox> <carpeta de salida>"""
import glob, sys
import numpy as np
from PIL import Image, ImageFilter

L = 2048
azar = np.random.default_rng(4)


def leer(ruta, lado=L):
    return np.asarray(Image.open(ruta).convert('RGB').resize((lado, lado), Image.LANCZOS), np.float32) / 255


def borroso(a, r):
    if a.ndim == 3: return np.dstack([borroso(a[..., k], r) for k in range(3)])
    f = max(1, int(r // 4)); chico = Image.fromarray(a.astype(np.float32)).resize((L // f, L // f), Image.BOX); k = np.exp(-.5 * (np.arange(-12, 13) / (r / f)) ** 2) if r / f < 5 else np.ones(25); k /= k.sum(); m = np.pad(np.asarray(chico), 12, mode='edge')
    m = np.apply_along_axis(np.convolve, 0, m, k, 'valid'); m = np.apply_along_axis(np.convolve, 1, m, k, 'valid'); return np.asarray(Image.fromarray(m.astype(np.float32)).resize((L, L), Image.BICUBIC))


def manchas(celdas):
    return np.asarray(Image.fromarray(azar.random((celdas, celdas), np.float32)).resize((L, L), Image.BICUBIC))


def guardar(a, ruta, calidad=90): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(ruta, quality=calidad)


def relieve(normal):
    """Qué tan hundido está cada punto: junta la pendiente del mapa de normales en una altura y mira lo que queda abajo de su alrededor."""
    dx, dy = normal[..., 0] * 2 - 1, normal[..., 1] * 2 - 1; fx = np.fft.fftfreq(L)[None, :] * 2 * np.pi; fy = np.fft.fftfreq(L)[:, None] * 2 * np.pi; d = fx ** 2 + fy ** 2; d[0, 0] = 1
    H = (-1j * fx * np.fft.fft2(-dx) - 1j * fy * np.fft.fft2(dy)) / d; H[0, 0] = 0; h = np.fft.ifft2(H).real.astype(np.float32); hondo = sum((h - borroso(h, r)) / np.std(h - borroso(h, r)) * p for r, p in ((5, .30), (16, .40), (44, .30))); return hondo


# Nombres, escudos y grados: (izquierda, arriba, derecha, abajo) sobre 1300
INSIGNIAS = ((186, 664, 268, 794), (1034, 664, 1132, 798), (516, 708, 600, 737), (698, 706, 790, 736), (634, 762, 676, 806), (474, 1146, 528, 1182))


def sin_insignias(color, normal):
    """Tapa cada insignia con la tela de alrededor y deja plano el relieve del bordado."""
    m = np.zeros((L, L), np.float32)
    for a, b, c, d in INSIGNIAS: m[int(b * L / 1300):int(d * L / 1300), int(a * L / 1300):int(c * L / 1300)] = 1
    m = np.clip(borroso(m, 4), 0, 1)[..., None]; medio = np.array((.36, .39, .36), np.float32); n = borroso(normal, 30); return color * (1 - m) + medio * m, normal * (1 - m) + n * m


def uniforme(color, normal, verde=(.292, .264, .190), camuflada=False):
    """color y normal de la chaqueta y el pantalón con camuflaje; devuelve la tela lisa, usada."""
    luz = color @ np.array((.30, .59, .11), np.float32); r, g, b = (color[..., k] for k in range(3))
    # La piel y las botas se separan por color: el camuflaje es gris verdoso
    calido = borroso(((r - b) > .10).astype(np.float32), 5); v, u = np.mgrid[0:L, 0:L] / L
    manos = (calido > .45) & (v > .80) & ((u < .215) | (u > .785)); botas = (calido > .35) & (v > .70) & ~manos & (((u > .21) & (u < .43)) | ((u > .57) & (u < .79)))
    botas |= (v > .925) & (((u > .215) & (u < .42)) | ((u > .58) & (u < .785)))
    hondo = relieve(normal); costura = np.clip((luz - .10) / .16, 0, 1); costura = costura * .75 + .25
    sombra = np.clip(borroso(luz, 40) / np.median(luz[luz > .2]), .55, 1.15) ** .8
    trama = 1 + .10 * (azar.random((L, L), np.float32) - .5) + .035 * np.sin(np.mgrid[0:L, 0:L][0] * 2.1 + np.mgrid[0:L, 0:L][1] * 2.1)
    gasto = np.clip(hondo * .5, 0, 1.6); k = (1 + .115 * np.clip(hondo, -2.4, 1.3)) * costura * sombra * trama * (.86 + .28 * manchas(9)) * (.93 + .14 * manchas(60))
    base = np.array(verde, np.float32); tela = base * k[..., None]; tela = tela + (np.array((.36, .345, .26)) * k[..., None] - tela) * (np.clip(gasto - .25, 0, 1) * .30)[..., None]
    # Barro seco: rodillas, codos, puños y ruedo
    barro = np.clip(manchas(14) * .6 + manchas(48) * .5 - .55, 0, 1) * 1.8; zona = np.exp(-((v - .30) / .10) ** 2) * ((u < .30) | (u > .70)) + np.exp(-((v - .415) / .03) ** 2) * ((u < .30) | (u > .70)) + .8 * np.exp(-((v - .80) / .035) ** 2) + .30
    q = np.clip(barro * zona, 0, .75)[..., None]; tela = tela * (1 - q) + np.array((.21, .165, .11)) * (k[..., None] ** .6) * q
    cuero = np.array((.060, .054, .048)) * (.55 + 1.1 * luz[..., None] / .6) * (1 + .15 * np.clip(hondo, -2, 2))[..., None]; q = np.clip(manchas(30) * 1.1 - .35, 0, .8)[..., None]; cuero = cuero * (1 - q) + np.array((.17, .135, .095)) * (.6 + .5 * luz[..., None]) * q
    m = borroso(manos.astype(np.float32), 3)[..., None]; bt = borroso(botas.astype(np.float32), 3)[..., None]; t = tela * (1 - bt) + cuero * bt
    if camuflada:      # manchas grandes para el británico, hechas acá: marrón, verde oscuro y negro sobre arena
        rayas = lambda n, corte: np.clip(borroso(((manchas(n) * .6 + manchas(n * 3) * .4) > corte).astype(np.float32), 2), 0, 1)[..., None]; c = np.array((1.42, 1.22, .92)); q = 1 - bt
        for n, corte, tinte in ((9, .52, (.72, .84, .58)), (10, .56, (.80, .56, .42)), (12, .62, (.22, .23, .24))): w = rayas(n, corte); c = c * (1 - w) + np.array(tinte) * w
        t = t * (1 - q) + t * c * q
    return lambda piel: t * (1 - m) + color * np.array(piel) * (1 - .30 * np.clip(manchas(22) * 1.6 - .5, 0, 1))[..., None] * m


def cara(color, mugre=.5, piel=(1, 1, 1)):
    """La cara con frío y tierra: nariz y pómulos colorados y manchas de humo, sin tocar ojos ni dientes."""
    v, u = np.mgrid[0:L, 0:L] / L; r, g, b = (color[..., k] for k in range(3)); es_piel = borroso((((r - b) > .12) & (r > .35) & (v < .64)).astype(np.float32), 6)
    frio = (np.exp(-(((u - .5) / .045) ** 2 + ((v - .335) / .035) ** 2)) + .55 * np.exp(-((abs(u - .5) - .095) / .045) ** 2 - ((v - .36) / .04) ** 2)) * es_piel; c = color * np.array(piel); c = c * (1 - frio[..., None] * np.array((-.01, .10, .08)))
    capa = np.clip(manchas(9) * .55 + manchas(23) * .30 + manchas(70) * .12 + manchas(260) * .12 - .36, 0, 1) * 1.0 * mugre * es_piel; ojos = np.exp(-((abs(u - .5) - .073) / .04) ** 2 - ((v - .287) / .02) ** 2); capa = np.clip(capa * (1 - .7 * ojos), 0, .42)[..., None]
    return c * (1 - capa) + (c * .30 + np.array((.050, .040, .030))) * capa


def lona(tinte, trama=.10, manchada=.5, paso=2.4):
    """Tela del equipo: tejido, decoloración y barro. Se repite sin que se note el borde."""
    L2 = 1024; f = np.fft.fftfreq(L2) * L2; fx, fy = np.meshgrid(f, f); d = np.hypot(fx, fy)
    def nubes(c, a): m = np.fft.ifft2(np.fft.fft2(azar.normal(size=(L2, L2))) * np.exp(-((d - c) / a) ** 2)).real; return m / m.std()
    y, x = np.mgrid[0:L2, 0:L2]; n = L2 / 4; hilo = np.sin(x * 2 * np.pi * n / L2) * np.sign(np.sin(y * np.pi * n / L2)) * .5 + azar.normal(size=(L2, L2)) * .35; k = (1 + trama * hilo) * (1 + .05 * nubes(0, 4)) * (1 + .025 * nubes(20, 12)); q = np.clip(nubes(0, 7) * .5 + nubes(26, 16) * .3 - .35, 0, 1)[..., None] * manchada
    c = np.array(tinte) * k[..., None]; return c * (1 - q) + np.array((.20, .16, .11)) * k[..., None] * q


# Lo que lleva encima, por el nombre de su material
LONAS = {'lona_equipo': (.315, .300, .215), 'mochila': (.255, .258, .175), 'poncho': (.225, .235, .165), 'rollo': (.290, .275, .205), 'frazada_rollo': (.335, .305, .260), 'casco': (.205, .212, .145), 'bufanda': (.330, .300, .225), 'cuero': (.120, .085, .060), 'marmita': (.250, .255, .220), 'lona_camion': (.262, .262, .180)}


if __name__ == '__main__':
    A, S = sys.argv[1:3]; M = f'{A}/Professions/Military_Male_05/Textures/sm022_'; color, normal = leer(M + 'body_color_acu.tga'), leer(M + 'body_normal.tga'); color, normal = sin_insignias(color, normal); u = uniforme(color, normal)
    for n, piel in (('claro', (.93, .93, .95)), ('trigo', (.74, .66, .62))): guardar(u(piel), f'{S}/uniforme_{n}.jpg')
    guardar(normal, f'{S}/uniforme_normal.jpg', 92)
    # La cara de cada uno: de qué modelo sale, tono y cuánta mugre
    GENTE = {'teniente': ('Professions/Military_Male_05/Textures/sm022_head_color_acu', (.93, .90, .88), .25), 'sargento': ('Professions/Medical_Male_03', (.86, .80, .76), .35), 'beto': ('Professions/Sports_Male_04', (.93, .93, .95), .8), 'ramon': ('Professions/Business_Male_05', (.90, .86, .84), .8), 'sosa': ('Adults/Male_Adult_20', (.88, .87, .87), .8),
             'monte_1': ('Professions/Business_Male_03', (.92, .92, .94), .7), 'monte_2': ('Adults/Male_Adult_08', (.88, .86, .86), .8), 'monte_3': ('Professions/Police_Male_06', (.90, .90, .92), .7), 'monte_4': ('Professions/Medical_Male_01', (.90, .88, .88), .9), 'monte_5': ('Adults/Male_Adult_07', (.88, .84, .82), .8), 'ingles': ('Adults/Male_Adult_16', (.92, .90, .90), .8)}
    for n, (de, piel, mugre) in GENTE.items():
        f = f'{A}/{de}.tga' if 'Textures' in de else next(iter(glob.glob(f'{A}/{de}/Textures/*head_color.tga'))); c = leer(f); gorra = np.zeros((L, L), np.float32)
        if n == 'teniente':      # la gorra con camuflaje pasa a la misma tela verde, sin el nombre
            v, u = np.mgrid[0:L, 0:L] / L; r, b = c[..., 0], c[..., 2]; gorra = borroso(((abs(r - b) < .10) & (v > .44) & (c.sum(2) > .15) & ~((u < .095) & (v > .60)) & ~((u < .36) & (v > .75))).astype(np.float32), 6)[..., None]; luz = c @ np.array((.30, .59, .11), np.float32); luz[int(.565 * L):int(.605 * L), int(.85 * L):int(.93 * L)] = .4
            k = (np.clip((luz - .10) / .16, 0, 1) * .75 + .25) * np.clip(borroso(luz, 40) / .4, .5, 1.15) * (1 + .10 * (azar.random((L, L), np.float32) - .5)) * (.86 + .28 * manchas(12)); tela = np.array((.292, .264, .190)) * k[..., None]; gorra = np.clip(gorra * 2.2 - .5, 0, 1)
        r = cara(c, mugre, piel); guardar(r * (1 - gorra) + tela * gorra if n == 'teniente' else r, f'{S}/cara_{n}.jpg'); nn = Image.open(f.replace('_color_acu', '_color').replace('_color', '_normal')).convert('RGB').resize((1024, 1024), Image.LANCZOS); nn.save(f'{S}/cara_{n}_normal.jpg', quality=90)
    for n, t in LONAS.items(): guardar(lona(t, .05 if n in ('casco', 'cuero', 'marmita') else .09, .5 if n in ('mochila', 'rollo', 'casco') else .22), f'{S}/{n}.jpg')
    guardar(uniforme(color, normal, (.310, .285, .205), True)((.93, .93, .95)), f'{S}/uniforme_ingles.jpg')
