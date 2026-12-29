extends Prueba
## "Los que quedan", escena 7, con teclas simuladas: de punta a punta con cada cosa que se pudo elegir en la 6, y hasta el repliegue.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_amanecer.tscn [-- quedarse_beto | rastra_ramon | carta_nadie | nada_nada | espacio | lugar | repliegue | cocina]

const ESCENA := "res://escenas/el_amanecer.tscn"
const TODAS: Array[String] = ["quedarse_beto", "rastra_ramon", "carta_nadie", "nada_nada", "espacio", "lugar", "repliegue", "cocina"]

var _c: ElAmanecer
var _bot := JugarAmanecer.new()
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


func _empezar(como: String, cubrio: String) -> void:
	Decisiones.guardar(Decisiones.COMO_LO_ACOMPANO, como if como != "Nada" else "")
	Decisiones.guardar(Decisiones.A_QUIEN_CUBRIO, cubrio if cubrio != "Nada" else "")
	Decisiones.guardar(Decisiones.HABLO_DE_LAURA, {"Rastra": "Llevaron", "Carta": "Vecina"}.get(como, ""))
	Decisiones.viene_del_amanecer = false
	_abrir(ESCENA)
	_c = _escena as ElAmanecer
	_bot.c = _c
	_bot.anda = true
	_bot._para = -1
	_dichas.clear()
	_c._dialogo.linea.connect(func(_quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append(texto))


func _dijo(id: String) -> bool:
	return _dichas.has(String(_c._dialogo.tabla.filas(id)[0]["texto"]))


func _entera(como: String, cubrio: String) -> void:
	_empezar(como, cubrio)
	var desde := _tiempo
	var va := "%s y %s: " % [como, cubrio]
	_revisar(va + "Sosa lo despierta y dice que pararon", await _hasta(func() -> bool: return _dijo("am_despierta_4"), 40.0))
	_revisar(va + "camina y mira la lata, el pozo y la cruz", await _hasta(func() -> bool: return _c._vistas == 3, 90.0) and _dijo("am_lata_2") and _dijo("am_pozo_3") and _dijo("am_cruz_4"))
	_revisar(va + "se sienta con los otros", await _hasta(func() -> bool: return _c.rato == ElAmanecer.Rato.LOS_CUATRO, 30.0) and _c._gente["Martín"].visible)
	_revisar(va + "Beto vuelve a oír", await _hasta(func() -> bool: return _dijo("am_oye_4"), 40.0))
	_revisar(va + "Sosa cuenta", await _hasta(func() -> bool: return _dijo("am_somos_3"), 60.0))
	var mal: Array[String] = []
	for id: String in _c._dialogo.tabla.ids():
		if id.begins_with("am_") and id != "am_mama_1" and not id.begins_with("am_nombre") and not id.begins_with("am_foto") and not id.begins_with("am_laura") and _dijo(id) != _toca(id, como, cubrio):
			mal.append(id)
	_revisar(va + "se dijo lo que correspondía %s" % [mal], mal.is_empty())
	var laura: String = {"Rastra": "llevaron", "Carta": "vecina"}.get(como, "callo")
	_revisar(va + "primero saca la de Laura", await _hasta(func() -> bool: return _dijo("am_laura_%s_2" % laura), 60.0) and _c._en_la_mano.visible and _la_hoja() == ElAmanecer.LAURA)
	_revisar(va + "y Beto se acuerda de lo que le contestó", ["vecina", "llevaron", "callo"].all(func(m: String) -> bool: return _dijo("am_laura_%s_1" % m) == (m == laura)))
	_revisar(va + "saca la foto del bolsillo", await _hasta(func() -> bool: return _dijo("am_foto_1"), 50.0) and _c._en_la_mano.visible and _la_hoja() == ElAmanecer.FRENTE)
	_revisar(va + "y la da vuelta", await _hasta(func() -> bool: return _la_hoja() == ElAmanecer.DORSO, 40.0))
	_revisar(va + "se oye a la madre", await _hasta(func() -> bool: return _dijo("am_mama_1"), 50.0) and _c._musica_de_casa.playing)
	_revisar(va + "el nombre del capítulo que sigue", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Titulo") as Label).text == ElAmanecer.LO_QUE_VIENE, 30.0) and _c.terminado)
	_revisar(va + "sigue en la distancia de casa", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 20.0) and _c._pantalla._siguiente == ElAmanecer.DESPUES_DE_LA_BATALLA and Decisiones.viene_del_amanecer)
	print("dura %.0f segundos" % (_tiempo - desde))


func _la_hoja() -> Texture2D:
	return (_c._en_la_mano._hoja.get_active_material(0) as BaseMaterial3D).albedo_texture


func _toca(id: String, como: String, cubrio: String) -> bool:
	for m: String in ["quedarse", "rastra", "carta"]:
		if id.begins_with("am_" + m):
			return m == como.to_lower()
	if id.begins_with("am_por_"):
		return id.begins_with("am_por_" + cubrio.to_lower())
	return true


## Con Espacio se adelanta, pero no se saltea sacar la foto.
func _espacio() -> void:
	_empezar("Rastra", "Beto")
	var desde := _tiempo
	while not _c._pide_e and _tiempo - desde < 120.0:
		await _esperar(0.8)
		if not _jugador.libre and not _c._pide_e:
			await _tecla(KEY_SPACE)
	_bot.anda = false
	for i in 4:
		await _tecla(KEY_SPACE)
		await _esperar(0.5)
	_revisar("Espacio no saca la foto por uno", _c._pide_e and not _c._en_la_mano.visible)
	_bot.anda = true
	while not _c.terminado and _tiempo - desde < 220.0:
		await _esperar(0.8)
		if not _jugador.libre and not _c._pide_e:
			await _tecla(KEY_SPACE)
	_revisar("y salteando también llega al final (%.0f s)" % (_tiempo - desde), _c.terminado)


## Se puede llegar a la cruz también por la izquierda, y no se sale del reparo.
func _lugar() -> void:
	_empezar("Rastra", "Beto")
	_bot.anda = false
	await _hasta(func() -> bool: return _jugador.libre and _c.rato == ElAmanecer.Rato.LO_QUE_QUEDO, 60.0)
	for punto: Vector3 in [Vector3(-1.2, 0, 6.6), Vector3(-1.2, 0, 5.3), Vector3(-1.35, 0, 4.0)]:
		await _caminar_hasta(punto)
		print("  llegó a %s" % _jugador.global_position)
	_revisar("a la cruz se llega también por la izquierda", Vector2(_jugador.global_position.x, _jugador.global_position.z).distance_to(ElAmanecer.LA_CRUZ) < 1.6)
	for datos: Array in [[Vector3(-1.9, 0, 9.0), Vector3(-9, 0, 9), "a la izquierda"], [Vector3(-1.9, 0, 9.0), Vector3(-1.9, 0, 18), "para atrás"], [Vector3(1.0, 0, 9.0), Vector3(12, 0, 9), "a la derecha"]]:
		_jugador.libre = true
		await _poner_en(_c._piso(datos[0].x, datos[0].z, 0.05))
		await _caminar_hasta(datos[1])
		_revisar("no se sale %s (%s)" % [datos[2], _jugador.global_position], _jugador.global_position.x > -3.5 and _jugador.global_position.x < 4.2 and _jugador.global_position.z < 11.3 and _jugador.global_position.y > -3.0)


## El repliegue no vuelve a despertar a Martín si viene de acá, y sí si se entra desde el menú.
func _repliegue() -> void:
	for viene: bool in [true, false]:
		Decisiones.viene_del_amanecer = viene
		_dichas.clear()
		_abrir("res://escenas/repliegue.tscn")
		var r := _escena as Repliegue
		r._dialogo.linea.connect(func(_q: String, texto: String) -> void: _dichas.append(texto))
		var orden := String(r._dialogo.tabla.filas("orden_1")[0]["texto"])
		var despierta := String(r._dialogo.tabla.filas("despierta_1")[0]["texto"])
		_revisar("viniendo %s, llega la orden de bajar" % ("de la escena 7" if viene else "del menú"), await _hasta(func() -> bool: return _dichas.has(orden), 40.0))
		_revisar("y Sosa %s" % ("no lo despierta otra vez" if viene else "lo despierta"), _dichas.has(despierta) != viene and not Decisiones.viene_del_amanecer)


## Lo que recuerda lo oyó de verdad: la madre lo dice en la cocina de 1976, con las mismas palabras.
func _cocina() -> void:
	var antes := TablaDialogos.new("res://datos/dialogos.csv")
	var ahora := TablaDialogos.new("res://datos/dialogos_quedan.csv")
	_revisar("la madre lo dice en 1976", antes.filas("charla_4")[0]["sigue"] == "charla_5" and antes.filas("charla_5")[0]["texto"] == ahora.filas("am_mama_1")[0]["texto"])


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
