class_name Ventana
extends Interactuable
## Ventana por la que se puede mirar cuando la historia lo pide.

signal mirada

@export var cartel := "Mirar por la ventana"

var habilitada := false


func texto() -> String:
	return cartel if habilitada else ""


func usar() -> void:
	if habilitada:
		habilitada = false
		mirada.emit()
