class_name Ventana
extends Interactuable
## Ventana por la que se puede mirar cuando la historia lo pide.

signal mirada

var habilitada := false


func texto() -> String:
	return "Mirar por la ventana" if habilitada else ""


func usar() -> void:
	if habilitada:
		habilitada = false
		mirada.emit()
