extends Prueba
## Juega la noche y la persiana del capítulo dos con teclas simuladas.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_2_noche.tscn

var _sigue := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _probar_mirando()
	await _probar_sin_mirar()
	terminar()


func _abrir_noche() -> Capitulo2Noche:
	_sigue = ""
	_abrir("res://escenas/capitulo_2_noche.tscn")
	(_escena as Capitulo).sigue.connect(func(escena: String) -> void: _sigue = escena)
	return _escena as Capitulo2Noche


## Desde la cama hasta la ventana, caminando.
func _ir_a_la_ventana(corriendo: bool) -> void:
	if corriendo:
		_apretar(KEY_SHIFT, true)
	for punto: Vector3 in [Vector3(-0.2, 0, 4.6), Vector3(-0.05, 0, 0.7), Vector3(-1.35, 0, 0.6), Vector3(-1.2, 0, -0.9)]:
		await _caminar_hasta(punto)
	if corriendo:
		_apretar(KEY_SHIFT, false)


func _apretar(tecla: Key, si: bool) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.physical_keycode = tecla
	evento.pressed = si
	Input.parse_input_event(evento)


func _probar_mirando() -> void:
	var noche := _abrir_noche()
	await _esperar(2.4)
	_revisar("1. la frenada lo despierta", (noche.get_node("Frenada") as AudioStreamPlayer3D).playing and not _jugador.libre)
	await _esperar(5.0)
	_revisar("1. se corta la luz", noche._luces.all(func(l: Light3D) -> bool: return l.light_energy < 0.01))
	await _esperar(6.0)
	_revisar("2. se levanta y se puede mover", _jugador.libre and _jugador.camara().current)
	_revisar("2. objetivo: Mirá qué pasa", _se_ve_objetivo("Mirá qué pasa"))
	_revisar("2. la persiana todavía no se usa", not noche._ventana.habilitada)
	var crujidos := [0]
	_jugador.pisada.connect(func(corriendo: bool) -> void: crujidos[0] += int(corriendo and noche._crujido.playing))
	var antes := noche.paso
	var dichos: Array[String] = []
	noche._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			dichos.append("%s: %s (%s)" % [quien, texto, "libre" if _jugador.libre else "quieto"]))
	await _ir_a_la_ventana(true)
	_revisar("2. corriendo, el piso cruje (%d)" % crujidos[0], antes == Capitulo2Noche.Paso.BUSCAR and crujidos[0] > 1)
	_revisar("3. papá habla y frena a Martín (%s)" % ", ".join(dichos), dichos == ["Papá: Alejate de la ventana. (quieto)"])
	while _caja.visible:
		await _tecla(KEY_E)
	await _esperar(0.3)
	_revisar("3. sigue libre y la persiana se puede usar", _jugador.libre and noche._ventana.habilitada)
	await _poner_en(Vector3(-0.95, 0, -1.15))
	await _mirar_a(noche._ventana.global_position)
	_revisar("4. cartel para mirar por la persiana (%s)" % _cartel.text, _cartel.visible)
	await _tecla(KEY_E)
	_revisar("4. se asoma entre las varillas", noche.asomado and noche._mirilla.visible and (noche.get_node("Vereda") as Node3D).visible)
	await _esperar(6.0)
	_revisar("4. bajan tres hombres del auto", noche._hombres.all(func(h: Personaje) -> bool: return h.visible) and noche._auto.visible)
	await _tecla(KEY_E)
	_revisar("4. E lo aparta de la ventana", not noche.asomado and _jugador.camara().current)
	await _mirar_a(noche._ventana.global_position)
	await _tecla(KEY_E)
	_revisar("4. se puede volver a asomar", noche.asomado)
	var vio_a_laura := false
	var dijo := ""
	for i in 200:
		if noche.paso != Capitulo2Noche.Paso.AFUERA:
			break
		vio_a_laura = vio_a_laura or noche._laura.visible
		if _caja.visible:
			dijo = _texto.text
		await _esperar(0.25)
	_revisar("4. Laura sale entre los hombres y se la oye (%s)" % dijo, vio_a_laura and dijo != "")
	_revisar("4. el auto se va con todos", noche._hombres.all(func(h: Personaje) -> bool: return not h.visible) and not noche._laura.visible)
	_revisar("5. silencio total", noche.paso == Capitulo2Noche.Paso.SILENCIO and AudioServer.is_bus_mute(0))
	await _esperar(7.5)
	_revisar("5. dura casi diez segundos", AudioServer.is_bus_mute(0) and _sigue == "")
	await _esperar(3.5)
	_revisar("5. y pasa a la mañana", _telon.color.a > 0.99 and _sigue.ends_with("capitulo_2_manana.tscn") and ResourceLoader.exists(_sigue))


## Si el jugador no mira, afuera pasa lo mismo y la historia sigue.
func _probar_sin_mirar() -> void:
	var noche := _abrir_noche()
	_revisar("sin mirar: al abrir vuelve el sonido", not AudioServer.is_bus_mute(0))
	await _esperar(13.5)
	await _ir_a_la_ventana(false)
	while _caja.visible:
		await _tecla(KEY_E)
	for i in 300:
		if _sigue != "":
			break
		await _esperar(0.25)
	_revisar("sin mirar: la historia llega igual a la mañana", _sigue.ends_with("capitulo_2_manana.tscn") and not noche.asomado)
