extends Prueba
## "Los que quedan", escena 3, jugada entera con teclas simuladas. Partes: entera, adelantado, cae, espacio.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_ataque.tscn [-- parte...]

const ESCENA := "res://escenas/el_ataque.tscn"

var _a: ElAtaque
var _bot: JugarAtaque
var _dichas: Array[String] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	var partes := {"entera": _entera, "adelantado": _adelantado, "cae": _cae, "espacio": _espacio}
	var pedidas := OS.get_cmdline_user_args()
	for parte: String in partes:
		if pedidas.is_empty() or parte in pedidas:
			await partes[parte].call()
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


func _empezar() -> void:
	if _bot:
		_bot.free()
	_dichas.clear()
	_abrir(ESCENA)
	_a = _escena as ElAtaque
	_a._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append("%s: %s" % [quien, texto]))
	_bot = JugarAtaque.new()
	add_child(_bot)


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()


func _dijo(que: String) -> bool:
	return _dichas.any(func(d: String) -> bool: return d.contains(que))


func _entera() -> void:
	_empezar()
	var desde := _tiempo
	_bot.empezar(_a)
	_revisar("1. Beto pregunta y Sosa ordena no tirar", await _hasta(func() -> bool: return _dijo("Nadie tira hasta que yo diga"), 30.0))
	_revisar("1. Martín queda en el pozo, a oscuras", await _hasta(func() -> bool: return _jugador.libre, 25.0) and Vector2(_jugador.global_position.x, _jugador.global_position.z).length() < 0.5)
	await _esperar(1.5)
	_revisar("2. tiene que esperar la orden", _se_ve_objetivo("No tires. Esperá la orden de Sosa"))
	_revisar("2. vienen 12 agachados, y nadie los vio", _a._callados.size() == 12 and not _a._descubiertos)
	var antes: Array = _a._callados.map(func(b: Britanico) -> Vector3: return b.global_position)
	await _esperar(3.0)
	var camino := 0.0
	for i in antes.size():
		camino = maxf(camino, (antes[i] as Vector3).distance_to(_a._callados[i].global_position))
	_revisar("2. caminan %.1f m en 3 s" % camino, camino > 2.0 and camino < 3.5)
	_revisar("2. suena el alambre", await _hasta(func() -> bool: return _dijo("Tocaron el alambre"), 12.0))
	_revisar("2. ningún compañero tiró", _a._companeros.all(func(c: Companero) -> bool: return c._tirados == 0))
	_revisar("2. la bengala los muestra en el alambre, y recién ahí la orden", await _hasta(func() -> bool: return _dijo("¡Ahora! ¡Fuego!"), 25.0) and Bengala.alumbrando() > 0.6)
	var cerca := INF
	for b in _a._ataque.vivos:
		cerca = minf(cerca, b.global_position.distance_to(_jugador.global_position))
	_revisar("2. el más cercano está a %.1f m" % cerca, cerca < 23.0 and cerca > 16.0)
	print("   empieza a los %.0f s" % (_tiempo - desde))
	_revisar("3. tiran los tres", await _hasta(func() -> bool: return _a._companeros.all(func(c: Companero) -> bool: return c._tirados > 2), 25.0))
	_revisar("4. Beto se queda sin nada", await _hasta(func() -> bool: return _a.momento == ElAtaque.Momento.BETO, 130.0) and _dijo("¡Cargadores!"))
	print("   a los %.0f s" % (_tiempo - desde))
	var tirados := _a._beto._tirados
	_revisar("4. agarra los cargadores del cajón", await _hasta(func() -> bool: return _a._dar.habilitado, 20.0))
	_revisar("4. Beto mientras tanto no tira", _a._beto._tirados == tirados)
	_revisar("4. se los da en la mano", await _hasta(func() -> bool: return _dijo("¡Pensé que no llegabas!"), 40.0))
	_revisar("4. la charla con Beto no la corta ningún grito", await _hasta(func() -> bool: return _dijo("Martín: ¡Yo también!"), 6.0))
	_revisar("4. y Beto vuelve a tirar", await _hasta(func() -> bool: return _a._beto._tirados > tirados + 2, 25.0))
	_revisar("5. Ramón deja de tirar", await _hasta(func() -> bool: return _a.momento == ElAtaque.Momento.RAMON, 90.0))
	print("   a los %.0f s" % (_tiempo - desde))
	tirados = _a._ramon._tirados
	await _esperar(2.0)
	var casco := _a._quebrado.ojos()
	var manos := maxf(_a._quebrado.cuerpo.muneca("l").origin.distance_to(casco), _a._quebrado.cuerpo.muneca("r").origin.distance_to(casco))
	_revisar("5. tiene las dos manos en la cabeza (a %.2f m)" % manos, _a._quebrado.visible and not _a._ramon.visible and manos < 0.30)
	_revisar("5. Martín llega y le habla", await _hasta(func() -> bool: return _dijo("Ramón. Soy yo."), 60.0))
	_revisar("5. mientras le habla no lo pueden tocar", (_jugador as Combatiente).invulnerable and not _jugador.libre)
	_revisar("5. la charla llega entera", await _hasta(func() -> bool: return _dijo("No me voy."), 25.0) and _dijo("¿No te vas?"))
	_revisar("6. vienen todos", await _hasta(func() -> bool: return _a.momento == ElAtaque.Momento.ADENTRO, 20.0) and _jugador.libre)
	print("   a los %.0f s" % (_tiempo - desde))
	await _esperar(20.0)
	_revisar("6. Ramón todavía no tira", _a._ramon._tirados == tirados)
	_revisar("6. y después sí, solo", await _hasta(func() -> bool: return _a._ramon._tirados > tirados, 40.0))
	_revisar("7. la explosión sobre Beto", await _hasta(func() -> bool: return _a.momento == ElAtaque.Momento.FIN, 60.0))
	_revisar("7. Martín lo llama y no contesta", await _hasta(func() -> bool: return _dijo("Martín: ¡Beto!"), 20.0))
	_revisar("7. termina y sigue en el repliegue", await _hasta(func() -> bool: return (_a.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 40.0) and _a._pantalla._siguiente == ElAtaque.DESPUES)
	_revisar("7. con el título", _titulo.text == "Siguen viniendo.")
	print("dura %.0f segundos" % (_tiempo - desde))


## Si Martín tira antes de la orden, los descubre y empieza igual.
func _adelantado() -> void:
	_empezar()
	await _esperar(0.5)
	await _tecla(KEY_SPACE)
	_revisar("8. con Espacio, Martín se mueve enseguida", await _hasta(func() -> bool: return _jugador.libre, 6.0))
	await _esperar(1.0)
	_bot.m = _a
	_bot.t = _jugador as Combatiente
	_bot._boton(true)
	await _esperar(0.1)
	_bot._boton(false)
	await _esperar(0.6)
	_revisar("8. si tira antes, empieza todo", _a._descubiertos and _dijo("¡Ya nos vieron!") and _a.momento == ElAtaque.Momento.ENCIMA)


## Cuando cae, vuelve a la parte en la que estaba.
func _cae() -> void:
	for parte: ElAtaque.Momento in [ElAtaque.Momento.ENCIMA, ElAtaque.Momento.BETO, ElAtaque.Momento.RAMON, ElAtaque.Momento.ADENTRO]:
		_empezar()
		await _esperar(0.5)
		await _tecla(KEY_SPACE)
		await _hasta(func() -> bool: return _jugador.libre, 6.0)
		_a._se_adelanto = true
		await _esperar(0.5)
		_a._intento += 1
		_a._pelear_desde(parte)
		await _esperar(1.5)
		(_jugador as Combatiente).herir(500.0, Vector3.ZERO)
		await _esperar(7.0)
		_revisar("9. cae en la parte %d y sigue en esa (%s)" % [parte, _jugador.global_position], (_jugador as Combatiente).en_pie() and _jugador.libre and _a.momento == parte and _a.peleando() and not _a._ataque.vivos.is_empty())


func _espacio() -> void:
	_empezar()
	await _esperar(0.5)
	await _tecla(KEY_SPACE)
	await _hasta(func() -> bool: return _jugador.libre, 6.0)
	_a._se_adelanto = true
	await _esperar(0.5)
	_a._intento += 1
	_a._quedarse_solo()
	await _esperar(0.5)
	await _tecla(KEY_SPACE)
	_revisar("10. con Espacio llega al final", await _hasta(func() -> bool: return _a.terminado, 5.0))
