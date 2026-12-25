class_name Temblor
extends Node3D
## Sacude la cámara que tiene adentro cuando algo explota cerca. Con el balanceo apagado en las opciones, casi no se nota.

const GIRO := 0.045
const CORRE := 0.05
const SEGUNDOS := 1.3

var _fuerza := 0.0
var _tiempo := 0.0


func _ready() -> void:
	Sonidos.temblo.connect(func(fuerza: float) -> void: _fuerza = maxf(_fuerza, fuerza * (1.0 if Opciones.balanceo else 0.2)))


func temblando() -> bool:
	return _fuerza > 0.0


func _process(delta: float) -> void:
	if _fuerza <= 0.0:
		return
	_fuerza = maxf(0.0, _fuerza - delta / SEGUNDOS)
	_tiempo += delta
	var va := _fuerza * _fuerza
	# Tres vaivenes que no coinciden: nunca repite el mismo dibujo
	rotation = Vector3(sin(_tiempo * 71.0), sin(_tiempo * 53.0 + 1.0), sin(_tiempo * 61.0 + 2.0)) * GIRO * va
	position = Vector3(sin(_tiempo * 47.0 + 3.0), sin(_tiempo * 67.0), 0) * CORRE * va
