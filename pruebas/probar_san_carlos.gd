extends Prueba
## "La distancia de casa", escena 4, con teclas simuladas: las tomas, el vuelo (perdiendo y ganando), adelantar con Espacio y la cadena.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_san_carlos.tscn [-- entera | espacio | cadena]

const ESCENA := "res://escenas/san_carlos.tscn"
const TODAS: Array[String] = ["entera", "espacio", "cadena"]
const P := SanCarlos.Pasaje

var _c: SanCarlos
var _carteles: Array[String] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var pide := OS.get_cmdline_user_args()
	for parte in TODAS:
		if pide.is_empty() or parte in pide:
			await call("_" + parte)
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta
	if is_instance_valid(_c):
		var dice := (_c.get_node("Pantalla/Subtitulo").find_children("*", "Label", true, false) + [_c.get_node("Pantalla/Subtitulo")]).filter(func(n: Node) -> bool: return n is Label and n.is_visible_in_tree() and n.text != "").map(func(n: Node) -> String: return n.text)
		for d: String in dice:
			if d not in _carteles:
				_carteles.append(d)


func _empezar() -> void:
	_abrir(ESCENA)
	_c = _escena as SanCarlos
	_carteles.clear()


func _llega(cual: P, segundos: float) -> bool:
	return await _hasta(func() -> bool: return _c.pasaje == cual, segundos)


func _entera() -> void:
	_empezar()
	var desde := _tiempo
	await _esperar(5.0)
	var b := _c._bahia
	_revisar("empieza con el Hermes solo en el mar", _c.pasaje == P.HERMES and b.hermes.is_visible_in_tree() and b.naves.is_empty() and not b.avion(0).is_visible_in_tree())
	_revisar("y Martín no está ni se puede mover", not _c._gente["Martín"].is_visible_in_tree() and not _jugador.libre)
	_revisar("el desembarco: buques, lanchas y helicópteros", await _llega(P.DESEMBARCO, 60.0) and await _hasta(func() -> bool: return b.naves.size() == BahiaSanCarlos.ANCLADOS.size() and b._van.size() >= BahiaSanCarlos.LANCHAS.size() + BahiaSanCarlos.HELIS.size(), 3.0))
	var bajan := func() -> Array: return b.get_children().filter(func(n: Node) -> bool: return n is Desembarcado)
	_revisar("los soldados bajan de la lancha", await _hasta(func() -> bool: return bajan.call().size() == 10, 30.0))
	await _esperar(9.6)
	_revisar("y pisan la playa, ni hundidos ni en el aire", bajan.call().all(func(d: Desembarcado) -> bool: return absf(d.position.y + b.altura - b.tierra(d.position + b.lugar())) < 0.3 and d.position.z + b.lugar().z > BahiaSanCarlos.PLAYA.z))
	await _vuela()
	_revisar("las bombas quedaron en el casco, sin fuego", await _llega(P.SIN_EXPLOTAR, 30.0) and await _hasta(func() -> bool: return b.averia != null and b.averia.has_node("Agujero") and b.averia.arde == 0.0, 3.0))
	_revisar("de noche, una explota", await _llega(P.NOCHE, 40.0) and b.noche == 1.0 and await _hasta(func() -> bool: return b.averia.arde == 1.0, 12.0))
	_revisar("el rescate, con la fragata prendida", await _llega(P.RESCATE, 40.0) and await _hasta(func() -> bool: return b.averia.arde == 1.0, 3.0))
	_revisar("y a la mañana se hunde", await _llega(P.ALBA, 40.0) and await _hasta(func() -> bool: return b.noche == 0.0 and b.antelope.find_children("*", "AnimationPlayer", true, false)[0].current_animation == "A_Antelope_Hundirse", 3.0))
	_revisar("termina y sigue en el repliegue", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 60.0) and _c.terminado and _c._pantalla._siguiente == LosCompaneros.REPLIEGUE and Decisiones.viene_del_amanecer)
	_revisar("los carteles, en orden", _carteles == [SanCarlos.EL_21, SanCarlos.EL_HERMES, SanCarlos.DESEMBARCAN, SanCarlos.A_TIERRA, SanCarlos.EL_23, SanCarlos.ENTRARON, SanCarlos.EXPLOTO, SanCarlos.RESCATAN, SanCarlos.SE_HUNDIO, SanCarlos.MURIERON])
	var suenan := Sonidos._bucles.keys().filter(func(id: StringName) -> bool: return Sonidos._bucles[id] != null and is_instance_valid(Sonidos._bucles[id]) and Sonidos._bucles[id].playing and id in [&"mar_abierto", &"buque_navega", &"lancha_motor", &"helicoptero_pasa", &"fuego_grande", &"avion_adentro", &"guerra_fondo"])
	_revisar("en tierra ya no se oye nada de la bahía %s" % [suenan], suenan.is_empty())
	print("dura %.0f segundos" % (_tiempo - desde))


## El vuelo: primero lo pierde de dos maneras y después lo termina.
func _vuela() -> void:
	var b := _c._bahia
	_revisar("el jugador maneja el A-4B", await _llega(P.VUELO, 60.0) and await _hasta(func() -> bool: return is_instance_valid(_c._piloto) and _c._piloto.activo, 8.0) and b.avion(3).is_visible_in_tree())
	_apretar(KEY_S, true)
	_revisar("si baja de más toca el agua", await _hasta(func() -> bool: return _c._perdio.contains("agua"), 20.0))
	_apretar(KEY_S, false)
	_revisar("y vuelve a intentar", await _hasta(func() -> bool: return _c._perdio == "" and _c._piloto.activo, 10.0))
	_c._contra_un_buque(Vector3(3250, 15, -330))
	_revisar("si se lleva por delante un buque, pierde", await _hasta(func() -> bool: return _c._perdio.contains("buque"), 2.0))
	await _hasta(func() -> bool: return _c._perdio == "" and _c._piloto.activo, 10.0)
	_pilotar()
	_revisar("dobla el cabo y entra en la bahía", await _hasta(func() -> bool: return _c._paso == 1, 60.0))
	_revisar("suelta las bombas: entran y no explotan", await _hasta(func() -> bool: return b.averia.has_node("Agujero"), 120.0) and b.averia.arde == 0.0)
	_revisar("uno de los cuatro no sigue", await _hasta(func() -> bool: return not b.avion(2).visible, 12.0))
	_revisar("pasa entre los buques y dobla en el canal", await _hasta(func() -> bool: return _c._paso == 3, 120.0))


func _pilotar() -> void:
	var bot := BotVuelo.new()
	bot.piloto = _c._piloto
	bot.san_carlos = _c
	bot.name = "Bot"
	_c._piloto.add_child(bot)


func _espacio() -> void:
	_empezar()
	var desde := _tiempo
	while not _c.terminado and _tiempo - desde < 400.0:
		if is_instance_valid(_c._piloto) and _c._piloto.get_node_or_null("Bot") == null:
			_pilotar()
		await _esperar(0.8)
		await _tecla(KEY_SPACE)
	_revisar("adelantando llega al final (%.0f s)" % (_tiempo - desde), _c.terminado and not is_instance_valid(_c._vuelo))


## La escena 3 lleva a esta.
func _cadena() -> void:
	_revisar("la escena 3 sigue en esta, y existe", ElAtlanticoSur.SAN_CARLOS == ESCENA and ResourceLoader.exists(ESCENA))


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
