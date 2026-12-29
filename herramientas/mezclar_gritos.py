"""Recorta y empareja los gritos del combate (grabaciones reales CC0 de freesound.org, en sonidos_base/gritos; los autores, en docs/CREDITOS.md).
Los deja como se oyen al aire libre: sin graves de cuarto cerrado y con el rebote flojo de la ladera. La distancia la pone el juego.
Uso: python3 -I herramientas/mezclar_gritos.py"""
import os, subprocess
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

AQUI = os.path.dirname(os.path.abspath(__file__)); DE = AQUI + '/sonidos_base/gritos/'; A = AQUI + '/../assets/audio/Gritos/'; HZ = 44100
# Qué grito es: archivo de freesound, desde, hasta, y cuánto se sube o baja el tono (1 = igual)
GRITOS = {
    'orden': [(481758, .75, 1.3, 1.), (481758, 2.0, 2.85, 1.), (481758, 3.3, 4.25, .96), (481758, 6.9, 7.85, 1.04), (481758, 19.1, 20.05, .94)],
    'asalto': [(656065, .05, 2.3, 1.), (569083, 1.5, 3.1, .97), (482801, .1, 4.6, 1.), (482801, 12.5, 16.3, 1.)],
    'asalto_coro': [(763823, .3, 10.9, 1.)],
    'dolor': [(803168, 4.1, 4.65, 1.), (803168, 10., 10.6, .95), (803168, 11.6, 12.25, 1.), (567989, 1.6, 2.2, 1.), (567989, 4.8, 5.75, 1.), (567989, 11.5, 12.3, .97), (556976, 9.4, 10.15, 1.), (556976, 12.5, 13.15, .96)],
    'caida': [(221544, .3, 1.8, 1.), (396801, .05, 1.35, 1.), (690702, 6.8, 7.9, 1.), (356313, 0., 1.3, .97), (610998, 16.1, 17.6, 1.), (610998, 19.1, 20.6, .96)],
    'quejido': [(610998, 1., 2.4, 1.), (610998, 10.3, 11.5, 1.), (488424, 19.7, 20.6, 1.), (488424, 20.8, 21.8, 1.)],
    'nuestro': [(471720, .1, 1.7, 1.), (365004, .4, 1.7, 1.), (365004, 2.4, 3.3, 1.), (365004, 3.3, 4.3, 1.), (427124, .05, .53, 1.), (429336, 2.4, 3.6, 1.), (429336, 4.6, 5.8, .96)],
}


def cargar(cual, desde, hasta, tono):
    crudo = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(desde), '-to', str(hasta), '-i', f'{DE}{cual}.ogg', '-ac', '1', '-ar', str(int(HZ / tono)), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(crudo, 'f4').astype('f8')


def al_aire(x):
    x = sosfilt(butter(2, 170, 'highpass', fs=HZ, output='sos'), x); x = sosfilt(butter(1, 7500, 'lowpass', fs=HZ, output='sos'), x)
    n = int(.012 * HZ); x[:n] *= np.linspace(0, 1, n); n = min(int(.12 * HZ), len(x) // 3); x[-n:] *= np.linspace(1, 0, n) ** 1.5
    x = np.tanh(x / np.abs(x).max() * 2.4); y = np.concatenate([x, np.zeros(int(.75 * HZ))]); sordo = sosfilt(butter(2, 1700, 'lowpass', fs=HZ, output='sos'), y)
    for tarda, cuanto in ((.11, .11), (.19, .08), (.31, .06), (.47, .035)): k = int(tarda * HZ); y[k:] += sordo[:-k] * cuanto
    n = int(.2 * HZ); y[-n:] *= np.linspace(1, 0, n); y /= np.abs(y).max()
    # Todos igual de fuertes al oído, y no a la vista: manda lo que suena mientras dura el grito
    fuerte = np.abs(y) > .05; return y * min(.95, 10 ** (-11 / 20) / np.sqrt((y[fuerte] ** 2).mean()))


os.makedirs(A, exist_ok=True)
for nombre, cortes in GRITOS.items():
    for i, c in enumerate(cortes, 1):
        y = al_aire(cargar(*c)); wavfile.write(f'{A}{nombre}_{i:02d}.wav', HZ, (y * 32767).astype('<i2')); print(nombre, i, round(len(y) / HZ, 2), 's, medio', round(20 * np.log10(np.sqrt((y ** 2).mean())), 1), 'dB')
print(','.join(f"grito_{n}," + '|'.join(f'Gritos/{n}_{i:02d}' for i in range(1, len(c) + 1)) + '\n' for n, c in GRITOS.items()))
