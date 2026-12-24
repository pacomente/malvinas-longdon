class_name Camion
extends Node3D
## Camión militar provisorio: un cubo con dos faros que cruza la calle.

signal termino_de_pasar

const VELOCIDAD := 6.5
const DESDE := -24.0
const HASTA := 26.0

@onready var _motor: AudioStreamPlayer3D = $Motor


func _ready() -> void:
	hide()
	set_process(false)


func pasar() -> void:
	position.x = DESDE
	show()
	_motor.play()
	set_process(true)


func _process(delta: float) -> void:
	position.x += VELOCIDAD * delta
	if position.x > HASTA:
		hide()
		_motor.stop()
		set_process(false)
		termino_de_pasar.emit()
