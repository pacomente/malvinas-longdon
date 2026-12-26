class_name Pedregal
extends Node3D
## Pone las rocas escaneadas donde dice monte_rocas.json (lo escribe herramientas/generar_monte.py). Los choques vienen en monte.glb.

const MODELOS := "res://assets/escaneados/rocas.glb"
## Metros de cada parche: los que no se ven no se dibujan, y los lejanos se dibujan con menos caras.
const PARCHE := 18.0

@export_file("*.json") var lugares: String
@export var material: Material


func _ready() -> void:
	var datos: Dictionary = leer(lugares)
	var modelos := (load(MODELOS) as PackedScene).instantiate()
	for nombre: String in datos.rocas:
		var malla := (modelos.find_child(nombre) as MeshInstance3D).mesh
		var parches := {}
		for n: Array in datos.rocas[nombre]:
			var t := Transform3D(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), Vector3(n[6], n[7], n[8]), Vector3(n[9], n[10], n[11]))
			var parche := Vector2i((t.origin / PARCHE).floor().x, (t.origin / PARCHE).floor().z)
			(parches.get_or_add(parche, []) as Array).append(t)
		for parche: Vector2i in parches:
			_poner(malla, parches[parche])
	modelos.free()


static func leer(archivo: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(archivo))


func _poner(malla: Mesh, donde: Array) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = malla
	m.instance_count = donde.size()
	for i in donde.size():
		m.set_instance_transform(i, donde[i])
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = m
	if material:
		nodo.material_override = material
	add_child(nodo)
