"""Los sonidos del combate en el aire, escenas 2 y 3 del capítulo IV (sonidos_base/, origen en docs/CREDITOS.md).
Uso: python mezclar_vuelo.py <carpeta assets/audio/Vuelo>. Necesita ffmpeg."""
import wave
from pathlib import Path
import numpy as np
from mezcla import R, filtro, fundido, guardar, leer, lejos, nivel, poner, rng


def corte(x, a, b, entra=.004, sale=.1):
    x = x[int(a * R):int(b * R)].copy()
    n, m = int(entra * R), int(sale * R)
    x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5
    return x


def tono(x, k):
    """Más grave y más largo con k menor que 1."""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def suma(*partes):
    s = np.zeros(max(int(a * R) + len(x) for a, x in partes))
    for a, x in partes: s[int(a * R):int(a * R) + len(x)] += x
    return s


def pico(x, v=1.0): return x / np.abs(x).max() * v


def bucle(x, dura, cruza=1.5):
    n = int(cruza * R); t = np.linspace(0, np.pi / 2, n); x = x[:int(dura * R) + n]
    s = x[n:].copy(); s[-n:] = x[len(x) - n:] * np.cos(t) + x[:n] * np.sin(t)
    return s


def dobla(x, medio, antes=1.45, despues=.72, ancho=.22):
    """El cambio de tono de algo que pasa rápido: agudo cuando viene y grave cuando se va."""
    t = np.arange(len(x)) / R
    k = despues + (antes - despues) / (1 + np.exp((t - medio) / ancho * 2))
    lugar = np.cumsum(k); lugar = lugar[lugar < len(x) - 1]
    return np.interp(lugar, np.arange(len(x)), x)


# --- El misil. Sale con un estampido y un rugido que se aleja; el motor es un bucle; y al pasar, zumba
tierra = filtro(leer('cohete_tierra'), 'high', 45)
quema = leer('cohete_quema'); post = leer('postquemador'); golpe = leer('estampido')
prende = corte(golpe, .15, 1.6)
t = np.arange(int(5.4 * R)) / R
ruge = tierra[:len(t)] * (np.exp(-t * .75) + .25) * np.clip((5.4 - t) / 1.6, 0, 1)
guardar('misil_tiran', np.tanh(suma((0, pico(ruge, 1.4)), (0, pico(prende, .9)))), .95)
siseo = filtro(rng.standard_normal(9 * R), 'high', 2600) * (.6 + .4 * np.abs(filtro(rng.standard_normal(9 * R), 'low', 28)) * 25)
motor = nivel(filtro(quema[:9 * R], 'high', 70), -14) + nivel(filtro(np.tile(bucle(tierra[int(.3 * R):], 2.6, 1.2), 4)[:9 * R], 'high', 180), -15) + nivel(siseo, -27)
guardar('misil_motor', bucle(np.tanh(motor * 2.6), 6), .85)
for k, (a, m, d) in enumerate(((1.55, .60, .70), (1.35, .50, .62)), 1):
    p = np.tanh(nivel(filtro(post[int(1.0 * R):int(5.5 * R)], 'high', 90), -10) * 2.2)
    t = np.arange(len(p)) / R; m0 = 1.15
    p *= np.where(t < m0, np.exp((t - m0) * 4.6), np.exp(-(t - m0) * 2.1))
    p = dobla(p, m0, a, d, .16)
    guardar(f'misil_pasa_0{k}', np.tanh(pico(p) * 2.0), .95)
# Revienta cerca: seco, y los pedazos que silban
enorme = leer('explosion_enorme'); escombros = leer('explosion_escombros')
i0 = int(np.argmax(np.abs(enorme) > .3) / R * 1000) / 1000
for k, g in enumerate((1.25, 1.05), 1):
    e = tono(corte(enorme, max(i0 - .01, 0), i0 + 3.2, .002, 1.6), g)
    e *= np.exp(-np.arange(len(e)) / R * 1.5)
    s = corte(golpe, .2, 1.4)
    guardar(f'misil_revienta_0{k}', np.tanh(suma((0, pico(e, 1.5)), (0, pico(s, 1.0)))), .98)

# --- Lo que tiran
rafaga = leer('canon_rafaga')
tiro = corte(rafaga, 0, .24, .001, .12)
naval = leer('canon_naval'); howitzer = leer('canon_howitzer')
# Ráfagas de un cañón doble de 30: cada tiro es un cañonazo de verdad, corto y más agudo, y ninguno sale igual ni a tiempo
for k, (cuantos, cada) in enumerate(((6, .105), (8, .098), (5, .112)), 1):
    tiros = []; cuando = 0.0
    for i in range(cuantos):
        g = rng.uniform(1.25, 1.45)
        seco = tono(corte(howitzer, .05, .62, .001, .3), g); seco = seco * np.exp(-np.arange(len(seco)) / R * 9)
        cuerpo = tono(corte(naval, .55, 1.5, .004, .6), g * 1.1); cuerpo = cuerpo * np.exp(-np.arange(len(cuerpo)) / R * 6)
        tiros += [(cuando, pico(seco, rng.uniform(.8, 1.0))), (cuando, pico(cuerpo, .55))]
        cuando += cada * rng.uniform(.92, 1.08)
    guardar(f'canon_aa_0{k}', lejos(np.tanh(suma(*tiros) * 1.3), 5200, cola=1.1, mezcla=.25), .9)
for k, g in enumerate((.9, .78), 1):
    s = suma((0, pico(tono(corte(howitzer, .05, .7, .002, .3), g))), (0, pico(tono(corte(naval, .55, 3.0, .03, 1.4), g), .8)))
    guardar(f'canon_buque_0{k}', np.tanh(s * 1.7), .95)
pasan = leer('balas_pasan'); chas = pico(corte(leer('bala_chasquido'), 0, .3, .0005, .15)); chas *= np.exp(-np.arange(len(chas)) / R * 24)
for k, (a, b) in enumerate(((.05, .6), (1.1, 1.75), (2.02, 2.55), (2.55, 3.35)), 1):
    guardar(f'zumba_0{k}', np.tanh(suma((0, chas * .9), (.012, pico(corte(pasan, a, b, .004, .2), .8))) * 1.3), .9)

# --- Lo que le pasa al avión
metal = pico(corte(leer('golpe_metal'), .09, 1.2, .0005, .5)); blancos = leer('blancos_metal')
for k, (a, g) in enumerate(((1.45, .62), (5.2, .54), (11.0, .70)), 1):
    b = pico(tono(corte(blancos, a, a + 1.0, .001, .5), .8), .7)
    s = suma((0, tono(metal, g) * 1.2), (.01, b), (0, pico(filtro(rng.standard_normal(int(.5 * R)), 'low', 160) * np.exp(-np.arange(int(.5 * R)) / R * 9), .9)))
    guardar(f'pega_0{k}', np.tanh(s * 1.6), .95)
guardar('vidrio_raja', tono(corte(leer('golpe_vidrio'), 0, .6, .0005, .3), .9), .8)
# Varias tomas corridas y a otra velocidad: una sola sonaba a tambor, con ritmo
ch0 = filtro(leer('chapa_vibra'), 'high', 700); ch0 = np.tile(ch0, 1 + int(14 * R * 1.7 / len(ch0)))
capas = sum(np.roll(tono(ch0, g), int(d * R))[:11 * R] for g, d in ((1.0, 0), (1.31, .37), (.83, 1.13), (1.57, 2.21), (1.13, 3.07), (.71, .71)))
capas = capas / (np.sqrt(np.convolve(capas ** 2, np.ones(R // 5) / (R // 5), 'same')) + 1e-3)
guardar('chapa_vibra', bucle(np.tanh(capas * .5), 9), .5)
# La respiración adentro de la máscara: sin graves ni agudos, y el soplido de la válvula
# Se saltean las toses y los quejidos de la grabación
cruda = leer('respira'); trozos = [corte(cruda, a, b, .06, .12) for a, b in ((3.0, 5.7), (14.9, 17.2), (3.5, 5.7), (10.9, 12.4), (15.3, 16.2), (10.9, 13.0))]
donde = np.cumsum([0] + [len(x) / R + .12 for x in trozos])
r = filtro(filtro(suma(*zip(donde, trozos)), 'high', 230, 2), 'low', 6000, 1)
guardar('respira_mascara', bucle(r / np.abs(r).max(), len(r) / R - .6, .5), .6)
guardar('suelta_bombas', np.tanh(suma((0, tono(metal, .42) * 1.1), (.09, tono(metal, .5) * .7), (.02, pico(filtro(rng.standard_normal(int(.4 * R)), 'low', 110) * np.exp(-np.arange(int(.4 * R)) / R * 10), 1.0))) * 1.5), .9)
al = leer('alarma_misil')
guardar('alarma_pip', corte(al, .02, .10, .004, .012), .5)
guardar('alarma_fija', al[int(2.7 * R):int(2.7 * R) + int(.5 * R)], .45)

# --- El golpe al buque: el estampido, el retumbo y todo lo que cae
e = corte(enorme, max(i0 - .01, 0), len(enorme) / R - .1, .002, 2.0)
s = corte(escombros, .1, 8.6, .02, 2.5)
guardar('explosion_buque', np.tanh(suma((0, pico(e, 1.7)), (.35, pico(s, .8)), (1.25, pico(tono(e, 1.2), .5)))), .98)
ch = leer('chapuzon')
for k, g in enumerate((.62, .74), 1): guardar(f'agua_salta_0{k}', np.tanh(pico(tono(corte(ch, 0, 2.1, .01, .8), g)) * 1.6), .8)

# --- Motores
guardar('motor_afuera', bucle(np.tanh(nivel(filtro(leer('jet_afuera')[int(.4 * R):], 'high', 40), -12) * 1.8), 8.5), .85)
p = leer('jet_pasa'); t = np.arange(len(p)) / R
guardar('avion_pasa', np.tanh(pico(fundido(p[int(1.0 * R):int(9.5 * R)], 1.2)) * 2.0), .9)
guardar('helicoptero', bucle(np.tanh(nivel(leer('helicoptero'), -14) * 2), 11), .8)

# --- La batalla de alrededor: ametralladoras y cañones de lejos, cada uno con su eco, sobre una pista circular
# La ráfaga es la de la MAG del juego, que hizo mezclar_tiro.py
def propio(nombre):
    with wave.open(str(Path(__file__).parents[1] / f'assets/audio/Combate/{nombre}.wav')) as w:
        x = np.frombuffer(w.readframes(-1), '<i2').reshape(-1, w.getnchannels()).mean(1) / 32768
        return np.interp(np.arange(0, len(x), w.getframerate() / R), np.arange(len(x)), x)


mag = propio('mag_rafaga')


def metralla(veces, g, corte_hz):
    s = suma(*[(i * 1.02 / g * 1.0, pico(tono(mag, g * rng.uniform(.99, 1.01)), rng.uniform(.8, 1))) for i in range(veces)])
    return pico(lejos(np.tanh(s * 1.2), corte_hz, cola=1.3, mezcla=.22), .95)


for k, (c, v) in enumerate(((1, .95), (2, 1.05), (1, .84)), 1): guardar(f'rafaga_lejos_0{k}', metralla(c, v, 6500), .9)
fondo = np.zeros(26 * R)
# Las explosiones de lejos del juego, desparejas: a tiempo fijo sonaban a timbales
bomba = [propio(f'explosion_lejos_0{k}') for k in range(1, 5)] + [propio(f'explosion_media_0{k}') for k in range(1, 4)]
cuando = np.sort(rng.uniform(0, 26, 17))
for i, t in enumerate(cuando):
    x = tono(bomba[int(rng.integers(0, 7))], rng.uniform(.8, 1.12))
    poner(fondo, pico(filtro(x, 'low', rng.uniform(2200, 6000), 1), rng.uniform(.25, .9)), t)
for i in range(17): poner(fondo, metralla(int(rng.integers(1, 3)), rng.uniform(.82, 1.05), rng.uniform(2200, 4200)) * rng.uniform(.25, .60), i * 26 / 17 + rng.uniform(-.6, .6))
guardar('guerra_fondo', np.tanh(nivel(filtro(fondo, 'high', 45), -15) * 1.8), .9)
