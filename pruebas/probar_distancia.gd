extends Prueba
## "La distancia de casa", escena 1, con teclas simuladas: de punta a punta, adelantando con Espacio, sin poder alejarse y siguiendo en la escena 2.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_distancia.tscn [-- entera | espacio | lugar | menu]

const ESCENA := "res://escenas/despues_de_la_batalla.tscn"
const TODAS: Array[String] = ["entera", "espacio", "lugar", "menu"]
## Lo que escribió el autor, palabra por palabra y en orden.
const DEL_AUTOR: Array[Array] = [["Beto", "Martín... ¿estás bien?"], ["Martín", "Sí. ¿Vos?"], ["Beto", "Estoy acá. Eso es lo importante."], ["Sosa", "Tenemos que mantenernos juntos. Nadie se separa del grupo."], ["Martín", "Ramón, ¿qué te pasa?"], ["Ramón", "Nada... estoy pensando."]]

var _c: DespuesDeLaBatalla
var _bot := JugarDistancia.new()
var _dichas: Array[Array] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bot)
	var pide := OS.get_cmdline_user_args()
	for parte in TODAS:
		if pide.is_empty() or parte in pide:
			await call("_" + parte)
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


func _empezar(del_amanecer: bool) -> void:
	Decisiones.viene_del_amanecer = del_amanecer
	_abrir(ESCENA)
	_c = _escena as DespuesDeLaBatalla
	_bot.c = _c
	_bot.anda = true
	_bot.quiere = JugarDistancia.RECORRIDO.keys()
	_dichas.clear()
	_c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append([quien, texto]))


func _dijo(id: String) -> bool:
	var fila: Dictionary = _c._dialogo.tabla.filas(id)[0]
	return _dichas.has([fila["personaje"], fila["texto"]])


func _entera() -> void:
	_empezar(true)
	var desde := _tiempo
	_revisar("empieza en negro", (_c.get_node("Pantalla/Telon") as ColorRect).color.a > 0.99)
	_revisar("viniendo del amanecer no repite el nombre del capítulo", not await _hasta(func() -> bool: return _c.tiempo == DespuesDeLaBatalla.Tiempo.PAISAJE and _con_nombre(), 5.0))
	_revisar("el jugador recupera el control", await _hasta(func() -> bool: return _jugador.libre, 110.0))
	print("  a los %.0f segundos" % (_tiempo - desde))
	_revisar("las líneas del autor, todas y en orden", _dichas == DEL_AUTOR)
	_revisar("recorre, habla con los tres y mira las cuatro cosas", await _hasta(func() -> bool: return _c._hablo == 3 and _c._vistas.size() == 4, 200.0))
	_revisar("Sosa los llama y se sienta con Beto", await _hasta(func() -> bool: return _dijo("juntarse_1") and _c._gente["Martín"].visible and not _jugador.libre, 60.0))
	_revisar("pasa el avión", await _hasta(func() -> bool: return _dijo("avion_4"), 60.0))
	var faltan := Array(_c._dialogo.tabla.ids()).filter(func(id: String) -> bool: return not _dijo(id) and not (id.begins_with("cielo_") or id.begins_with("vuelta_") or id.begins_with("noticias_")))
	_revisar("se dijeron todas las líneas %s" % [faltan], faltan.is_empty())
	_revisar("termina y sigue en la escena 2", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 30.0) and _c.terminado and _c._pantalla._siguiente == DespuesDeLaBatalla.EL_CIELO)
	print("dura %.0f segundos" % (_tiempo - desde))


func _con_nombre() -> bool:
	return (_c.get_node("Pantalla/Titulo") as Label).text == DespuesDeLaBatalla.EL_CAPITULO


func _menu() -> void:
	_empezar(false)
	_revisar("desde el menú muestra el nombre del capítulo", await _hasta(_con_nombre, 5.0))


## Adelantando todo, y hablando solo con los tres: los objetos no son obligatorios.
func _espacio() -> void:
	_empezar(false)
	_bot.quiere = ["Beto", "Sosa", "Ramón", "juntarse"]
	var desde := _tiempo
	while not _c.terminado and _tiempo - desde < 200.0:
		await _esperar(0.8)
		if not _jugador.libre:
			await _tecla(KEY_SPACE)
	_revisar("adelantando llega al final (%.0f s)" % (_tiempo - desde), _c.terminado and _c._vistas.is_empty())


func _lugar() -> void:
	_empezar(true)
	_bot.anda = false
	var desde := _tiempo
	while not _jugador.libre and _tiempo - desde < 120.0:
		await _esperar(0.8)
		if not _jugador.libre:
			await _tecla(KEY_SPACE)
	for datos: Array in [[Vector2(-4.4, -4.5), Vector3(-20, 0, -4.5), "a la izquierda"], [Vector2(1.0, -4.0), Vector3(20, 0, -4.0), "a la derecha"], [Vector2(-0.6, 2.4), Vector3(-0.6, 0, 20), "para el monte"], [Vector2(-0.6, -5.0), Vector3(-0.6, 0, -30), "para el pueblo"]]:
		_jugador.libre = true
		await _poner_en(_c._piso(datos[0].x, datos[0].y, 0.05))
		await _caminar_hasta(datos[1])
		var p := _jugador.global_position
		_revisar("no se separa del grupo %s (%s)" % [datos[2], p], p.x > -7.3 and p.x < 4.3 and p.z < 4.1 and p.z > -8.5 and absf(p.y - _c.suelo_en(p.x, p.z)) < 0.6)


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
