"""Corta del video de la película las voces que usa el juego.
Uso: python cortar_pelicula.py <video.mp4>
Las pistas largas llevan sus subtítulos en datos/voces_pelicula.csv, con los segundos del video. Los recortes sueltos son líneas de los diálogos.
bocas.json guarda cuánto abre la boca quien habla, 20 veces por segundo."""
import sys, json, subprocess
from pathlib import Path
import numpy as np

VIDEO = sys.argv[1]
SALIDA = Path(__file__).resolve().parent.parent / 'assets/voces_pelicula'
# nombre: desde, hasta, volumen
PISTAS = {'arenga': (0, 143.4, 1.), 'noche': (143.4, 213.0, 1.), 'al_frente': (218.0, 305.6, 1.), 'discurso': (1136.4, 1187.4, 1.3)}
RECORTES = {'no_me_dejen': (675.8, 679.5, 1.3), 'no_puedo_solo': (1002.0, 1009.3, 1.), 'la_pierna': (1011.8, 1014.0, 1.), 'vamos_a_puerto_argentino': (1017.6, 1019.7, 1.), 'me_duele': (1019.6, 1021.0, 1.),
            'asista_a_este_hombre': (1060.4, 1065.1, 1.), 'concentrarse': (1098.8, 1101.9, 1.), 'no_dispersarse': (1102.4, 1107.4, 1.), 'a_la_enfermeria': (1115.9, 1117.95, 1.),
            'se_combate': (289.3, 292.3, 1.3), 'muevanse': (272.9, 277.6, 1.3), 'mover_el_culo': (301.2, 304.8, 1.3), 'viva_la_patria': (103.9, 109.2, 1.2), 'vamos_soldados': (1031.9, 1034.4, 1.3), 'vamos_vamos': (1021.9, 1026.0, 1.2)}
CUADROS = 20


def cortar(nombre, desde, hasta, volumen, canales):
    corte = ['-ss', str(desde), '-to', str(hasta), '-i', VIDEO]
    borde = .06 if canales == 1 else .4
    filtro = f'volume={volumen},afade=t=in:d={min(borde, .15)},afade=t=out:st={hasta - desde - borde}:d={borde}'
    subprocess.run(['ffmpeg', '-v', 'fatal', '-y', *corte, '-vn', '-ac', str(canales), '-af', filtro, '-c:a', 'libvorbis', '-q:a', '5', str(SALIDA / f'{nombre}.ogg')], check=True)


def boca(desde, hasta):
    """El volumen en la banda de la voz, de 0 a 1."""
    crudo = subprocess.run(['ffmpeg', '-v', 'fatal', '-ss', str(desde), '-to', str(hasta), '-i', VIDEO, '-vn', '-ac', '1', '-ar', '16000', '-af', 'highpass=f=250,lowpass=f=3000', '-f', 's16le', '-'], capture_output=True, check=True).stdout
    a = np.frombuffer(crudo, np.int16) / 32768; n = 16000 // CUADROS
    e = np.sqrt((a[:len(a) // n * n].reshape(-1, n) ** 2).mean(1)); alto = np.percentile(e, 95)
    return [round(float(x), 2) for x in np.clip((e / alto - .12) / .8, 0, 1)]


SALIDA.mkdir(exist_ok=True)
for nombre, (desde, hasta, volumen) in PISTAS.items(): cortar(nombre, desde, hasta, volumen, 2)
for nombre, (desde, hasta, volumen) in RECORTES.items(): cortar(nombre, desde, hasta, volumen, 1)
(SALIDA / 'bocas.json').write_text(json.dumps({n: boca(d, h) for n, (d, h, _) in (PISTAS | RECORTES).items()}, separators=(',', ':')))
