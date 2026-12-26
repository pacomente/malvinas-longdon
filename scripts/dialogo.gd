class_name Dialogo
extends Node
## Lleva una charla: muestra cada línea con su nombre, reproduce su grabación si existe y espera la respuesta cuando hay opciones.

signal linea(personaje: String, texto: String)
signal opciones(textos: Array[String], elegida: int)
signal elegida(cual: int)
signal terminado

## Silencio después de cada grabación, en segundos.
const PAUSA := 0.35

@export_file("*.csv") var archivo := ""
## En falso, E no la adelanta: por ejemplo, el relato de la tele, que suena mientras se juega.
@export var saltable := true

## Dónde está cada personaje, para que su voz salga de ahí. El que no figura se escucha de frente (Martín).
var lugares: Dictionary[String, Node3D] = {}
var tabla: TablaDialogos
var _voz := AudioStreamPlayer3D.new()
var _opciones: Array = []
var _elegida := 0
var _sigue := ""
var _activo := false

## Quién está hablando, si es de los que mueven la boca, y cuánto la abre en cada momento de su grabación.
var _habla: Caminante
var _boca: Array = []
var _dicho := 0.0

@onready var _reloj: Timer = $Reloj


func _ready() -> void:
	tabla = _abrir_tabla()
	_reloj.timeout.connect(_avanzar)
	_voz.unit_size = 3.0
	add_child(_voz)


## En el juego exportado manda la tabla que está al lado del .exe, para cambiar textos sin exportar de nuevo.
## Si esa tabla tiene un error, avisa cuál es y usa la original.
func _abrir_tabla() -> TablaDialogos:
	var suelta := OS.get_executable_path().get_base_dir().path_join("datos").path_join(archivo.get_file())
	if OS.has_feature("template") and FileAccess.file_exists(suelta):
		var editada := TablaDialogos.new(suelta)
		if editada.errores.is_empty():
			return editada
		OS.alert("Hay un error en datos/%s:\n%s\n\nPor ahora se usan los textos originales." % [archivo.get_file(), "\n".join(editada.errores)], "Malvinas")
	return TablaDialogos.new(archivo)


func _process(delta: float) -> void:
	if _habla == null:
		return
	_dicho += delta
	var i := int(_dicho * Pista.CUADROS_BOCA)
	if not is_instance_valid(_habla) or _reloj.is_stopped():
		_habla = null
	elif not _boca.is_empty():
		_habla.hablar(_boca[i] if i < _boca.size() else 0.0)
	else:
		# Sin grabación, abre y cierra a un ritmo de sílabas y se calla apenas antes que el subtítulo
		_habla.hablar(absf(sin(_dicho * 10.0)) * absf(sin(_dicho * 3.3)) * 0.6 if _reloj.time_left > 0.6 else 0.0)


func activo() -> bool:
	return _activo


func empezar(id: String) -> void:
	_activo = true
	_ir_a(id)


## La interrumpe sin avisar que terminó.
func cortar() -> void:
	_activo = false
	_reloj.stop()
	_voz.stop()
	_callar()
	linea.emit("", "")


func _ir_a(id: String) -> void:
	var filas := tabla.filas(id)
	if filas.is_empty():
		_activo = false
		linea.emit("", "")
		terminado.emit()
	elif filas.size() == 1:
		_decir(filas[0])
	else:
		_opciones = filas.slice(0, TablaDialogos.MAXIMO_OPCIONES)
		_elegida = 0
		_avisar_opciones()


func _decir(fila: Dictionary) -> void:
	_sigue = fila["sigue"]
	if fila["segundos"] <= 0.0:
		_avanzar()
		return
	linea.emit(fila["personaje"], fila["texto"])
	_callar()
	var grabacion := Voces.buscar(fila.get("voz", ""))
	_habla = lugares.get(fila["personaje"]) as Caminante
	_boca = Pista.boca_de(fila.get("voz", "")) if grabacion else []
	_dicho = 0.0
	if grabacion:
		var lugar: Node3D = lugares.get(fila["personaje"], get_viewport().get_camera_3d())
		_voz.global_position = lugar.global_position
		_voz.stream = grabacion
		_voz.play()
	# Con grabación manda su duración; sin grabación, la de la tabla.
	_reloj.start(grabacion.get_length() + PAUSA if grabacion else fila["segundos"])


func _callar() -> void:
	if is_instance_valid(_habla):
		_habla.hablar(0.0)
	_habla = null


func _avanzar() -> void:
	_reloj.stop()
	_voz.stop()
	_callar()
	_ir_a(_sigue)


func elegir(cual: int) -> void:
	if cual < 0 or cual >= _opciones.size():
		return
	var fila: Dictionary = _opciones[cual]
	_opciones = []
	opciones.emit([] as Array[String], 0)
	elegida.emit(cual)
	_decir(fila)


func _avisar_opciones() -> void:
	var textos: Array[String] = []
	for fila: Dictionary in _opciones:
		textos.append(fila["texto"])
	opciones.emit(textos, _elegida)


## Con opciones: 1, 2 y 3, o arriba y abajo con E. Sin opciones: E adelanta la línea.
func _unhandled_input(evento: InputEvent) -> void:
	if not _activo or not saltable or evento.is_echo():
		return
	if _opciones.is_empty():
		if evento.is_action_pressed("interactuar"):
			get_viewport().set_input_as_handled()
			_avanzar()
		return
	var paso := int(evento.is_action_pressed("atras")) - int(evento.is_action_pressed("adelante"))
	if paso != 0:
		_elegida = posmod(_elegida + paso, _opciones.size())
		_avisar_opciones()
	elif evento.is_action_pressed("interactuar"):
		elegir(_elegida)
	else:
		for i in TablaDialogos.MAXIMO_OPCIONES:
			if evento.is_action_pressed("opcion_%d" % (i + 1)):
				elegir(i)
				break
			if i == TablaDialogos.MAXIMO_OPCIONES - 1:
				return
	get_viewport().set_input_as_handled()
