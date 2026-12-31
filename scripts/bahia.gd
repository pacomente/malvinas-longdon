class_name Bahia
extends Node3D
## Lo que se mueve en la bahía además de los buques: lanchas de desembarco con su estela, un helicóptero y las columnas de humo de la costa.
## Todo es inventado: no representa un día ni un lugar.

var vuelo: Vuelo
var medio := Vector3.ZERO

var _lanchas: Array[Node3D] = []
var _heli := Node3D.new()
var _rotor: MeshInstance3D
var _cola: MeshInstance3D
var _tiempo := 0.0
var _suena: AudioStreamPlayer3D


func _init(de: Vuelo, lugar: Vector3) -> void:
	vuelo = de
	medio = lugar


func _ready() -> void:
	for d: Array in [[Vector3(-330, 0, 520), 2.2], [Vector3(-250, 0, 610), 2.15], [Vector3(420, 0, 260), -1.9], [Vector3(760, 0, -300), 2.5], [Vector3(-620, 0, -260), 1.2], [Vector3(300, 0, 900), -2.3],
			[Vector3(-190, 0, 1750), 1.9], [Vector3(-260, 0, 1840), 1.95], [Vector3(240, 0, 2450), -2.0], [Vector3(-150, 0, 3150), 2.2], [Vector3(330, 0, 3300), -1.7]]:
		var l := _lancha()
		l.set_meta("donde", medio + (d[0] as Vector3))
		l.rotation.y = d[1]
		add_child(l)
		_lanchas.append(l)
	_armar_helicoptero()
	for d: Vector3 in [Vector3(2350, 12, -2600), Vector3(-2600, 10, -3300)]:
		var h := Humareda.new()
		h.alto = 260.0
		h.ancho = 26.0
		h.color = Color(0.07, 0.065, 0.06, 0.42)
		h.viento = Vector3(26, 0, 8)
		h.set_meta("donde", medio + d)
		add_child(h)
		h.local_coords = true
		((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2
		_lanchas.append(h)


func _pieza(en: Node3D, malla: PrimitiveMesh, c: Color, p: Vector3, gira := Vector3.ZERO, aspero := 0.7) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	malla.material = Cabina._mate(c, aspero)
	n.mesh = malla
	n.position = p
	n.rotation = gira
	en.add_child(n)
	return n


## Trece metros, proa que baja, bodega abierta con gente adentro.
func _lancha() -> Node3D:
	var l := Node3D.new()
	var gris := Color(0.17, 0.19, 0.17)
	for x: float in [-1.75, 1.75]:
		_pieza(l, Cabina._caja(Vector3(0.45, 2.2, 13.0)), gris, Vector3(x, 0.75, 0))
	_pieza(l, Cabina._caja(Vector3(3.5, 0.5, 13.0)), gris * 0.7, Vector3(0, 0.1, 0))
	_pieza(l, Cabina._caja(Vector3(3.4, 2.1, 0.3)), gris * 1.2, Vector3(0, 1.1, -6.6), Vector3(-0.25, 0, 0))
	_pieza(l, Cabina._caja(Vector3(3.6, 1.6, 2.6)), gris, Vector3(0, 1.4, 5.0))
	_pieza(l, Cabina._caja(Vector3(1.5, 1.5, 1.6)), gris * 1.3, Vector3(0.7, 2.7, 5.0))
	_pieza(l, Cabina._tubo(0.05, 3.0), gris * 0.6, Vector3(-0.9, 3.6, 5.2))
	for i in 18:
		var h := PuestoAntiaereo._capsula(0.24, 1.6)
		_pieza(l, h, Color(0.13, 0.14, 0.08), Vector3(-1.0 + (i % 3) * 1.0, 1.1, -4.8 + (i / 3) * 1.4))
		_pieza(l, PuestoAntiaereo._capsula(0.17, 0.34), Color(0.10, 0.11, 0.07), Vector3(-1.0 + (i % 3) * 1.0, 2.0, -4.8 + (i / 3) * 1.4))
	PuestoAntiaereo.juntar(l)
	# La estela: dos bigotes de espuma y el camino que queda atrás
	var espuma := StandardMaterial3D.new()
	espuma.albedo_color = Color(0.92, 0.95, 0.96, 0.75)
	espuma.albedo_texture = Estelas._hebra()
	espuma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	espuma.cull_mode = BaseMaterial3D.CULL_DISABLED
	espuma.uv1_scale = Vector3(1, 1, 1)
	espuma.render_priority = 1
	for datos: Array in [[Vector2(7, 60), Vector3(0, 0.55, 34), 0.0], [Vector2(4, 26), Vector3(-4.2, 0.6, 6), 0.26], [Vector2(4, 26), Vector3(4.2, 0.6, 6), -0.26]]:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var m: Vector2 = datos[0]
		for i in 10:
			for v: Vector2 in [Vector2(-1, i), Vector2(1, i), Vector2(-1, i + 1), Vector2(1, i), Vector2(1, i + 1), Vector2(-1, i + 1)]:
				var u := v.y / 10.0
				s.set_uv(Vector2(u * 3.0, v.x * 0.5 + 0.5))
				s.set_normal(Vector3.UP)
				s.set_color(Color(1, 1, 1, (1.0 - u) * smoothstep(0.0, 0.1, u + 0.05)))
				s.add_vertex(Vector3(v.x * m.x * (0.35 + 0.65 * u), 0, (u - 0.5) * m.y))
		var n := MeshInstance3D.new()
		n.mesh = s.commit()
		espuma.vertex_color_use_as_albedo = true
		n.material_override = espuma
		n.position = datos[1]
		n.rotation.y = datos[2]
		l.add_child(n)
	for m: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 3500.0
	return l


## Un helicóptero naval de los grandes, azul oscuro, colgando una carga.
func _armar_helicoptero() -> void:
	var azul := Color(0.035, 0.05, 0.075)
	add_child(_heli)
	var cuerpo := PuestoAntiaereo._capsula(1.35, 10.5)
	cuerpo.radial_segments = 24
	cuerpo.rings = 8
	_pieza(_heli, cuerpo, azul, Vector3(0, 0, 0), Vector3(PI * 0.5, 0, 0), 0.4)
	_pieza(_heli, Cabina._caja(Vector3(1.7, 0.9, 5.5)), azul, Vector3(0, 1.45, 0.2), Vector3.ZERO, 0.4)
	_pieza(_heli, Cabina._tubo(0.75, 7.5, 0.28), azul, Vector3(0, 0.55, 8.2), Vector3(PI * 0.5 - 0.05, 0, 0), 0.4)
	_pieza(_heli, Cabina._caja(Vector3(0.22, 2.8, 1.3)), azul, Vector3(0, 1.9, 11.9), Vector3(-0.5, 0, 0), 0.4)
	_pieza(_heli, Cabina._caja(Vector3(2.0, 0.95, 1.1)), Color(0.02, 0.03, 0.04), Vector3(0, 0.35, -4.35), Vector3(0.5, 0, 0), 0.08)
	for x: float in [-1.0, 1.0]:
		_pieza(_heli, Cabina._caja(Vector3(0.9, 0.5, 1.6)), azul, Vector3(x * 1.7, -0.9, -0.8), Vector3.ZERO, 0.4)
		_pieza(_heli, Cabina._caja(Vector3(0.02, 0.6, 0.8)), Color(0.02, 0.03, 0.04), Vector3(x * 1.36, 0.3, -1.6), Vector3.ZERO, 0.08)
	_pieza(_heli, Cabina._tubo(0.22, 1.2), Color(0.1, 0.1, 0.1), Vector3(0, 2.3, 0))
	_pieza(_heli, Cabina._tubo(0.03, 9.0), Color(0.1, 0.1, 0.1), Vector3(0, -5.6, 0))
	_pieza(_heli, Cabina._caja(Vector3(1.8, 1.5, 2.2)), Color(0.30, 0.27, 0.16), Vector3(0, -10.6, 0))
	PuestoAntiaereo.juntar(_heli)
	_rotor = _disco(9.4, 5, 0.42)
	_rotor.position = Vector3(0, 2.85, 0)
	_heli.add_child(_rotor)
	_cola = _disco(1.6, 5, 0.2)
	_cola.position = Vector3(-0.35, 3.0, 12.4)
	_cola.rotation.z = PI * 0.5
	_heli.add_child(_cola)
	_suena = RuidosVuelo.en(&"helicoptero", Vector3.ZERO)
	_suena.reparent(_heli, false)
	_suena.position = Vector3.ZERO


func _disco(r: float, palas: int, ancho: float) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in palas:
		var va := Vector3(cos(TAU * i / palas), 0, sin(TAU * i / palas))
		var lado := va.cross(Vector3.UP) * ancho * 0.5
		for v: Vector3 in [-lado, lado, va * r + lado, -lado, va * r + lado, va * r - lado,
				lado, -lado, va * r + lado, va * r + lado, -lado, va * r - lado]:
			s.set_normal(Vector3.UP)
			s.set_uv(Vector2.ZERO)
			s.set_color(Color.WHITE)
			s.add_vertex(v)
	var m := Cabina._mate(Color(0.03, 0.03, 0.035), 0.5)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	s.set_material(m)
	var n := MeshInstance3D.new()
	n.mesh = s.commit()
	return n


func _process(delta: float) -> void:
	_tiempo += delta
	var yo := vuelo.lugar()
	for l in _lanchas:
		var d: Vector3 = l.get_meta("donde")
		if not l is Humareda:
			d += -l.basis.z.normalized() * 5.0 * delta
			l.set_meta("donde", d)
			l.position = d - yo + Vector3.UP * 0.25 * sin(_tiempo * 1.3 + d.x)
			l.rotation.x = 0.03 * sin(_tiempo * 1.7 + d.z)
		else:
			l.position = d - yo
	var p := medio + Vector3(-420.0 + _tiempo * 24.0, 58.0 + 3.0 * sin(_tiempo * 0.4), 170.0 - _tiempo * 9.0)
	_heli.position = p - yo
	_heli.rotation = Vector3(-0.10, -1.93, 0.04 * sin(_tiempo * 0.7))
	_rotor.rotation.y += 21.0 * delta
	_cola.rotate_object_local(Vector3.UP, 80.0 * delta)
