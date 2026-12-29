"""Los sonidos del capítulo IV de Malvinas 2.0, "La distancia de casa" (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_distancia.py <carpeta assets/audio/Distancia>. Necesita ffmpeg.
El avión pasa por arriba de las nubes: llega sin agudos, crece de a poco y se va."""
import numpy as np
from mezcla import R, filtro, guardar, leer, lejos

x = leer('avion_nubes')[:26 * R]
x = filtro(filtro(x, 'low', 620), 'high', 45)
t = np.arange(len(x)) / R
x = lejos(x, 500, cola=1.4, mezcla=.45)[:len(t)]
x *= np.clip(t / 7.0, 0, 1) ** 1.6 * np.clip((26.0 - t) / 11.0, 0, 1) ** 1.3
guardar('avion_nubes', x, .85)

# Pasos sobre piedra suelta: un tramo para el negro del principio y otro para cuando Sosa se acerca
pasos = filtro(leer('pasos_piedra'), 'high', 70)
for nombre, desde, dura in (('pasos_piedra_01', 13.0, 8.0), ('pasos_piedra_02', 20.5, 6.5)):
    p = pasos[int(desde * R):int((desde + dura) * R)].copy()
    n = int(.4 * R)
    p[:n] *= np.linspace(0, 1, n); p[-n:] *= np.linspace(1, 0, n)
    # Los golpes más fuertes no tapan a los demás
    guardar(nombre, np.tanh(p / np.abs(p).max() * 2.2), .75)
