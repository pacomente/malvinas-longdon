"""Pasa una grabación por una radio de campaña: banda angosta, saturada, y se corta. Uso: python3 pasar_por_radio.py <entrada> <salida.wav>
De acá sale radio_voces.wav, a partir de gritos_lejos: se oye que hablan varios a la vez y no se entiende qué dicen."""
import sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly

FS = 44100; rng = np.random.default_rng(1982)
x, fs = sf.read(sys.argv[1], always_2d=True); x = x.mean(1)
if fs != FS: x = resample_poly(x, FS, fs)
N = 14 * FS; pista = np.zeros(N)
# Tres que se pisan, cada uno con su volumen y su tono
for tono, fuerza, corre in ((.88, 1., 0.), (1.0, .7, 4.1), (.80, .55, 8.3)):
    y = np.interp(np.arange(0, len(x) - 1, tono), np.arange(len(x)), x); y = y / (np.abs(y).max() + 1e-9)
    pista += np.roll(np.resize(y, N), int(corre * FS)) * fuerza
paso = butter(4, (420, 2500), 'band', fs=FS, output='sos'); y = np.tanh(sosfilt(paso, pista) * 5.0)
soplo = sosfilt(paso, rng.normal(size=N)) * .10
# Se corta: tramos abiertos de 0,3 a 1,6 s, con un chasquido al cerrar
puerta = np.zeros(N); i = 0
while i < N:
    a = int(rng.uniform(.3, 1.6) * FS); puerta[i:i + a] = rng.uniform(.6, 1.); i += a + int(rng.uniform(.12, .9) * FS)
puerta = np.convolve(puerta, np.ones(220) / 220, 'same'); borde = np.abs(np.diff(puerta, prepend=0)); y = (y + soplo) * puerta + rng.normal(size=N) * borde * 30
y = sosfilt(butter(2, (380, 2900), 'band', fs=FS, output='sos'), y); y *= .6 / np.abs(y).max(); f = int(.05 * FS); y[:f] *= np.linspace(0, 1, f); y[-f:] *= np.linspace(1, 0, f)
sf.write(sys.argv[2], y, FS, subtype='PCM_16'); print('dura', N / FS, 'rms', round(float(20 * np.log10(np.sqrt((y ** 2).mean()))), 1))
