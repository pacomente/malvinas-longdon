"""Compone la música de "El cielo en guerra" (capítulo IV, escena 2). "ida": cuerdas y corno que crecen sobre un pulso de chelos, en re menor, y se cortan en seco.
"vuelta": las mismas cuatro notas del corno en un piano solo, y al final falta una.
Uso: python3 componer_cielo.py <salida.ogg> ida|vuelta. Necesita fluidsynth, FluidR3_GM.sf2 (licencia MIT) y ffmpeg."""
import struct, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

BANCO = '/usr/share/sounds/sf2/FluidR3_GM.sf2'; IDA = sys.argv[2] == 'ida'; TEMPO = 72 if IDA else 56; NEGRA = 60 / TEMPO; COMPAS = 4 * NEGRA; FS = 44100; COMPASES = 22 if IDA else 9
rng = np.random.default_rng(1982); notas = {}


def nota(pista, compas, tiempo, alto, dura, fuerza):
    t = max(0, compas * COMPAS + tiempo * NEGRA + rng.normal(0, .010)); notas.setdefault(pista, []).append((t, t + dura * NEGRA, alto, int(np.clip(fuerza + rng.normal(0, 3), 8, 122))))


# Re menor, si bemol, fa, do: bajo y voces
RUEDA = [(38, (57, 62, 65)), (34, (58, 62, 65)), (41, (57, 60, 65)), (36, (55, 60, 64))]
TEMA = [(0, 62, 1.5), (1.5, 65, .5), (2, 69, 2), (4, 67, 1.5), (5.5, 65, .5), (6, 62, 2)]
if IDA:
    for k in range(COMPASES):
        b, v = RUEDA[(k // 2) % 4]; crece = k / COMPASES
        if k % 2 == 0:
            for n in v: nota('cuerdas', k, 0, n + (12 if k >= 12 else 0), 8.1, 30 + 58 * crece)
            nota('bajos', k, 0, b, 8.1, 40 + 50 * crece)
        if k >= 5:                                                      # el pulso, como un motor
            for c in range(8): nota('chelos', k, c * .5, b + (12, 12, 19, 12, 24, 12, 19, 12)[c], .42, 34 + 52 * crece + (10 if c % 4 == 0 else 0))
        if k >= 16:
            for c in range(16): nota('violines', k, c * .25, v[c % 3] + 12, .24, 26 + 50 * crece)
    for k0, sube, f in ((8, 0, 66), (12, 0, 78), (16, 0, 92)):
        for t, n, d in TEMA: nota('cornos', k0, t, n - 12 + sube, d * .98, f); k0 >= 16 and nota('cornos', k0, t, n, d * .98, f - 8)
    for t, n, d in ((0, 69, 2), (2, 72, 2), (4, 74, 3.9)): nota('cornos', 20, t, n - 12, d, 104); nota('cornos', 20, t, n, d, 96)
    for k in range(10, COMPASES): nota('timbal', k, 0, 38, 1, 50 + 3 * (k - 10)); k >= 16 and nota('timbal', k, 2.5, 38, .5, 58 + 3 * (k - 16))
    for c in range(24): nota('timbal', 20.5, c / 4, 38, .25, 50 + 2.6 * c)
else:
    # El tema de la ida, despacio y suelto. La última vez no llega a la cuarta nota
    for k0, notas_ in ((0, TEMA), (4, TEMA[:3])):
        for t, n, d in notas_: nota('piano', k0, t * 1.0, n + 12, d + 1, 46)
    for k, b in ((0, 50), (1, 46), (2, 53), (4, 50), (5, 46), (7, 50)): nota('piano', k, 0, b, 3.6, 34)
    for k, v in ((2, (57, 60, 65)), (4, (57, 62, 65)), (5, (58, 62, 65)), (6, (55, 60, 64)), (7, (57, 62))):
        for n in v: nota('cuerdas', k, 0, n, 4.2, 30)
    nota('chelo', 2, 1, 57, 6, 44); nota('chelo', 6, 0, 52, 4, 42); nota('chelo', 7, 0, 50, 6, 42)


def midi(lista, programa, archivo):
    PPQ = 960; ev = []; antes = 0
    for a, b, n, v in lista: ev += [(int(a / NEGRA * PPQ), 1, 0x90, n, v), (int(b / NEGRA * PPQ), 0, 0x80, n, 0)]
    ev.sort(); d = b'\x00\xff\x51\x03' + struct.pack('>I', int(60e6 / TEMPO))[1:] + bytes((0, 0xC0, programa, 0, 0xB0, 91, 0, 0, 0xB0, 93, 0))
    def largo(x):
        r = [x & 127]
        while x := x >> 7: r.append(x & 127 | 128)
        return bytes(r[::-1])
    for t, _, e, n, v in ev: d += largo(t - antes) + bytes((e, n, v)); antes = t
    d += largo(PPQ * 5) + b'\xff\x2f\x00'; open(archivo, 'wb').write(b'MThd' + struct.pack('>IHHH', 6, 0, 1, PPQ) + b'MTrk' + struct.pack('>I', len(d)) + d)


PISTAS = {'cuerdas': (48, .8, -.1, .5), 'violines': (44, .5, -.3, .5), 'chelos': (42, .55, .25, .3), 'bajos': (43, .8, .1, .3), 'cornos': (60, .75, -.2, .6), 'timbal': (47, 1.1, .1, .5), 'piano': (0, 1.1, -.05, .45), 'chelo': (42, .5, .2, .5)}
with tempfile.TemporaryDirectory() as T:
    N = int((COMPASES * COMPAS + (.25 if IDA else 4)) * FS); seco = np.zeros((N, 2)); envio = np.zeros((N, 2))
    for p, lista in notas.items():
        prog, gana, lado, sala = PISTAS[p]
        midi(lista, prog, f'{T}/{p}.mid'); subprocess.run(['fluidsynth', '-ni', '-q', '-g', '.6', '-r', str(FS), '-R', '0', '-C', '0', '-F', f'{T}/{p}.wav', BANCO, f'{T}/{p}.mid'], check=True)
        x = sf.read(f'{T}/{p}.wav')[0][:N]
        if p == 'piano': x = sosfilt(butter(1, 3200, 'low', fs=FS, output='sos'), x, axis=0)
        x = x * gana * np.array((min(1, 1 - lado), min(1, 1 + lado))); seco[:len(x)] += x; envio[:len(x)] += x * sala
    L = int(3.4 * FS); ir = rng.normal(size=(L, 2)) * np.exp(-np.arange(L) / FS * 1.9)[:, None]; ir[:int(.02 * FS)] = 0; ir = sosfilt(butter(2, (150, 4600), 'band', fs=FS, output='sos'), ir, axis=0); ir /= np.sqrt((ir ** 2).sum(0))
    y = seco + np.stack([fftconvolve(envio[:, c], ir[:, c])[:N] for c in (0, 1)], 1); y /= np.abs(y).max()
    y = np.tanh(y * (1.5 if IDA else 1.0)); y *= .75 / np.abs(y).max(); n = int((.09 if IDA else 3.0) * FS); y[-n:] *= np.linspace(1, 0, n)[:, None]
    sf.write(f'{T}/m.wav', y, FS); subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', f'{T}/m.wav', '-c:a', 'libvorbis', '-q:a', '6', sys.argv[1]], check=True); print('dura', N / FS, [round(float(20 * np.log10(np.sqrt((y[i:i + FS * 6] ** 2).mean()) + 1e-9))) for i in range(0, N - FS * 5, FS * 6)])
