"""Los sonidos del capítulo IV de Malvinas 2.0, "La distancia de casa" (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_distancia.py <carpeta assets/audio/Distancia>. Necesita ffmpeg.
El avión pasa por arriba de las nubes: llega sin agudos, crece de a poco y se va."""
import numpy as np
from mezcla import R, filtro, fundido, guardar, leer, lejos, nivel, rng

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

# Escena 3. En el buque: el agua contra el casco y la máquina abajo. En mar abierto: solo el agua
def bucle_de(x, dura, cruza=3):
    n = cruza * R; t = np.linspace(0, np.pi / 2, n); x = x[:dura * R + n]
    s = x[n:].copy(); s[-n:] = x[len(x) - n:] * np.cos(t) + x[:n] * np.sin(t)
    return s

mar = leer('mar_ferry'); maquina = leer('motor_buque')
agua = filtro(filtro(mar, 'high', 260), 'low', 6500)
guardar('buque_navega', np.tanh(bucle_de(agua, 24) * 1.3 + bucle_de(nivel(filtro(maquina, 'low', 240), -17), 24)), .7)
abierto = filtro(filtro(mar, 'high', 180), 'low', 1500)
n = len(abierto); olas = .62 + .38 * np.sin(2 * np.pi * np.arange(n) / R / 8.0)
guardar('mar_abierto', bucle_de(abierto * olas, 24), .6)
# El motor del misil: el golpe de cuando prende, y después parejo. De lejos es un trueno que se acerca
c = leer('cohete'); t = np.arange(9 * R) / R
sale = filtro(c[:9 * R], 'high', 50) * np.clip(t / .05, 0, 1) * (np.exp(-t * .55) + .5 * np.exp(-t * 6)) * np.clip((9 - t) / 2, 0, 1)
guardar('misil_sale', np.tanh(sale * 2.0), .9)
guardar('misil_vuela', bucle_de(np.tanh(filtro(filtro(c, 'high', 60), 'low', 3800) * 1.4), 16), .75)
# El golpe, oído a tres cuadras: grave, metálico y sin brillo. Después retumba
g = np.zeros(8 * R); t = np.arange(len(g)) / R
g += filtro(rng.standard_normal(len(g)), 'low', 130, 4) * np.exp(-t * 1.5) * 6 + filtro(rng.standard_normal(len(g)), 'low', 900) * np.exp(-t * 9) * 1.4
for f, d in ((61, 1.1), (97, 1.7), (143, 2.4), (211, 3.6)): g += np.sin(2 * np.pi * f * t + rng.random() * 6) * np.exp(-t * d) * .28
guardar('golpe_buque', lejos(np.tanh(g * 1.4), 700, cola=2.2, mezcla=.5)[:len(g)] * np.clip((8 - t) / 3, 0, 1), .95)
