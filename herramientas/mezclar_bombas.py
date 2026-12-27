"""Las explosiones, armadas solo con grabaciones reales de cañones, bombardeo y derrumbe (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_bombas.py <carpeta assets/audio>. Necesita ffmpeg.
Una explosión no es un ruido: es un golpe seco, un cuerpo que empuja, un grave que queda, la tierra que cae y el eco del monte, cada uno a su tiempo."""
import sys, wave
import numpy as np
from mezcla import R, leer

rng = np.random.default_rng(1982)
salida = sys.argv[1]


def banda(x, abajo=0, arriba=1e9, orden=4):
    X = np.fft.rfft(x, 2 * len(x)); f = np.fft.rfftfreq(2 * len(x), 1 / R)
    g = 1 / np.sqrt(1 + (f / arriba) ** (2 * orden))
    if abajo: g = g * (1 - 1 / np.sqrt(1 + (f / abajo) ** (2 * orden)))
    return np.fft.irfft(X * g)[:len(x)]


def lento(x, r):
    """Más lento y más grave, como una cinta: r .5 es una octava abajo."""
    return np.interp(np.arange(0, len(x) - 1, r), np.arange(len(x)), x)


def tomar(x, t, dura, antes=.012, sale=.35):
    y = x[max(0, int((t - antes) * R)):int((t + dura) * R)].copy(); n = min(int(sale * R), len(y) // 2)
    y[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2; m = int(.004 * R); y[:m] *= np.linspace(0, 1, m)
    return y / np.abs(y).max()


def cae(x, segundos, desde=.05):
    t = np.arange(len(x)) / R
    return x * np.exp(-np.maximum(0, t - desde) / segundos)


def callar_fondo(x, piso=-46):
    """Baja el soplido de la grabación cuando ya no suena nada."""
    n = int(.03 * R); e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same')) / np.abs(x).max()
    return x * np.clip((20 * np.log10(e + 1e-6) - piso) / 10, 0, 1)


def armar(largo, capas, satura):
    """Capas: (sonido, segundo en que entra, peso)."""
    p = np.zeros(int(largo * R))
    for x, t, peso in capas:
        a = int(t * R); n = min(len(x), len(p) - a); p[a:a + n] += x[:n] * peso
    p = np.tanh(p * satura) / np.tanh(satura); n = int(.8 * R); p[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    return p


def monte(x, vueltas, corte=900):
    """El eco del monte: varias vueltas, cada una más tarde, más apagada y menos nítida."""
    p = np.zeros(len(x) + int(max(t for t, _ in vueltas) * R) + R)
    p[:len(x)] += x
    for t, g in vueltas:
        y = banda(x, 0, corte / (1 + t)); y = np.convolve(y, rng.normal(size=int(.05 * R)) * np.hanning(int(.05 * R)), 'same') if t > .6 else y
        y = y / np.abs(y).max() * g; a = int(t * R); p[a:a + len(y)] += y
    return p


def guardar(nombre, x, pico):
    x = x / np.abs(x).max() * pico
    with wave.open(f'{salida}/{nombre}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
    n = int(.05 * R); e = [20 * np.log10(np.sqrt((x[i:i + n] ** 2).mean()) + 1e-6) for i in range(0, len(x) - n, n)]
    print(nombre, '%.1f s' % (len(x) / R), ' '.join('%.0f' % e[min(int(k / .05), len(e) - 1)] for k in (0, .1, .25, .5, 1, 2, 3, 4)))


k55, ejercito, tiros, tierra, bombardeo, derrumbe = (leer(n) for n in ('canon_k55', 'canon_ejercito', 'canon_tiros', 'explosion_tierra', 'bombardeo', 'derrumbe'))

# Los terrones: los pedazos del derrumbe que más suenan, desparramados
n = int(.25 * R); fuerza = np.array([np.abs(derrumbe[i:i + n]).max() for i in range(0, len(derrumbe) - n, n)])
cuales = np.argsort(fuerza)[-26:]


def terrones(largo, cuantos, desde=.0, cresta=.9):
    p = np.zeros(int(largo * R))
    for _ in range(cuantos):
        i = int(rng.choice(cuales)) * n; y = tomar(derrumbe, i / R + .02, rng.uniform(.25, .7), sale=.15); y = lento(y, rng.uniform(.75, 1.25))
        t = desde + rng.gamma(2.2, cresta / 2.2); a = int(t * R)
        if a < len(p): m = min(len(y), len(p) - a); p[a:a + m] += y[:m] * rng.uniform(.25, 1.0) * np.exp(-t / 2.2)
    return p / np.abs(p).max()


# Cerca, a menos de 40 metros: el golpe llega primero y el pecho lo siente
for i, (seco, cuerpo, grave) in enumerate(((19.86, 3.10, 5.12), (7.44, 5.12, 3.10), (24.08, 3.10, 5.12)), 1):
    capas = [
        (cae(banda(tomar(tiros, seco, .5), 1200), .04), 0, .42),
        (cae(tomar(k55, (8.04, 14.08, 12.08)[i - 1], 1.6), .20), 0, .42),
        (cae(lento(tomar(ejercito, cuerpo, 1.75), .82), .55), .004, 1.0),
        (cae(banda(lento(tomar(ejercito, grave, 1.7), .5), 0, 80), .85), .01, 1.45),
        (cae(banda(lento(tomar(tierra, .25, 7), .8), 40, 2600), 2.0, .2), .06, .42),
        (terrones(5, 46, .35, 1.1), .1, .26)]
    guardar(f'Combate/explosion_cerca_0{i}', armar(6.5, capas, 1.9), .97)

# A media distancia: ya no hay golpe seco, manda el cuerpo, y el monte lo devuelve
for i, (t, eco) in enumerate(((38.66, 1.10), (26.48, .85), (20.18, 1.35)), 1):
    x = callar_fondo(lento(tomar(tiros, t, 1.05 if i == 2 else 2.0), .80))
    x = armar(4, [(cae(banda(x, 0, 3200, 2), .55), 0, 1.0), (cae(banda(lento(tomar(ejercito, 5.12 if i % 2 else 3.10, 1.7), .6), 0, 160), .7), .01, .65), (cae(banda(lento(tomar(tierra, .25, 5), .7), 40, 900), 1.2, .2), .08, .22)], 1.4)
    guardar(f'Combate/explosion_media_0{i}', monte(x, ((.42, .22), (eco, .16), (eco * 1.9, .09)), 1500), .85)

# Lejos: un golpe sordo que rueda por el valle. Sueltas del bombardeo, más graves
for i, (t, dura, eco) in enumerate(((4.72, 2.9, 1.2), (8.74, 2.1, .9), (17.98, 2.1, 1.5), (33.86, 2.3, 1.1)), 1):
    x = cae(banda(lento(callar_fondo(tomar(bombardeo, t, dura)), .74), 28, 850, 2), .75, .12)
    x = x / np.abs(x).max() + .5 * np.pad(cae(banda(lento(tomar(ejercito, 3.10, 1.7), .55), 0, 110), .8), (0, len(x)))[:len(x)]
    guardar(f'Combate/explosion_lejos_0{i}', monte(x, ((.55, .34), (eco, .26), (eco * 1.8, .17), (eco * 2.7, .10)), 480), .75)

guardar('Combate/tierra_cayendo', terrones(3.8, 60, .05, 1.0) * np.minimum(1, np.linspace(6, 0, int(3.8 * R))), .75)

# La batalla del otro lado del monte: el bombardeo entero, más grave y con el eco encima, sin que se note dónde empieza
x = banda(lento(bombardeo[int(2 * R):int(56 * R)], .86), 28, 520, 2); x = monte(x, ((.7, .30), (1.7, .20), (3.1, .12)), 380)
largo, cruce = 58 * R, 3 * R; y = x[:largo + cruce].copy(); c = np.linspace(0, np.pi / 2, cruce); y[:cruce] = y[:cruce] * np.sin(c) + y[largo:] * np.cos(c)
guardar('Ambiente/batalla_lejana_loop', np.tanh(y[:largo] / np.abs(y).max() * 1.6), .70)
