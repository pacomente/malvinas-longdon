extends Node
## Preferencias persistentes del jugador.
## La carga no debe disparar escrituras: se guardan solo cambios explícitos.

const ARCHIVO := "user://opciones.cfg"

var _balanceo := true
var balanceo: bool:
	get:
		return _balanceo
	set(valor):
		if _balanceo == valor:
			return
		_balanceo = valor
		_guardar()


func _ready() -> void:
	var datos := ConfigFile.new()
	if datos.load(ARCHIVO) == OK:
		# Asignación interna: evita guardar mientras se están leyendo preferencias.
		_balanceo = bool(datos.get_value("camara", "balanceo", true))


func _guardar() -> void:
	# Cargar primero conserva otras secciones que puedan agregarse en el futuro.
	var datos := ConfigFile.new()
	if FileAccess.file_exists(ARCHIVO):
		var error := datos.load(ARCHIVO)
		if error != OK:
			push_warning("No se pudieron leer las preferencias anteriores (código %d)." % error)
	datos.set_value("camara", "balanceo", _balanceo)
	var error_guardado := datos.save(ARCHIVO)
	if error_guardado != OK:
		push_warning("No se pudieron guardar las preferencias (código %d)." % error_guardado)
