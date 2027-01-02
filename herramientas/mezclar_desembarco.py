"""Los sonidos nuevos de San Carlos, escena 4 del capítulo IV (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_desembarco.py <carpeta assets/audio/Vuelo>. Necesita ffmpeg."""
import numpy as np
from mezcla import R, filtro, guardar, leer, nivel
from mezclar_vuelo import bucle, corte, metal, pico, suma, tono

m = leer('lancha_diesel')
guardar('lancha_motor', bucle(np.tanh(nivel(filtro(m[int(20 * R):], 'high', 38), -13) * 1.6), 12), .8)
f = leer('fuego_metal')
guardar('fuego_grande', bucle(np.tanh(nivel(f[int(5 * R):], -14) * 1.6), 14), .8)
# La bomba que atraviesa la chapa y no explota: el golpe grave, el hierro que se abre y lo que cae
e = corte(leer('explosion_escombros'), .1, 3.2, .01, 1.8)
guardar('bomba_entra', np.tanh(suma((0, pico(tono(metal, .30), 1.3)), (.03, pico(tono(metal, .62), .8)), (.16, pico(e, .35))) * 1.4), .95)
