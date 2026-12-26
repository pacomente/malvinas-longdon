"""Mezcla los sonidos del capítulo dos con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_tarde.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, leer, filtro, nivel, lejos, fundido, poner, guardar

# Tarde de barrio, 54 segundos: aire libre parejo, pájaros cerca y lejos, hojas y un perro a unas cuadras
pista = np.zeros(54 * R)
for k, nombre in enumerate(('forest-5', 'forest-4', 'forest-5', 'forest-4')):
    poner(pista, fundido(nivel(filtro(leer(nombre), 'high', 220), -34)), k * 13.5)
pajaros = leer('forest-1')
poner(pista, fundido(nivel(filtro(pajaros, 'high', 900), -33)), 3)
poner(pista, fundido(nivel(lejos(pajaros, 5200), -38)), 24)
for segundo, db in ((20, -40), (43, -43)):
    poner(pista, fundido(nivel(lejos(leer('bird-5'), 6000, mezcla=.4), db), .1), segundo)
for segundo, nombre in ((11, 'leaves-4'), (30, 'leaves-2'), (47, 'leaves-4')):
    poner(pista, fundido(nivel(filtro(leer(nombre), 'low', 5000), -42), .5), segundo)
for segundo, nombre in ((33.0, 'dog-1'), (33.55, 'dog-2'), (34.5, 'dog-3'), (50.2, 'dog-2'), (50.8, 'dog-1')):
    poner(pista, nivel(lejos(leer(nombre), 1500), -39), segundo)
tope = 10 ** (-17 / 20)   # ningún canto sobresalta
guardar('tarde', tope * np.tanh(pista / tope), .5)

# Zapatillas en la vereda: el paso grabado, sin el brillo de la suela dura
for i in range(5):
    x = filtro(filtro(leer(f'footstep_concrete_00{i}'), 'low', 4200), 'high', 70)
    guardar(f'paso_vereda_{i + 1}', np.pad(x, (0, int(.1 * R))), .3)

# Cámara instantánea: obturador y el motorcito que saca la foto
x = np.zeros(int(1.9 * R))
def sumar(y, segundo):
    a = int(segundo * R); x[a:a + len(y)] += y[:len(x) - a]
clic = leer('camera-2'); sumar(clic / np.abs(clic).max(), .02)
motor = leer('drill-3')[int(.1 * R):][:int(1.05 * R)]
sumar(fundido(nivel(filtro(motor, 'band', [250, 3800]), -29), .06), .38)
cierre = leer('camera-3'); sumar(.35 * cierre / np.abs(cierre).max(), 1.42)
guardar('camara', x, .55)
