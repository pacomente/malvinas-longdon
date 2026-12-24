"""Mezcla el festejo de la calle del capítulo tres con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_calle.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, rng, leer, filtro, nivel, lejos, fundido, poner, guardar

altura = lambda x, k: np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
PULSO = .46      # segundos: el paso del bombo y de las palmas

# La gente: muchas veces la misma multitud, en otras alturas. En bucle
gente = leer('crowd-1'); pista = np.zeros(int(24 * R))
for k in range(12): poner(pista, fundido(nivel(altura(gente, rng.uniform(.95, 1.35)), -26), 2.5), k * 2.)
aplauso = leer('applause-1')
for k in range(3): poner(pista, fundido(nivel(altura(aplauso, 1 + .06 * k), -33), 3.), k * 8.)
guardar('festejo', pista, .7)

# Bombos: pum, pum, pum-pum-pum, y las palmas con ellos
grave, medio = leer('drum-4'), leer('drum-3'); compas = 8 * PULSO; pista = np.zeros(int(4 * compas * R))
for c in range(4):
    for t, f in ((0, 1.), (2, .9), (4, 1.), (5, .8), (6, 1.)):
        en = (c * 8 + t) * PULSO + rng.normal(0, .008)
        poner(pista, nivel(lejos(grave, 1500, .5, .3), -19) * f, en); poner(pista, nivel(lejos(altura(medio, .85), 1800, .5, .35), -25) * f, en + rng.uniform(.0, .02))
        for _ in range(7): poner(pista, nivel(altura(leer(('clap-1', 'clap-2')[rng.integers(2)]), rng.uniform(.8, 1.1)), -39 + rng.uniform(-3, 3)), en + abs(rng.normal(0, .03)))
guardar('bombos', pista, .8)

# Bocinas de los autos que pasan por la esquina, en bucle largo
bocina, corneta = leer('car_horn-1'), leer('bicycle_horn-1'); pista = np.zeros(31 * R)
for t, x, k, corte, db in ((1., bocina, 1., 1900, -24), (1.55, bocina, 1., 1900, -24), (2.1, bocina, 1., 1900, -24), (2.4, bocina, 1., 1900, -25), (8.2, bocina, .82, 1500, -26), (8.9, bocina, .82, 1500, -26), (12.5, corneta, 1.05, 2400, -29),
                           (13.4, corneta, 1.05, 2400, -29), (17., bocina, 1.12, 1300, -27), (17.5, bocina, 1.12, 1300, -27), (18., bocina, 1.12, 1300, -27), (24.4, bocina, .9, 1700, -25), (25.6, bocina, .9, 1700, -26), (27.7, corneta, .95, 1800, -31)):
    poner(pista, nivel(lejos(altura(x, k), corte, .7), db), t)
guardar('bocinas', pista, .6)

# La respiración de Martín, cada vez más lenta: es lo único que queda
aire = leer('breath-3'); pista = np.zeros(int(14.4 * R))
for k in range(4): poner(pista, fundido(nivel(filtro(altura(aire, 1.06 - .03 * k), 'low', 4200), -24), .12), k * 3.6)
guardar('respiracion', pista, .5)

# La bandera y los papelitos
tela, trapo, hojas = leer('cloth1'), leer('cloth4'), leer('leaves-2'); pista = np.zeros(int(3.6 * R))
for k in range(4): poner(pista, nivel(filtro(altura(tela if k % 2 else trapo, .7 + .05 * k), 'low', 2600), -24), k * .9)
guardar('bandera', pista, .5)
corto = hojas[:int(1.1 * R)]; guardar('papelitos', fundido(corto, .25), .45)
