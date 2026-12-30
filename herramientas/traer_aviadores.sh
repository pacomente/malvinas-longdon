#!/bin/bash
# Arma los tres tramos de radio de los aviones de 1982 para "El cielo en guerra", con los audios que entregó el autor.
# Uso: herramientas/traer_aviadores.sh <carpeta con halcones-atacando-a-la-flota.mp3 y fuerza-aerea-audio-de-combate.mp3>
# No van al repositorio, que es público: están en los archivos del proyecto (audios-pilotos). Sin ellos el juego anda igual, con la escena sin voces.
cd "$(dirname "$0")/.." && mkdir -p assets/audio/Aviadores
F="highpass=f=180,lowpass=f=5000"; N="loudnorm=I=-18:TP=-2:LRA=7"
a() { ffmpeg -v error -y -ss "$3" -t "$4" -i "$2" -af "$F,$N,afade=t=in:d=$5,afade=t=out:st=$(echo "$4-$6" | bc):d=$6" -ac 1 -ar 44100 -c:a libvorbis -q:a 5 "assets/audio/Aviadores/$1.ogg"; }
a arriba "$1/halcones-atacando-a-la-flota.mp3" 0.2 16.2 1.5 2.5
a bajada "$1/halcones-atacando-a-la-flota.mp3" 34.6 16.4 0.6 2.5
a ataque "$1/fuerza-aerea-audio-de-combate.mp3" 0.2 14.4 0.05 0.05
