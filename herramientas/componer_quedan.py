"""Compone la música de "Los que quedan". "recuerdo": un piano que tantea una melodía sobre pocas cuerdas, en sol mayor, y queda sin resolver.
"calma" (escena 2): las mismas notas mucho más despacio y graves, sobre una nota larga que no cambia. No termina: la corta la primera explosión.
Uso: python3 componer_quedan.py <salida.ogg> [recuerdo|calma]. Necesita fluidsynth, FluidR3_GM.sf2 (licencia MIT) y ffmpeg."""
import os, struct, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve

BANCO = '/usr/share/sounds/sf2/FluidR3_GM.sf2'; CALMA = 'calma' in sys.argv; TEMPO = 44 if CALMA else 58; NEGRA = 60 / TEMPO; COMPAS = 3 * NEGRA; FS = 44100; COMPASES = 14 if CALMA else 9
rng = np.random.default_rng(1976); notas = {}


def nota(pista, compas, tiempo, alto, dura, fuerza):
    t = max(0, compas * COMPAS + tiempo * NEGRA + rng.normal(0, .014)); notas.setdefault(pista, []).append((t, t + dura * NEGRA, alto, int(np.clip(fuerza + rng.normal(0, 3), 8, 120))))


if CALMA:
    # Mi menor. El chelo sostiene el mi todo el tiempo; el piano entra de a una nota, con mucho aire
    for k in range(0, 13, 2): nota('chelo', k, 0, 40, 6.2, 44 + k); nota('cuerdas', k, 0, 52, 6.2, 24 + k)
    for k, (a, b) in enumerate([(59, 67), (59, 67), (60, 67), (57, 66), (59, 67), (60, 69), (59, 66)]):
        for n in (a, b): nota('cuerdas', 2 * k, 0, n, 6.2, 22 + k * 2)
    for k, t, n, d in [(1, 0, 71, 3), (2, 1, 74, 2), (3, 0, 67, 3), (5, 0, 71, 1.5), (5, 1.5, 76, 1.5), (6, 1, 74, 2), (7, 1, 69, 2), (9, 0, 71, 1), (9, 1, 74, 1), (9, 2, 79, 2), (10, 1.5, 78, 1.5), (11, 1, 74, 2), (12, 1, 71, 3)]: nota('piano', k, t, n, d, 50)
    for k in (1, 3, 5, 7, 9, 11): nota('piano', k, 0, 40, 3, 34)
else:
    # Cada compás: bajo y las voces de la izquierda
    ACORDES = [(43, (50, 59)), (42, (50, 57)), (40, (47, 55)), (48, (52, 55)), (43, (50, 59)), (47, (54, 57)), (48, (52, 59)), (50, (54, 57))]
    for k, (b, (x, y)) in enumerate(ACORDES):
        nota('piano', k, 0, b, 2.9, 42 + k); nota('piano', k, 1, x, 1.8, 32 + k); nota('piano', k, 2, y, 1, 30 + k)
    MELODIA = [(0, 1.5, 74, .5), (0, 2, 79, 1), (1, 0, 78, 1.5), (1, 1.5, 76, .5), (1, 2, 74, 1), (2, 0, 71, 2), (2, 2, 74, 1), (3, 0, 76, 2.5), (4, 1, 74, .5), (4, 1.5, 79, .5), (4, 2, 83, 1), (5, 0, 81, 1.5), (5, 1.5, 78, .5), (5, 2, 74, 1), (6, 0, 76, 1), (6, 1, 79, 2), (7, 0, 78, 1.5), (7, 1.5, 76, .5), (7, 2, 74, 2.5)]
    for k, t, n, d in MELODIA: nota('piano', k, t, n, d, 60 + (6 if k >= 4 else 0))
    for k, (b, (x, y)) in enumerate(ACORDES):
        if k >= 2:
            for n in (b, x, y, y + 12 if k >= 4 else y): nota('cuerdas', k, 0, n + 12, 3.1, 26 + (k - 2) * 5)
    nota('chelo', 4, 0, 55, 3, 52); nota('chelo', 5, 0, 54, 3, 54); nota('chelo', 6, 0, 52, 3, 56); nota('chelo', 7, 0, 50, 4, 50)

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


with tempfile.TemporaryDirectory() as T:
    N = int((COMPASES * COMPAS + 3) * FS); seco = np.zeros((N, 2)); envio = np.zeros((N, 2))
    for p, (prog, gana, lado, sala) in {'piano': (0, 1., -.05, .34), 'cuerdas': (48, .55, .08, .5), 'chelo': (42, .5, .2, .4)}.items():
        midi(notas[p], prog, f'{T}/{p}.mid'); subprocess.run(['fluidsynth', '-ni', '-q', '-g', '.7', '-r', str(FS), '-R', '0', '-C', '0', '-F', f'{T}/{p}.wav', BANCO, f'{T}/{p}.mid'], check=True)
        x = sf.read(f'{T}/{p}.wav')[0][:N]
        if p == 'piano': x = sosfilt(butter(1, 3400, 'low', fs=FS, output='sos'), x, axis=0) * 1.15      # con la tapa cerrada
        x = x * gana * np.array((min(1, 1 - lado), min(1, 1 + lado))); seco[:len(x)] += x; envio[:len(x)] += x * sala
    L = int(3.2 * FS); ir = rng.normal(size=(L, 2)) * np.exp(-np.arange(L) / FS * 2.1)[:, None]; ir[:int(.018 * FS)] = 0; ir = sosfilt(butter(2, (180, 4200), 'band', fs=FS, output='sos'), ir, axis=0); ir /= np.sqrt((ir ** 2).sum(0))
    y = seco + np.stack([fftconvolve(envio[:, c], ir[:, c])[:N] for c in (0, 1)], 1); y *= .7 / np.abs(y).max(); y[-FS * 2:] *= np.linspace(1, 0, FS * 2)[:, None]
    sf.write(f'{T}/m.wav', y, FS); subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', f'{T}/m.wav', '-c:a', 'libvorbis', '-q:a', '6', sys.argv[1]], check=True); print('dura', N / FS, 'rms', round(float(20 * np.log10(np.sqrt((y ** 2).mean()))), 1))
