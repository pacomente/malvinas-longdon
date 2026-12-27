"""Las piedras de los parapetos se apoyaban justo al ras y, agachado en el pozo, se veía el cielo por abajo.
Las estira hacia abajo sin mover la parte de arriba, así no cambian ni la vista ni los choques.
Va después de generar_monte.py, que escribe monte_rocas.json desde cero. Uso: python asentar_parapeto.py"""
import json, math
from pathlib import Path

ABAJO = .12
AQUI = Path(__file__).resolve().parent.parent
LUGARES = AQUI / 'assets/modelos/monte_rocas.json'
# El pozo de Martín y los puestos de los otros tres: x, z, radio de adentro y de afuera del arco
ARCOS = ((0, 0, 1.55, 2.0), (-2.95, -3.3, .85, 1.3), (4.5, -4.7, .85, 1.3), (-7.6, -2.8, .85, 1.3), (7.7, -2.4, .85, 1.3))


def asentar(datos, rocas):
    cuantas = 0
    for nombre, lugares in datos['rocas'].items():
        puntos = [(x, z, -y) for x, y, z in rocas[nombre]['puntos']]      # de Blender a Godot
        for n in lugares:
            if not any(a < math.hypot(n[9] - x, n[11] - z) < b for x, z, a, b in ARCOS): continue
            altos = [n[1] * x + n[4] * y + n[7] * z for x, y, z in puntos]; techo, alto = max(altos), max(altos) - min(altos)
            if not .15 < alto < .55: continue      # las piedritas y las rocas grandes quedan como están
            k = 1 + ABAJO / alto
            for i in (1, 4, 7): n[i] = round(n[i] * k, 4)
            n[10] = round(n[10] - techo * (k - 1), 4); cuantas += 1
    datos['asentadas'] = cuantas
    return cuantas


if __name__ == '__main__':
    datos = json.loads(LUGARES.read_text())
    if 'asentadas' in datos: raise SystemExit('ya estaban asentadas')
    print('asentadas', asentar(datos, json.loads((AQUI / 'assets/escaneados/rocas.json').read_text())))
    LUGARES.write_text(json.dumps(datos))
