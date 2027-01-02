class_name ProbarRadio
extends Prueba
## "La distancia de casa", escena 5, con teclas simuladas: jugada entera, no cubrirse, la perilla, adelantar con Espacio y la cadena.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_radio.tscn [-- entera | descubierto | perilla | espacio | cadena]

const ESCENA := "res://escenas/la_radio.tscn"
const TODAS: Array[String] = ["entera", "descubierto", "perilla", "espacio", "cadena"]
const DE_ACA: Array[String] = ["puesto", "antena", "sintonia", "foto", "mapa", "catres", "pava", "cartas"]
const R := LaRadio.Rato
## Palabra por palabra, del guion del autor.
const DEL_AUTOR: Array[String] = ["Martín: ¿Hay noticias?", "Sosa: Pocas. Las comunicaciones no están funcionando bien.", "Ramón: ¿Cuándo vamos a saber qué está pasando?", "Sosa: Cuando tengamos información confirmada.",
	"Beto: ¿Te acordás de lo que me dijiste?", "Martín: ¿Qué cosa?", "Beto: Que cuando volvieras ibas a visitar a tu vieja.", "Martín: Me acuerdo."]

var _c: LaRadio
var _dichas: Array[String] = []
var _tiempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	var pide := OS.get_cmdline_user_args()
	for parte in TODAS:
		if pide.is_empty() or parte in pide:
			await call("_" + parte)
	terminar()


func _process(delta: float) -> void:
	_tiempo += delta


func _empezar() -> JugarRadio:
	_abrir(ESCENA)
	_c = _escena as LaRadio
	_dichas.clear()
	_c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append("%s: %s" % [quien, texto]))
	var bot := JugarRadio.new()
	bot.c = _c
	_c.add_child(bot)
	return bot


func _llega(cual: R, segundos: float) -> bool:
	return await _hasta(func() -> bool: return _c.rato == cual, segundos)


func _entera() -> void:
	var bot := _empezar()
	bot.mira = ["mapa_1", "catres_1", "cartas_1", "pava_1"]
	var desde := _tiempo
	await _esperar(6.0)
	_revisar("empieza con la antena en el piso y Martín todavía no está", absf(_c._puesto.antena.rotation.z) > 1.3 and not _c._gente["Martín"].is_visible_in_tree() and not _c._gente["Beto"].is_visible_in_tree())
	_revisar("llega caminando hasta Sosa", await _llega(R.NOTICIAS, 60.0))
	_revisar("Sosa tiene el tubo en la oreja", _c._tubo.global_position.distance_to(_c._gente["Sosa"].ojos()) < 0.35)
	_revisar("sale a levantar la antena", await _llega(R.ANTENA, 40.0))
	_revisar("la levanta, ata los dos vientos y caen granadas", await _llega(R.BOMBAS, 60.0))
	await _esperar(0.5)
	_revisar("la antena quedó parada", absf(_c._puesto.antena.rotation.z) < 0.06 and _c._puesto._vientos.visible)
	_revisar("se cubre en las bolsas", await _hasta(func() -> bool: return _c.a_cubierto(), 11.0))
	_revisar("vuelve a la radio", await _llega(R.SINTONIA, 30.0) and _c.se_cubrio)
	_revisar("gira la perilla hasta que entra la emisora", await _hasta(func() -> bool: return _c.sintonizando, 30.0) and await _llega(R.CONFIRMADA, 40.0) and absf(_c.dial - LaRadio.EMISORA) < 0.03)
	_revisar("Beto llega caminando", await _llega(R.BETO, 30.0) and _c._beto_de_pie.is_visible_in_tree())
	_revisar("y se sienta junto a Martín", await _hasta(func() -> bool: return _c._gente["Beto"].is_visible_in_tree() and not _c._beto_de_pie.is_visible_in_tree(), 15.0) and _c._gente["Beto"].position.distance_to(_c._gente["Martín"].position) < 1.2)
	_revisar("sale a buscar la foto", await _llega(R.FOTO, 40.0))
	_revisar("una ráfaga se la lleva", await _hasta(func() -> bool: return _c._paso_foto == 1, 120.0))
	_revisar("y otra, hasta la mochila", await _hasta(func() -> bool: return _c._paso_foto == 2, 30.0))
	_revisar("la levanta y la mira", await _llega(R.FIN, 30.0) and await _hasta(func() -> bool: return is_instance_valid(_c._en_la_mano) and _c._en_la_mano.visible, 6.0) and not _c._puesto.foto.visible)
	_revisar("termina y sigue en el repliegue", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 40.0) and _c.terminado and _c._pantalla._siguiente == LaRadio.EL_REPLIEGUE and Decisiones.viene_del_amanecer)
	_revisar("las líneas del autor, palabra por palabra y en orden", _dichas.filter(func(d: String) -> bool: return d in DEL_AUTOR) == Array(DEL_AUTOR))
	var faltan := Array(_c._dialogo.tabla.ids()).filter(func(id: String) -> bool:
		var fila: Dictionary = _c._dialogo.tabla.filas(id)[0]
		return id.get_slice("_", 0) in DE_ACA and not _dichas.has("%s: %s" % [fila.personaje, fila.texto]))
	_revisar("se dijeron todas las de la escena %s" % [faltan], faltan.is_empty())
	print("dura %.0f segundos" % (_tiempo - desde))


func _descubierto() -> void:
	var bot := _empezar()
	bot.se_queda = true
	await _llega(R.BOMBAS, 120.0)
	_revisar("si no se cubre, vuelve a empezar", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Titulo") as Label).text.contains("parapeto"), 20.0))
	bot.se_queda = false
	_revisar("y a la segunda puede", await _llega(R.SINTONIA, 60.0) and _c.se_cubrio)


func _perilla() -> void:
	var bot := _empezar()
	await _hasta(func() -> bool: return _c.sintonizando, 200.0)
	bot.anda = false
	for k: int in [KEY_A, KEY_D, KEY_W, KEY_SHIFT]:
		_apretar(k, false)
	_c.dial = 0.30
	await _esperar(6.0)
	_revisar("fuera de la emisora no entra nada", _c.sintonizando and _c.senal() < 0.01)
	await _tecla(KEY_SPACE)
	_revisar("Espacio no la saltea", _c.sintonizando)
	var antes := _c.dial
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(200, 0)
	Input.parse_input_event(e)
	await _esperar(0.2)
	_revisar("el mouse mueve la aguja", _c.dial > antes + 0.05)
	_c.dial = LaRadio.EMISORA
	_revisar("en la emisora, sosteniéndola, entra sola", await _llega(R.CONFIRMADA, 15.0))
	_revisar("y se calla la voz", await _hasta(func() -> bool: return not Sonidos.sonando(&"radio_voces"), 2.0))


func _espacio() -> void:
	_empezar()
	var desde := _tiempo
	while not _c.terminado and _tiempo - desde < 400.0:
		await _esperar(0.8)
		await _tecla(KEY_SPACE)
	_revisar("adelantando llega al final (%.0f s)" % (_tiempo - desde), _c.terminado)


func _cadena() -> void:
	_revisar("la escena 4 sigue en esta, y existe", SanCarlos.LA_RADIO == ESCENA and ResourceLoader.exists(ESCENA))


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
