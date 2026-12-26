extends Node
## Lo que Martín lleva encima. Sigue estando al pasar de un capítulo a otro.

signal agregada(cosa: Cosa)

var cosas: Array[Cosa] = []


func agregar(cosa: Cosa) -> void:
	if not tiene(cosa.id):
		cosas.append(cosa)
		agregada.emit(cosa)


func tiene(id: String) -> bool:
	return cosas.any(func(c: Cosa) -> bool: return c.id == id)


func vaciar() -> void:
	cosas.clear()
