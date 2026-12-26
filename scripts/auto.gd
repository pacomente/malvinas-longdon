class_name Auto
extends Node3D
## El auto de los tres hombres: motor en marcha, luces, y se va calle abajo.

signal se_fue

const ACELERACION := 2.4
const MAXIMA := 15.0
const RADIO_RUEDA := 0.335
const HASTA := 60.0

var _rapidez := 0.0
var _ruedas: Array[Node]

@onready var _motor: AudioStreamPlayer3D = $Motor


func _ready() -> void:
	_ruedas = $Modelo.find_children("Rueda*", "Node3D", false)
	set_process(false)


func irse() -> void:
	set_process(true)
	create_tween().tween_property(_motor, "pitch_scale", 1.7, 2.2)
	create_tween().tween_property(_motor, "volume_db", _motor.volume_db + 5.0, 0.6)


func _process(delta: float) -> void:
	_rapidez = minf(_rapidez + ACELERACION * delta, MAXIMA)
	global_position += global_basis.x * _rapidez * delta
	for rueda: Node3D in _ruedas:
		rueda.rotate_z(-_rapidez * delta / RADIO_RUEDA)
	if global_position.x > HASTA:
		set_process(false)
		hide()
		_motor.stop()
		se_fue.emit()
