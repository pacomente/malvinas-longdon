class_name CajaCintas
extends Interactuable
## Un cajón con cintas para la MAG. Martín se lleva las que puede cargar.

signal sacada

const LLEVA := 4

var martin: Combatiente


func _init() -> void:
	collision_layer = 1 | 2
	collision_mask = 0
	add_to_group("madera")
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.7, 0.5, 0.6)
	forma.shape = caja
	forma.position.y = 0.25
	add_child(forma)


func _ready() -> void:
	var madera := StandardMaterial3D.new()
	madera.albedo_texture = preload("res://assets/modelos/comunes/weathered_planks_diff_5d7c9e70.jpg")
	madera.roughness = 0.9
	madera.uv1_scale = Vector3(0.6, 0.6, 1)
	for tabla: Array in [[Vector3(0, 0.03, 0), Vector3(0.78, 0.03, 0.46)], [Vector3(0, 0.14, 0.23), Vector3(0.78, 0.22, 0.025)], [Vector3(0, 0.14, -0.23), Vector3(0.78, 0.22, 0.025)], [Vector3(0.39, 0.14, 0), Vector3(0.025, 0.22, 0.46)], [Vector3(-0.39, 0.14, 0), Vector3(0.025, 0.22, 0.46)]]:
		var pieza := MeshInstance3D.new()
		var forma := BoxMesh.new()
		forma.size = tabla[1]
		forma.material = madera
		pieza.mesh = forma
		pieza.position = tabla[0]
		add_child(pieza)
	# Tres latas: dos en el suelo y una encima
	for d: Array in [[Vector3(-0.17, 0.05, -0.08), 0.1], [Vector3(-0.17, 0.05, 0.08), 0.0], [Vector3(0.17, 0.05, 0.02), 1.5]]:
		var todo := Ametralladora.MODELO.instantiate()
		var lata := todo.find_child("MallaLata") as Node3D
		todo.remove_child(lata)
		lata.owner = null
		add_child(lata)
		lata.position = d[0]
		lata.rotation.y = d[1]
		todo.free()


func texto() -> String:
	return "" if martin.has_meta("cintas") else "Agarrar las cintas de la MAG"


func usar() -> void:
	if martin.has_meta("cintas") or martin.lleva:
		return
	martin.set_meta("cintas", LLEVA)
	martin.reabastecer()
	sacada.emit()
