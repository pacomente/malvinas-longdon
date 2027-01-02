class_name JugarRadio
extends Node
## Juega sola "La radio" con teclas simuladas: habla con Sosa, levanta la antena, se cubre, sintoniza, recorre y encuentra la foto.

const ENTRA := PuestoDeRadio.PARAPETO + Vector2(0.0, -1.5)

var c: LaRadio
var anda := true
## Qué mira antes de ir por la foto.
var mira: Array = ["mapa_1", "catres_1", "cartas_1", "pava_1"]
## Se queda al descubierto la primera vez.
var se_queda := false

var _teclas := {}
var _espera := 0.0
var _frenado := 0.0
var _rodea := 0.0
var _camino: Array[Vector2] = []
var _para: Variant = null


func _physics_process(delta: float) -> void:
	if not anda or not c or not is_instance_valid(c) or not c.is_inside_tree():
		return
	if c.sintonizando:
		var falta := LaRadio.EMISORA - c.dial
		_apretar(KEY_W, false)
		_apretar(KEY_D, falta > 0.003)
		_apretar(KEY_A, falta < -0.003)
		return
	_apretar(KEY_A, false)
	_apretar(KEY_D, false)
	if not c._jugador.libre:
		_apretar(KEY_W, false)
		_espera = 0.0
		return
	match c.rato:
		LaRadio.Rato.LLEGAR: _usar(c._hablar, [Vector2(-3.2, -154.0), Vector2(-5.1, -152.0)])
		LaRadio.Rato.ANTENA:
			for g: Gesto in c._antena:
				if g.habilitado:
					_usar(g, [Vector2(-7.9, -151.9), Vector2(-8.0, -149.6), Vector2(-8.0, -144.6), Vector2(-9.4, -142.5)] if g == c._antena[0] else [])
					return
			_apretar(KEY_W, false)
		LaRadio.Rato.BOMBAS:
			if se_queda:
				_apretar(KEY_W, false)
				return
			_apretar(KEY_SHIFT, true)
			if _ir_por([ENTRA, PuestoDeRadio.PARAPETO], delta):
				_apretar(KEY_W, false)
			if _en().distance_to(PuestoDeRadio.PARAPETO) > 5.0:
				_para = null
		LaRadio.Rato.SINTONIA:
			_apretar(KEY_SHIFT, false)
			_usar(c._perilla, [ENTRA, Vector2(-2.6, -147.4), Vector2(-2.7, -151.9), Vector2(-4.9, -152.0), Vector2(-4.95, -150.95)])
		LaRadio.Rato.FOTO:
			if not mira.is_empty() and c._ver[mira[0]].habilitado:
				_usar(c._ver[mira[0]], [{"mapa_1": Vector2(-7.6, -152.4), "pava_1": Vector2(-0.75, -153.5), "catres_1": Vector2(-11.0, -149.5), "cartas_1": Vector2(-12.3, -150.0)}[mira[0]]])
			elif not mira.is_empty() and not c._dialogo.activo():
				mira.pop_front()
			elif c._paso_foto == 0:
				_ir_por([Vector2(-2.7, -152.4), Vector2(-2.5, -147.0), LaRadio.VUELA[0]], delta)
			elif c._paso_foto == 1:
				_ir(LaRadio.VUELA[1], delta)
			else:
				_usar(c._recoger, [Vector2(-8.3, -149.9)])


func _en() -> Vector2:
	return Vector2(c._jugador.global_position.x, c._jugador.global_position.z)


func _ir_por(puntos: Array, delta: float) -> bool:
	if _para == null or str(_para) != str(puntos):
		_para = puntos.duplicate()
		_camino.assign(puntos)
	while not _camino.is_empty() and _en().distance_to(_camino[0]) < 0.35:
		_camino.pop_front()
	if _camino.is_empty():
		return true
	_ir(_camino[0], delta)
	return false


func _ir(donde: Vector2, delta: float) -> void:
	var d := donde - _en()
	_frenado = _frenado + delta if _teclas.get(KEY_W, false) and c._jugador.get_real_velocity().length() < 0.3 else 0.0
	if _frenado > 0.6:
		_frenado = 0.0
		_rodea = 0.9
	_rodea = maxf(_rodea - delta, 0.0)
	var falta := angle_difference(atan2(-d.x, -d.y) + (1.3 if _rodea > 0.0 else 0.0), c._jugador.rotation.y)
	c._jugador.mirar(Vector2(falta * 0.12, 0.0))
	_apretar(KEY_W, absf(falta) < 0.8)


func _usar(g: Gesto, puntos: Array) -> void:
	var delta := get_physics_process_delta_time()
	if puntos.is_empty():
		var hacia := Vector2(PuestoDeRadio.ANTENA.x, PuestoDeRadio.ANTENA.y) - Vector2(g.global_position.x, g.global_position.z)
		puntos = [Vector2(g.global_position.x, g.global_position.z) + hacia.normalized().rotated(0.5) * 0.9]
	if not g.habilitado or not _ir_por(puntos, delta):
		_espera = 0.0
		return
	_apretar(KEY_W, false)
	if _espera == 0.0:
		c._jugador.girar_hacia(g.global_position)
	_espera += delta
	if _espera > 1.1 and c._jugador.enfocado() == g:
		_espera = 0.0
		_para = null
		_apretar(KEY_E, true)
		_apretar(KEY_E, false)


func _apretar(cual: int, si: bool) -> void:
	if _teclas.get(cual, false) == si:
		return
	_teclas[cual] = si
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.keycode = cual
	e.pressed = si
	Input.parse_input_event(e)
