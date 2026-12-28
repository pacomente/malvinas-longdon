extends Prueba
## "Los que quedan", escena 4, jugada entera con teclas simuladas. Partes: entera, clavado, cae, espacio.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_defensa.tscn [-- parte...]

const ESCENA := "res://escenas/la_defensa.tscn"

var _a: LaDefensa
var _bot: JugarDefensa
var _dichas: Array[String] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	var partes := {"entera": _entera, "clavado": _clavado, "cae": _cae, "espacio": _espacio}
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
	_a = _escena as LaDefensa
	_a._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append("%s: %s" % [quien, texto])
			print("      %.0f %s: %s" % [_tiempo, quien, texto]))
	_bot = JugarDefensa.new()
	add_child(_bot)


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()


func _dijo(que: String) -> bool:
	return _dichas.any(func(d: String) -> bool: return d.contains(que))


func _en_la_parte(cual: LaDefensa.Parte, segundos: float) -> bool:
	return await _hasta(func() -> bool: return _a.momento >= cual, segundos)


func _entera() -> void:
	_empezar()
	var desde := _tiempo
	_bot.empezar(_a)
	_revisar("1. Sosa decide ir a buscarlo", await _hasta(func() -> bool: return _dijo("Voy igual. Vos cubrime."), 30.0))
	_revisar("1. y Martín queda libre en su pozo", await _hasta(func() -> bool: return _jugador.libre, 10.0) and _jugador.global_position.distance_to(_a._pozo) < 0.6)
	print("   en ", _jugador.global_position, " pozo ", _a._pozo, " tierra ", _a._ataque.suelo_en(Vector3(-9.0, 0, -3.0)), " y ", _a._ataque.suelo_en(Vector3(-7.0, 0, -3.5)), " ", _a._beto.visible, _a._quebrado.visible)
	_revisar("2. Beto no está, y la tierra tapa la trinchera", not _a._beto.visible and not _a._quebrado.visible and _a._ataque.suelo_en(Vector3(-9.0, 0, -3.0)) - _a._ataque.suelo_en(Vector3(-5.5, 0, -3.2)) > 0.6)
	_revisar("2. Sosa cruza y llega", await _en_la_parte(LaDefensa.Parte.TIERRA, 150.0) and _a._sosa.global_position.distance_to(_a._en_el_suelo(LaDefensa.CRUCE[-1])) < 0.6)
	print("   a los %.0f s" % (_tiempo - desde))
	_revisar("3. lo encuentra vivo", await _hasta(func() -> bool: return _dijo("¡Respira!"), 6.0))
	_revisar("3. Martín ocupa el puesto de Sosa", await _hasta(func() -> bool: return _se_ve_objetivo("Sosa está sacando a Beto. Que no se le acerquen"), 20.0) and _jugador.global_position.distance_to(_a._en_el_suelo(LaDefensa.PUESTO_DE_SOSA)) < 2.2)
	print("   en ", _jugador.global_position, " puesto ", _a._en_el_suelo(LaDefensa.PUESTO_DE_SOSA))
	await _hasta(func() -> bool: return _a._cavado > 3.0 and not _a._acosado, 60.0)
	await _esperar(0.7)
	_revisar("3. Sosa cava con las manos, sin el fusil", _a._sosa._manos.fuerza > 0.9 or _a._acosado)
	_revisar("3. Ramón avisa por la derecha", await _hasta(func() -> bool: return _dijo("se vienen por la derecha"), 120.0))
	_revisar("3. lo saca", await _en_la_parte(LaDefensa.Parte.BETO, 150.0) and _dijo("¡Ya sale"))
	print("   a los %.0f s" % (_tiempo - desde))
	_revisar("4. Beto aparece sentado, y no escucha", await _hasta(func() -> bool: return _dijo("No te escucho"), 15.0) and _a._quebrado.visible)
	_revisar("4. mientras tanto a Martín no lo pueden tocar", (_jugador as Combatiente).invulnerable and not _jugador.libre)
	_revisar("4. la charla llega entera", await _hasta(func() -> bool: return _dijo("Pero no así."), 40.0) and _dijo("Que no se levante"))
	_revisar("5. empieza la última, con pocas balas", await _hasta(func() -> bool: return _a.momento == LaDefensa.Parte.ULTIMA and _jugador.libre, 20.0) and (_jugador as Combatiente).reserva <= LaDefensa.RESERVA)
	print("   a los %.0f s" % (_tiempo - desde))
	_revisar("5. los tres vuelven a pelear: Sosa tira", await _hasta(func() -> bool: return _a._sosa._tirados > 3, 40.0))
	_revisar("5. acá no se rinde nadie", await _hasta(func() -> bool: return _dijo("no se rinde nadie"), 60.0))
	_revisar("5. Beto le tira un cargador", await _hasta(func() -> bool: return _dijo("¡MARTÍN! ¡TOMÁ!") or _dijo("¡AHÍ VA OTRO!"), 50.0))
	_revisar("5. los ingleses se van", await _hasta(func() -> bool: return _dijo("Se están yendo"), 60.0))
	var nadie := true
	for b in _a._ataque.vivos:
		nadie = nadie and b.estado != Infante.Estado.ASOMADO
	_revisar("5. y nadie tira más", nadie)
	_revisar("6. se nombran, y Beto tarda", await _hasta(func() -> bool: return _dijo("¡Acá, acá!"), 60.0) and _dijo("Sosa: Acá.") and _dijo("Ramón: Acá estoy."))
	_revisar("6. termina y sigue en el repliegue", await _hasta(func() -> bool: return (_a.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 40.0) and _a._pantalla._siguiente == LaDefensa.SIGUE)
	_revisar("6. con el título", _titulo.text == "Todavía eran cuatro.")
	print("dura %.0f segundos" % (_tiempo - desde))


## Espera adelantar y deja a Martín libre en la primera parte.
func _saltar_a_la_pelea() -> void:
	_empezar()
	await _esperar(0.5)
	await _tecla(KEY_SPACE)
	await _hasta(func() -> bool: return _jugador.libre, 8.0)


## Si Martín no tira, Sosa no pasa. Un tiro cerca de ellos lo deja seguir; uno al cielo, no.
func _clavado() -> void:
	await _saltar_a_la_pelea()
	_revisar("7. con Espacio, Martín se mueve enseguida", _jugador.libre)
	(_jugador as Combatiente).invulnerable = true
	await _hasta(func() -> bool: return _a._le_pueden_tirar(), 5.0)
	await _esperar(1.0)
	var iba := _a._cruzo
	await _esperar(8.0)
	_revisar("7. sin que lo cubran no avanza (%.2f m)" % (_a._cruzo - iba), _a._cruzo - iba < 0.1)
	_revisar("7. y lo pide", await _hasta(func() -> bool: return _dijo("Cubrime, Martín") or _dijo("Así no paso"), 12.0))
	iba = _a._cruzo
	_jugador.paso_un_tiro.emit(_jugador.global_position, _jugador.global_position + Vector3(0, 60, -5))
	await _esperar(1.0)
	_revisar("7. un tiro al cielo no sirve", _a._cruzo - iba < 0.05)
	for b in _a._ataque.vivos:
		if b.global_position.x < LaDefensa.LADO_DE_SOSA:
			_jugador.paso_un_tiro.emit((_jugador as Combatiente).pecho(), b.global_position + Vector3(0.8, 1.2, 0))
			break
	await _esperar(1.2)
	_revisar("7. uno cerca de ellos, sí (%.2f m)" % (_a._cruzo - iba), _a._cruzo - iba > 0.2)


## Cuando cae, vuelve a la parte en la que estaba.
func _cae() -> void:
	for parte: LaDefensa.Parte in [LaDefensa.Parte.SOSA, LaDefensa.Parte.TIERRA, LaDefensa.Parte.ULTIMA]:
		await _saltar_a_la_pelea()
		_a._intento += 1
		_a._pelear_desde(parte)
		await _esperar(1.5)
		(_jugador as Combatiente).herir(500.0, Vector3.ZERO)
		await _esperar(7.0)
		_revisar("8. cae en la parte %d y sigue en esa (%s)" % [parte, _jugador.global_position], (_jugador as Combatiente).en_pie() and _jugador.libre and _a.momento == parte and _a.peleando() and not _a._ataque.vivos.is_empty())
		_revisar("8. Sosa hace lo que toca", _a._sosa_hace == {LaDefensa.Parte.SOSA: LaDefensa.Sosa.CRUZA, LaDefensa.Parte.TIERRA: LaDefensa.Sosa.CAVA, LaDefensa.Parte.ULTIMA: LaDefensa.Sosa.PELEA}[parte])


func _espacio() -> void:
	await _saltar_a_la_pelea()
	_a._intento += 1
	_a._pelear_desde(LaDefensa.Parte.BETO)
	await _esperar(1.5)
	await _tecla(KEY_SPACE)
	_revisar("9. con Espacio la charla con Beto se saltea", await _hasta(func() -> bool: return _a.momento == LaDefensa.Parte.ULTIMA and _jugador.libre, 6.0))
	_a._intento += 1
	_a._cerrar_la_escena()
	await _esperar(1.5)
	await _tecla(KEY_SPACE)
	_revisar("9. y llega al final", await _hasta(func() -> bool: return _a.terminado, 6.0))
