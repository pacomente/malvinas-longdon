"""Mezcla los sonidos de la cuadra del capítulo cuatro con las grabaciones CC0 de sonidos_base/ (origen en docs/CREDITOS.md).
Uso: python mezclar_cuadra.py <carpeta de salida>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, leer, filtro, nivel, lejos, fundido, poner, guardar

# Afuera, grillos que entran por las ventanas altas, en bucle
pista = np.zeros(45 * R); grillos = leer('grillos_noche'); n = int(16.5 * R)
for k in range(3): poner(pista, fundido(nivel(filtro(grillos[k * n:(k + 1) * n], 'high', 250), -34), 1.5), k * 15.)
guardar('noche_cuadra', pista, .4)

# Dos que roncan, cada uno en su cama y a su ritmo, en bucle
for nombre, base, desde, dura in (('ronquido_1', 'ronquido_a', 2., 30), ('ronquido_2', 'ronquido_b', 4., 26)):
    pista = np.zeros(dura * R); x = filtro(leer(base), 'high', 60)[int(desde * R):int((desde + dura + 1) * R)]; poner(pista, fundido(x, 1.), 0); guardar(nombre, pista, .5)

# La hoja que se despliega, y los elásticos de la cama: tres crujidos distintos
def suelto(nombre, x, pico):
    n = int(.03 * R); x = x.copy(); x[:n] *= np.linspace(0, 1, n); x[-4 * n:] *= np.linspace(1, 0, 4 * n); guardar(nombre, x, pico)


suelto('papel_carta', filtro(leer('papel_carta'), 'high', 120)[:int(.95 * R)], .45)
cama = filtro(leer('elastico'), 'high', 70)
for i, (a, d) in enumerate(((3.5, 1.7), (7.0, 1.4), (12.0, 1.5))): suelto(f'elastico_{i + 1}', cama[int(a * R):int((a + d) * R)], .4)
