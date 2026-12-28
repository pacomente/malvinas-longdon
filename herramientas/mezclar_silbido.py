"""El silbido de la granada que viene cayendo (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_silbido.py <carpeta assets/audio>. Necesita ffmpeg.
Es aire que se rompe, cada vez más fuerte, y se corta en seco: ahí va la explosión. El silbo agudo va apenas, para que no suene a dibujito."""
import sys, wave
import numpy as np
from mezcla import R, filtro, leer

salida = sys.argv[1]
DURA = 2.2


def estirar(x, largo):
    """Al largo pedido, más grave: como la baja quien cae de más alto."""
    n = int(largo * R)
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)


silbo = leer('silbido_canon')
for i, (cual, desde) in enumerate((('silbido_1', 1.6), ('silbido_2', 2.6), ('silbido_1', 4.0)), 1):
    aire = leer(cual)
    aire = aire[:int(len(aire) * .86)] if i < 3 else aire[int(len(aire) * .10):int(len(aire) * .80)]
    aire = filtro(estirar(aire, DURA), 'high', 90)
    agudo = filtro(estirar(silbo[int(desde * R):int((desde + 1.25) * R)], DURA), 'low', 3200)
    t = np.linspace(0, 1, len(aire))
    x = (aire / np.abs(aire).max() + .10 * agudo / np.abs(agudo).max()) * (.04 + .96 * t ** 2.2)
    x[-int(.012 * R):] *= np.linspace(1, 0, int(.012 * R))
    x = np.tanh(x / np.abs(x).max() * 1.4); x = x / np.abs(x).max() * .8
    with wave.open(f'{salida}/Combate/silbido_0{i}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())
    print('silbido', i, '%.1f s' % (len(x) / R))
