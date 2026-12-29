"""Los disparos del combate, todos con grabaciones reales CC0 (en sonidos_base/tiros; los autores, en docs/CREDITOS.md).
Cada tiro es una toma de un fusil al aire libre, con el golpe de un G3 (el mismo cartucho del FAL), el empujón grave de un fusil pesado y la cola que devuelve un bosque.
Cuanto más lejos, menos chasquido y más eco: por eso los ajenos y los lejanos tienen sus propios archivos.
Uso: python3 -I herramientas/mezclar_disparos.py"""
import os, subprocess, wave
import numpy as np
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

AQUI = os.path.dirname(os.path.abspath(__file__)); DE = AQUI + '/sonidos_base/tiros/'; A = AQUI + '/../assets/audio/Combate/'; CAMPO = AQUI + '/../assets/sonidos/'
R = 44100
azar = np.random.default_rng(82)


def leer(nombre):
    crudo = subprocess.run(['ffmpeg', '-v', 'error', '-i', DE + nombre + '.ogg', '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(crudo, 'f4').astype(float)


def pasa(x, tipo, corte, orden=2):
    return sosfilt(butter(orden, corte, tipo, fs=R, output='sos'), x)


def tono(x, cuanto):
    """1.05 = un poco más agudo y más corto."""
    return resample_poly(x, 200, int(round(200 * cuanto)))


def toma(x, golpe, dura, antes=.003, sale=.15):
    """Desde un pelo antes del golpe, con la punta en 1."""
    k = int(golpe * R); k = max(0, k - 1300) + np.abs(x[max(0, k - 1300):k + 1300]).argmax()
    a = max(0, k - int(antes * R)); y = x[a:a + int(dura * R)].copy()
    n = 40; y[:n] *= np.linspace(0, 1, n); n = min(int(sale * R), len(y) // 2); y[-n:] *= np.linspace(1, 0, n) ** 2
    return y / np.abs(y).max()


def cae(x, segundos, entra=0.):
    t = np.arange(len(x)) / R
    return x * np.exp(-t / segundos) * (np.minimum(1, t / entra) if entra else 1)


def armar(largo, capas):
    p = np.zeros(int(largo * R))
    for x, cuando, peso in capas:
        a = int(cuando * R); n = min(len(x), len(p) - a); p[a:a + n] += x[:n] * peso
    return p


def apretar(x, cuanto):
    """La punta de un tiro satura cualquier micrófono: así el cuerpo se escucha tan fuerte como el chasquido."""
    return np.tanh(x / np.abs(x).max() * cuanto) / np.tanh(cuanto)


def ladera(x, ecos, corte, mezcla):
    """El rebote en las piedras: varios golpes desparejos que vuelven cada vez más sordos."""
    y = np.pad(x, (0, int((max(ecos) + .7) * R))); mojado = np.zeros(len(y))
    for i, t in enumerate(ecos):
        n = int((.10 + .16 * i) * R); r = azar.standard_normal(n) * np.exp(-np.arange(n) / n * 4); r /= np.sqrt((r ** 2).sum())
        e = pasa(fftconvolve(x, r), 'low', corte / (1 + .45 * i)); a = int(t * R); m = min(len(e), len(y) - a); mojado[a:a + m] += e[:m] * .72 ** i
    return y + mojado * mezcla


def guardar(nombre, x, pico, carpeta=A):
    n = int(.12 * R); x = x.copy(); x[-n:] *= np.linspace(1, 0, n); x = x / np.abs(x).max() * pico
    with wave.open(f'{carpeta}{nombre}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())


afuera, g3, barrett, bosque, campo = map(leer, ('fusil_afuera', 'g3', 'barrett', 'bosque', 'campo_lejos'))
TOMAS = (1.001, 5.069, 10.736, 14.377, 18.206, 21.614, 25.535, 28.564, 31.802, 34.715)
golpe_g3 = toma(g3, .02, .46, .003, .2)
grave = pasa(np.pad(toma(barrett, 25.28, 1.4), (0, 100)), 'low', 260)
grave /= np.abs(grave).max()
cola = pasa(toma(bosque, .62, 3.6, sale=1.2), 'low', 3800)


def tiro(i, largo=2.4, chasquido=1., cuerpo=.62, empujon=1.15, eco=.40, fuerza=2.8, t=1.):
    """Uno de cerca. Cada uno sale de otra toma, con el G3 y la cola un poco corridos de tono: no hay dos iguales."""
    otro = 1 + ((i * 7) % 5 - 2) * .025
    return apretar(armar(largo, (
        (tono(toma(afuera, TOMAS[i], 1.6), .94 * t), 0, chasquido),
        (tono(golpe_g3, .95 * otro * t), .0005, cuerpo),
        (cae(tono(grave, otro * .9), .24, .004), .002, empujon),
        (cae(tono(cola, 2 - otro), 1.5, .05), .015, eco))), fuerza)


# El propio y los que tiran al lado
for n, i in enumerate((0, 1, 3, 4, 6, 8), 1): guardar(f'fal_cerca_{n:02d}', tiro(i), .97)

# Los otros: a más de unos metros ya no se siente el empujón, y la ladera contesta
for n, (i, ecos) in enumerate(((2, (.09, .24, .52)), (5, (.12, .31, .60)), (7, (.07, .20, .47)), (9, (.14, .28, .66)), (4, (.10, .36, .58)), (0, (.08, .26, .70))), 1):
    x = tiro(i, 1.7, .9, .75, .75, .45, 2.2, 1.04 - .02 * (n % 4)); guardar(f'fal_ajeno_{n:02d}', apretar(ladera(pasa(x, 'low', 7000, 1), ecos, 2600, .42), 1.5), .92)

# De muy lejos: el mismo tiro sin agudos, que rueda por el valle, con un disparo grabado a la distancia debajo
for n, (i, golpe, ecos) in enumerate(((1, 12.24, (.45, .95, 1.7)), (4, 7.60, (.60, 1.2, 1.9)), (6, 4.37, (.38, .84, 1.5))), 1):
    x = armar(1.8, ((pasa(tiro(i, 1.6, 1., .8, .1, .5, 1.8, .9), 'low', 2200), 0, 1.), (pasa(toma(campo, golpe, 1.5, .01, .8), 'low', 2200), .01, .35)))
    guardar(f'fal_lejos_{n:02d}', ladera(pasa(x, 'high', 110), ecos, 1500, .5), .6)

# La MAG: el mismo cartucho, tirado de una cinta. Doce tomas distintas, y solo la última deja la cola entera
CADA = .085
def de_cinta(i, ultimo):
    x = armar(1.9 if ultimo else .5, ((tono(toma(afuera, TOMAS[i % 10], 1.2), .92), 0, 1.), (tono(golpe_g3, .90 + .02 * (i % 4)), .0005, .80), (cae(grave, .09, .004), .002, 1.0)) + (((cae(cola, 1.2, .05), .015, .35),) if ultimo else ()))
    return x / np.abs(x).max()
orden = (0, 3, 6, 1, 8, 4, 7, 2, 9, 6, 5, 0)
rafaga = armar(12 * CADA + 2.0, [(de_cinta(i, k == 11), k * CADA + (azar.uniform(-.0025, .0025) if k else 0) + .003, azar.uniform(.86, 1.)) for k, i in enumerate(orden)])
guardar('mag_rafaga', apretar(rafaga, 2.2), .97)
for n, i in enumerate((0, 6, 3, 8), 1): guardar(f'mag_tiro_{n:02d}', apretar(de_cinta(i, True), 2.3), .92)

# La bala que pasa: va más rápido que el sonido, así que es un chasquido seco y nada más. Sale de la punta de los mismos tiros
for n, (i, t) in enumerate(((2, 1.15), (5, 1.3), (9, 1.05)), 1):
    x = pasa(tono(toma(afuera, TOMAS[i], .5), t), 'high', 1300); x = apretar(armar(.45, ((cae(x, .022), 0, 1.), (cae(x, .10), .004, .35))), 1.8)
    guardar(f'bala_silba_{n:02d}', ladera(x, (.04, .10), 6000, .35)[:int(.6 * R)], .85)

# El campo de tiro usa los mismos: el FAL, y el L1A1 con más chasquido y menos cuerpo
for n, i in enumerate((0, 3, 6), 1): guardar(f'tiro_fal_{n}', tiro(i, 2.2), .97, CAMPO)
for n, i in enumerate((1, 4, 8), 1): guardar(f'tiro_l1a1_{n}', tiro(i, 2.2, 1.1, .5, .45, .34, 2.4, 1.03), .97, CAMPO)
