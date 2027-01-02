extends Node
## El registro del juego, corto: qué placa hay, por dónde va la partida y los primeros errores distintos.
## Reemplaza al de Godot (godot.log), que con una placa AMD y Direct3D anotó el mismo error en cada cuadro hasta llenar 24 GB.

const ARCHIVO := "user://registro.txt"
const ANTERIOR := "user://registro_anterior.txt"
const ERRORES := 40
const RENGLONES := 6000
## Un registro viejo de Godot más grande que esto no le sirve a nadie.
const DEMASIADO := 20 * 1024 * 1024

var _hoja: FileAccess
var _van := 0
var _oido := Oido.new()
var _candado := Mutex.new()


## Recibe los errores de Godot, que pueden venir de cualquier hilo.
class Oido extends Logger:
	var vistos := {}
	var cuantos := 0
	var _llave := Mutex.new()

	func _log_error(funcion: String, archivo: String, renglon: int, codigo: String, razon: String, _editor: bool, _tipo: int, _pila: Array[ScriptBacktrace]) -> void:
		_llave.lock()
		cuantos += 1
		var donde := "%s:%d" % [archivo, renglon]
		if vistos.size() < ERRORES and not vistos.has(donde):
			vistos[donde] = false
			Registro.anotar.call_deferred("ERROR %s (%s) %s %s" % [donde, funcion, codigo, razon])
		_llave.unlock()


func _enter_tree() -> void:
	if FileAccess.file_exists(ARCHIVO):
		DirAccess.rename_absolute(ARCHIVO, ANTERIOR)
	_hoja = FileAccess.open(ARCHIVO, FileAccess.WRITE)
	OS.add_logger(_oido)
	anotar("Malvinas %s, %s, %s %s" % [ProjectSettings.get_setting("application/config/version"), OS.get_name(), OS.get_processor_name(), DisplayServer.screen_get_size()])
	anotar("Placa: %s, tipo %d, %s %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_type(),
		RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version(), " ".join(OS.get_video_adapter_driver_info())])
	_limpiar()


func _exit_tree() -> void:
	OS.remove_logger(_oido)
	anotar("Salió bien. Errores: %d" % _oido.cuantos)


func _process(_delta: float) -> void:
	# Una catarata de errores gasta más que el juego: con los primeros alcanza
	if _oido.cuantos > 400 and Engine.print_error_messages:
		Engine.print_error_messages = false
		anotar("Demasiados errores: no se anotan más")


func anotar(que: String) -> void:
	_candado.lock()
	if _hoja and _van < RENGLONES:
		_van += 1
		_hoja.store_line("%.0f s  %s" % [Time.get_ticks_msec() / 1000.0, que])
		_hoja.flush()
	_candado.unlock()


## Borra los registros gigantes que dejó la 0.42.2. Solo los del juego, y solo esos.
func _limpiar() -> void:
	for nombre in DirAccess.get_files_at("user://logs"):
		if nombre.begins_with("godot") and nombre.ends_with(".log"):
			var f := FileAccess.open("user://logs/" + nombre, FileAccess.READ)
			var mide := f.get_length() if f else 0
			f = null
			if mide > DEMASIADO:
				var bien := DirAccess.remove_absolute("user://logs/" + nombre) == OK
				anotar("Registro viejo de %d MB: %s" % [mide / 1048576, "borrado" if bien else "no se pudo borrar"])
