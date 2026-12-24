class_name Puerta
extends Interactuable
## Puerta por la que se puede entrar cuando la historia lo permite.

signal usada

@export var cartel := "Entrar a casa"

var habilitada := false


func texto() -> String:
	return cartel if habilitada else ""


func usar() -> void:
	if habilitada:
		habilitada = false
		usada.emit()
