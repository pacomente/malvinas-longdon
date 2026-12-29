extends Prueba
## "Los que quedan", escena 6, con teclas simuladas: los tres modos de hablarle a Ramón y los tres finales de la explosión.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_decision.tscn [-- quedarse_ramon | rastra_beto | carta_nadie | (cualquier modo_a quién) | espacio | lugar | repliegue]

const ESCENA := "res://escenas/la_decision.tscn"
const TODAS: Array[String] = ["quedarse_ramon", "quedarse_beto", "rastra_beto", "rastra_ramon", "carta_nadie", "carta_beto", "carta_ramon", "espacio", "lugar", "repliegue"]
const DEL_MODO := {"Quedarse": "de_quedo_", "Rastra": "de_rastra_", "Carta": "de_carta_"}

var _c: LaDecision
var _bot := JugarDecision.new()
var _dichas: Array[String] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bot)
	var pide := OS.get_cmdline_user_args()
	for parte in TODAS:
		if not pide.is_empty() and parte not in pide:
			continue
		if has_method("_" + parte):
			await call("_" + parte)
		else:
			await _entera(parte.get_slice("_", 0).capitalize(), parte.get_slice("_", 1).capitalize())
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


func _empezar(juega: bool) -> void:
	Decisiones.guardar(Decisiones.COMO_LO_ACOMPANO, "")
	Decisiones.guardar(Decisiones.A_QUIEN_CUBRIO, "")
	_abrir(ESCENA)
	_c = _escena as LaDecision
	_bot.c = _c
	_bot.anda = juega
	_bot._para = -1
	_dichas.clear()
	_c._dialogo.linea.connect(func(_quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append(texto))


func _dijo(id: String) -> bool:
	return _dichas.has(String(_c._dialogo.tabla.filas(id)[0]["texto"]))


func _entera(modo: String, cubre: String) -> void:
	_bot.modo = modo
	_bot.cubre = cubre
	_empezar(true)
	var desde := _tiempo
	var va := "%s y %s: " % [modo, cubre]
	_revisar(va + "Ramón dice que se queda", await _hasta(func() -> bool: return _dijo("de_queda_5"), 60.0))
	_revisar(va + "la radio avisa que van a tirar ahí", await _hasta(func() -> bool: return _dijo("de_radio_3"), 60.0))
	_revisar(va + "Martín se queda solo con Ramón", await _hasta(func() -> bool: return _jugador.libre and _c.tramo == LaDecision.Tramo.HABLARLE, 60.0) and _c._beto.visible and not _c._gente["Beto"].visible)
	_revisar(va + "hay que elegir cómo hablarle", await _hasta(func() -> bool: return _c._eligiendo, 60.0) and _dijo("de_por_4"))
	_revisar(va + "se guarda lo que eligió", await _hasta(func() -> bool: return Decisiones.leer(Decisiones.COMO_LO_ACOMPANO) == modo, 10.0))
	_revisar(va + "cae la primera y hay que ir por uno", await _hasta(func() -> bool: return _jugador.libre and _c.tramo == LaDecision.Tramo.CAE, 90.0) and _dijo("de_cae_1"))
	_revisar(va + "Beto está lejos y de espaldas", _jugador.global_position.distance_to(_c._beto.global_position) > 4.5 and (-_c._beto.global_basis.z).dot((_jugador.global_position - _c._beto.global_position).normalized()) < 0.0)
	var corre := _tiempo
	_revisar(va + "llega a tiempo", await _hasta(func() -> bool: return _c.fue_a != "", 20.0) and _c.fue_a == cubre)
	print("tardó %.1f segundos" % (_tiempo - corre))
	_revisar(va + "se guarda a quién cubrió", await _hasta(func() -> bool: return Decisiones.leer(Decisiones.A_QUIEN_CUBRIO) == cubre, 2.0))
	_revisar(va + "Ramón quiere bajar", await _hasta(func() -> bool: return _dijo("de_pierna_4"), 90.0))
	_revisar(va + "termina y sigue en el amanecer", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 60.0) and _c._pantalla._siguiente == LaDecision.EL_AMANECER)
	_revisar(va + "con el título", _titulo.text == "Ramón quiso levantarse.")
	# Lo que tenía que decirse, y nada de los otros caminos
	var mal: Array[String] = []
	for id: String in _c._dialogo.tabla.ids():
		if not id.begins_with("de_") or id == "de_elige":
			continue
		if id in ["de_rastra_1", "de_cubre_rastra_1", "de_fue_3", "de_fue_carta_3"]:
			continue
		if _dijo(id) != _toca(id, modo, cubre):
			mal.append(id)
	_revisar(va + "se dijo lo que correspondía %s" % [mal], mal.is_empty())
	print("dura %.0f segundos" % (_tiempo - desde))


func _toca(id: String, modo: String, cubre: String) -> bool:
	for m: String in DEL_MODO:
		if id.begins_with(DEL_MODO[m]):
			return m == modo
	var suyo: String = DEL_MODO[modo].trim_prefix("de_")
	if id.begins_with("de_fue_"):
		return cubre == "Beto" and (id.trim_prefix("de_fue_").is_valid_int() or id.begins_with("de_fue_" + suyo))
	if id.begins_with("de_cubre_"):
		return cubre == "Ramon" and id.begins_with("de_cubre_" + suyo)
	if id.begins_with("de_beto_"):
		return cubre == "Ramon"
	if id.begins_with("de_nadie_"):
		return cubre == "Nadie"
	if id.begins_with("de_busca_"):
		return id == {"Beto": "de_busca_ramon", "Ramon": "de_busca_beto", "Nadie": ""}[cubre]
	return true


## Con Espacio se saltean las cinemáticas, pero no lo que hay que elegir.
func _espacio() -> void:
	_bot.modo = "Carta"
	_bot.cubre = "Ramon"
	_empezar(false)
	var desde := _tiempo
	while not _c._eligiendo and _tiempo - desde < 90.0:
		_bot.anda = _jugador.libre
		await _esperar(0.7)
		if not _jugador.libre and not _c._eligiendo:
			await _tecla(KEY_SPACE)
	_bot.anda = false
	for i in 4:
		await _tecla(KEY_SPACE)
		await _esperar(0.5)
	_revisar("Espacio no saltea la elección", _c._eligiendo and Decisiones.leer(Decisiones.COMO_LO_ACOMPANO) == "" and _c._dialogo.activo())
	_bot.anda = true
	while not _c.terminado and _tiempo - desde < 200.0:
		await _esperar(1.0)
		if not _jugador.libre and not _c._eligiendo:
			await _tecla(KEY_SPACE)
	_revisar("y salteando también llega al final (%.0f s)" % (_tiempo - desde), _c.terminado and _c.modo == "Carta" and _c.fue_a == "Ramon")


func _lugar() -> void:
	_empezar(false)
	await _esperar(0.5)
	for datos: Array in [[Vector3(-1.9, 0, 9.0), Vector3(-9, 0, 9), "a la izquierda"], [Vector3(-1.9, 0, 9.0), Vector3(-1.9, 0, 18), "para atrás"], [Vector3(1.0, 0, 9.0), Vector3(12, 0, 9), "a la derecha"]]:
		_jugador.libre = true
		await _poner_en(_c._piso(datos[0].x, datos[0].z, 0.05))
		await _caminar_hasta(datos[1])
		_revisar("no se sale %s (%s)" % [datos[2], _jugador.global_position], _jugador.global_position.x > -3.5 and _jugador.global_position.x < 4.2 and _jugador.global_position.z < 11.3 and _jugador.global_position.y > -3.0)


## En el repliegue se acuerdan de lo que eligió.
func _repliegue() -> void:
	for datos: Array in [["Quedarse", "Beto", "juntos_quedo", "aviso_beto"], ["Rastra", "Ramon", "juntos_rastra", "aviso_ramon"], ["Carta", "Nadie", "juntos_carta", ""], ["", "", "", ""]]:
		Decisiones.guardar(Decisiones.COMO_LO_ACOMPANO, datos[0])
		Decisiones.guardar(Decisiones.A_QUIEN_CUBRIO, datos[1])
		Decisiones.guardar(Decisiones.QUE_DEJO, "Fusil")
		_abrir("res://escenas/repliegue.tscn")
		var r := _escena as Repliegue
		await _esperar(0.5)
		_revisar("en el camino, Beto: '%s'" % datos[3], r._charlas.get(46.0, "") == datos[3] and (datos[3] == "" or r._dialogo.tabla.ids().has(datos[3])))
		_dichas.clear()
		r._dialogo.linea.connect(func(_q: String, texto: String) -> void: _dichas.append(texto))
		r._dialogo.cortar()
		r._poner_martin(Repliegue.BOMBARDEOS[1].y)
		r._descansar()
		await _hasta(func() -> bool: return _dichas.has("Contame algo. De tu casa."), 40.0)
		var suya := String(r._dialogo.tabla.filas(datos[2])[0]["texto"]) if datos[2] != "" else ""
		_revisar("en el descanso, Ramón: '%s'" % suya, (_dichas.has(suya) if suya != "" else not _dichas.any(func(d: String) -> bool: return d.begins_with("¿En serio") or d.begins_with("Todavía me duele de") or d.begins_with("Si me duermo"))) and _dichas.has("Contame algo. De tu casa."))


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
