"""Mezcla los sonidos del campo de tiro con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_tiro.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, leer, filtro, nivel, lejos, fundido, poner, guardar

seg = lambda x, a, b: x[int(a * R):int(b * R)].copy()


def corte(x, a, b, sale=.03):
    y = seg(x, a, b); n = int(sale * R); y[-n:] *= np.linspace(1, 0, n); m = min(60, len(y)); y[:m] *= np.linspace(0, 1, m)
    return y


def golpe(x, desde, hasta):
    """Dónde pega: el pico, en segundos."""
    return desde + np.abs(seg(x, desde, hasta)).argmax() / R


def sumar(pista, x, segundo):
    a = int(segundo * R); n = min(len(x), len(pista) - a); pista[a:a + n] += x[:n]


def disparo(capas, largo, saturar):
    """Capas (sonido, dónde pega, cuánto pesa, cuánto dura en segundos), todas con el golpe en el mismo instante."""
    pista = np.zeros(int(largo * R)); antes = .004
    for x, t, peso, cae in capas:
        y = seg(x, max(0, t - antes), t + largo); y = y / np.abs(y).max(); y *= np.exp(-np.maximum(0, np.arange(len(y)) / R - antes) / cae); sumar(pista, y * peso, 0)
    pista = np.tanh(pista / np.abs(pista).max() * saturar); n = int(.25 * R); pista[-n:] *= np.linspace(1, 0, n)
    return pista


# FAL: tiros reales de calibre .308, el mismo cartucho de 7,62 x 51. El G3 suma el golpe mecánico y un tiro lejano, el cuerpo grave y la cola del campo abierto
f308, g3, campo = leer('fusil_308'), leer('fusil_g3'), leer('fusil_lejos')
for i, (a, b) in enumerate(((.1, .6), (1.5, 1.9), (2.0, 2.5)), 1):
    t = golpe(f308, a, b); guardar(f'tiro_fal_{i}', disparo(((filtro(f308, 'low', 9000), t, .75, .10), (filtro(g3, 'high', 150), golpe(g3, 0, .5), .45, .14), (filtro(campo, 'low', 160, 3), golpe(filtro(campo, 'low', 160, 3), 0, .6), .62, .13), (filtro(campo, 'low', 2500), golpe(campo, 0, .5), .30, .55)), 1.9, 2.2), .97)
# L1A1: es el mismo cartucho, así que salen de los mismos tiros, con más golpe seco y menos cuerpo
for i, (a, b) in enumerate(((1.5, 1.9), (2.0, 2.5), (.1, .6)), 1):
    t = golpe(f308, a, b); guardar(f'tiro_l1a1_{i}', disparo(((filtro(f308, 'low', 11000), t, .95, .12), (filtro(g3, 'high', 400), golpe(g3, 0, .5), .30, .10), (filtro(campo, 'low', 190, 3), golpe(filtro(campo, 'low', 190, 3), 0, .6), .50, .12), (filtro(campo, 'low', 3000), golpe(campo, 0, .5), .34, .60)), 1.9, 2.0), .97)
nueve = leer('pistola_9mm')
for i, (a, b) in enumerate(((.1, .5), (3.0, 3.4), (4.9, 5.3)), 1):
    t = golpe(nueve, a, b); guardar(f'tiro_pistola_{i}', disparo(((nueve, t, 1., .16), (filtro(campo, 'low', 260, 3), golpe(filtro(campo, 'low', 260, 3), 0, .6), .40, .07), (filtro(campo, 'low', 3000), golpe(campo, 0, .5), .14, .40)), 1.3, 1.7), .80)

# Recargas: cada ruido cae en el momento del movimiento (ver recargar() en generar_soldado.py)
r = leer('recarga_fusil'); pista = np.zeros(3 * R)
for a, b, pega, en in ((.15, .85, (.4, .6), .40), (2.1, 2.8, (2.4, 2.6), 1.82), (4.2, 4.52, (4.25, 4.45), 2.24), (4.8, 5.25, (4.85, 5.0), 2.42)): sumar(pista, corte(r, a, b), en - (golpe(r, *pega) - a))
guardar('recarga_fal', pista, .6)
# L1A1: los momentos salen de su animación (preparar_l1a1.py dice cuándo se mueven el cargador y el cerrojo)
saca, pone, tira, suelta = (.15, .85, (.4, .6)), (2.1, 2.8, (2.4, 2.6)), (4.2, 4.52, (4.25, 4.45)), (4.8, 5.25, (4.85, 5.0))
for nombre, largo, ruidos in (('recarga_l1a1', 2.1, ((saca, .62), (pone, 1.38))), ('recarga_l1a1_vacia', 2.8, ((saca, .62), (pone, 1.38), (tira, 1.93), (suelta, 2.18))), ('sacar_l1a1', 1.2, ((tira, .43), (suelta, .74)))):
    pista = np.zeros(int(largo * R))
    for (a, b, pega), en in ruidos: sumar(pista, corte(r, a, b), max(0, en - (golpe(r, *pega) - a)))
    guardar(nombre, pista, .6)
r = leer('recarga_pistola'); pista = np.zeros(int(2.2 * R))
for a, b, pega, en in ((.28, .62, (.3, .45), .20), (1.25, 1.85, (1.55, 1.8), 1.30), (2.25, 2.52, (2.35, 2.5), 1.66), (2.5, 2.9, (2.5, 2.7), 1.78)): sumar(pista, corte(r, a, b), max(0, en - (golpe(r, *pega) - a)))
guardar('recarga_pistola', pista, .5)
m = leer('manipular_fusil'); guardar('cambio', corte(m, .55, 1.15, .1), .35); guardar('selector', corte(m, 1.70, 1.86, .05), .3); guardar('seco', corte(leer('gatillo_seco'), 0, .4, .1), .35)

# Golpes
c = leer('tiro_en_chapa')
for i, a in enumerate((1.5, 5.2, 12.75, 25.5), 1): t = golpe(c, a, a + .4); guardar(f'tiro_en_chapa_{i}', corte(c, t - .01, t + .9, .3), .8)
x = leer('tiro_en_tierra'); t = golpe(x, 0, 1); guardar('tiro_en_tierra', corte(x, t - .01, t + .6, .2), .7)
x = leer('impactWood_heavy_001'); guardar('tiro_en_madera', corte(x, 0, min(.6, len(x) / R), .1), .6)
x = leer('vaina_cae')
for i, a in enumerate((4.0, 9.85, 10.35), 1): t = golpe(x, a, a + .2); guardar(f'vaina_{i}', corte(filtro(x, 'high', 600), t - .01, t + .22, .1), .5)

# Pasto
x = leer('pasos_pasto')
for i, a in enumerate((0., .7, 1.4, 2.1, 2.9), 1): t = golpe(x, a, a + .45); guardar(f'paso_pasto_{i}', corte(x, max(0, t - .02), t + .32, .1), .5)
pista = np.zeros(12 * R); poner(pista, fundido(filtro(leer('arrastre'), 'high', 120)[:13 * R], 1.), 0); guardar('arrastre', pista, .5)
pista = np.zeros(40 * R)
for k in range(4): poner(pista, fundido(nivel(filtro(leer(('forest-5', 'forest-4')[k % 2]), 'high', 160), -32), 1.5), k * 10.)
poner(pista, nivel(lejos(leer('bird-5'), 5000), -41), 9); poner(pista, nivel(lejos(leer('bird-5'), 4000), -44), 31); guardar('campo', pista, .4)
