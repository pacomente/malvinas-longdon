class_name Radio
extends Interactuable
## Se enciende y se apaga con E. Encendida, ilumina el dial y muestra sus subtítulos en orden.

signal subtitulo(texto: String)

const TIEMPO_VALVULAS := 0.9

@export_file("*.json") var archivo := ""
@export var dial: MeshInstance3D
@export var perilla: Node3D

var encendida := false
var _lineas: Array = []
var _siguiente := 0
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
		_siguiente = 0
		_mostrar_siguiente()
	else:
		_reloj.stop()
		_audio.stop()
		subtitulo.emit("")


## Al terminar los textos la radio queda encendida, con la estática y sin subtítulos.
func _mostrar_siguiente() -> void:
	if _siguiente >= _lineas.size():
		subtitulo.emit("")
		return
	var linea: Dictionary = _lineas[_siguiente]
	_siguiente += 1
	subtitulo.emit(linea["texto"])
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
	_audio.volume_linear = 0.5 * valor
