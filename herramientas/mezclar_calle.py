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
# Gente festejando en la calle de verdad, por encima
hinchada, argentinos = leer('hinchada_calle'), leer('festejo_argentino')
poner(pista, fundido(nivel(hinchada[:24 * R], -19), 1.), 0); poner(pista, fundido(nivel(argentinos, -22), 1.), 8)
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
aire = filtro(leer('respira'), 'high', 90); agitado, calmo = aire[int(11.4 * R):int(16.1 * R)], aire[int(.2 * R):int(11.4 * R)]
pista = np.zeros(int(16 * R)); poner(pista, fundido(nivel(agitado, -22), .2), 0); poner(pista, fundido(nivel(calmo, -28), .3), 4.6)
guardar('respiracion', pista, .5)

# La bandera y los papelitos
hojas = leer('leaves-2')
guardar('bandera', fundido(leer('bandera_viento')[int(2 * R):int(5.6 * R)], .4), .5)
corto = hojas[:int(1.1 * R)]; guardar('papelitos', fundido(corto, .25), .45)
