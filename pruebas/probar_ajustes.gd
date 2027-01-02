extends Node
## Los ajustes de gráficos: el menú, lo que se guarda, lo que llega a la placa y lo que espera mientras se vuela.
## godot --headless --path . res://pruebas/probar_ajustes.tscn

var _fallas := 0
var _pasaron := 0


func _ready() -> void:
	await get_tree().process_frame
	var v := get_viewport()
	for cual: String in Opciones.PERFILES[0]:
		for c: int in Opciones.PERFILES:
			if not Opciones.PERFILES[c][cual] in Opciones.VALORES[cual]:
				_revisar("la calidad %d usa un valor posible de %s" % [c, cual], false)
	for datos in Ajustes.RENGLONES:
		_revisar("%s tiene nombre para cada valor" % datos[1], (datos[2] as Dictionary).keys() == Opciones.VALORES[datos[0]])
	_revisar("de fábrica es automática y no cambia nada", Opciones.grafico("calidad") == 0 and v.use_taa and v.positional_shadow_atlas_size == 4096 and is_equal_approx(v.mesh_lod_threshold, 1.0))

	var aire := Environment.new()
	aire.ssao_enabled = true
	aire.ssil_enabled = true
	var mundo := WorldEnvironment.new()
	mundo.environment = aire
	add_child(mundo)
	var matas := MultiMeshInstance3D.new()
	matas.multimesh = MultiMesh.new()
	matas.multimesh.instance_count = 100
	matas.add_to_group(Rendimiento.GRUPO_MATAS)
	add_child(matas)
	await _cuadros(2)
	_revisar("automática deja los efectos de la escena", aire.ssao_enabled and aire.ssil_enabled and matas.multimesh.visible_instance_count == -1)

	# Por el menú, con teclas
	var menu := (load("res://escenas/inicio.tscn") as PackedScene).instantiate()
	add_child(menu)
	(menu.get_node("Abajo/Ajustes") as Button).pressed.emit()
	await _cuadros(1)
	var panel := menu.get_node("Ajustes") as Ajustes
	_revisar("el botón abre los ajustes", panel.visible and not (menu.get_node("Botones") as Control).visible)
	await _tecla("ui_right")
	_revisar("la flecha elige Baja", Opciones.grafico("calidad") == Opciones.Calidad.BAJA)
	await _cuadros(2)
	_revisar("Baja llega a la imagen", is_equal_approx(v.scaling_3d_scale, 0.6) and not v.use_taa and v.screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA and v.positional_shadow_atlas_size == 1024)
	_revisar("Baja saca los efectos y ralea el pasto", not aire.ssao_enabled and not aire.ssil_enabled and matas.multimesh.visible_instance_count == 40)
	for i in 20:
		Rendimiento.ajustar(20.0)
	_revisar("con la resolución elegida a mano, el juego no la toca", is_equal_approx(v.scaling_3d_scale, 0.6))
	await _tecla("ui_down")
	await _tecla("ui_right")
	_revisar("tocar un renglón la vuelve personalizada", Opciones.grafico("calidad") == Opciones.Calidad.PERSONALIZADA and Opciones.grafico("resolucion") == 75)
	var datos := ConfigFile.new()
	datos.load(Opciones.ARCHIVO)
	_revisar("queda guardado", datos.get_value("graficos", "resolucion") == 75 and datos.has_section_key("camara", "balanceo"))
	await _tecla("ui_up")
	await _tecla("ui_right")
	_revisar("desde personalizada vuelve a automática", Opciones.grafico("calidad") == 0)
	await _cuadros(2)
	_revisar("y los efectos vuelven", aire.ssao_enabled and aire.ssil_enabled and v.use_taa and is_equal_approx(v.scaling_3d_scale, 1.0) and matas.multimesh.visible_instance_count == -1)
	await _tecla("ui_cancel")
	_revisar("Escape vuelve al menú", not panel.visible and (menu.get_node("Botones") as Control).visible)
	menu.queue_free()

	# La automática saca un efecto por lenta, y eso no se deshace solo
	Rendimiento.ajustar(20.0)
	_revisar("automática saca primero un efecto", not aire.ssil_enabled and aire.ssao_enabled)
	mundo.environment = Environment.new()
	await _cuadros(2)
	mundo.environment = aire
	await _cuadros(2)
	_revisar("y no vuelve al cambiar de cámara", not aire.ssil_enabled)

	# Volando
	Opciones.poner_grafico("calidad", Opciones.Calidad.ALTA)
	Rendimiento.volando = true
	Opciones.poner_grafico("calidad", Opciones.Calidad.BAJA)
	_revisar("volando, las sombras y los bordes esperan", v.positional_shadow_atlas_size == 4096 and v.use_taa and is_equal_approx(v.scaling_3d_scale, 0.6))
	Rendimiento.volando = false
	await _cuadros(2)
	_revisar("y cambian al bajar", v.positional_shadow_atlas_size == 1024 and not v.use_taa and not aire.ssao_enabled)

	Opciones.poner_grafico("calidad", Opciones.Calidad.AUTOMATICA)
	Opciones.poner_grafico("tope", 30)
	var antes := v.scaling_3d_scale
	for i in 5:
		Rendimiento.ajustar(30.0)
	_revisar("con tope de 30, ir a 30 no baja la resolución", Engine.max_fps == 30 and is_equal_approx(v.scaling_3d_scale, antes))
	Opciones.poner_grafico("tope", 0)
	Opciones.poner_grafico("tope", 7)
	_revisar("un valor que no existe no entra", Opciones.grafico("tope") == 0)

	# La pausa
	var pantalla := (load("res://escenas/pantalla.tscn") as PackedScene).instantiate() as Pantalla
	add_child(pantalla)
	pantalla.pausar(true)
	(pantalla.get_node("Pausa/Botones/Ajustes") as Button).pressed.emit()
	process_mode = PROCESS_MODE_ALWAYS
	await _cuadros(1)
	_revisar("la pausa abre los ajustes", (pantalla.get_node("Pausa/Ajustes") as Ajustes).is_visible_in_tree())
	await _tecla("pausa")
	_revisar("Escape cierra los ajustes y sigue en pausa", get_tree().paused and not (pantalla.get_node("Pausa/Ajustes") as Ajustes).visible and (pantalla.get_node("Pausa/Botones") as Control).visible)
	await _tecla("pausa")
	_revisar("otro Escape sigue jugando", not get_tree().paused)
	print("%d pasaron, %d fallaron" % [_pasaron, _fallas])
	get_tree().quit(1 if _fallas else 0)


func _tecla(accion: String) -> void:
	for si: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = accion
		e.pressed = si
		Input.parse_input_event(e)
		await _cuadros(1)


func _cuadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _revisar(que: String, bien: bool) -> void:
	print(("ok     " if bien else "FALLA  ") + que)
	if bien:
		_pasaron += 1
	else:
		_fallas += 1
