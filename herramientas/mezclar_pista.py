"""Sonidos de la pista de entrenamiento con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_pista.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, leer, filtro, lejos, poner, guardar

# Jadeo: la grabación entera, con el final fundido sobre el principio para que el bucle no se note
x = filtro(leer('respira_corriendo'), 'high', 120); n = int(.25 * R); x[:n] *= np.linspace(0, 1, n); x[-n:] *= np.linspace(1, 0, n); pista = np.zeros(len(x) - n); poner(pista, x, 0); guardar('jadeo', pista, .6)
# Silbato al aire libre
guardar('silbato', lejos(leer('silbato'), 7500, .5, .12), .7)
# Alguien que se va de cabeza al suelo
x = leer('caida_tierra'); a = int(.30 * R); y = x[a:].copy(); y[:200] *= np.linspace(0, 1, 200); y[-n:] *= np.linspace(1, 0, n); guardar('caida', y, .85)
