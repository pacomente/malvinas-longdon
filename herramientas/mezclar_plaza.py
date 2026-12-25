"""Mezcla el aire de las dos versiones de la plaza con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_plaza.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, leer, filtro, nivel, lejos, fundido, poner, guardar

# Día de sol: gente y tránsito tranquilos, palomas cerca
pista = np.zeros(56 * R)
poner(pista, fundido(nivel(filtro(leer('plaza_asuncion'), 'high', 120), -30), 4.), 0)
poner(pista, fundido(nivel(filtro(leer('palomas'), 'high', 250), -36), 2.), 6); poner(pista, fundido(nivel(filtro(leer('palomas_vuelan'), 'high', 250), -38), 3.), 28)
tope = 10 ** (-15 / 20); guardar('plaza_festejo', tope * np.tanh(pista / tope), .5)

# Tarde de la marcha: tránsito apagado y una multitud a varias cuadras, que no se entiende
pista = np.zeros(56 * R)
poner(pista, fundido(nivel(lejos(leer('plaza_nublada'), 2600, .4, .35), -34), 4.), 0)
poner(pista, fundido(nivel(lejos(leer('marcha_lejana'), 750, .9, .75), -33), 4.), 0)
tope = 10 ** (-17 / 20); guardar('plaza_marcha', tope * np.tanh(pista / tope), .5)
