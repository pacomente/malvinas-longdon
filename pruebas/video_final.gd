extends Node
## Tomas de los capítulos del final, para filmarlas.
## godot --path . --write-movie x.avi --fixed-fps 30 res://pruebas/video_final.tscn -- <pozo|repliegue|vuelta|catorce>

var _j: Jugador
var _meta := Vector2.INF


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.6
	seed(9)
	var cual := OS.get_cmdline_user_args()[0]
	await call("_" + cual)
	get_tree().quit()


func _process(delta: float) -> void:
	if _meta != Vector2.INF:
		var k := 1.0 - exp(-3.0 * delta)
		_j.rotation.y = lerp_angle(_j.rotation.y, _meta.y, k)
		_j._ojos.rotation.x = lerpf(_j._ojos.rotation.x, _meta.x, k)


func _abrir(ruta: String, quieto := false) -> Capitulo:
	var c: Capitulo = (load(ruta) as PackedScene).instantiate()
	if quieto:
		c.set_meta("quieto", true)
	add_child(c)
	_j = c.get_node("Jugador")
	return c


func _pasa(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _mirar_a(p: Vector3) -> void:
	var d := p - _j._ojos.global_position
	_meta = Vector2(atan2(d.y, Vector2(d.x, d.z).length()), atan2(-d.x, -d.z))


func _apretar(cual: Key, si: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.keycode = cual
	e.pressed = si
	Input.parse_input_event(e)


func _pozo() -> void:
	var p: Pozo = _abrir("res://escenas/pozo.tscn", true)
	await _pasa(0.2)
	p._preparar_dia(1)
	(p.get_node("Pantalla") as Pantalla).abrir_telon(1.0)
	p._mirar(p._oficial, 1.4)
	p._decir("ganado_1")
	await _pasa(14.0)
	p._dialogo.cortar()
	p._preparar_dia(2)
	p._mirar(p._ramon, 0.6)
	p._decir("lata_1")
	await _pasa(8.0)


func _repliegue() -> void:
	var r: Repliegue = _abrir("res://escenas/repliegue.tscn", true)
	await _pasa(0.3)
	(r.get_node("Pantalla") as Pantalla).abrir_telon(1.0)
	r._jugador.camara().far = Repliegue.VISTA
	r._jugador.soltura = 0.82
	r._poner_martin(20.0)
	r._beto.poner_en(Repliegue.en_la_huella(25.0, 1.2))
	r._sosa.poner_en(Repliegue.en_la_huella(27.0, -1.3))
	r._ramon.apoyarse_en(_j)
	r._guiar()
	await _andar(r, func() -> bool: return absf(r.recorrido() - 40.0) < 0.8)
	_meta = Vector2(0.05, _j.rotation.y + 0.5)
	await _pasa(8.0)
	r.tramo = 3
	r.bombardeando = false
	r._dialogo.cortar()
	r._poner_martin(136.0)
	r._beto.poner_en(Repliegue.en_la_huella(141.0, 1.2))
	r._sosa.poner_en(Repliegue.en_la_huella(143.0, -1.3))
	await _andar(r, func() -> bool: return r.terminado)
	_mirar_a((r.get_node("Mira") as Node3D).global_position)
	await _pasa(11.0)


func _andar(r: Repliegue, hasta: Callable) -> void:
	_j.libre = true
	_apretar(KEY_W, true)
	while not hasta.call():
		var d := Repliegue.en_la_huella(r.recorrido() + 3.0) - _j.global_position
		_meta = Vector2(-0.05, atan2(-d.x, -d.z))
		await _pasa(0.1)
	_apretar(KEY_W, false)


func _vuelta() -> void:
	var f: FinalPueblo = _abrir("res://escenas/final_pueblo.tscn", true)
	await _pasa(0.3)
	(f.get_node("Pantalla") as Pantalla).abrir_telon(1.0)
	f._poner_martin(24.0, 0.6)
	f._charlas.erase(46.0)
	_j.libre = true
	f._guiar()
	_apretar(KEY_W, true)
	_meta = Vector2(-0.04, 0.0)
	await _pasa(4.0)
	_meta = Vector2(-0.12, -0.75)
	await _pasa(3.5)
	_meta = Vector2(-0.04, 0.0)
	await _pasa(6.0)


func _catorce() -> void:
	var f: FinalPueblo = _abrir("res://escenas/final_pueblo.tscn", true)
	await _pasa(0.3)
	f._el_catorce()
	(f.get_node("Pantalla") as Pantalla).abrir_telon(1.0)
	f._poner_martin(136.0, 2.4)
	f._beto.poner_en(Columna.en_la_calle(139.0, 2.6))
	_j.libre = true
	_meta = Vector2(-0.04, 0.0)
	_apretar(KEY_W, true)
	await _pasa(5.0)
	_apretar(KEY_W, false)
	await _pasa(1.0)
	f._poner_martin(146.9, 1.4)
	_mirar_a(f._pila())
	await _pasa(2.0)
	f._soltar(f.fusil, 0.55)
	await _pasa(3.0)
	f._poner_martin(157.0, 0.4)
	_mirar_a((f._dialogo.lugares["Oficial"] as Node3D).global_position + Vector3.UP * 1.4)
	f._decir("oficial_1")
	await _pasa(9.0)
