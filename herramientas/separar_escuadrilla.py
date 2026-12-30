"""Separa el audio de la escuadrilla que entregó el autor en una grabación por línea y empareja el volumen.
Uso: python3 herramientas/separar_escuadrilla.py  ->  assets/voces/iv_29... a iv_33...ogg
"""
import subprocess
import numpy as np
import soundfile as sf

FUENTE = 'herramientas/voces_base/escuadrilla_natural_radio.mp3'
HZ = 48000
# Cada transmisión va de un golpe de radio al otro
CORTES = {'iv_29_guia_bajamos': (0.31, 2.50), 'iv_30_dos_dos': (2.79, 3.59), 'iv_31_tres_tres': (3.88, 4.75),
          'iv_32_cuatro_cuatro': (5.05, 5.75), 'iv_33_guia_nadie_habla': (6.60, 8.72)}
x = np.frombuffer(subprocess.check_output(['ffmpeg', '-v', 'error', '-i', FUENTE, '-f', 'f32le', '-ac', '1', '-ar', str(HZ), '-']), np.float32)
for nombre, (a, b) in CORTES.items():
    s = x[int(a * HZ):int(b * HZ)].astype(float)
    n = int(0.12 * HZ)
    fuerte = np.sqrt(np.convolve(s * s, np.ones(n) / n, 'valid').max())
    s *= min(0.20 / fuerte, 6.0)
    s = np.tanh(s / 0.9) * 0.9
    borde = int(0.008 * HZ)
    s[:borde] *= np.linspace(0, 1, borde); s[-borde:] *= np.linspace(1, 0, borde)
    sf.write(f'assets/voces/{nombre}.ogg', s.astype(np.float32), HZ, format='OGG', subtype='VORBIS')
    print(nombre, round(len(s) / HZ, 2), 's, fuerte', round(fuerte, 3), 'pico', round(abs(s).max(), 2))
