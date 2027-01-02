class_name JugarCielo
extends Node
## Juega sola la escena 2 de "La distancia de casa": cuando Martín se puede mover, va a la radio y la escucha.

var c: ElCieloEnGuerra
var anda := true

var _espera := 0.0


func _physics_process(delta: float) -> void:
	if anda and is_instance_valid(c) and is_instance_valid(c._piloto) and c._piloto.is_inside_tree() and not c._piloto.has_node("Bot"):
		var bot := BotVuelo.new()
		bot.name = "Bot"
		bot.piloto = c._piloto
		if c is SanCarlos:
			bot.san_carlos = c
		else:
			bot.c = c
		c._piloto.add_child(bot)
	if not anda or not is_instance_valid(c) or not c._jugador.libre or not c._oir_noticias.habilitado or c._dialogo.activo():
		_espera = 0.0
		return
	c._jugador.girar_hacia(c._oir_noticias.global_position)
	_espera += delta
	if _espera > 1.2 and c._jugador.enfocado() == c._oir_noticias:
		_espera = -5.0
		for si: bool in [true, false]:
			var tecla := InputEventKey.new()
			tecla.physical_keycode = KEY_E
			tecla.pressed = si
			Input.parse_input_event(tecla)
