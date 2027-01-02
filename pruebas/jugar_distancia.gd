class_name JugarDistancia
extends Node
## Juega sola la escena 1 de "La distancia de casa" con teclas simuladas: habla con los tres, mira las cuatro cosas y vuelve con el grupo.

## Desde dónde se usa cada cosa (x, z), en el orden en que las recorre.
const RECORRIDO := {"Beto": Vector2(-3.25, -0.75), "radio": Vector2(-4.45, -1.05), "borcegos": Vector2(-4.90, -2.05), "Sosa": Vector2(-4.55, -3.45), "Ramón": Vector2(-1.15, -3.45), "mochila": Vector2(0.45, -0.20), "monte": Vector2(-0.60, 2.70), "juntarse": Vector2(-4.25, -0.40)}

var c: DespuesDeLaBatalla
var anda := true
## Qué cosas hace y cuáles saltea.
var quiere: Array = RECORRIDO.keys()

var _w := false
var _espera := 0.0
var _frenado := 0.0
var _rodea := 0.0


func _gesto(cual: String) -> Gesto:
	match cual:
		"radio": return c._mirar_radio
		"borcegos": return c._mirar_borcegos
		"mochila": return c._mirar_mochila
		"monte": return c._mirar_monte
		"juntarse": return c._juntarse
	return c._con[cual]


func _physics_process(delta: float) -> void:
	if not anda or not c or not is_instance_valid(c):
		return
	if not c._jugador.libre or quiere.is_empty() or c._dialogo.activo():
		_apretar(false)
		_espera = 0.0
		return
	var cual: String = quiere[0]
	var g := _gesto(cual)
	if not g.habilitado:
		_apretar(false)
		return
	var d: Vector2 = RECORRIDO[cual] - Vector2(c._jugador.global_position.x, c._jugador.global_position.z)
	if d.length() > 0.22 and _espera == 0.0:
		# Si algo lo frena, lo rodea
		_frenado = _frenado + delta if _w and c._jugador.get_real_velocity().length() < 0.3 else 0.0
		if _frenado > 0.5:
			_frenado = 0.0
			_rodea = 1.0
		_rodea = maxf(_rodea - delta, 0.0)
		var falta := angle_difference(atan2(-d.x, -d.y) + (1.4 if _rodea > 0.0 else 0.0), c._jugador.rotation.y)
		c._jugador.mirar(Vector2(falta * 0.12, 0.0))
		_apretar(absf(falta) < 0.8)
		return
	_apretar(false)
	if _espera == 0.0:
		c._jugador.girar_hacia(g.global_position)
	_espera += delta
	if _espera > 1.0 and c._jugador.enfocado() == g:
		_espera = 0.0
		quiere.pop_front()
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
