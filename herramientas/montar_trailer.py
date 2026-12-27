"""Monta el tráiler: corta las tomas sobre los compases de la música, les da color de cine, pone títulos y mezcla los sonidos del juego.
Uso: python montar_trailer.py <carpeta de tomas> <música.wav> <carpeta de golpes> <salida.mp4> [solo un cuadro cada N, o 'sonido' para rehacer solo la mezcla]"""
import glob, json, os, subprocess, sys
import numpy as np
import soundfile as sf
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFilter, ImageFont

TOMAS, MUSICA, GOLPES, SALIDA = sys.argv[1:5]; SONIDO = sys.argv[5:] == ['sonido']; CADA = int(sys.argv[5]) if len(sys.argv) > 5 and not SONIDO else 1
FPS = 24; COMPAS = 60 / 88 * 4; ANCHO, ALTO, FRANJA = 1920, 1080, 804; FS = 44100
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = RAIZ + '/assets/'
cuadro = lambda c: round(c * COMPAS * FPS)

# compás donde entra, donde sale, toma, primer cuadro
PLANO = [(.25, 1.75, 'radio', 4), (1.75, 2.5, 'camion', 2), (2.5, 3.5, 'foto', 0), (3.5, 4.5, 'edificio', 0), (4.5, 5.5, 'bahia', 0), (5.5, 6.5, 'formacion', 0), (8, 9.45, 'espera', 2),
         (11, 11.5, 'cresta', 0), (11.5, 12.5, 'ancho', 2), (12.5, 13, 'sosa', 0), (13, 13.5, 'pasto', 0), (13.5, 14, 'beto', 4), (14, 15, 'corre', 0), (15, 15.5, 'vienen', 0), (15.5, 16, 'pelea_1', 0),
         (16, 17, 'mag', 0), (17, 17.5, 'pelea_1', 36), (17.5, 18.5, 'hombro', 0), (18.5, 19, 'pelea_2', 0), (19, 20.05, 'final', 6)]
APARECE = {'radio': 14, 'espera': 14}; SE_VA = {'formacion': 8, 'espera': 12, 'final': 22}
GOLPE = {11: 1., 14: .45, 16: .5, 18.5: .5}  # compases en los que la cámara se sacude y entra un destello
# compás, dura, renglones (texto, tamaño, peso, espacio entre letras, claridad), dónde (alto y, si no va al medio, ancho, de 0 a 1)
TEXTOS = [(.6, .8, [('La Plata, 1976', 60, 700, 4, 1.), ('Martín tiene trece años', 44, 500, 1, .85)], .80), (2.6, .82, [('1981', 60, 700, 4, 1.), ('Le toca la colimba', 44, 500, 1, .85)], .74, .79),
          (3.62, 1.7, [('Abril de 1982', 60, 700, 4, 1.), ('Islas Malvinas', 44, 500, 1, .85)], .80), (6.72, 1.1, [('Lo mandaron sin saber nada.', 70, 500, 2, 1.)], .5),
          (8.12, .5, [('Martín... ¿Dormís?', 46, 500, .5, .95)], .86), (8.7, .7, [('No. Con este frío no puedo.', 46, 500, .5, .95)], .86),
          (9.72, 1.05, [('MONTE LONGDON', 96, 700, 20, 1.), ('Noche del 11 de junio de 1982', 46, 500, 2, .75)], .5),
          (20.0, 2.05, [('MALVINAS', 190, 700, 44, 1.)], .47), (20.75, 1.3, [('La historia de un soldado conscripto', 50, 500, 3, .8)], .66),
          (22.2, 1.15, [('Personajes y diálogos de ficción, inspirados en la guerra de 1982.', 38, 500, 1, .75), ('Juego en desarrollo', 38, 500, 1, .5), (' ', 20, 500, 1, .1),
                      ('Bombo legüero: CarlosCarty (CC BY 4.0). Fusil L1A1: user77, DJMaesen y Apeture_Aerospace (CC BY-SA 4.0)', 26, 500, .5, .42)], .5)]
FIN = 23.45; TOTAL = cuadro(FIN)
rng = np.random.default_rng(7)

fuentes = {}
def fuente(peso, tam):
    ruta = f'/tmp/barlow_{peso}.ttf'
    if not os.path.exists(ruta): f = TTFont(f'{A}fuentes/barlow_{peso}.woff2'); f.flavor = None; f.save(ruta)
    return fuentes.setdefault((peso, tam), ImageFont.truetype(ruta, tam))


def escrito(renglones, alto, centro=.5):
    """El texto sobre todo el cuadro, en gris, con su sombra."""
    im = Image.new('L', (ANCHO, FRANJA)); d = ImageDraw.Draw(im); pasos = [r[1] * 1.32 for r in renglones]; y = FRANJA * alto - sum(pasos) / 2
    for (texto, tam, peso, aire, claro), paso in zip(renglones, pasos):
        f = fuente(peso, tam); x = ANCHO * centro - (sum(f.getlength(c) + aire for c in texto) - aire) / 2
        for c in texto: d.text((x, y), c, font=f, fill=int(255 * claro)); x += f.getlength(c) + aire
        y += paso
    return im, im.filter(ImageFilter.GaussianBlur(7))


textos = [(cuadro(c), cuadro(c + dura), *escrito(r, *donde), r[0][1] > 150) for c, dura, r, *donde in TEXTOS]
yy, xx = np.mgrid[0:FRANJA, 0:ANCHO].astype('float32'); r2 = ((xx / ANCHO - .5) ** 2 * 1.5 + (yy / FRANJA - .5) ** 2 * 1.1); VINETA = (np.clip(1.08 - r2 * 1.05, .4, 1.) * 256).astype('uint16')[..., None]
GRANO = [np.clip(rng.normal(0, 3.2, (FRANJA, ANCHO, 1)), -12, 12).astype('int16') for _ in range(6)]
t = np.arange(256) / 255.; s = t * t * (3 - 2 * t); base = t * .72 + s * .28  # un poco más de contraste
def curva(sombra, luz): return (np.clip(base * luz + sombra * (1 - base) ** 3 * (base > .004), 0, 1) * 255).astype('uint8')
FRIO = np.stack((curva(-.006, 1.), curva(.002, 1.), curva(.014, 1.02))); CALIDO = np.stack((curva(.012, 1.04), curva(.004, 1.), curva(-.004, .94)))
CASA = {'radio', 'camion'}
ACERCA = {'foto': (1.22, .43, .86)}  # cuánto se acerca y a qué punto del cuadro


def imagen(toma, n, tiembla):
    ruta = f'{TOMAS}/{toma}/{n:04d}.jpg'
    if not os.path.exists(ruta): ruta = sorted(glob.glob(f'{TOMAS}/{toma}/*.jpg'))[-1]
    im = Image.open(ruta).convert('RGB'); w, h = im.size; acerca, cx, cy = ACERCA.get(toma, (1., .5, .52)); zoom = acerca * (1.035 if tiembla else 1.); cw = w / zoom; ch = cw * FRANJA / ANCHO
    dx, dy = (rng.uniform(-1, 1, 2) * tiembla * (.012, .016) if tiembla else (0, 0)); x = (w - cw) * cx + dx * w; y = (h - ch) * cy + dy * h; x = min(max(x, 0), w - cw); y = min(max(y, 0), h - ch)
    im = im.resize((ANCHO, FRANJA), Image.LANCZOS, box=(x, y, x + cw, y + ch)).filter(ImageFilter.UnsharpMask(1.6, 45, 2)); a = np.asarray(im); lut = CALIDO if toma in CASA else FRIO
    return np.stack([lut[c][a[..., c]] for c in range(3)], 2)


if SONIDO: brillo = {int(k): v for k, v in json.load(open('/tmp/tr_brillo.json')).items()}
else:
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{ANCHO}x{ALTO}', '-r', str(FPS / CADA), '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-pix_fmt', 'yuv420p', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-vf', 'scale=out_color_matrix=bt709', '/tmp/tr_video.mp4'], stdin=subprocess.PIPE)
    brillo = {}
    for i in range(0, TOTAL, CADA):
        toma = next(((a, b, n, d) for a, b, n, d in PLANO if cuadro(a) <= i < cuadro(b)), None); im = np.zeros((FRANJA, ANCHO, 3), 'uint8'); golpe = max((g * max(0, 1 - (i - cuadro(c)) / 13) for c, g in GOLPE.items() if i >= cuadro(c)), default=0)
        if toma:
            a, b, n, d = toma; im = imagen(n, i - cuadro(a) + d, golpe); brillo[i] = float(im[::8, ::8].mean()); claro = min(1, (i - cuadro(a) + 1) / APARECE.get(n, 1), (cuadro(b) - i) / SE_VA.get(n, 1))
            v = (im.astype('uint16') * VINETA >> 8).astype('int16') + GRANO[int(rng.integers(6))]
            if golpe > .85: v = v + int((golpe - .85) * 900)
            im = np.clip(v * claro if claro < 1 else v, 0, 255).astype('uint8')
        for a, b, letra, sombra, titulo in textos:
            if a <= i < b:
                k = min(1, (i - a + 1) / 9, (b - i) / 11); L, S = letra, sombra
                if titulo:  # el nombre se acerca muy despacio
                    z = 1 + (i - a) / (b - a) * .045; caja = (ANCHO / 2 - ANCHO / 2 / z, FRANJA / 2 - FRANJA / 2 / z, ANCHO / 2 + ANCHO / 2 / z, FRANJA / 2 + FRANJA / 2 / z); L = letra.resize(letra.size, Image.BICUBIC, box=caja); S = sombra.resize(sombra.size, Image.BICUBIC, box=caja)
                m = np.asarray(L, 'uint16')[..., None]; q = np.asarray(S, 'uint16')[..., None]; f = int(k * 256)
                x = im.astype('uint32'); x = x * (65280 - np.minimum(q * 2, 200) * f) // 65280; x = (x * (65280 - m * f) + np.array((236, 233, 224), 'uint32') * m * f) // 65280; im = x.astype('uint8')
        entero = np.zeros((ALTO, ANCHO, 3), 'uint8'); entero[(ALTO - FRANJA) // 2:(ALTO + FRANJA) // 2] = im; ff.stdin.write(entero.tobytes())
    ff.stdin.close(); ff.wait()
    if CADA > 1: os.replace('/tmp/tr_video.mp4', SALIDA); sys.exit()
    json.dump(brillo, open('/tmp/tr_brillo.json', 'w'))

# --- Sonido
N = int(TOTAL / FPS * FS); efectos = np.zeros((N, 2))
def leer(ruta):
    x, fs = sf.read(ruta, always_2d=True); x = np.repeat(x, 2, 1) if x.shape[1] == 1 else x[:, :2]
    return x if fs == FS else np.stack([np.interp(np.arange(int(len(x) * FS / fs)) * fs / FS, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
def suena(ruta, compas, db, dura=None, entra=.01, sale=.05, lado=0., desde=0.):
    x = leer(ruta)[int(desde * FS):].copy()
    if dura and len(x) < dura * FS: x = np.tile(x, (int(dura * FS / len(x)) + 1, 1))
    if dura: x = x[:int(dura * FS)]
    i = int(compas * COMPAS * FS); a = 0
    if i < 0: x = x[-i:]; i = 0
    x = x[:N - i]; e = np.ones(len(x)); n = max(1, int(entra * FS)); e[:n] = np.linspace(0, 1, n)[:len(e)]; n = min(len(x), max(1, int(sale * FS))); e[-n:] *= np.linspace(1, 0, n)
    efectos[i:i + len(x)] += x * e[:, None] * 10 ** (db / 20) * np.array((min(1, 1 - lado), min(1, 1 + lado)))
SUBE_MUSICA = lambda c: np.interp(c, (0, 9, 10.5, 12), (1.9, 1.9, 1., 1.))  # la guitarra sola va más arriba que la batalla
S = A + 'sonidos/'; U = A + 'audio/'; C = COMPAS
suena(U + 'Ambiente/radio_estatica_loop.wav', 0, -20, 1.5 * C, .8, .3); suena(S + 'reloj.wav', 0, -10, 1.5 * C, .5, .2); suena(S + 'camion.wav', 1.6, -17, .95 * C, .3, .4); suena(S + 'noche_cuadra.wav', 2.5, -10, C, .1, .2)
suena(U + 'Ambiente/viento_suave_loop.wav', 3.5, -12, 3.2 * C, .3, 1.2)
for k in range(14): suena(S + f'paso_vereda_{k % 5 + 1}.wav', 3.5 + k / 7, -8 + rng.uniform(-3, 2), lado=rng.uniform(-.5, .5))
suena(U + 'Ambiente/viento_fuerte_loop.wav', 7.9, -15, 2.4 * C, .8, .8); suena(U + 'Frio/respira_temblando_loop.wav', 8, -13, 1.45 * C, .3, .5); suena(U + 'Combate/explosion_lejos_01.wav', 8.55, -17, sale=1); suena(U + 'Combate/explosion_lejos.wav', 9.5, -11, 1.1 * C, .02, .8, .3)
ruido = GOLPES + '/'; pico = int(np.abs(leer(ruido + 'sube.wav')).max(1).argmax()) / FS; suena(ruido + 'sube.wav', 11 - pico / C, -8, pico)
suena(U + 'Ambiente/batalla_lejana_loop.wav', 11, -15, 8 * C, .05, .1); suena(ruido + 'golpe.wav', 11, -5, sale=1); suena(ruido + 'golpe_2.wav', 14, -11); suena(ruido + 'golpe_2.wav', 16, -11); suena(ruido + 'golpe_2.wav', 18.5, -10)
for k, r, db, l in ((11, 'explosion_cerca_01', -5, 0), (11.13, 'explosion_cerca_02', -8, -.3), (11.97, 'explosion_cerca_01', -10, .2), (13.13, 'explosion_cerca_02', -11, .3), (14.18, 'explosion_cerca_01', -8, .4), (15.15, 'explosion_cerca_02', -10, -.3), (16.3, 'explosion_cerca_01', -11, -.2), (17.83, 'explosion_cerca_02', -8, .3)): suena(U + f'Combate/{r}.wav', k, db, 2.6, .003, 1.4, l)
suena(U + 'Combate/tierra_cayendo.wav', 11.3, -14); suena(U + 'Frio/gritos_lejos.wav', 11.4, -18, 6 * C, .5, .5); suena(S + 'jadeo.wav', 14, -13, C, .05, .1); suena(S + 'jadeo.wav', 17.5, -13, C, .05, .1)
for k in (11.8, 12.3, 13.3, 14.4, 14.8, 15.3, 17.7, 18.2): suena(U + f'Combate/bala_silba_0{int(k * 10) % 3 + 1}.wav', k, -14, lado=rng.choice((-.7, .7)))
tiros = 0  # Los tiros propios caen en el cuadro en que se enciende el fogonazo
for a, b, n, d in PLANO:
    if n not in ('sosa', 'beto', 'pelea_1', 'pelea_2', 'mag'): continue
    ultimo = -9
    for i in range(cuadro(a), cuadro(b)):
        if brillo[i] > brillo.get(i - 1, 99) * 1.10 + 1 and i - ultimo >= 2: suena(U + ('Combate/mag_tiro_01.wav' if n == 'mag' else f'Combate/fal_cerca_0{i % 3 + 1}.wav'), i / FPS / C, -12 if n == 'mag' else -9); ultimo = i; tiros = tiros + 1
suena(U + 'Combate/zumbido_oido.wav', 19, -27, 1.4 * C, .02, 1.5); suena(U + 'Ambiente/viento_suave_loop.wav', 19, -21, 4.4 * C, .6, 2.); suena(ruido + 'golpe.wav', 20, -7, sale=1.5)
musica = leer(MUSICA)[:N]; musica = np.pad(musica, ((0, N - len(musica)), (0, 0)))
nivel = lambda x, a, b: 20 * np.log10(np.sqrt(np.mean(x[int(a * C * FS):int(b * C * FS)] ** 2)) + 1e-6)
for a, b, que in ((0, 1.5, 'cocina'), (1.75, 2.5, 'camión'), (2.5, 3.5, 'foto'), (3.5, 6.5, 'llegada'), (8, 9.5, 'pozo'), (11, 19, 'batalla'), (19, 23, 'final')): print(f'{que}: música {nivel(musica, a, b):.0f} dB, sonidos {nivel(efectos, a, b):.0f} dB')
mezcla = musica * SUBE_MUSICA(np.arange(N) / FS / C)[:, None] + efectos
sf.write('/tmp/tr_mezcla.wav', mezcla * .4, FS, subtype='FLOAT')
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', '/tmp/tr_video.mp4', '-i', '/tmp/tr_mezcla.wav', '-c:v', 'libx264', '-preset', 'medium', '-crf', '22', '-maxrate', '7M', '-bufsize', '14M', '-pix_fmt', 'yuv420p', '-af', 'volume=6.5dB,alimiter=limit=.75:attack=3:release=120:level=false,aresample=48000', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', SALIDA], check=True)
print(tiros, 'tiros; listo', TOTAL / FPS, 's')
