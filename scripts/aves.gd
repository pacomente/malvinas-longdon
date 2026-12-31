class_name Aves
extends Node3D
## Bandadas de gaviotas y chaparrones a lo lejos, para el vuelo a ras del agua. Corren con el mundo de Vuelo.

const BANDADAS := 5
const POR_BANDADA := 16

var vuelo: Vuelo
## Cuántos chaparrones se ven alrededor.
var chaparrones := 0

var _bandadas: Array[MultiMeshInstance3D] = []
var _donde: Array[Vector3] = []
var _van: Array[Vector3] = []
var _colgados: Array[MeshInstance3D] = []
var _azar := RandomNumberGenerator.new()


func _init(de: Vuelo, cuantos_chaparrones := 0) -> void:
	vuelo = de
	chaparrones = cuantos_chaparrones


func _ready() -> void:
	_azar.seed = 404
	var pluma := ShaderMaterial.new()
	pluma.shader = load("res://shaders/ave.gdshader")
	var malla := _ave()
	malla.surface_set_material(0, pluma)
	for i in BANDADAS:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = malla
		m.instance_count = POR_BANDADA
		for k in POR_BANDADA:
			m.set_instance_transform(k, Transform3D(Basis(Vector3.UP, _azar.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * _azar.randf_range(0.8, 1.2)), Vector3(_azar.randfn(0, 9), _azar.randfn(0, 2.5), _azar.randfn(0, 9))))
			m.set_instance_custom_data(k, Color(_azar.randf(), 0, 0))
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = m
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.extra_cull_margin = 10.0
		add_child(nodo)
		_bandadas.append(nodo)
		_donde.append(Vector3.ZERO)
		_van.append(Vector3.ZERO)
		_soltar(i, _azar.randf_range(300.0, 2200.0))
	for i in chaparrones:
		_chaparron(i)


## Vuelve a salir adelante, a un costado del camino.
func _soltar(i: int, lejos: float) -> void:
	var a := vuelo.adelante()
	var lado := a.cross(Vector3.UP)
	var p := vuelo.lugar() + a * lejos + lado * _azar.randf_range(18.0, 110.0) * (1.0 if _azar.randf() < 0.5 else -1.0)
	p.y = vuelo.tierra(p) + _azar.randf_range(4.0, 26.0)
	_donde[i] = p
	var rumbo := _azar.randf() * TAU
	_van[i] = Vector3(sin(rumbo), 0, cos(rumbo)) * _azar.randf_range(9.0, 14.0)
	_bandadas[i].basis = Basis.looking_at(_van[i])


func _process(delta: float) -> void:
	var yo := vuelo.lugar()
	for i in _bandadas.size():
		_donde[i] += _van[i] * delta
		var va := _donde[i] - yo
		if va.dot(vuelo.adelante()) < -60.0 or va.length() > 3200.0:
			_soltar(i, _azar.randf_range(900.0, 2400.0))
			va = _donde[i] - yo
		_bandadas[i].position = va
		_bandadas[i].visible = vuelo.altura < 400.0
	for n in _colgados:
		n.position = (n.get_meta("va") as Vector3) + Vector3(0, -vuelo.altura, 0)


## Un pájaro de cuatro triángulos por ala, con la envergadura de un metro treinta.
static func _ave() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_normal(Vector3.UP)
	for lado: float in [-1.0, 1.0]:
		for v: Vector3 in [Vector3(0, 0, -0.16), Vector3(0.62, 0, -0.10), Vector3(0, 0, 0.16), Vector3(0.62, 0, -0.10), Vector3(0.62, 0, 0.09), Vector3(0, 0, 0.16), Vector3(0.62, 0, -0.10), Vector3(1.15, 0, 0.12), Vector3(0.62, 0, 0.09)]:
			s.add_vertex(Vector3(v.x * lado, v.y, v.z))
	for v: Vector3 in [Vector3(0, 0.05, -0.45), Vector3(0.09, 0, 0), Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), Vector3(0.10, 0, 0.42), Vector3(-0.10, 0, 0.42), Vector3(0.09, 0, 0), Vector3(-0.10, 0, 0.42), Vector3(-0.09, 0, 0)]:
		s.add_vertex(v)
	return s.commit()


func _chaparron(i: int) -> void:
	var a: float = [0.55, -0.95, 1.5, -1.9, 2.7][i % 5]
	var lejos: float = [11000.0, 14000.0, 10000.0, 12000.0, 13000.0][i % 5]
	var q := QuadMesh.new()
	q.size = Vector2(_azar.randf_range(3800.0, 6200.0), 1000.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/chaparron.gdshader")
	m.set_shader_parameter("ruido", Vuelo._textura(0.02, 4, false))
	m.render_priority = 2
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.rotation.y = -a
	n.set_meta("va", Vector3(sin(a) * lejos, 500.0, -cos(a) * lejos))
	n.name = "Chaparron%d" % i
	add_child(n)
	# Tan lejos que acompañan al avión
	_colgados.append(n)
