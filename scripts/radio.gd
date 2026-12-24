class_name Radio
extends Interactuable
## Se enciende y se apaga con E. Encendida, ilumina el dial y hace estática.
## El comunicado sale una sola vez: si se la apaga a la mitad, al encenderla empieza de nuevo.

signal subtitulo(texto: String, quien: String)
signal comunicado_empezado
signal comunicado_terminado

const TIEMPO_VALVULAS := 0.9

@export_file("*.json") var archivo := ""
@export var dial: MeshInstance3D
@export var perilla: Node3D

var encendida := false
var _lineas: Array = []
var _siguiente := 0
var _dado := false
var _sonando := false
var _volumen := 1.0
var _brillo := 0.0
var _material: StandardMaterial3D

@onready var _luz: OmniLight3D = $Luz
@onready var _audio: AudioStreamPlayer3D = $Audio
@onready var _perilla_audio: AudioStreamPlayer3D = $Perilla
@onready var _reloj: Timer = $Reloj


func _ready() -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(archivo))
	_lineas = datos["lineas"]
	_reloj.timeout.connect(_mostrar_siguiente)
	_material = (dial.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
	_material.emission_enabled = true
	_material.emission = Color(1.0, 0.62, 0.28)
	_material.emission_texture = _material.albedo_texture
	_material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	dial.material_override = _material
	_poner_brillo(0.0)


func texto() -> String:
	return "Apagar la radio" if encendida else "Encender la radio"


func usar() -> void:
	encendida = not encendida
	_perilla_audio.play()
	perilla.rotate_object_local(Vector3.UP, 0.9 if encendida else -0.9)
	if encendida:
		_audio.play()
		empezar_comunicado()
	else:
		_audio.stop()
		if _sonando:
			_sonando = false
			_reloj.stop()
			subtitulo.emit("", "")


## Ya estaba prendida cuando empieza el capítulo.
func dejar_encendida() -> void:
	encendida = true
	perilla.rotate_object_local(Vector3.UP, 0.9)
	_audio.play()
	_brillo = 1.0
	_poner_brillo(1.0)


## Baja el volumen mientras se habla.
func bajar(si: bool) -> void:
	create_tween().tween_method(_poner_volumen, _volumen, 0.35 if si else 1.0, 0.8)


func empezar_comunicado() -> void:
	if _dado or _sonando or not encendida:
		return
	_sonando = true
	_siguiente = 0
	comunicado_empezado.emit()
	_mostrar_siguiente()


## Al terminar queda encendida, con la estática y sin subtítulos.
func _mostrar_siguiente() -> void:
	if _siguiente >= _lineas.size():
		_sonando = false
		_dado = true
		subtitulo.emit("", "")
		comunicado_terminado.emit()
		return
	var linea: Dictionary = _lineas[_siguiente]
	_siguiente += 1
	subtitulo.emit(linea["texto"], linea.get("personaje", ""))
	_reloj.start(linea["segundos"])


## El dial y el sonido suben de a poco, como en una radio a válvulas.
func _process(delta: float) -> void:
	var meta := 1.0 if encendida else 0.0
	if _brillo != meta:
		_brillo = move_toward(_brillo, meta, delta / (TIEMPO_VALVULAS if encendida else 0.15))
		_poner_brillo(_brillo)


func _poner_brillo(valor: float) -> void:
	_luz.light_energy = 0.16 * valor
	_material.emission_energy_multiplier = 2.6 * valor
	_audio.volume_linear = 0.5 * valor * _volumen


func _poner_volumen(valor: float) -> void:
	_volumen = valor
	_audio.volume_linear = 0.5 * _brillo * _volumen
