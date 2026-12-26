extends Node
## Preferencias del jugador. Se guardan en su computadora y valen para la próxima vez.

const ARCHIVO := "user://opciones.cfg"

var balanceo := true:
	set(valor):
		balanceo = valor
		_guardar()


func _ready() -> void:
	var datos := ConfigFile.new()
	if datos.load(ARCHIVO) == OK:
		balanceo = bool(datos.get_value("camara", "balanceo", true))


func _guardar() -> void:
	var datos := ConfigFile.new()
	datos.set_value("camara", "balanceo", balanceo)
	datos.save(ARCHIVO)
