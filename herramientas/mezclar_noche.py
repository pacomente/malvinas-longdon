"""Mezcla los sonidos de la noche y la mañana del capítulo dos con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_noche.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, rng, leer, filtro, nivel, lejos, fundido, poner, guardar


def altura(x, k):
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def pista(segundos, *golpes):
    p = np.zeros(int(segundos * R))
    for segundo, x, db in golpes: poner(p, nivel(x, db), segundo)
    return p * np.clip((len(p) - np.arange(len(p))) / (.3 * R), 0, 1)


def bucle(x, segundos, cruce=.5):
    """Bucle sin costura: pedazos de la misma grabación, corridos y fundidos entre sí."""
    n = len(x); p = np.zeros(int(segundos * R)); paso = n / R - cruce; k = round(segundos / paso)
    for i in range(k): poner(p, fundido(np.roll(x, 0), cruce), i * segundos / k)
    return p


# Tres golpes de puño en una puerta de madera
puno = [leer('hammer-2'), leer('drum-4'), leer('impactWood_heavy_001')]
golpe = lambda k: lejos(altura(puno[0], .8 + .05 * k), 2600, .5, .35)
guardar('golpes_puerta', pista(3.2, (.0, golpe(0), -20), (.42, golpe(1), -19), (.80, golpe(0), -18), (1.6, golpe(2), -17), (1.93, golpe(1), -17), (2.22, golpe(2), -16)), .8)
# La puerta de Laura, que se abre de golpe
guardar('puerta_forzada', pista(2.6, (0, lejos(altura(leer('impactWood_heavy_003'), .7), 2400, .7), -17), (.12, lejos(leer('doorOpen_2'), 2600), -22), (.30, lejos(altura(leer('impactPlank_medium_002'), .8), 2200, .7), -20)), .85)
# Un auto de los setenta que llega y frena de golpe, y sus puertas
llega = leer('auto_frena')[int(4.3 * R):]
guardar('frenada', fundido(lejos(llega, 7500, .5, .2), .5), .85)
puerta = leer('auto_puerta')
guardar('puerta_auto', pista(1.5, (0, lejos(puerta[int(.45 * R):int(1.5 * R)], 9000, .3, .12), -18)), .8)
# Motor regulando
arranque = leer('car_start-1'); n = len(arranque)
regula = filtro(arranque[int(n * .62):int(n * .95)], 'low', 2600)
guardar('motor_auto', bucle(altura(regula, .62), 6., .35), .55)
# Se corta la luz: la llave general y nada más
guardar('corte_de_luz', pista(.9, (0, lejos(altura(leer('lever-1'), .75), 2400, .3, .3), -22)), .5)
# El piso de madera, al correr
for i, (n, k) in enumerate((('creak1', .55), ('creak3', .6), ('wood_chop-3', .7)), 1):
    guardar(f'crujido_{i}', pista(.8, (0, filtro(altura(leer(n), k), 'low', 3000), -22)), .55)
# Voces de hombres detrás de una pared: se oye que hablan, no qué dicen
gente = altura(leer('hombres_discuten'), .94)
guardar('voces_tapadas', fundido(lejos(filtro(gente, 'low', 1000), 900, .5, .35)[:20 * R], 1.), .5)
# Golpecitos en la puerta de casa, a la mañana
guardar('llaman_a_la_puerta', pista(1.8, *[(s, lejos(altura(puno[0], 1.25), 4200, .3, .25), -24) for s in (0, .24, .50)]), .6)
