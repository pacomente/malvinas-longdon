"""Mezcla los sonidos del cuartel del capítulo cuatro con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_cuartel.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, rng, leer, filtro, nivel, lejos, fundido, poner, guardar

altura = lambda x, k: np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)

# Patio: aire libre, pájaros lejos y un pelotón que marcha del otro lado, en bucle
pista = np.zeros(40 * R)
for k in range(4): poner(pista, fundido(nivel(filtro(leer(('forest-5', 'forest-4')[k % 2]), 'high', 220), -34), 1.5), k * 10.)
poner(pista, nivel(lejos(leer('bird-5'), 5000), -42), 6); poner(pista, nivel(lejos(leer('bird-5'), 4000), -44), 29)
pasos = [leer(f'footstep_concrete_00{i}') for i in range(5)]
for k in range(44):
    fuerza = np.sin(np.pi * (k + .5) / 44) ** .7
    for _ in range(9): poner(pista, nivel(lejos(altura(pasos[rng.integers(5)], rng.uniform(.8, 1.05)), 1700, .35), -40) * fuerza, 8 + k * .5 + rng.normal(0, .014))
guardar('cuartel', pista, .45)

# Máquina eléctrica de cortar el pelo, en bucle
motor = leer('drill-1'); n = len(motor); motor = altura(motor[int(n * .25):int(n * .75)], 1.5); pista = np.zeros(int(3 * R)); paso = len(motor) / R - .25
for k in range(round(3 / paso)): poner(pista, fundido(nivel(filtro(motor, 'band', [90, 5200]), -26), .25), k * 3 / round(3 / paso))
guardar('maquina', pista, .4)
