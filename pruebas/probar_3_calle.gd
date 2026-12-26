extends Prueba
## Juega la calle, Elvira y la vuelta del capítulo tres con teclas simuladas. Con un número, solo esa parte.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_3_calle.tscn -- [0 a 4]

const BANDERA := Vector3(1.15, 0.9, -2.5)
const CAJA := Vector3(5.0, 0.4, -2.55)

var _sigue := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var antes := [Decisiones.leer(Decisiones.VIO_LA_VERDAD), Decisiones.leer(Decisiones.MOSTRO_LA_FOTO)]
	var args := OS.get_cmdline_user_args()
	var partes: Array[Callable] = [_probar_fiesta, _probar_elvira.bind("Conto", 0), _probar_elvira.bind("Nego", 1), _probar_elvira.bind("", 2), _probar_vuelta]
	for i in partes.size():
		if args.is_empty() or args[0] == str(i):
			await partes[i].call()
	Decisiones.guardar(Decisiones.VIO_LA_VERDAD, antes[0])
	Decisiones.guardar(Decisiones.MOSTRO_LA_FOTO, antes[1])
	terminar()


func _abrir_calle() -> Capitulo3Calle:
	_sigue = ""
	_abrir("res://escenas/capitulo_3_calle.tscn")
	(_escena as Capitulo).sigue.connect(func(escena: String) -> void: _sigue = escena)
	return _escena as Capitulo3Calle


func _volumen() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Festejo.BUS))


func _probar_fiesta() -> void:
	var tabla := TablaDialogos.new("res://datos/dialogos_3.csv")
	_revisar("la tabla del capítulo 3 no tiene errores", tabla.errores.is_empty())
	var calle := _abrir_calle()
	await _esperar(4.0)
	_revisar("2. sale a la calle y se puede mover", _jugador.libre and _se_ve_objetivo("Festejá con el barrio"))
	_revisar("2. doce vecinos animados", calle._festejo._animadores.size() == 12 and calle._festejo._animadores.all(func(a: AnimationPlayer) -> bool: return a.is_playing()))
	var fondo := calle._festejo.find_children("*", "MultiMeshInstance3D", false, false)
	_revisar("2. la gente del fondo no hace sombra", fondo.size() == 10 and fondo.all(func(m: MultiMeshInstance3D) -> bool: return m.cast_shadow == 0))
	_revisar("2. fiesta a todo volumen", _volumen() > -0.5)
	await _caminar_hasta(Vector3(1.2, 0, -3.3))
	await _mirar_a(BANDERA)
	_revisar("2. cartel: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Agitar la bandera"))
	await _tecla(KEY_E)
	await _esperar(2.0)
	_revisar("2. la bandera queda en la mano", calle._bandera.get_parent() == _jugador.camara())
	await _esperar(6.0)
	_revisar("2. y después vuelve a su lugar", calle._bandera.get_parent() == calle and calle.hechos.has("bandera"))
	await _caminar_hasta(Vector3(4.6, 0, -3.4))
	await _mirar_a(CAJA)
	_revisar("2. cartel: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Tirar papelitos"))
	await _tecla(KEY_E)
	_revisar("2. tira papelitos", (calle.get_node("Punado") as GPUParticles3D).emitting and calle.hechos.has("papelitos"))
	# Del cordón a la calle, caminando
	await _caminar_hasta(Vector3(3.2, 0, -5.4))
	_revisar("2. baja el cordón caminando (%.2f)" % _jugador.global_position.y, _jugador.global_position.y < -0.28 and _jugador.global_position.z < -4.7)
	await _caminar_hasta(Vector3(2.75, 0, -5.0))
	await _mirar_a((calle.get_node("Abrazo") as Node3D).global_position + Vector3(0, 1.2, 0))
	_revisar("2. cartel: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Abrazar al vecino"))
	await _tecla(KEY_E)
	await _esperar(1.2)
	_revisar("2. abraza al vecino", calle._camara_guion.current)
	await _esperar(3.0)
	_revisar("2. y sigue libre", _jugador.libre and _jugador.camara().current)
	_revisar("2. con los tres gestos, el objetivo lleva a Elvira", _se_ve_objetivo("Acercate a Elvira"))
	var canto := ""
	for i in 60:
		if _caja.visible:
			canto = _nombre.text + ": " + _texto.text
			break
		await _esperar(0.25)
	_revisar("2. se oye un cántico (%s)" % canto, canto.begins_with("La gente"))
	await _caminar_hasta(Vector3(3.2, 0, -4.8))
	_revisar("2. vuelve a subir el cordón", await _subir_el_cordon())


func _subir_el_cordon() -> bool:
	await _caminar_hasta(Vector3(3.2, 0, -3.6))
	return _jugador.global_position.y > -0.22


func _probar_elvira(dijo: String, contesta: int) -> void:
	Decisiones.guardar(Decisiones.VIO_LA_VERDAD, dijo)
	Decisiones.guardar(Decisiones.MOSTRO_LA_FOTO, "")
	var calle := _abrir_calle()
	var dichos: Array[String] = []
	calle._dialogo.linea.connect(func(quien: String, texto: String) -> void:
		if texto != "":
			dichos.append(quien + ": " + texto))
	await _esperar(3.0)
	await _poner_en(Vector3(4.9, -0.3, -5.0))
	var antes := _volumen()
	await _caminar_hasta(Vector3(6.3, 0, -5.0))
	await _caminar_hasta(Vector3(8.0, 0, -5.3))
	var cerca := _volumen()
	_revisar("3. al acercarse la fiesta baja (%.0f a %.0f dB)" % [antes, cerca], cerca < antes - 4.0)
	_apretar(KEY_W, false)
	await _caminar_hasta(Vector3(8.6, 0, -6.2))
	await _esperar(1.0)
	_revisar("3. al lado de Elvira solo queda la respiración", calle.paso == Capitulo3Calle.Paso.ELVIRA and _volumen() < -60.0 and calle._respiracion.playing and calle._respiracion.volume_db > -8.0)
	await _esperar(1.5)
	var primera: String = {"Conto": "Vos fuiste el único que me dijo algo.", "Nego": "Vos dormías esa noche, ¿no?", "": "Aquella mañana miraste para abajo. Yo te vi."}[dijo]
	_revisar("3. si %s, Elvira dice: %s" % [dijo if dijo else "no eligió nada", primera], dichos.front() == "Elvira: " + primera)
	while not _opciones.visible:
		await _tecla(KEY_E)
	_revisar("3. tres respuestas", _renglones() == 3)
	await _tecla([KEY_1, KEY_2, KEY_3][contesta])
	_revisar("3. queda guardado si mostró la foto", Decisiones.leer(Decisiones.MOSTRO_LA_FOTO) == ("Si" if contesta == 0 else "No"))
	if contesta == 0:
		await _esperar(2.0)
		_revisar("3. le muestra la foto", (calle.get_node("FotoDeMartin") as Node3D).visible)
	for i in 80:
		if calle.paso == Capitulo3Calle.Paso.IRSE and _caja.visible:
			break
		await _esperar(0.25)
	_revisar("3. papá viene a buscarlo: %s" % dichos.back(), dichos.back() == "Papá: Vamos, Martín. Ahora." and calle._papa.visible and _volumen() < -60.0)
	_revisar("3. Elvira %s la línea de la foto" % ("dice" if contesta == 0 else "no dice"), dichos.has("Elvira: Guardala. Que alguien más la tenga.") == (contesta == 0))
	await _tecla(KEY_E)
	await _esperar(0.3)
	_revisar("3. la fiesta vuelve de golpe", _volumen() > -0.5)
	await _esperar(10.0)
	_revisar("3. y pasa a la vuelta", _telon.color.a > 0.99 and _sigue.ends_with("capitulo_3_vuelta.tscn") and ResourceLoader.exists(_sigue))


func _probar_vuelta() -> void:
	_abrir("res://escenas/capitulo_3_vuelta.tscn")
	var vuelta := _escena as Capitulo3Vuelta
	await _esperar(5.5)
	_revisar("4. sentado en la pieza, sin levantarse", not _jugador.libre and not vuelta._papa.visible and _telon.color.a < 0.01 and _jugador.camara().current)
	_revisar("4. la fiesta se oye lejos", vuelta._fiesta.playing and vuelta._fiesta.bus == &"Afuera")
	await _esperar(11.0)
	_revisar("4. papá, desde la puerta: %s" % _texto.text, _caja.visible and _nombre.text == "Papá" and _texto.text == "No es que no me importe. Es que te tengo a vos.")
	await _tecla(KEY_E)
	await _esperar(10.5)
	_revisar("4. fundido y 1981", _telon.color.a > 0.99 and _titulo.text == "1981")
	await _esperar(5.0)
	_revisar("4. termina el capítulo", (_escena.get_node("Pantalla/Pausa/Botones/DeNuevo") as Button).is_visible_in_tree())
