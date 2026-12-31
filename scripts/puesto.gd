class_name PuestoAntiaereo
extends Node3D
## Desde donde les tiran en el valle: un cañón doble que gira y apunta al avión, bolsas de arena, cajones, una carpa con red y la polvareda de los tiros.
## Va colgado de Antiaerea y corre con el mundo.

var vuelo: Vuelo
var donde := Vector3.ZERO

var _base := Node3D.new()
var _cuna := Node3D.new()
var _polvo: GPUParticles3D
var _patea := 0.0


func _init(de: Vuelo, lugar: Vector3) -> void:
	vuelo = de
	donde = lugar


func _ready() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = int(donde.z)
	var bolsa := CapsuleMesh.new()
	bolsa.radius = 0.19
	bolsa.height = 0.78
	bolsa.radial_segments = 10
	bolsa.rings = 3
	bolsa.material = _mate(Color(0.42, 0.36, 0.24))
	var bolsas := MultiMesh.new()
	bolsas.transform_format = MultiMesh.TRANSFORM_3D
	bolsas.mesh = bolsa
	bolsas.instance_count = 5 * 26
	for f in 5:
		for i in 26:
			var a := TAU * (i + 0.5 * (f % 2)) / 26.0
			var b := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5 + azar.randf_range(-0.08, 0.08))
			bolsas.set_instance_transform(f * 26 + i, Transform3D(b.scaled_local(Vector3(1.0, 1.0, 0.78)), Vector3(cos(a) * 3.1, 0.12 + f * 0.27, sin(a) * 3.1)))
	var pared := MultiMeshInstance3D.new()
	pared.multimesh = bolsas
	add_child(pared)
	var verde := _mate(Color(0.085, 0.10, 0.055), 0.55)
	var acero := _mate(Color(0.05, 0.05, 0.05), 0.35, 0.7)
	add_child(_base)
	_pieza(_base, _tubo(0.55, 0.9, 0.35), verde, Vector3(0, 0.45, 0))
	_pieza(_base, _caja(Vector3(1.5, 0.22, 1.7)), verde, Vector3(0, 0.95, 0))
	_pieza(_base, _caja(Vector3(0.5, 0.7, 0.5)), verde, Vector3(0.95, 1.2, 0.5))
	_pieza(_base, _caja(Vector3(0.5, 0.7, 0.5)), verde, Vector3(-0.95, 1.2, 0.5))
	_base.add_child(_cuna)
	_cuna.position.y = 1.55
	_pieza(_cuna, _caja(Vector3(0.9, 0.42, 1.5)), verde, Vector3(0, 0, 0.2))
	for x: float in [-0.26, 0.26]:
		_pieza(_cuna, _tubo(0.05, 2.9, 0.04), acero, Vector3(x, 0.02, -1.9), Vector3(PI * 0.5, 0, 0))
		_pieza(_cuna, _tubo(0.075, 0.35), acero, Vector3(x, 0.02, -3.25), Vector3(PI * 0.5, 0, 0))
	# Los que lo sirven, agachados detrás de las bolsas
	var tela := _mate(Color(0.15, 0.16, 0.09))
	var piel := _mate(Color(0.42, 0.28, 0.20))
	for p: Vector3 in [Vector3(-1.7, 0, 1.5), Vector3(1.6, 0, 1.6), Vector3(0.4, 0, 2.3)]:
		var h := Node3D.new()
		add_child(h)
		h.position = p
		h.rotation.y = atan2(p.x, p.z)
		_pieza(h, _capsula(0.24, 0.95), tela, Vector3(0, 0.95, 0), Vector3(-0.35, 0, 0))
		_pieza(h, _capsula(0.13, 0.9), tela, Vector3(-0.14, 0.42, 0), Vector3(0.3, 0, 0))
		_pieza(h, _capsula(0.13, 0.9), tela, Vector3(0.14, 0.42, -0.1), Vector3(-0.3, 0, 0))
		_pieza(h, _capsula(0.08, 0.7), tela, Vector3(0.30, 1.1, -0.25), Vector3(-1.1, 0, 0))
		_pieza(h, _capsula(0.11, 0.24), piel, Vector3(0, 1.52, -0.2))
		_pieza(h, _capsula(0.155, 0.32), _mate(Color(0.10, 0.11, 0.06)), Vector3(0, 1.62, -0.2))
	# Cajones de munición y vainas
	for i in 9:
		_pieza(self, _caja(Vector3(0.9, 0.35, 0.42)), _mate(Color(0.17, 0.17, 0.09).lerp(Color(0.30, 0.24, 0.14), azar.randf())), Vector3(4.4 + azar.randf_range(-0.5, 0.7), 0.17 + 0.35 * (i % 3), -1.0 + (i / 3) * 0.8), Vector3(0, azar.randf_range(-0.2, 0.2), 0))
	# La carpa, con la red encima
	var techo := PrismMesh.new()
	techo.size = Vector3(4.2, 2.1, 6.0)
	_pieza(self, techo, _mate(Color(0.15, 0.17, 0.09), 0.95), Vector3(-8.5, 1.0, 3.0), Vector3(0, 0.5, 0))
	_pieza(self, _caja(Vector3(2.0, 1.5, 4.0)), _mate(Color(0.12, 0.14, 0.08)), Vector3(9.0, 0.9, 5.0), Vector3(0, -0.4, 0))
	_pieza(self, _caja(Vector3(1.9, 0.9, 1.3)), _mate(Color(0.10, 0.12, 0.07)), Vector3(8.0, 0.75, 2.5), Vector3(0, -0.4, 0))
	juntar(_cuna)
	juntar(_base, [_cuna])
	juntar(self, [_base])


## Une las piezas quietas en una sola malla, con el color en los vértices: una cosa para dibujar en vez de cuarenta.
## Además, muchas piezas nuevas en un mismo cuadro pueden trabar los hilos de Godot que preparan los materiales.
static func juntar(n: Node3D, aparte: Array[Node3D] = []) -> void:
	var partes: Dictionary[Vector2, SurfaceTool] = {}
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if aparte.any(func(a: Node3D) -> bool: return a == m or a.is_ancestor_of(m)) or not m.mesh is PrimitiveMesh:
			continue
		var pinta := (m.mesh as PrimitiveMesh).material as StandardMaterial3D
		var clase := Vector2(pinta.roughness, pinta.metallic)
		if not partes.has(clase):
			partes[clase] = SurfaceTool.new()
			partes[clase].begin(Mesh.PRIMITIVE_TRIANGLES)
		var todo := m.mesh.surface_get_arrays(0)
		var colores := PackedColorArray()
		colores.resize((todo[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		colores.fill(pinta.albedo_color)
		todo[Mesh.ARRAY_COLOR] = colores
		var suelta := ArrayMesh.new()
		suelta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, todo)
		var t := m.transform
		var padre := m.get_parent() as Node3D
		while padre != n:
			t = padre.transform * t
			padre = padre.get_parent() as Node3D
		partes[clase].append_from(suelta, 0, t)
		m.free()
	var junta := ArrayMesh.new()
	for clase in partes:
		var pinta := _mate(Color.WHITE, clase.x, clase.y)
		pinta.vertex_color_use_as_albedo = true
		pinta.vertex_color_is_srgb = true
		partes[clase].set_material(pinta)
		partes[clase].commit(junta)
	var una := MeshInstance3D.new()
	una.mesh = junta
	n.add_child(una)


func armar_polvo(fuego: Antiaerea) -> void:
	_polvo = fuego._de_una(Mancha.HUMO, true, 14, 2.8, 5.0, Vector3.UP, 70.0, Vector2(2, 7), Vector3(3, 0.6, 1), Color(0.55, 0.47, 0.35, 0.6))
	_polvo.reparent(self, false)
	_polvo.position = Vector3(0, 1.4, 0)


func tiro() -> void:
	_patea = 1.0
	if _polvo and not _polvo.emitting:
		_polvo.restart()


static func _mate(c: Color, aspero := 0.9, metal := 0.0) -> StandardMaterial3D:
	return Cabina._mate(c, aspero, metal)


static func _caja(v: Vector3) -> BoxMesh:
	return Cabina._caja(v)


static func _tubo(r: float, alto: float, arriba := -1.0) -> CylinderMesh:
	return Cabina._tubo(r, alto, arriba)


static func _capsula(r: float, alto: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(alto, r * 2.0)
	c.radial_segments = 12
	c.rings = 4
	return c


func _pieza(en: Node3D, malla: PrimitiveMesh, m: Material, p: Vector3, gira := Vector3.ZERO) -> void:
	var n := MeshInstance3D.new()
	malla.material = m
	n.mesh = malla
	n.position = p
	n.rotation = gira
	en.add_child(n)


func _process(delta: float) -> void:
	position = donde - vuelo.lugar()
	visible = position.length() < 3500.0
	if not visible:
		return
	# Sigue al avión, que está siempre en el origen
	var va := -position - Vector3.UP * 1.5
	_base.rotation.y = lerp_angle(_base.rotation.y, atan2(-va.x, -va.z), 1.0 - exp(-5.0 * delta))
	_cuna.rotation.x = lerp_angle(_cuna.rotation.x, clampf(atan2(va.y, Vector2(va.x, va.z).length()), -0.1, 1.3), 1.0 - exp(-5.0 * delta))
	_patea = move_toward(_patea, 0.0, delta * 9.0)
	_cuna.position.z = _patea * 0.12
