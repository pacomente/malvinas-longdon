extends Prueba
## "Los que quedan", escena 5, con teclas simuladas: la vuelta al reparo, Beto, Sosa, la búsqueda de Ramón, la lata, la galleta y la radio.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_companeros.tscn [-- entera | espacio | lugar]

const ESCENA := "res://escenas/los_companeros.tscn"

var _c: LosCompaneros
var _bot := JugarCompaneros.new()
var _dichas: Array[String] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bot)
	var pide := OS.get_cmdline_user_args()
	if pide.is_empty() or "entera" in pide:
		await _entera()
	if pide.is_empty() or "espacio" in pide:
		await _con_espacio()
	if pide.is_empty() or "lugar" in pide:
		await _lugar()
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


func _empezar(juega: bool) -> void:
	_abrir(ESCENA)
	_c = _escena as LosCompaneros
	_bot.c = _c
	_bot.anda = juega
	_bot._para = -1
	_dichas.clear()
	_c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append("%s: %s" % [quien, texto]))


func _entera() -> void:
	_empezar(true)
	var desde := _tiempo
	await _esperar(0.3)
	_revisar("empieza en silencio, sin poder moverse", _c.parte == LosCompaneros.Parte.SILENCIO and not _jugador.libre)
	_revisar("Sosa los llama", await _hasta(func() -> bool: return _dichas.has("Sosa: ¡Vengan! ¡Atrás, donde la lata!"), 40.0))
	_revisar("Martín se levanta del pozo", await _hasta(func() -> bool: return _jugador.libre, 20.0) and _jugador.global_position.z < 1.0)
	_revisar("llega caminando y se sienta con Beto", await _hasta(func() -> bool: return _dichas.has("Beto: ¿ESTOY GRITANDO?"), 40.0))
	_revisar("Ramón no está en el reparo", _c._gente["Ramón"].global_position.x > 6.0)
	_revisar("cuando Martín le habla, Beto no lo oye y nosotros tampoco", await _hasta(func() -> bool: return Sonidos._sordera > 0.9, 40.0))
	_revisar("y le lee la boca", await _hasta(func() -> bool: return _dichas.has("Beto: Eso lo dije yo."), 20.0) and _dichas.has("Martín: Tenemos que volver."))
	_revisar("Sosa cuenta tres", await _hasta(func() -> bool: return _dichas.has("Sosa: Nueve cargadores. Dos granadas. Tres tipos."), 40.0))
	_revisar("hay que ir a buscar a Ramón", await _hasta(func() -> bool: return _c.parte == LosCompaneros.Parte.RAMON and _jugador.libre, 60.0))
	_revisar("llega por adentro de la trinchera", await _hasta(func() -> bool: return _dichas.has("Martín: Ramón."), 60.0) and _jugador.global_position.x > 7.5 and _jugador.global_position.y < -0.9)
	_revisar("Ramón no contesta", await _hasta(func() -> bool: return _c._fusil.habilitado, 40.0) and _dichas.all(func(d: String) -> bool: return not d.begins_with("Ramón:")))
	_revisar("se ven los que levantan a los suyos", _c._camillas.any(func(n: Node3D) -> bool: return n.global_position.distance_to(_jugador.global_position) < 40.0))
	_revisar("Martín le saca el fusil", await _hasta(func() -> bool: return not _c._fusil_de_ramon.visible, 40.0))
	var callado := _tiempo
	_revisar("se sienta al lado", await _hasta(func() -> bool: return _c._gente["Martín"].visible and _c._gente["Martín"].global_position.distance_to(_c._gente["Ramón"].global_position) < 1.0, 20.0))
	_revisar("y recién después de un rato Ramón habla", await _hasta(func() -> bool: return _dichas.has("Ramón: Los están juntando."), 40.0) and _tiempo - callado > 10.0)
	_revisar("vuelven los dos al reparo", await _hasta(func() -> bool: return _c.parte == LosCompaneros.Parte.LATA, 90.0) and _c._gente["Ramón"].global_position.x < 3.5)
	_revisar("la lata está casi apagada", _c._brasas.vivas < 0.05)
	_revisar("Martín la destapa y sopla hasta que prende", await _hasta(func() -> bool: return _dichas.has("Beto: Mirala. Enterrada y prendida. Como yo."), 60.0) and _c._brasas.vivas > 0.4)
	_revisar("Ramón tiene su pedazo de galleta en la mano", await _hasta(func() -> bool: return _c._llevan.any(func(l: Array) -> bool: return l[0] == "Ramón"), 60.0))
	await _esperar(0.5)
	for l: Array in _c._llevan:
		_revisar("  el pedazo de %s está en su mano" % l[0], (l[2] as Node3D).global_position.distance_to(_c._gente[l[0]].cuerpo.muneca("r").origin) < 0.16)
	_revisar("Ramón no contesta y Sosa lo cuida", await _hasta(func() -> bool: return _dichas.has("Sosa: Ramón lo está pensando."), 90.0))
	_revisar("la radio llama y Sosa contesta que son cuatro", await _hasta(func() -> bool: return _dichas.has("Sosa: Acá puesto tres. Somos cuatro. Cambio."), 90.0))
	_revisar("Sosa tiene el tubo en la mano", _c._tubo.global_position.distance_to(_c._gente["Sosa"].cuerpo.muneca("r").origin) < 0.3)
	_revisar("Ramón se queda", await _hasta(func() -> bool: return _dichas.has("Ramón: Yo me quedo."), 60.0))
	_revisar("termina y sigue en la decisión", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 40.0) and _c._pantalla._siguiente == LosCompaneros.LA_DECISION)
	_revisar("con el título", _titulo.text == "Ramón no se levantó.")
	var faltan := _c._dialogo.tabla.ids().filter(func(id: String) -> bool: return id.begins_with("co_") and not _dichas.any(func(d: String) -> bool: return d.ends_with(": " + String(_c._dialogo.tabla.filas(id)[0]["texto"]))))
	_revisar("se dijeron todas las líneas %s" % [faltan], faltan.is_empty())
	print("dura %.0f segundos" % (_tiempo - desde))


## Con Espacio se llega enseguida a cada tramo que se juega, y al final.
func _con_espacio() -> void:
	_empezar(true)
	var desde := _tiempo
	var apretadas := 0
	while not _c.terminado and _tiempo - desde < 200.0:
		await _esperar(1.0)
		if not _jugador.libre:
			await _tecla(KEY_SPACE)
			apretadas += 1
	_revisar("con Espacio también llega al final (%.0f s)" % (_tiempo - desde), _c.terminado and apretadas > 4)


## Hasta dónde se puede caminar, y que del pozo se sale.
func _lugar() -> void:
	_empezar(false)
	await _hasta(func() -> bool: return _c._fusil_de_ramon != null, 5.0)
	_c._apurado = true
	await _hasta(func() -> bool: return _jugador.libre, 30.0)
	for donde in LosCompaneros.VUELTA:
		await _caminar_hasta(Vector3(donde.x, 0, donde.y))
	_revisar("del pozo se vuelve derecho al reparo (%.1f)" % _jugador.global_position.z, _jugador.global_position.z > 3.6)
	await _poner_en(_c._piso(8.2, -3.5, 0.05))
	await _caminar_hasta(Vector3(8.2, 0, -9.0))
	_revisar("no se puede salir para el lado de los británicos (%.1f)" % _jugador.global_position.z, _jugador.global_position.z > -5.8)
	await _poner_en(_c._piso(8.2, -3.5, 0.05))
	await _caminar_hasta(Vector3(14.0, 0, -2.0))
	_revisar("ni seguir de largo (%.1f)" % _jugador.global_position.x, _jugador.global_position.x < 9.7)


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
