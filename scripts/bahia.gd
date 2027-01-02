class_name Bahia
extends Node3D
## Lo que se mueve en la bahía además de los buques: lanchas de desembarco con su estela, un helicóptero y las columnas de humo de la costa.
## Todo es inventado: no representa un día ni un lugar.

var vuelo: Vuelo
var medio := Vector3.ZERO

var _lanchas: Array[Node3D] = []
var _heli: Node3D
var _tiempo := 0.0
var _suena: AudioStreamPlayer3D


func _init(de: Vuelo, lugar: Vector3) -> void:
	vuelo = de
	medio = lugar


func _ready() -> void:
	for d: Array in [[Vector3(-330, 0, 520), 2.2], [Vector3(-250, 0, 610), 2.15], [Vector3(420, 0, 260), -1.9], [Vector3(760, 0, -300), 2.5], [Vector3(-620, 0, -260), 1.2], [Vector3(300, 0, 900), -2.3],
			[Vector3(-190, 0, 1750), 1.9], [Vector3(-260, 0, 1840), 1.95], [Vector3(240, 0, 2450), -2.0], [Vector3(-150, 0, 3150), 2.2], [Vector3(330, 0, 3300), -1.7]]:
		var l := Flota.lancha()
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


func _armar_helicoptero() -> void:
	_heli = Flota.helicoptero(true)
	add_child(_heli)
	_suena = RuidosVuelo.en(&"helicoptero", Vector3.ZERO)
	_suena.reparent(_heli, false)
	_suena.position = Vector3.ZERO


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
	Flota.girar_palas(_heli, delta)
