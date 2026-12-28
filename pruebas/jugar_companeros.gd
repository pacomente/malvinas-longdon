class_name JugarCompaneros
extends Node
## Juega sola "Los compañeros": camina con teclas simuladas por donde tiene que ir y usa lo que haga falta.

var c: LosCompaneros
var anda := true

var _camino: Array[Vector2] = []
var _va := 0
var _w := false
var _espera := 0.0
var _para := -1


func _physics_process(delta: float) -> void:
	if not anda or not c or not c._jugador.libre:
		_apretar(false)
		_espera = 0.0
		return
	if c.parte != _para:
		_para = c.parte
		_va = 0
		_camino.clear()
		if _para in [LosCompaneros.Parte.SILENCIO, LosCompaneros.Parte.BETO]:
			_camino.assign(LosCompaneros.VUELTA)
			if c._jugador.global_position.z > 2.6:
				_va = 3
		elif _para == LosCompaneros.Parte.RAMON:
			_camino.assign(LosCompaneros.VUELTA)
			_camino.reverse()
			_camino.append_array(LosCompaneros.HASTA_RAMON)
	if _va < _camino.size():
		var d := _camino[_va] - Vector2(c._jugador.global_position.x, c._jugador.global_position.z)
		if d.length() < 0.22:
			_va += 1
			return
		c._jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.y), c._jugador.rotation.y) * 0.10, 0.0))
		_apretar(absf(angle_difference(atan2(-d.x, -d.y), c._jugador.rotation.y)) < 0.9)
		return
	_apretar(false)
	for g: Gesto in [c._sentarse, c._hablarle, c._fusil, c._quedarse, c._tapar, c._soplar]:
		if not g.habilitado:
			continue
		if _espera == 0.0:
			c._jugador.girar_hacia(g.global_position + Vector3.UP * 0.1)
		_espera += delta
		if _espera > 1.6 and c._jugador.enfocado() == g:
			_espera = 0.001
			_tecla_e()
		return


func _tecla_e() -> void:
	for si: bool in [true, false]:
		var tecla := InputEventKey.new()
		tecla.physical_keycode = KEY_E
		tecla.pressed = si
		Input.parse_input_event(tecla)


func _apretar(si: bool) -> void:
	if si == _w:
		return
	_w = si
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = si
	Input.parse_input_event(tecla)
