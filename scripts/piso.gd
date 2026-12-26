class_name Piso
extends StaticBody3D
## Zona de piso con su propio sonido de pasos. No choca: el jugador solo la consulta al pisar.
## Para un piso nuevo alcanza con agregar un nodo Piso con su forma y su sonido.

@export var pasos: AudioStream
