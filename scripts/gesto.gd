class_name Gesto
extends Interactuable
## Algo que se hace apretando E y se puede repetir: agitar una bandera, tirar papelitos, abrazar a un vecino.

signal hecho

@export var cartel := ""

var habilitado := false


func texto() -> String:
	return cartel if habilitado else ""


func usar() -> void:
	if habilitado:
		hecho.emit()
