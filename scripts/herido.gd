class_name Herido
extends Interactuable
## Un compañero que no puede caminar solo: con E, Martín lo levanta.

signal levantado

var quien := ""


func _init() -> void:
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.0, 0.9, 1.9)
	forma.shape = caja
	forma.position.y = 0.45
	add_child(forma)


func texto() -> String:
	return "Levantar a " + quien


func usar() -> void:
	levantado.emit()
