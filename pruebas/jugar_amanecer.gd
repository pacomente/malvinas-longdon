class_name JugarAmanecer
extends Node
## Juega sola la escena 7 con teclas simuladas: mira las tres cosas, se sienta y saca la foto.

var c: ElAmanecer
var anda := true

var _camino: Array[Vector2] = []
var _para := -1
var _w := false
var _espera := 0.0


func _physics_process(delta: float) -> void:
	if not anda or not c:
		return
	if c._pide_e:
		_espera += delta
		if _espera > 1.6:
			_espera = 0.0
			_tecla(KEY_E)
		return
	if not c._jugador.libre:
		_apretar(false)
		_espera = 0.0
		return
	if c._vistas != _para:
		_para = c._vistas
		_camino.assign([[Vector2(0.55, 7.0), Vector2(0.95, 4.95)], [Vector2(0.20, 4.4), Vector2(0.17, 2.75)], [Vector2(0.17, 4.4), Vector2(-1.0, 4.5), Vector2(-1.35, 3.95)], [Vector2(-1.25, 4.95)]][_para])
		# Si las fotos empiezan en la cruz, sale de donde se despertó y no del pozo
		if _para == 2 and c._jugador.global_position.z > 6.5:
			_camino.assign([Vector2(-1.2, 6.6), Vector2(-1.2, 5.3), Vector2(-1.35, 3.95)])
	if not _camino.is_empty():
		var d := _camino[0] - Vector2(c._jugador.global_position.x, c._jugador.global_position.z)
		if d.length() < 0.25:
			_camino.pop_front()
			return
		var falta := angle_difference(atan2(-d.x, -d.y), c._jugador.rotation.y)
		c._jugador.mirar(Vector2(falta * 0.12, 0.0))
		_apretar(absf(falta) < 0.8)
		return
	_apretar(false)
	var g: Gesto = [c._ver_lata, c._ver_pozo, c._ver_cruz, c._con_ellos][_para]
	if g.habilitado:
		if _espera == 0.0:
			c._jugador.girar_hacia(g.global_position)
		_espera += delta
		if _espera > 1.0 and c._jugador.enfocado() == g:
			_espera = 0.001
			_tecla(KEY_E)


func _tecla(cual: int) -> void:
	for si: bool in [true, false]:
		_mandar(cual, si)


func _mandar(cual: int, si: bool) -> void:
	var tecla := InputEventKey.new()
	tecla.physical_keycode = cual as Key
	tecla.pressed = si
	Input.parse_input_event(tecla)


func _apretar(si: bool) -> void:
	if si != _w:
		_w = si
		_mandar(KEY_W, si)
