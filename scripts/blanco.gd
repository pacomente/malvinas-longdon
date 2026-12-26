class_name Blanco
extends StaticBody3D
## Un blanco del campo de tiro. La chapa cae cuando le pegan y se levanta sola; el de papel junta los agujeros.

signal acertado(blanco: Blanco)

const SEGUNDOS_CAIDO := 3.0

@export var de_chapa := true
@export var metros := 25
var impactos := 0
var caido := false

@onready var _forma: CollisionShape3D = $Forma


func recibir(_punto: Vector3) -> void:
	impactos += 1
	acertado.emit(self)
	if de_chapa and not caido:
		_caer()


func _caer() -> void:
	caido = true
	_forma.set_deferred("disabled", true)
	var t := create_tween()
	t.tween_property(self, "rotation:x", -1.48, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "rotation:x", -1.40, 0.08)
	t.tween_property(self, "rotation:x", -1.48, 0.08)
	t.tween_interval(SEGUNDOS_CAIDO)
	t.tween_property(self, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	await t.finished
	_forma.disabled = false
	caido = false
