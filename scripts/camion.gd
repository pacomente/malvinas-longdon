class_name Camion
extends Node3D
## Camión militar que cruza la calle: giran las ruedas y la caja se mueve con el empedrado.

signal termino_de_pasar

const VELOCIDAD := 6.5
const DESDE := -24.0
const HASTA := 26.0
const RADIO_RUEDA := 0.52

var _ruedas: Array[Node]
var _tiempo := 0.0

@onready var _modelo: Node3D = $Modelo
@onready var _motor: AudioStreamPlayer3D = $Motor


func _ready() -> void:
	_ruedas = _modelo.find_children("Rueda*", "Node3D", false)
	hide()
	set_process(false)


func pasar() -> void:
	position.x = DESDE
	show()
	_motor.play()
	set_process(true)


func _process(delta: float) -> void:
	position.x += VELOCIDAD * delta
	for rueda: Node3D in _ruedas:
		rueda.rotate_z(-VELOCIDAD * delta / RADIO_RUEDA)
	_tiempo += delta
	_modelo.position.y = 0.008 * sin(_tiempo * 11.0) + 0.005 * sin(_tiempo * 17.3)
	_modelo.rotation.x = 0.006 * sin(_tiempo * 6.1)
	if position.x > HASTA:
		hide()
		_motor.stop()
		set_process(false)
		termino_de_pasar.emit()
