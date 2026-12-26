extends Prueba
## La primera parte entera, con teclas simuladas.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_primera.tscn

var _p: PrimeraParte
var _siguio := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_abrir("res://escenas/primera_parte.tscn")
	_p = _escena as PrimeraParte
	_p.sigue.connect(func(cual: String) -> void: _siguio = cual)
	_revisar("1. el teniente saluda a la formación", await _hasta(func() -> bool: return _texto.text == "¡Soldados, buenos días!" and _nombre.text == "Teniente", 10.0))
	_revisar("1. la boca se mueve", await _hasta(func() -> bool: return _boca(_p._teniente) > 0.3, 3.0))
	_revisar("1. siguen todas las líneas", await _hasta(func() -> bool: return _texto.text.contains("invasor enemigo"), 95.0))
	_revisar("1. se puede gritar viva la patria", await _hasta(func() -> bool: return _cartel.visible and _cartel.text.contains("Viva la patria"), 20.0))
	await _tecla(KEY_E)
	_revisar("1. grita", _p.grito)
	_revisar("1. alerta y cuerpo a tierra", await _hasta(func() -> bool: return _se_ve_objetivo("¡Cuerpo a tierra! (tecla Z)"), 25.0))
	await _tecla(KEY_Z)
	_revisar("1. se tira", _p._recluta.postura == Recluta.Postura.TIERRA)
	_revisar("1. pasa el avión", await _hasta(func() -> bool: return _p.get_node("Avion").visible, 14.0))
	_revisar("2. llega la noche con el sargento", await _hasta(func() -> bool: return _p.parte == PrimeraParte.Parte.NOCHE and _nombre.text == "Sargento" and _caja.visible, 25.0))
	_revisar("2. saca la pistola", await _hasta(func() -> bool: return _arma_a_la_vista(), 20.0))
	_revisar("2. Martín contesta", await _hasta(func() -> bool: return _nombre.text == "Martín" and _texto.text.contains("mi sargento primero"), 25.0))
	_revisar("2. hay que gatear al pozo", await _hasta(func() -> bool: return _jugador.libre and _se_ve_objetivo("Volvé al pozo, gateando"), 30.0))
	await _ir(Repliegue.en_la_huella(PrimeraParte.EL_POZO.x, PrimeraParte.EL_POZO.y), 40.0, PrimeraParte.ADENTRO)
	_revisar("2. llega al pozo", _p._en_el_pozo())
	_revisar("3. de día, el sargento le grita", await _hasta(func() -> bool: return _p.parte == PrimeraParte.Parte.AL_FRENTE and _texto.text.contains("Firme"), 30.0))
	_revisar("3. manda a buscar las cosas", await _hasta(func() -> bool: return _se_ve_objetivo("Agarrá tus cosas"), 40.0))
	await _usar_lo_de(_p._bulto.global_position, 0.25)
	_revisar("3. carga la mochila", _p.junto)
	_revisar("3. manda a cargar el cajón", await _hasta(func() -> bool: return _se_ve_objetivo("Levantá el cajón"), 40.0))
	await _usar_lo_de((_p.get_node("Cajon") as Node3D).global_position, 0.1)
	_revisar("3. lo carga", _p.cargo)
	_revisar("3. lo manda al frente", await _hasta(func() -> bool: return _se_ve_objetivo("Llevá el cajón al frente"), 45.0))
	for d in range(48, 3, -3):
		await _ir(Repliegue.en_la_huella(d), 8.0, 0.8)
	_revisar("3. sigue en Longdon, sin menú", await _hasta(func() -> bool: return _siguio == PrimeraParte.SIGUE, 10.0))
	terminar()


func _boca(quien: Caminante) -> float:
	return Cara.FORMAS.map(func(f: String) -> float: return quien.cara._valores.get(f, 0.0)).max()


func _arma_a_la_vista() -> bool:
	return _p._sargento.find_children("Pistola*", "MeshInstance3D", true, false).any(func(m: MeshInstance3D) -> bool: return m.visible)


func _usar_lo_de(donde: Vector3, alto: float) -> void:
	await _ir(donde, 8.0, 1.0)
	await _mirar_a(donde + Vector3.UP * alto)
	await _hasta(func() -> bool: return _cartel.visible, 2.0)
	await _tecla(KEY_E)


func _ir(punto: Vector3, segundos: float, cerca: float) -> void:
	_apretar(KEY_W, true)
	for i in int(segundos * 60.0):
		var d := punto - _jugador.global_position
		if Vector2(d.x, d.z).length() < cerca:
			break
		_jugador.mirar(Vector2(angle_difference(atan2(-d.x, -d.z), _jugador.rotation.y), 0.0))
		await get_tree().physics_frame
	_apretar(KEY_W, false)
	await _esperar(0.2)


func _hasta(que: Callable, segundos: float) -> bool:
	for i in int(segundos * 10.0):
		if que.call():
			return true
		await _esperar(0.1)
	return que.call()
