extends Prueba
## "La distancia de casa", escena 2, con teclas simuladas: de punta a punta, adelantando con Espacio y entrando desde la escena 1.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_cielo.tscn [-- entera | espacio | cadena]

const ESCENA := "res://escenas/el_cielo_en_guerra.tscn"
const TODAS: Array[String] = ["entera", "espacio", "cadena"]

var _c: ElCieloEnGuerra
var _bot := JugarCielo.new()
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


func _empezar() -> void:
	Decisiones.viene_del_amanecer = true
	_abrir(ESCENA)
	_c = _escena as ElCieloEnGuerra
	_bot.c = _c
	_dichas.clear()
	_c._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			_dichas.append([quien, texto]))


func _dijo(id: String) -> bool:
	var fila: Dictionary = _c._dialogo.tabla.filas(id)[0]
	return _dichas.has([fila["personaje"], fila["texto"]])


func _ambiente() -> Environment:
	return (_c.find_child("Ambiente") as WorldEnvironment).environment


func _entera() -> void:
	_empezar()
	var desde := _tiempo
	await _esperar(8.0)
	_revisar("arriba: el cielo puesto, el suelo escondido", _ambiente() == _c._vuelo.aire and not _c._gente["Martín"].is_visible_in_tree() and not _jugador.libre)
	var visibles := func() -> int: return range(4).filter(func(i: int) -> bool: return _c._vuelo.avion(i).is_visible_in_tree()).size()
	_revisar("salen cuatro aviones", visibles.call() == 4)
	await _vuela()
	_revisar("la música se corta y queda negro", await _hasta(func() -> bool: return _c.trecho == ElCieloEnGuerra.Trecho.SILENCIO, 330.0) and not _c._orquesta.playing and not _c._aviadores.playing and (_c.get_node("Pantalla/Telon") as ColorRect).color.a > 0.99)
	print("  a los %.1f segundos" % (_tiempo - desde))
	await _hasta(func() -> bool: return _dijo("vuelta_4"), 40.0)
	_revisar("los subtítulos se leen sobre negro", _c.get_node("Pantalla/Subtitulo").get_index() > _c.get_node("Pantalla/Telon").get_index() and (_c.get_node("Pantalla/Subtitulo") as Control).is_visible_in_tree())
	_revisar("vuelven tres", await _hasta(func() -> bool: return _c.trecho == ElCieloEnGuerra.Trecho.VUELTA, 40.0) and visibles.call() == 3)
	_revisar("a la vuelta maneja el jugador", await _hasta(func() -> bool: return _volando(), 60.0) and visibles.call() == 3 and _se_ve_objetivo("Volvé a casa") or await _hasta(func() -> bool: return _se_ve_objetivo("Volvé a casa"), 3.0))
	_revisar("Martín puede moverse", await _hasta(func() -> bool: return _jugador.libre, 170.0))
	_revisar("abajo: el aire de la tierra y la gente, y el cielo ya no está", _ambiente() != null and _ambiente() == _c._aire_de_abajo and not is_instance_valid(_c._vuelo) and _c._gente["Beto"].is_visible_in_tree() and _c._radio.is_visible_in_tree())
	_revisar("está parado en el suelo", absf(_jugador.global_position.y - _c.suelo_en(_jugador.global_position.x, _jugador.global_position.z)) < 0.6)
	_revisar("escucha las noticias", await _hasta(func() -> bool: return _dijo("noticias_5"), 60.0))
	_revisar("termina y sigue en el Atlántico Sur", await _hasta(func() -> bool: return (_c.get_node("Pantalla/Pausa/Botones/Siguiente") as Button).is_visible_in_tree(), 30.0) and _c.terminado and _c._pantalla._siguiente == ElCieloEnGuerra.EL_ATLANTICO)
	var faltan := Array(_c._dialogo.tabla.ids()).filter(func(id: String) -> bool: return (id.begins_with("cielo_") or id.begins_with("vuelta_") or id.begins_with("noticias_")) and not _dijo(id))
	_revisar("se dijeron todas las líneas de la escena %s" % [faltan], faltan.is_empty())
	_revisar("y ninguna de la escena 1", _dichas.size() == 14)
	print("dura %.0f segundos" % (_tiempo - desde))


func _volando() -> bool:
	return is_instance_valid(_c._piloto) and _c._piloto.activo


## El vuelo del jugador: teclas, las maneras de perder y el recorrido entero.
func _vuela() -> void:
	_bot.anda = false
	_revisar("el jugador maneja el avión, arriba de las nubes", await _hasta(func() -> bool: return _volando(), 60.0) and _c._vuelo.altura > 1700.0)
	if ResourceLoader.exists(ElCieloEnGuerra.AVIADORES % "halcones"):
		_revisar("se oye la grabación larga", _c._aviadores.playing and _c._aviadores.stream.get_length() > 290.0)
	await _esperar(1.0)
	var rumbo := _c._vuelo.rumbo
	_apretar(KEY_A, true)
	await _esperar(1.0)
	_apretar(KEY_A, false)
	_revisar("con A dobla a la izquierda", _c._vuelo.rumbo > rumbo + 0.05)
	var ojos := func() -> Vector3: return get_viewport().get_camera_3d().global_position
	_revisar("empieza en la cabina, con los relojes andando", ojos.call().length() < 4.0 and absf(_c._piloto._cabina.instrumentos.altura - _c._vuelo.altura * 3.281) < 200.0)
	await _tecla(KEY_V)
	_revisar("con V se ve el avión de afuera", ojos.call().length() > 12.0 and not _c._piloto._cabina.visible)
	await _tecla(KEY_V)
	_revisar("y con V vuelve a la cabina", ojos.call().length() < 4.0 and _c._piloto._cabina.visible)
	var alto := _c._vuelo.altura
	_apretar(KEY_S, true)
	await _esperar(2.0)
	_apretar(KEY_S, false)
	_revisar("con S baja", _c._vuelo.altura < alto - 60.0)
	_c._perdio = "Prueba."
	_revisar("si pierde, vuelve a empezar", await _hasta(func() -> bool: return _c._perdio == "" and _volando(), 10.0) and _c._vuelo.altura > 1700.0)
	_bot.anda = true
	_revisar("baja hasta las olas y avisan que nadie habla", await _hasta(func() -> bool: return _dijo("cielo_5") and _c._vuelo.altura < 60.0, 60.0))
	_revisar("entra al valle", await _hasta(func() -> bool: return _c._paso == 1 and _c._vuelo.tierra(_c._vuelo.lugar()) > 20.0, 90.0) and _c._piloto.sobre_el_suelo() > 3.0)
	_revisar("los compañeros no se meten en la tierra", range(4).all(func(i: int) -> bool:
		var p := _c._vuelo.lugar() + _c._vuelo.avion(i).position
		return p.y > _c._vuelo.tierra(p) + 2.0))
	var filtro := AudioServer.get_bus_effect(AudioServer.get_bus_index(RuidosVuelo.CANAL), 0) as AudioEffectLowPassFilter
	_revisar("desde la cabina, lo de afuera llega apagado", filtro.cutoff_hz < 4000.0 and Sonidos.sonando(&"respira_mascara"))
	await _tecla(KEY_V)
	_revisar("y desde afuera se oye entero", filtro.cutoff_hz > 15000.0)
	await _tecla(KEY_V)
	var misiles := [0]
	var oidos := {}
	_c._fuego.sale_misil.connect(func() -> void: misiles[0] += 1)
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer3D or n is AudioStreamPlayer:
			_anotar.call_deferred(n, oidos))
	_revisar("la batalla de alrededor se oye, y hay humo en el valle", Sonidos.sonando(&"guerra_fondo") and Sonidos._bucles[&"guerra_fondo"].volume_db > -20.0 and _c._frente._quietos.size() >= 9)
	_revisar("les tiran", await _hasta(func() -> bool: return _c._fuego.tira and _c._fuego._tiros.size() > 5, 60.0))
	_revisar("el que recibe un golpe queda dañado", await _hasta(func() -> bool: return _c._golpes > 0, 90.0) and _c._piloto.tablero.dano > 0.0)
	_revisar("sale a la bahía, con tres buques", await _hasta(func() -> bool: return _c._paso == 3 and _c._vuelo._buques.size() == 3, 200.0))
	_revisar("en el valle le tiraron dos misiles", misiles[0] >= 2)
	_revisar("en la bahía hay lanchas y un helicóptero", is_instance_valid(_c._cosas) and _c._cosas._lanchas.size() >= 6 and _c._cosas._heli.is_visible_in_tree())
	_revisar("la otra pareja le pega al segundo buque antes de que llegue el jugador", await _hasta(func() -> bool: return _c._frente._solto, 30.0) and _c._vuelo.lugar().distance_to(_c._vuelo._buques[0].get_meta("donde")) > 300.0)
	var faltan := ["rafaga_lejos", "explosion_lejos", "misil_tiran", "misil_motor", "misil_revienta", "canon_aa"].filter(func(x: String) -> bool: return not oidos.has(x))
	_revisar("se oyen el misil y los cañones %s" % [faltan], faltan.is_empty())


## Apunta qué sonido es, por el nombre del archivo.
func _anotar(n: Node, oidos: Dictionary) -> void:
	if is_instance_valid(n) and n.get("stream") != null:
		oidos[(n.get("stream") as Resource).resource_path.get_file().get_basename().rstrip("_0123456789")] = true


func _espacio() -> void:
	_empezar()
	var desde := _tiempo
	while not _c.terminado and _tiempo - desde < 500.0:
		await _esperar(0.8)
		if not _jugador.libre and (not _volando() or _c.trecho == ElCieloEnGuerra.Trecho.VUELTA):
			await _tecla(KEY_SPACE)
	_revisar("adelantando llega al final (%.0f s)" % (_tiempo - desde), _c.terminado and _ambiente() == _c._aire_de_abajo and not is_instance_valid(_c._vuelo))


## La escena 1 lleva a esta.
func _cadena() -> void:
	_revisar("la escena 1 sigue en esta, y existe", DespuesDeLaBatalla.EL_CIELO == ESCENA and ResourceLoader.exists(ESCENA))


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
