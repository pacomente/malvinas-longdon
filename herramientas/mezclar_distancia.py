"""Los sonidos del capítulo IV de Malvinas 2.0, "La distancia de casa" (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_distancia.py <carpeta assets/audio/Distancia>. Necesita ffmpeg.
El avión pasa por arriba de las nubes: llega sin agudos, crece de a poco y se va."""
import numpy as np
from mezcla import R, filtro, fundido, guardar, leer, lejos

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

# Escena 2. Adentro del avión: el motor parejo, un bucle sin costura
a = filtro(filtro(leer('jet_adentro')[4 * R:28 * R], 'high', 40), 'low', 5200)
n = 3 * R; t = np.linspace(0, np.pi / 2, n)
bucle = a[n:].copy(); bucle[-n:] = a[-n:] * np.cos(t) + a[:n] * np.sin(t)
guardar('avion_adentro', np.tanh(bucle / np.abs(bucle).max() * 1.8), .7)
# Los que pasan rasantes
p = leer('jet_pasadas')
for k, desde in ((1, 9.0), (2, 49.0)):
    guardar(f'avion_rasante_0{k}', fundido(p[int(desde * R):int((desde + 13) * R)], 2.0), .9)
