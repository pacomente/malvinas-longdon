#!/bin/bash
# Prepara, enteras, las dos grabaciones de radio de los aviones de 1982 para "El cielo en guerra", con los audios que entregó el autor.
# Uso: herramientas/traer_aviadores.sh <carpeta con halcones-atacando-a-la-flota.mp3 y fuerza-aerea-audio-de-combate.mp3>
# No van al repositorio, que es público: están en los archivos del proyecto (audios-pilotos). Sin ellos el juego anda igual, con la escena sin voces.
cd "$(dirname "$0")/.." && mkdir -p assets/audio/Aviadores
F="highpass=f=180,lowpass=f=5000"; N="loudnorm=I=-18:TP=-2:LRA=7"
a() { ffmpeg -v error -y -i "$2" -af "$F,$N" -ac 1 -ar 32000 -c:a libvorbis -q:a 3 "assets/audio/Aviadores/$1.ogg"; }
a halcones "$1/halcones-atacando-a-la-flota.mp3"
a ataque "$1/fuerza-aerea-audio-de-combate.mp3"
