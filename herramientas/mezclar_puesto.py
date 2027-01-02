"""Los sonidos nuevos de "La radio", escena 5 del capítulo IV (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_puesto.py <carpeta assets/audio/Ambiente>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, filtro, guardar, leer, nivel


def corte(x, a, b, entra=.004, sale=.1):
    x = x[int(a * R):int(b * R)].copy()
    n, m = int(entra * R), int(sale * R)
    x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5
    return x


def bucle(x, dura, cruza=1.5):
    n = int(cruza * R); t = np.linspace(0, np.pi / 2, n); x = x[:int(dura * R) + n]
    s = x[n:].copy(); s[-n:] = x[len(x) - n:] * np.cos(t) + x[:n] * np.sin(t)
    return s


lona = leer('lona_viento')
guardar('lona_golpea', bucle(nivel(filtro(lona[int(3 * R):], 'high', 60), -20), 18), .8)
guardar('radio_perilla', bucle(nivel(leer('radio_perilla')[int(3.5 * R):], -16), 9, 1.), .8)
c = filtro(leer('cano_metal'), 'high', 90)
guardar('antena_encastra', corte(c, 21.85, 24.75, .01, .5), .85)
guardar('antena_toca', corte(c, 26.1, 26.9, .01, .2), .7)
