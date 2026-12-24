"""Piezas para mezclar las grabaciones CC0 de sonidos_base/. Las usan mezclar_tarde.py y mezclar_living.py.
El último argumento del programa es la carpeta de salida. Necesita ffmpeg."""
import subprocess, sys, wave
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt

R = 44100
BASE = Path(__file__).parent / 'sonidos_base'
rng = np.random.default_rng(1977)


def leer(nombre):
    crudo = subprocess.run(['ffmpeg', '-v', 'error', '-i', BASE / f'{nombre}.mp3', '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(crudo, np.float32).astype(float)


def filtro(x, tipo, corte, orden=2):
    return sosfilt(butter(orden, corte, tipo, fs=R, output='sos'), x)


def nivel(x, db):
    return x / np.sqrt((x ** 2).mean()) * 10 ** (db / 20)


def lejos(x, corte, cola=.5, mezcla=.6):
    """Lo aleja: menos agudos y el rebote de las fachadas."""
    n = int(cola * R)
    eco = filtro(rng.standard_normal(n), 'low', corte) * np.exp(-np.arange(n) / R * 9)
    x = filtro(np.pad(x, (0, n)), 'low', corte)
    return (1 - mezcla) * x + mezcla * np.convolve(x, eco / np.sqrt((eco ** 2).sum()))[:len(x)]


def fundido(x, segundos=1.5):
    n = int(segundos * R); x = x.copy(); t = np.linspace(0, np.pi / 2, n)
    x[:n] *= np.sin(t); x[-n:] *= np.cos(t)
    return x


def poner(pista, x, segundo):
    """Suma x en la pista, que es circular: lo que pasa del final sigue en el principio y el bucle no se nota."""
    np.add.at(pista, (int(segundo * R) + np.arange(len(x))) % len(pista), x)


def guardar(nombre, x, pico):
    x = x / np.abs(x).max() * pico
    with wave.open(f'{sys.argv[-1]}/{nombre}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())
