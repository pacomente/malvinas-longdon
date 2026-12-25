extends Prueba
## Juega la misión del pozo con teclas y mouse simulados: tirar, recargar, destrabar, granadas y cubrirse.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_longdon.tscn

var _m: Longdon
var _t: Combatiente


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(3)
	_abrir("res://escenas/longdon.tscn")
	_m = _escena as Longdon
	_t = _jugador as Combatiente
	await _despertar()
	await _fusil()
	await _latas()
	await _granada()
	await _cubrirse()
	await _municion()
	terminar()


func _mouse(boton: MouseButton, si: bool) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = boton
	evento.pressed = si
	Input.parse_input_event(evento)


func _clic(segundos := 0.05) -> void:
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _esperar(segundos)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _esperar(0.15)


## Apunta el ojo justo a ese punto, sin transición.
func _apuntar_a(punto: Vector3) -> void:
	var d := punto - _t._ojos.global_position
	_t.rotation.y = atan2(-d.x, -d.z)
	_t._ojos.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	await get_tree().physics_frame


func _despertar() -> void:
	await _esperar(2.0)
	_revisar("1. arranca a oscuras, tirado en el pozo", not _t.libre and _t.postura == Recluta.Postura.TIERRA)
	_revisar("1. viento y batalla a lo lejos", Sonidos.sonando(&"viento_fuerte") and Sonidos.sonando(&"batalla_lejana"))
	await _esperar(8.0)
	_revisar("1. la explosión lo despierta y queda de pie", _t.libre and _t.postura == Recluta.Postura.PARADO)
	_revisar("1. objetivo de las latas", _m.paso == Longdon.Paso.LATAS and _se_ve_objetivo("Derribá las latas del alambre (0 de 5)"))
	_revisar("1. está adentro del pozo (%.2f)" % _t.global_position.y, _t.global_position.y < -0.4)


func _fusil() -> void:
	var antes := _t.rotation.x + _t._ojos.rotation.x
	_t._solto = true
	await _clic()
	_revisar("2. un clic, un tiro (%d)" % _t.arma.cartuchos, _t.arma.cartuchos == 19)
	_revisar("2. la vista sube con el retroceso", _t._ojos.rotation.x > antes)
	await _tecla(KEY_B)
	await _clic(0.5)
	_revisar("2. en ráfaga tira seguido (%d)" % _t.arma.cartuchos, _t.arma.cartuchos <= 14 and _t.arma.cartuchos >= 11)
	await _tecla(KEY_B)
	var quedaban := _t.arma.cartuchos
	await _tecla(KEY_R)
	await _esperar(3.0)
	_revisar("2. recargar gasta de la reserva (%d | %d)" % [_t.arma.cartuchos, _t.reserva], _t.arma.cartuchos == 20 and _t.reserva == 100 - (20 - quedaban))
	_t.trabar()
	await _esperar(0.2)
	await _clic()
	_revisar("2. trabado no tira", _t.arma.cartuchos == 20 and _m._tablero._cartuchos.text == "Trabado")
	await _tecla(KEY_R)
	await _esperar(1.6)
	_revisar("2. con R se destraba y pierde un cartucho (%d)" % _t.arma.cartuchos, not _t.trabado and _t.arma.cartuchos == 19)
	await _tecla(KEY_V)
	_revisar("2. culatazo con V", _t.golpeando())
	await _esperar(1.0)
	var trabas := 0
	for i in 4000:
		_t.arma.cartuchos = 20
		_t._limpios += 1
		if _t._limpios > Combatiente.TIROS_SIN_TRABA and randf() < Combatiente.TRABA:
			trabas += 1
			_t._limpios = 0
	_revisar("2. se traba cada %d tiros más o menos" % (4000 / maxi(trabas, 1)), trabas > 40 and trabas < 110)
	_t._limpios = 0


func _latas() -> void:
	var espacio := _m.get_world_3d().direct_space_state
	var a_la_vista: Array[RigidBody3D] = []
	for lata: RigidBody3D in _m.get_node("Sueltos").get_children():
		if lata.name.begins_with("Lata"):
			var centro := _centro(lata)
			var toque := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(_t._ojos.global_position, centro + (centro - _t._ojos.global_position) * 0.02, 1, [_t.get_rid()]))
			if toque and toque.collider == lata:
				a_la_vista.append(lata)
	_revisar("3. desde el pozo se ven latas de sobra (%d de 8)" % a_la_vista.size(), a_la_vista.size() >= 6)
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _esperar(0.5)
	var tiros := 0
	for lata in a_la_vista:
		if _m.paso != Longdon.Paso.LATAS:
			break
		for i in 4:
			await _apuntar_a(_centro(lata))
			_t._levantado = 0.0
			_t._limpios = 0
			_t.arma.cartuchos = 20
			await _clic()
			tiros += 1
			if lata in _m._tocadas:
				break
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_revisar("3. apuntando, las latas caen (%d en %d tiros)" % [_m.latas, tiros], _m.latas == 5 and tiros <= 8)
	await _esperar(1.5)
	_revisar("3. la lata se soltó del alambre", _m._tocadas.all(func(l: RigidBody3D) -> bool: return not l.freeze))
	_revisar("3. pide la granada", _se_ve_objetivo("Volá los tambores con una granada (G)"))


func _centro(cuerpo: RigidBody3D) -> Vector3:
	for hijo in cuerpo.get_children():
		if hijo is MeshInstance3D:
			return hijo.global_transform * (hijo as MeshInstance3D).mesh.get_aabb().get_center()
	return cuerpo.global_position


func _granada() -> void:
	var tambor := _m._tambores[0]
	var estaba := tambor.global_position
	var mejor := 999.0
	for i in 4:
		await _apuntar_a(_centro(tambor))
		_t._ojos.rotation.x = 0.35 + i * 0.05
		await _tecla(KEY_G)
		await _esperar(0.6)
		var g: Granada = _m.find_children("*", "RigidBody3D", false, false).filter(func(n: Node) -> bool: return n is Granada)[0]
		var fue := [Vector3.ZERO]
		g.exploto.connect(func(d: Vector3) -> void: fue[0] = d)
		await _esperar(4.0)
		mejor = minf(mejor, (fue[0] as Vector3).distance_to(estaba))
		if _m.paso != Longdon.Paso.GRANADA:
			break
	_revisar("4. la granada llega a los tambores desde el pozo (a %.1f m)" % mejor, _m.paso == Longdon.Paso.CUBRIRSE)
	_revisar("4. y se descuenta (%d)" % _t.granadas, _t.granadas < 4)
	await _esperar(1.0)
	_revisar("4. el tambor se movió %.1f m" % tambor.global_position.distance_to(estaba), tambor.global_position.distance_to(estaba) > 0.3)


func _cubrirse() -> void:
	await _tecla(KEY_CTRL)
	await _esperar(0.6)
	_revisar("5. agachado", _t.postura == Recluta.Postura.AGACHADO and _m.cubierto["agacharte"])
	await _tecla(KEY_Z)
	await _esperar(0.9)
	_revisar("5. cuerpo a tierra", _t.postura == Recluta.Postura.TIERRA and _m.cubierto["tirarte al piso"])
	await _tecla(KEY_Z)
	await _esperar(0.9)
	_apretar(KEY_Q, true)
	await _esperar(0.6)
	var al_costado := _t.global_basis.x.dot(_t._ojos.global_position - _t.global_position)
	_revisar("5. con Q saca la cabeza a la izquierda (%.2f m)" % al_costado, al_costado < -0.3 and _t._ojos.rotation.z > 0.1)
	_apretar(KEY_Q, false)
	await _esperar(0.6)
	_revisar("5. y vuelve", absf(_t.asomado()) < 0.05)
	_revisar("5. manda a buscar munición", _m.paso == Longdon.Paso.MUNICION)


func _municion() -> void:
	# Sale por la rampa de atrás y baja hasta las cajas
	await _caminar_hasta(Vector3(0, 0, 3.6))
	_revisar("6. sale del pozo por la rampa (%.2f)" % _t.global_position.y, _t.global_position.y > -0.25)
	for punto: Vector3 in [Vector3(2.6, 0, 1.6), Vector3(2.4, 0, -6.0), Vector3(3.2, 0, -14.0), Vector3(3.6, 0, -21.0), Vector3(3.6, 0, -23.4), Vector3(2.7, 0, -25.7)]:
		await _caminar_hasta(punto)
	print("   llegó a %s" % _t.global_position)
	_t.granadas = 0
	var caja: CajaMunicion = _m.get_node("CajonMunicion")
	await _mirar_a(caja.global_position)
	_revisar("6. cartel de la caja: %s" % _cartel.text, _cartel.visible and _cartel.text.contains("Agarrar munición"))
	await _tecla(KEY_E)
	await _esperar(0.5)
	_revisar("6. repone todo (%d y %d)" % [_t.reserva, _t.granadas], _t.reserva == 100 and _t.granadas == 4)
	_revisar("6. queda libre para seguir tirando", _m.paso == Longdon.Paso.LIBRE and _t.libre)
	var bengala := func() -> bool: return _m.get_children().any(func(n: Node) -> bool: return n is Bengala)
	for i in 35:
		if bengala.call():
			break
		await _esperar(1.0)
	_revisar("6. siguen saliendo bengalas", bengala.call())
