class_name Pedregal
extends Node3D
## Pone las rocas escaneadas donde dice monte_rocas.json (lo escribe herramientas/generar_monte.py). Los choques vienen en monte.glb.

const MODELOS := "res://assets/escaneados/rocas.glb"
const MOJADA: Shader = preload("res://shaders/roca_mojada.gdshader")
const GRANO: Texture2D = preload("res://assets/texturas/rock_boulder_dry_diff.jpg")
const GRANO_RELIEVE: Texture2D = preload("res://assets/texturas/rock_boulder_dry_nor.jpg")
## Metros de cada parche: los que no se ven no se dibujan, y los lejanos se dibujan con menos caras.
const PARCHE := 18.0

@export_file("*.json") var lugares: String
## Cuánta agua tienen encima: 0 secas, 1 chorreando.
@export_range(0.0, 1.0) var mojadas := 0.7
@export var tinte := Color.WHITE

var _vestidas := {}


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
	nodo.material_override = _mojar(malla.surface_get_material(0))
	add_child(nodo)


## El mismo escaneo, con agua y con grano de cerca.
func _mojar(seca: BaseMaterial3D) -> ShaderMaterial:
	if seca not in _vestidas:
		var m := ShaderMaterial.new()
		m.shader = MOJADA
		m.set_shader_parameter("color", seca.albedo_texture)
		m.set_shader_parameter("relieve", seca.normal_texture)
		m.set_shader_parameter("aspereza", seca.roughness_texture)
		m.set_shader_parameter("grano", GRANO)
		m.set_shader_parameter("grano_relieve", GRANO_RELIEVE)
		m.set_shader_parameter("mojada", mojadas)
		m.set_shader_parameter("tinte", tinte)
		_vestidas[seca] = m
	return _vestidas[seca]
