"""Sintetiza los sonidos del capítulo uno. Los del dos son grabaciones: mezclar_tarde.py.  Uso: python generar_sonidos.py <carpeta de salida>"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

R = 44100
rng = np.random.default_rng(24)


def banda(x, a, b, orden=2):
    return sosfilt(butter(orden, [a, b], 'band', fs=R, output='sos'), x)


def en_bucle(x, cruce=.5):
    """Funde el final con el principio para que no se note el corte."""
    n = int(cruce * R); t = np.linspace(0, 1, n)
    x = x.copy(); x[:n] = x[:n] * np.sqrt(t) + x[-n:] * np.sqrt(1 - t)
    return x[:-n]


def guardar(nombre, x, pico):
    x = x / np.abs(x).max() * pico
    with wave.open(f'{sys.argv[1]}/{nombre}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())


# Estática de onda media: soplido, zumbido de 50 Hz, un silbido lejano y chasquidos
n = int(12.5 * R); t = np.arange(n) / R
desvanece = 1 + .35 * np.sin(2 * np.pi * t / 6) + .2 * np.sin(2 * np.pi * t / 2.4 + 1)
x = banda(rng.standard_normal(n), 350, 3600) * desvanece
x += .5 * banda(np.sign(np.sin(2 * np.pi * 100 * t)), 90, 700)
x += .06 * np.sin(2 * np.pi * 1130 * t + 5 * np.sin(2 * np.pi * t / 4))
for k in rng.integers(0, n - 2000, 70):
    x[k:k + 900] += rng.uniform(1, 4) * rng.standard_normal(900) * np.exp(-np.arange(900) / 120)
guardar('radio_estatica', en_bucle(banda(x, 200, 4000)), .5)

# Perilla
n = int(.16 * R); t = np.arange(n) / R
x = banda(rng.standard_normal(n), 900, 5200) * (np.exp(-t * 260) + .6 * np.exp(-np.abs(t - .045) * 420)) + .4 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 70)
guardar('perilla', x, .6)

# Madrugada: aire apagado y un grillo lejano
n = int(16.5 * R); t = np.arange(n) / R
x = banda(rng.standard_normal(n), 40, 260) * (1 + .3 * np.sin(2 * np.pi * t / 8))
g = np.zeros(n)
for k in np.arange(.4, 16, .82):
    for j in range(3):
        a = int((k + j * .043) * R); m = int(.03 * R)
        if a + m < n: g[a:a + m] += np.sin(2 * np.pi * 4250 * np.arange(m) / R) * np.hanning(m)
guardar('madrugada', en_bucle(x / x.std() + .22 * g / g.std() * .3), .35)

# Reloj de pared: un segundo de ida y uno de vuelta
n = 2 * R; t = np.arange(n) / R; x = np.zeros(n)
for ini, f in ((0., 2300), (1., 1900)):
    u = np.clip(t - ini, 0, None); x += (t >= ini) * (np.sin(2 * np.pi * f * u) * np.exp(-u * 190) + .5 * banda(rng.standard_normal(n), 1500, 6000) * np.exp(-u * 380))
guardar('reloj', x, .4)

# Motor de camión diésel, en marcha
n = int(6.5 * R); t = np.arange(n) / R
giro = 2 * np.pi * np.cumsum(13.5 + .35 * np.sin(2 * np.pi * t / 3)) / R
x = sum(a * np.sin(giro * k + f) for k, a, f in ((1, .5, 0), (2, 1, 1), (3, .55, 2), (4, .8, .5), (6, .45, 1.7), (8, .3, .2), (12, .16, 2.4)))
golpe = np.clip(np.sin(giro * 4), 0, 1) ** 6
x += .9 * banda(rng.standard_normal(n), 60, 900) * (.35 + golpe) + .25 * banda(rng.standard_normal(n), 900, 2600) * golpe
guardar('camion', en_bucle(np.tanh(x * .8)), .7)


# Pasos de un chico en zapatillas, cinco variantes por piso: golpe del talón y después la planta
def paso(modos, roce, seco, cola, talon):
    """modos: (frecuencia, fuerza, apagado) de lo que resuena; roce: banda de la suela; cola: eco del cuarto."""
    n = int(.42 * R); t = np.arange(n) / R; x = np.zeros(n); d = rng.uniform(.055, .085)
    for ini, f in ((.004, talon), (.004 + d, 1 - talon * .45)):
        u = np.clip(t - ini, 0, None); on = (t >= ini) * np.clip(u * 900, 0, 1)
        for fr, a, q in modos:
            x += f * a * on * np.sin(2 * np.pi * fr * rng.uniform(.93, 1.07) * u) * np.exp(-u * q * rng.uniform(.9, 1.15))
        x += f * roce[2] * on * banda(rng.standard_normal(n), roce[0], roce[1]) * np.exp(-u * seco)
    eco = banda(rng.standard_normal(int(.3 * R)), 250, 3200) * np.exp(-np.arange(int(.3 * R)) / R * 24)
    x += cola * np.convolve(x, eco / np.sqrt((eco ** 2).sum()))[:n]
    return x * np.clip((t[-1] - t) / .05, 0, 1)


def crujido():
    """Tabla floja: tironcitos cada vez más juntos."""
    n = int(.42 * R); x = np.zeros(n); k = .07
    while k < .3:
        a = int(k * R); u = np.arange(min(1400, n - a)) / R
        x[a:a + len(u)] += rng.uniform(.4, 1) * np.sin(2 * np.pi * rng.uniform(480, 620) * u) * np.exp(-u * 260); k += rng.uniform(.008, .02)
    return banda(x, 300, 2400)


for i in range(1, 6):
    guardar(f'paso_mosaico_{i}', paso(((105, .7, 60), (240, .3, 95), (1450, .1, 210)), (700, 4200, .55), 105, .3, .9), .30)
    x = paso(((92, 1., 34), (178, .6, 42), (330, .3, 60)), (300, 1900, .35), 80, .14, .85)
    if i in (2, 5): x += .16 * np.abs(x).max() * crujido() / .5
    guardar(f'paso_madera_{i}', x, .34)
    guardar(f'paso_alfombra_{i}', paso(((72, .8, 55), (120, .3, 70)), (160, 900, .5), 45, .03, .7), .2)
