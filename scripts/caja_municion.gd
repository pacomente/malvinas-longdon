class_name CajaMunicion
extends Interactuable
## Una caja con cargadores y granadas. No se acaba.

signal usada

@export var martin: Combatiente


func texto() -> String:
	return "Agarrar munición"


func usar() -> void:
	martin.reabastecer()
	usada.emit()
