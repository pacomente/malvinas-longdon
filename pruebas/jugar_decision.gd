class_name JugarDecision
extends Node
## Juega sola "La decisión" con teclas simuladas. Se le dice cómo le habla a Ramón y a quién cubre.

var c: LaDecision
var anda := true
## Quedarse, Rastra o Carta; Beto, Ramon o Nadie.
var modo := "Quedarse"
var cubre := "Ramon"

var _camino: Array[Vector2] = []
var _va := 0
var _w := false
var _espera := 0.0
var _para := -1


func _physics_process(delta: float) -> void:
	if not anda or not c:
		return
	if c._eligiendo:
		_espera += delta
		if _espera > 1.5:
			_espera = -5.0
			_tecla(KEY_1 + LaDecision.MODOS.find(modo))
		return
	if not c._jugador.libre:
		_apretar(false)
		_espera = 0.0
		return
	if c.tramo != _para:
		_para = c.tramo
		_va = 0
		_camino.clear()
		if _para == LaDecision.Tramo.HABLARLE:
			_camino.assign([Vector2(1.45, 4.98)])
		elif _para == LaDecision.Tramo.DESPUES:
			_camino.assign([Vector2(-1.85, 6.1)] if cubre == "Beto" else LaDecision.HASTA_BETO)
		elif cubre == "Beto":
			_camino.assign(LaDecision.HASTA_BETO)
	if c.tramo == LaDecision.Tramo.CAE and cubre == "Nadie":
		return
	if _va < _camino.size():
		var d := _camino[_va] - Vector2(c._jugador.global_position.x, c._jugador.global_position.z)
		if d.length() < 0.25:
			_va += 1
			return
		var falta := angle_difference(atan2(-d.x, -d.y), c._jugador.rotation.y)
		c._jugador.mirar(Vector2(falta * 0.12, 0.0))
		_apretar(absf(falta) < 0.8)
		return
	_apretar(false)
	for g: Gesto in [c._agacharse, c._encontrar, c._tirarlo if cubre == "Beto" else c._cubrirlo]:
		if g.habilitado:
			if _espera == 0.0:
				c._jugador.girar_hacia(g.global_position + Vector3.UP * 0.1)
			_espera += delta
			if _espera > 1.0 and c._jugador.enfocado() == g:
				_espera = 0.001
				_tecla(KEY_E)
			return


func _tecla(cual: int) -> void:
	for si: bool in [true, false]:
		_mandar(cual, si)


func _mandar(cual: int, si: bool) -> void:
	var tecla := InputEventKey.new()
	tecla.physical_keycode = cual as Key
	tecla.pressed = si
	Input.parse_input_event(tecla)


## Con Mayúsculas: hasta Beto se llega corriendo.
func _apretar(si: bool) -> void:
	if si == _w:
		return
	_w = si
	_mandar(KEY_W, si)
	_mandar(KEY_SHIFT, si and c.tramo == LaDecision.Tramo.CAE)
