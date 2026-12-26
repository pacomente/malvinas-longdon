"""Mezcla los sonidos del cuartel del capítulo cuatro con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_cuartel.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, leer, filtro, nivel, lejos, fundido, poner, guardar

# Patio: aire libre, pájaros lejos y un pelotón que marcha del otro lado, en bucle
pista = np.zeros(40 * R)
for k in range(4): poner(pista, fundido(nivel(filtro(leer(('forest-5', 'forest-4')[k % 2]), 'high', 220), -34), 1.5), k * 10.)
poner(pista, nivel(lejos(leer('bird-5'), 5000), -42), 6); poner(pista, nivel(lejos(leer('bird-5'), 4000), -44), 29)
poner(pista, fundido(nivel(lejos(leer('marcha'), 2000, .5, .45), -37), 5.), 7)
guardar('cuartel', pista, .45)

# Máquina eléctrica de cortar el pelo, en bucle
motor = filtro(leer('maquina_pelo'), 'high', 80)[:int(12.5 * R)]; pista = np.zeros(12 * R); poner(pista, fundido(motor, .5), 0)
guardar('maquina', pista, .4)
