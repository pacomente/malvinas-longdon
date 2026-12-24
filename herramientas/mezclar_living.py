"""Mezcla los sonidos del living del capítulo tres con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_living.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, rng, leer, filtro, nivel, lejos, fundido, poner, guardar

gente = leer('crowd-1')


def otra_altura(x, k):
    """La misma gente con otra voz: más aguda y rápida (k > 1) o al revés."""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def griterio(segundos, capas, alturas, sube, baja):
    """Muchas veces la misma multitud, desfasada y en otras alturas, que estalla y se va apagando."""
    n = int(segundos * R); y = np.zeros(n)
    for k in range(capas):
        x = otra_altura(gente, rng.uniform(*alturas)); a = rng.integers(0, len(x)); y += np.resize(np.roll(x, -a), n)
    t = np.arange(n) / R
    return y / y.std() * np.clip(t / sube, 0, 1) ** 1.5 * (.35 + .65 * np.exp(-np.clip(t - sube, 0, None) / baja))


def parlante(x):
    """Parlante chico de televisor: sin graves ni agudos, y satura cuando gritan."""
    return filtro(np.tanh(filtro(x, 'band', [280, 3200]) * 1.6), 'band', [250, 3600])


def suelto(nombre, x, pico):
    guardar(nombre, x * np.clip((len(x) - np.arange(len(x))) / (1.2 * R), 0, 1), pico)


# Estadio de fondo, en bucle
pista = np.zeros(26 * R)
for k, altura in enumerate((1., .94, 1.06, .9)): poner(pista, fundido(nivel(otra_altura(gente, altura), -26), 2.5), k * 6.5)
guardar('estadio', parlante(pista / pista.std() * .5), .4)

# El gol, por la tele
gol = griterio(9, 9, (1.12, 1.5), .35, 4.5); palmas = np.resize(leer('applause-1'), len(gol)); suelto('gol_tele', parlante(gol * .9 + palmas / palmas.std() * .25), .7)

# El gol en el barrio: cada casa grita un poco antes o después; al rato, bocinas
pista = np.zeros(17 * R)
for segundo, corte, db, altura in ((0., 3600, -19, (1.15, 1.45)), (.22, 1700, -22, (1.0, 1.3)), (.5, 1200, -23, (1.1, 1.5)), (.9, 1000, -24, (.95, 1.2))):
    poner(pista, nivel(lejos(griterio(13, 14, altura, .3, 6.), corte), db), segundo)
for segundo, nombre, corte, db in ((3.4, 'car_horn-1', 1600, -27), (4.3, 'car_horn-1', 1600, -27), (4.9, 'car_horn-1', 1500, -28), (7.0, 'bicycle_horn-1', 1500, -30), (8.2, 'car_horn-1', 1100, -30), (9.0, 'car_horn-1', 1100, -30), (11.5, 'car_horn-1', 1500, -29)):
    poner(pista, nivel(lejos(leer(nombre), corte), db), segundo)
suelto('gol_barrio', pista, .8)
