#!/bin/bash
# Exporta el juego para Windows y lo deja listo para compartir en exportado/Malvinas-<versión>-Windows.zip
set -e
cd "$(dirname "$0")/.."
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
rm -rf exportado/Malvinas
mkdir -p exportado/Malvinas/datos
godot --headless --path . --export-release Windows exportado/Malvinas/Malvinas.exe
cp docs/CREDITOS.md exportado/Malvinas/CREDITOS.txt
cp datos/dialogos.csv datos/dialogos_2.csv datos/dialogos_3.csv datos/dialogos_4.csv datos/dialogos_longdon.csv datos/dialogos_contraataque.csv datos/dialogos_final.csv datos/dialogos_quedan.csv datos/dialogos_distancia.csv datos/sonidos.csv exportado/Malvinas/datos/
sed '/^## radio_comunicado/,$d' datos/LEEME.md > exportado/Malvinas/datos/LEEME.txt
cd exportado
rm -f "Malvinas-$version-Windows.zip"
zip -qr -6 "Malvinas-$version-Windows.zip" Malvinas
unzip -tq "Malvinas-$version-Windows.zip"
