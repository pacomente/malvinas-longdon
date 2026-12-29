extends Prueba
## Prueba al soldado armado con teclas y mouse simulados.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_tiro.tscn

var _t: Tirador
var _campo: CampoDeTiro


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(1)
	_abrir("res://escenas/campo_de_tiro.tscn")
	_campo = _escena as CampoDeTiro
	_t = _jugador as Tirador
	await _esperar(1.0)
	await _probar_movimiento()
	await _probar_punteria()
	await _probar_disparos()
	await _probar_recarga()
	await _probar_cambio()
	await _probar_l1a1()
	await _probar_vistas()
	await _probar_blancos()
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
	await _esperar(0.12)


func _andar(teclas: Array[Key], segundos := 0.7) -> float:
	for t in teclas:
		_apretar(t, true)
	await _esperar(segundos)
	var va := _rapidez()
	for t in teclas:
		_apretar(t, false)
	return va


func _probar_movimiento() -> void:
	var va := await _andar([KEY_W])
	_revisar("camina a %.1f m/s, con las piernas en Caminar (%s)" % [va, _t._soldado.piernas()], absf(va - 1.7) < 0.1 and _t._soldado.piernas() == "Caminar")
	await _esperar(0.4)
	_revisar("quieto al soltar (%s, %s)" % [_t._soldado.piernas(), _t._soldado.torso()], _rapidez() < 0.05 and _t._soldado.piernas() == "Quieto" and _t._soldado.torso() == "fal_Bajo")
	_apretar(KEY_SHIFT, true)
	va = await _andar([KEY_W], 0.9)
	_revisar("corre a %.1f m/s (%s, %s)" % [va, _t._soldado.piernas(), _t._soldado.torso()], absf(va - 4.0) < 0.1 and _t._soldado.piernas() == "Esprintar" and _t._soldado.torso() == "fal_Correr")
	_apretar(KEY_SHIFT, false)
	await _esperar(0.5)
	va = await _andar([KEY_S], 1.0)
	_revisar("para atrás va más lento (%.1f, %s)" % [va, _t._soldado.piernas()], va > 1.0 and va < 1.6 and _t._soldado.piernas() == "CaminarAtras")
	await _esperar(0.4)
	await _andar([KEY_D])
	_revisar("de costado a la derecha (%s)" % _t._soldado.piernas(), _t._soldado.piernas() == "LateralDerecha")
	await _esperar(0.4)
	await _andar([KEY_A])
	_revisar("de costado a la izquierda (%s)" % _t._soldado.piernas(), _t._soldado.piernas() == "Lateral")
	await _esperar(0.4)
	await _tecla(KEY_CTRL)
	await _esperar(0.6)
	_revisar("agachado mira desde %.2f m" % _t.altura_ojos, _t.postura == Tirador.Postura.AGACHADO and absf(_t.altura_ojos - 1.06) < 0.01 and _t._soldado.piernas() == "Agachado")
	va = await _andar([KEY_W])
	_revisar("agachado camina a %.1f m/s (%s)" % [va, _t._soldado.piernas()], va < 1.1 and va > 0.9 and _t._soldado.piernas() == "AgachadoCaminar")
	await _tecla(KEY_Z)
	await _esperar(1.0)
	_revisar("cuerpo a tierra mira desde %.2f m" % _t.altura_ojos, absf(_t.altura_ojos - 0.42) < 0.01 and _t._soldado.torso() == "fal_Tierra")
	va = await _andar([KEY_W])
	_revisar("se arrastra a %.2f m/s (%s, %s)" % [va, _t._soldado.piernas(), _t._soldado.torso()], va > 0.4 and va < 0.6 and _t._soldado.piernas() == "Arrastrarse" and _t._soldado.torso() == "fal_Arrastrar")
	await _tecla(KEY_Z)
	await _esperar(1.0)
	_revisar("se vuelve a parar, sobre el piso (%.2f)" % _t.global_position.y, _t.postura == Tirador.Postura.PARADO and absf(_t.altura_ojos - 1.5) < 0.01 and _t.global_position.y > -0.2 and _t.is_on_floor())


## Dónde queda la línea alza-punto de mira respecto del centro de la vista, en grados.
func _desvio_de_la_mira() -> float:
	var camara := _t.camara()
	var alza := camara.to_local(_t.punto_del_arma(_t.arma.alza))
	var punto := camara.to_local(_t.punto_del_arma(_t.arma.punto_mira))
	return maxf(rad_to_deg(Vector2(alza.x, alza.y).length() / -alza.z), rad_to_deg(Vector2(punto.x, punto.y).length() / -punto.z))


func _probar_punteria() -> void:
	for a in _t.armas:
		_t.cambiar_a(a)
		await _esperar(0.9)
		_mouse(MOUSE_BUTTON_RIGHT, true)
		await _esperar(0.8)
		var d := _desvio_de_la_mira()
		_revisar("%s: apuntando, la mira queda en el centro (%.2f° de desvío)" % [a.nombre, d], _t.punteria == 1.0 and d < 0.6)
		_revisar("%s: apuntando se acerca la vista (%.0f°)" % [a.nombre, _t.camara().fov], absf(_t.camara().fov - a.campo_apuntando) < 0.5)
		_revisar("%s: de afuera se lo ve apuntar (%s)" % [a.nombre, _t._soldado.torso()], _t._soldado.torso() == a.id + "_Apuntar")
		_mouse(MOUSE_BUTTON_RIGHT, false)
		await _esperar(0.5)
	_t.cambiar_a(_t.armas[0])
	await _esperar(0.9)


func _probar_disparos() -> void:
	_t._ojos.rotation.x = -0.15
	var fal := _t.armas[0]
	var antes := _t._ojos.rotation.x
	await _clic(0.5)
	_revisar("tiro a tiro: con el gatillo apretado sale uno solo (%d)" % (20 - fal.cartuchos), fal.cartuchos == 19)
	_revisar("el retroceso levanta la vista", _t._ojos.rotation.x > antes)
	_revisar("sonó el tiro del FAL", _t._tiro.stream == _t.sonidos["tiro_fal"])
	await _tecla(KEY_B)
	_revisar("selector: %s" % fal.nombre_del_modo(), fal.modo == Arma.Modo.RAFAGA)
	await _clic(0.92)
	_revisar("ráfaga: %d tiros en 0,92 s, a 650 por minuto" % (19 - fal.cartuchos), absi(19 - fal.cartuchos - 10) <= 1)
	await _clic(2.0)
	_revisar("se vacía el cargador y no baja de cero", fal.cartuchos == 0)
	var aviso: Label = _campo.get_node("Tablero/Aviso")
	await _clic()
	_revisar("vacío: avisa que recargue", aviso.modulate.a > 0.5 and aviso.text.contains("R"))
	_apretar(KEY_SHIFT, true)
	_apretar(KEY_W, true)
	await _esperar(0.4)
	fal.cartuchos = 5
	await _clic()
	_revisar("corriendo no dispara", fal.cartuchos == 5)
	_apretar(KEY_SHIFT, false)
	_apretar(KEY_W, false)
	await _esperar(0.5)


func _probar_recarga() -> void:
	var fal := _t.armas[0]
	await _tecla(KEY_R)
	await _esperar(1.0)
	await _clic()
	_revisar("recargando no dispara y se ve la recarga (%s)" % _t._soldado.torso(), fal.cartuchos == 5 and _t._soldado.torso() == "fal_Recargar")
	var cartel: Label = _campo.get_node("Tablero/Cartuchos")
	_revisar("el tablero dice: %s" % cartel.text, cartel.text.begins_with("Recargando"))
	await _esperar(2.2)
	_revisar("recarga completa a los 3 segundos (%s)" % cartel.text, fal.cartuchos == 20 and cartel.text == "20 / 20")


func _probar_cambio() -> void:
	await _tecla(KEY_2)
	await _clic()
	_revisar("mientras cambia no dispara", _t.armas[1].cartuchos == 13)
	await _esperar(0.7)
	var espalda: Node3D = _t._soldado.find_child("FalEspalda_Fija", true, false)
	_revisar("pasa a la %s, y el FAL va a la espalda" % _t.arma.nombre, _t.arma.id == "pistola" and espalda.visible and not (_t._manos.get_node("fal") as Node3D).visible)
	await _clic(0.4)
	_revisar("la pistola tira de a uno (%d)" % (13 - _t.arma.cartuchos), _t.arma.cartuchos == 12)
	await _tecla(KEY_R)
	await _esperar(0.5)
	await _tecla(KEY_1)
	await _esperar(0.9)
	_revisar("cambiar de arma corta la recarga", _t.arma.id == "fal" and _t.armas[1].cartuchos == 12 and not _t.recargando())
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, true)
	_mouse(MOUSE_BUTTON_WHEEL_DOWN, false)
	await _esperar(0.9)
	_revisar("la rueda también cambia de arma", _t.arma.id == "pistola")
	await _tecla(KEY_1)
	await _esperar(0.9)


func _animacion() -> String:
	return (_t._brazos[_t.arma.id].reproductor as AnimationPlayer).current_animation


## Cuánto se corrió esa pieza respecto del fusil, en centímetros.
func _corrida(pieza: String) -> float:
	var e: Skeleton3D = _t._brazos["l1a1"].esqueleto
	return (e.get_bone_global_pose(e.find_bone("l1a1")).affine_inverse() * e.get_bone_global_pose(e.find_bone("l1a1_" + pieza))).origin.length() * 100.0


func _probar_l1a1() -> void:
	await _tecla(KEY_3)
	await _esperar(0.25)
	_revisar("la tecla 3 saca el L1A1 con su animación (%s)" % _animacion(), _t.arma.id == "l1a1" and _animacion() == "Sacar" and (_t._manos.get_node("l1a1") as Node3D).visible)
	var tira := 0.0
	for i in 60:
		await get_tree().physics_frame
		tira = maxf(tira, _corrida("cerrojo"))
	_revisar("al sacarlo tira del cerrojo (%.1f cm)" % tira, tira > 6.0)
	await _esperar(0.5)
	await _tecla(KEY_B)
	await _clic(0.6)
	_revisar("tira solo de a uno (%d) y suena distinto del FAL" % (20 - _t.arma.cartuchos), _t.arma.cartuchos == 19 and _t._tiro.stream == _t.sonidos["tiro_l1a1"])
	await _tecla(KEY_R)
	await _esperar(0.9)
	_revisar("con balas, cambia el cargador (%s, a %.0f cm)" % [_animacion(), _corrida("cargador")], _animacion() == "Recargar" and _corrida("cargador") > 10.0)
	await _esperar(1.3)
	_revisar("recarga a los 2 segundos (%d)" % _t.arma.cartuchos, _t.arma.cartuchos == 20)
	_t.arma.cartuchos = 0
	await _tecla(KEY_R)
	await _esperar(2.0)
	_revisar("vacío, además tira del cerrojo (%s, %.1f cm)" % [_animacion(), _corrida("cerrojo")], _animacion() == "RecargarVacio" and _corrida("cerrojo") > 5.0 and _t.arma.cartuchos == 0)
	await _esperar(0.9)
	_revisar("y queda cargado (%d)" % _t.arma.cartuchos, _t.arma.cartuchos == 20)
	await _tecla(KEY_G)
	await _esperar(0.2)
	await _clic()
	_revisar("golpe con el fusil, sin disparar (%s, %s)" % [_animacion(), _t._soldado.torso()], _animacion() == "Golpe" and _t._soldado.torso() == "l1a1_Golpe" and _t.arma.cartuchos == 20)
	await _esperar(0.7)
	await _tecla(KEY_1)
	await _esperar(0.2)
	_revisar("lo guarda con su animación (%s)" % _animacion(), _animacion() == "Guardar")
	await _esperar(0.8)
	await _tecla(KEY_G)
	_revisar("vuelve al FAL, que no tiene golpe", _t.arma.id == "fal" and not _t.golpeando())


func _probar_vistas() -> void:
	for i in 3:
		await _tecla(KEY_V)
		await _esperar(0.4)
		var c := _t._afuera
		_revisar("cámara %d: se ve al soldado y no los brazos sueltos" % (i + 1), c.current and not _t._manos.visible and c.is_position_in_frustum(_t.global_position + Vector3(0, 1.2, 0)))
	await _tecla(KEY_V)
	await _esperar(0.3)
	var mochila: MeshInstance3D = _t.find_children("Mochila*", "MeshInstance3D", true, false)[0]
	var sin_ella := not mochila.visible
	await _tecla(KEY_M)
	_revisar("la M le pone la mochila", sin_ella and mochila.visible)
	await _tecla(KEY_M)
	_revisar("y se la saca", not mochila.visible)
	_revisar("vuelve a primera persona", _t.camara().current and _t._manos.visible)


func _probar_blancos() -> void:
	var fal := _t.armas[0]
	fal.modo = Arma.Modo.TIRO_A_TIRO
	var antes := _campo.aciertos  # alguna bala de las ráfagas de recién pudo haber pegado
	await _poner_en(Vector3(0, 0.15, 0.2))
	for nombre: String in ["Blanco1", "Blanco3", "Blanco6", "Blanco8", "Blanco11"]:
		var b: Blanco = _campo.get_node("Blancos/" + nombre)
		var ya := b.impactos
		_mouse(MOUSE_BUTTON_RIGHT, false)
		await _esperar(0.6)
		await _mirar_a(b.global_position + Vector3(0, 0.95, 0))
		_mouse(MOUSE_BUTTON_RIGHT, true)
		await _esperar(0.6)
		await _clic()
		await _esperar(0.6)
		_revisar("apuntando le pega a %s de %d m" % ["la chapa" if b.de_chapa else "un papel", b.metros], b.impactos == ya + 1 and b.caido == b.de_chapa)
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_revisar("cuenta los aciertos (%d)" % (_campo.aciertos - antes), _campo.aciertos - antes == 5)
	await _esperar(4.5)
	_revisar("las chapas se vuelven a levantar", not (_campo.get_node("Blancos/Blanco11") as Blanco).caido and absf((_campo.get_node("Blancos/Blanco11") as Node3D).rotation.x) < 0.01)
	# 164 fijos que se reutilizan, más los sonidos que estén terminando
	_revisar("los efectos no se acumulan (%d nodos)" % _campo.get_node("Efectos").get_child_count(), _campo.get_node("Efectos").get_child_count() < 190)
	await _poner_en(Vector3(9.5, 0.6, -20))
	_t.rotation.y = -PI / 2
	await _andar([KEY_W], 2.5)
	_revisar("no se puede salir del campo (x = %.1f)" % _t.global_position.x, _t.global_position.x < 11.4)
