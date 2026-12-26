#!/usr/bin/env python3
"""Cuatro bocanadas de humo de bordes deshilachados, en una hoja de 2 x 2, para el humo que queda después de una explosión.

Uso: python3 herramientas/generar_bocanadas.py
"""
import numpy as np
from PIL import Image

LADO = 256
azar = np.random.default_rng(7)


def ruido(escala, vueltas):
    """Ruido suave de varias escalas, entre -1 y 1."""
    total = np.zeros((LADO, LADO), np.float32)
    peso = 1.0
    for v in range(vueltas):
        n = escala * 2 ** v
        chico = Image.fromarray(azar.random((n, n), np.float32))
        total += peso * (np.asarray(chico.resize((LADO, LADO), Image.BICUBIC)) - 0.5)
        peso *= 0.55
    return total / np.abs(total).max()


def bocanada():
    y, x = np.mgrid[0:LADO, 0:LADO].astype(np.float32) / (LADO - 1) * 2 - 1
    # El borde se tuerce con el ruido, y adentro hay partes más ralas
    r = np.hypot(x + 0.28 * ruido(4, 4), y + 0.28 * ruido(4, 4))
    denso = np.clip(1.0 - r / 0.82, 0, 1) ** 1.1 * (1.0 + 0.75 * ruido(5, 5))
    alfa = 1.0 - np.exp(-2.2 * np.clip(denso, 0, None))
    alfa *= np.clip((1.0 - np.maximum(abs(x), abs(y))) * 6, 0, 1)
    # La luz viene de arriba
    claro = np.clip(0.62 - 0.25 * y + 0.65 * ruido(5, 5), 0.12, 1.0)
    return np.dstack([claro, claro, claro, alfa])


hoja = np.vstack([np.hstack([bocanada(), bocanada()]), np.hstack([bocanada(), bocanada()])])
Image.fromarray((hoja * 255).astype(np.uint8)).save("assets/texturas/bocanadas.png")
