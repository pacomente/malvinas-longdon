"""Compone la música original del tráiler: una milonga campera en mi menor que crece con bombo y cuerdas en la batalla, queda sola al amanecer y se abre con los aviones.
Uso: python componer_trailer.py <carpeta con los bombos> <salida.wav>. Necesita fluidsynth y FluidR3_GM.sf2 (licencia MIT)."""
import struct, subprocess, sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

TEMPO = 88; NEGRA = 60 / TEMPO; COMPAS = NEGRA * 4; FS = 44100; COMPASES = 41
BANCO = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
rng = np.random.default_rng(1982)

# Cada acorde: bajo, su quinta o paso, y las tres voces de arriba
ACORDES = {'Em': (40, 47, (55, 59, 64)), 'Am': (45, 52, (57, 60, 64)), 'B7': (47, 42, (57, 63, 66)), 'C': (48, 43, (55, 60, 64)), 'G': (43, 50, (55, 59, 62)), 'D': (50, 45, (57, 62, 66)), 'Em9': (40, 47, (59, 66, 71))}
QUIETO = ['Em', 'Em', 'C', 'B7', 'Em', 'Am', 'D', 'G', 'C', 'B7']  # compases 0 a 9
BATALLA = 15; PELEA = ['Em', 'C', 'Am', 'B7', 'Em', 'C', 'Am', 'B7']  # compases 15 a 22
ALBA = 23; AMANECE = ['Em', 'C', 'Am', 'B7']  # compases 23 a 26
AIRE = 27; VUELA = ['G', 'D', 'Em', 'C', 'G', 'D', 'C', 'B7']  # compases 27 a 34

notas = {}
def nota(pista, compas, tiempo, alto, dura, fuerza, corre=.006):
    """compas y tiempo (en negras) desde cero; dura en negras."""
    t = max(0, compas * COMPAS + tiempo * NEGRA + rng.normal(0, corre))
    notas.setdefault(pista, []).append((t, t + dura * NEGRA, alto, int(np.clip(fuerza + rng.normal(0, 4), 8, 126))))


# --- Guitarra: el bajo hace 3-3-2 y el pulgar pasa por la quinta; arriba, el arpegio
def milonga(compas, acorde, fuerza, melodia=True):
    bajo, quinta, (a, b, c) = ACORDES[acorde]
    for t, n in ((0, bajo), (1.5, quinta), (3, bajo + (12 if bajo < 43 else 0))): nota('guitarra', compas, t, n, 1.4, fuerza + 12)
    for t, n in ((.5, a), (1, b), (2, a), (2.5, b), (3.5, c)): nota('guitarra', compas, t, n, .9, fuerza - 8)

def tercera(n, acorde):
    """La tercera de abajo dentro de mi menor; sobre el si séptima, re sostenido."""
    escala = [x for x in range(40, 90) if x % 12 in (4, 6, 7, 9, 11, 0, 3 if acorde == 'B7' else 2)]
    return escala[escala.index(n) - 2]

CANTO = {2: ((0, 76, 1.5), (1.5, 74, .5), (2, 72, 1), (3, 71, 1)), 3: ((0, 69, 1.5), (1.5, 71, .5), (2, 66, 2)), 4: ((0, 67, 1), (1, 71, 1), (2, 76, 2)), 5: ((0, 76, 1), (1, 78, .5), (1.5, 76, .5), (2, 72, 2)), 6: ((0, 74, 1.5), (1.5, 72, .5), (2, 69, 2)), 7: ((0, 71, 3.5),), 8: ((0, 76, 1), (1, 79, 1), (2, 76, 2)), 9: ((0, 75, 1.5), (1.5, 78, .5), (2, 71, 2))}
for k in range(10): milonga(k, QUIETO[k], 62 + k * 2)
for k, frase in CANTO.items():
    for t, n, d in frase:
        nota('guitarra', k, t, n, d, 88); nota('guitarra', k, t, tercera(n, QUIETO[k]), d, 58)
# En el pozo casi no queda música: armónicos sueltos
for k, n in ((10, 64), (10.5, 71), (11, 76), (11.5, 71), (12, 79), (12.5, 78), (13, 76), (13.5, 67)): nota('guitarra', int(k), (k % 1) * 4, n, 3, 46)
# En la batalla rasguea
for i, ac in enumerate(PELEA):
    bajo, quinta, voces = ACORDES[ac]; k = BATALLA + i
    for t, f in ((0, 104), (.75, 70), (1.5, 98), (2, 66), (2.5, 84), (3, 102), (3.5, 78)):
        for j, n in enumerate((bajo, quinta if quinta > bajo else quinta + 12, *voces, voces[0] + 12)): nota('rasgueo', k, t + j * .017, n, .42, f - j * 2, .003)
# Después de la batalla vuelve sola la guitarra
for i, ac in enumerate(AMANECE): milonga(ALBA + i, ac, 56)
SOLA = ((0, 0, 71, 2), (0, 2, 76, 2), (1, 0, 79, 1.5), (1, 1.5, 76, .5), (1, 2, 72, 2), (2, 0, 76, 1), (2, 1, 74, 1), (2, 2, 72, 2), (3, 0, 71, 1.5), (3, 1.5, 75, .5), (3, 2, 78, 2))
for k, t, n, d in SOLA: nota('guitarra', ALBA + k, t, n, d, 84)
# Con los aviones acompaña a las cuerdas, y al final cierra
for i, ac in enumerate(VUELA): milonga(AIRE + i, ac, 74)
for t, n, d, f in ((0, 76, 1, 74), (1, 74, .5, 66), (1.5, 72, .5, 62), (2, 71, 2, 70)): nota('guitarra', 35, t, n, d, f)
for j, n in enumerate((40, 47, 52, 55, 59, 66)): nota('guitarra', 36, j * .06, n, 6, 92)
for t, n in ((0, 76), (1.5, 74), (2, 71), (3, 67)): nota('guitarra', 37, t, n, 2, 58)
for t, n in ((0, 72), (1.5, 71), (2, 69), (3, 66)): nota('guitarra', 38, t, n, 2, 52)
for j, n in enumerate((40, 47, 55, 59, 64, 71)): nota('guitarra', 39, j * .09, n, 6, 64)

# --- Cuerdas
def cama(pista, compas, dura, tonos, fuerza):
    for n in tonos: nota(pista, compas, 0, n, dura * 4 - .1, fuerza)
for k, ac in enumerate(QUIETO):
    if k >= 4: b, q, v = ACORDES[ac]; cama('cuerdas', k, 1, (b, *v), 34 + (k - 4) * 7)
cama('cuerdas', 10, 4, (40, 52), 40); cama('tremolo', 12, 2.4, (76, 77), 24)
for i, ac in enumerate(PELEA):
    b, q, v = ACORDES[ac]; k = BATALLA + i; f = 88 + i * 4
    cama('cuerdas', k, 1, [x + 12 for x in v], min(f, 116)); cama('graves', k, 1, (b, b - 12 if b > 40 else b), min(f + 6, 120))
    for s in range(16): nota('chelos', k, s / 4, b + (12 if s % 4 == 3 else 0) if s % 8 < 6 else q, .2, (112 if s in (0, 6, 12) else 82) + i, .003)
    if i >= 4: cama('bronces', k, 1, (b, b + 7, v[0]), 78 + i * 5)
TEMA = ((0, 0, 76, 3), (0, 3, 79, 1), (1, 0, 79, 2), (1, 2, 76, 2), (2, 0, 81, 3), (2, 3, 79, 1), (3, 0, 78, 2), (3, 2, 75, 2), (4, 0, 83, 3), (4, 3, 81, 1), (5, 0, 79, 2), (5, 2, 84, 2), (6, 0, 84, 1.5), (6, 1.5, 83, .5), (6, 2, 81, 2), (7, 0, 83, 2), (7, 2, 87, 1.9))
for k, t, n, d in TEMA: nota('violines', BATALLA + k, t, n, d, 104, .01)
for i, ac in enumerate(AMANECE): b, q, v = ACORDES[ac]; cama('cuerdas', ALBA + i, 1, (b, *v), 30 + i * 8)
for i, ac in enumerate(VUELA):
    b, q, v = ACORDES[ac]; k = AIRE + i; f = 74 + i * 4
    cama('cuerdas', k, 1, [x + 12 for x in v], f); cama('graves', k, 1, (b, b - 12 if b > 40 else b), f + 4)
    for s in range(8): nota('chelos', k, s / 2, (b, q, b + 12, q)[s % 4], .45, 72 + i * 3 + (14 if s in (0, 3, 6) else 0), .004)
    if i >= 4: cama('bronces', k, 1, (b, b + 7, v[0]), 58 + (i - 4) * 7)
ALTO = ((0, 0, 74, 3), (0, 3, 79, 1), (1, 0, 78, 2), (1, 2, 81, 2), (2, 0, 83, 3), (2, 3, 81, 1), (3, 0, 79, 2), (3, 2, 76, 2), (4, 0, 83, 3), (4, 3, 86, 1), (5, 0, 86, 2), (5, 2, 81, 2), (6, 0, 84, 2), (6, 2, 88, 2), (7, 0, 87, 3.9))
for k, t, n, d in ALTO: nota('violines', AIRE + k, t, n, d, 96, .01)
cama('cuerdas', 35, 1, (64, 71), 46); cama('graves', 36, 2.2, (28, 40), 92); cama('cuerdas', 36, 4, (52, 59, 66, 71), 58)

PROGRAMAS = {'guitarra': 24, 'rasgueo': 24, 'cuerdas': 48, 'graves': 43, 'chelos': 42, 'violines': 48, 'tremolo': 44, 'bronces': 60}
MEZCLA = {'guitarra': (1.0, -.12, .20), 'rasgueo': (.62, .18, .16), 'cuerdas': (.62, 0, .5), 'graves': (.75, 0, .3), 'chelos': (.62, .22, .28), 'violines': (.62, -.2, .5), 'tremolo': (.5, .3, .6), 'bronces': (.42, 0, .45)}


def midi(lista, programa, archivo):
    PPQ = 960; ev = []
    for a, b, n, v in lista: ev += [(int(a / NEGRA * PPQ), 1, 0x90, n, v), (int(b / NEGRA * PPQ), 0, 0x80, n, 0)]
    ev.sort(); d = b'\x00\xff\x51\x03' + struct.pack('>I', int(60e6 / TEMPO))[1:] + bytes((0, 0xC0, programa, 0, 0xB0, 91, 0, 0, 0xB0, 93, 0)); antes = 0
    def largo(x):
        r = [x & 127]
        while x := x >> 7: r.append(x & 127 | 128)
        return bytes(r[::-1])
    for t, _, e, n, v in ev: d += largo(t - antes) + bytes((e, n, v)); antes = t
    d += largo(PPQ * 6) + b'\xff\x2f\x00'; open(archivo, 'wb').write(b'MThd' + struct.pack('>IHHH', 6, 0, 1, PPQ) + b'MTrk' + struct.pack('>I', len(d)) + d)


carpeta, salida = sys.argv[1:3]; N = int((COMPASES * COMPAS + 4) * FS); mezcla = np.zeros((N, 2)); envio = np.zeros((N, 2))
def poner(x, desde, gana, lado=0., sala=.2):
    i = int(desde * FS); x = x[:max(0, N - i)]
    if x.ndim == 1: x = np.stack((x, x), 1)
    x = x * gana * np.array((min(1, 1 - lado), min(1, 1 + lado))); mezcla[i:i + len(x)] += x; envio[i:i + len(x)] += x * sala
procesos = []
for p, lista in notas.items():
    midi(lista, PROGRAMAS[p], f'/tmp/mus/{p}.mid'); procesos.append(subprocess.Popen(['fluidsynth', '-ni', '-q', '-g', '.7', '-r', str(FS), '-R', '0', '-C', '0', '-F', f'/tmp/mus/{p}.wav', BANCO, f'/tmp/mus/{p}.mid']))
for p in procesos: p.wait()
for p in notas: g, l, s = MEZCLA[p]; poner(sf.read(f'/tmp/mus/{p}.wav')[0], 0, g, l, s)

# --- Bombo legüero: golpes sueltos sacados de una grabación, parche y aro
x, fs = sf.read(f'{carpeta}/bombo.wav'); x = x.mean(1) if x.ndim > 1 else x
env = np.convolve(np.abs(x), np.ones(400) / 400, 'same'); sube = np.maximum(0, env[600:] - env[:-600]); golpes = []
while len(golpes) < 14:
    i = int(sube.argmax())
    if sube[i] <= 0: break
    golpes.append(i); sube[max(0, i - 6000):i + 6000] = 0
def corte(i): g = x[max(0, i - 200):i + int(.5 * fs)].copy(); g *= np.minimum(1, np.arange(len(g)) / 60) * np.exp(-np.arange(len(g)) / fs * 3.2); return g / (np.abs(g).max() + 1e-9)
def grave(g): e = np.abs(np.fft.rfft(g)) ** 2; f = np.fft.rfftfreq(len(g), 1 / fs); return e[f < 160].sum() / e.sum()
cortes = sorted((corte(i) for i in golpes if i + fs * .4 < len(x)), key=grave); aro, parche = cortes[0], cortes[-1]
print('golpes', len(cortes), 'graves', [round(float(grave(c)), 2) for c in cortes])
def bombo(k, t, cual, f): poner(cual, k * COMPAS + t * NEGRA + rng.normal(0, .004) + .004, f * rng.uniform(.92, 1.05), .05, .35)
for k in range(4, 10):
    for t, f in ((0, .30), (3, .20)): bombo(k, t, parche, f * (.7 + .1 * (k - 4)))
for k in (11, 12, 13): bombo(k, 0, parche, .22); bombo(k, .42, parche, .13); bombo(k, 2, parche, .22); bombo(k, 2.42, parche, .13)  # late como un corazón
for k in range(BATALLA, BATALLA + 8):
    for t, f in ((0, .9), (1.5, .62), (3, .78), (3.5, .45) if k % 2 else (2.25, .35)): bombo(k, t, parche, f)
    for t in (.5, 1, 2, 2.5): bombo(k, t, aro, .30)
for s in range(8): bombo(BATALLA + 7, 2 + s / 4, parche, .4 + s * .08)
for i in range(8):
    for t, f in ((0, .6), (1.5, .4), (3, .5)): bombo(AIRE + i, t, parche, f * (.75 + i * .06))
    for t in (.5, 2, 2.5): bombo(AIRE + i, t, aro, .16)
for s in range(6): bombo(AIRE + 7, 2.5 + s / 4, parche, .35 + s * .07)
bombo(36, 0, parche, .9)

# --- Sala: una respuesta de ruido que se apaga, sin graves
largo = int(2.6 * FS); ir = rng.normal(size=(largo, 2)) * np.exp(-np.arange(largo) / FS * 2.6)[:, None]; ir[:int(.012 * FS)] = 0
ir = sosfilt(butter(2, (220, 5200), 'band', fs=FS, output='sos'), ir, axis=0); ir /= np.sqrt((ir ** 2).sum(0))
sala = np.stack([fftconvolve(envio[:, c], ir[:, c])[:N] for c in (0, 1)], 1); mezcla += sala * .9
y = np.tanh(mezcla / np.abs(mezcla).max() * 1.5) / np.tanh(1.5)
sf.write(salida, y * .89, FS, subtype='PCM_24'); print('dura', N / FS, 'compás', COMPAS)
