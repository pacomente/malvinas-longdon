extends Node
## Abre cada capítulo desde su botón del menú, y mira que "Cargando..." llegue a dibujarse. También las preferencias y la resolución automática.
## godot --headless --fixed-fps 60 --path . res://pruebas/probar_inicio.tscn
## Sin ventana no se dibuja nada: lo de "Cargando..." solo se mira corriéndola con ventana.

var _fallas := 0
var _pasaron := 0


func _ready() -> void:
	# Tiene que seguir viva cuando cambia la escena
	get_tree().current_scene = null
	await get_tree().process_frame
	_opciones()
	_rendimiento()
	var menu := (load("res://escenas/inicio.tscn") as PackedScene).instantiate()
	add_child(menu)
	_orden(menu)
	var botones: Array = (menu.get("historia") + menu.get("practica")).map(func(b: Button) -> NodePath: return menu.get_path_to(b))
	menu.free()
	# "Comenzar la historia" abre lo mismo que el primero
	var principio: NodePath = botones[0]
	botones.push_front(^"Historia")
	var vistas := {}
	for cual: NodePath in botones:
		get_tree().change_scene_to_file("res://escenas/inicio.tscn")
		await _hasta(func() -> bool: return _ruta().ends_with("inicio.tscn"))
		var inicio := get_tree().current_scene
		var boton := inicio.find_child(String(cual).get_file(), true, false) as Button
		var cargando := inicio.get_node("Cargando") as Label
		var dibujos := {"n": 0}
		var contar := func() -> void:
			if is_instance_valid(cargando) and cargando.is_visible_in_tree():
				dibujos.n += 1
		RenderingServer.frame_post_draw.connect(contar)
		boton.pressed.emit()
		boton.pressed.emit()
		await _hasta(func() -> bool: return _ruta() != "" and not _ruta().ends_with("inicio.tscn"))
		RenderingServer.frame_post_draw.disconnect(contar)
		var abrio := _ruta()
		for i in 20:
			await get_tree().process_frame
		_revisar("%s abre %s" % [boton.text if is_instance_valid(boton) else String(cual), abrio.get_file()], abrio != "" and (not abrio in vistas or cual == principio) and (dibujos.n > 0 or DisplayServer.get_name() == "headless"))
		vistas[abrio] = true
		get_tree().paused = false
	print("%d pasaron, %d fallaron" % [_pasaron, _fallas])
	get_tree().quit(1 if _fallas else 0)


## Cada escena de la historia tiene que pasar a la que le sigue en el menú. Alcanza con que su código, o el de lo que hereda, la nombre.
func _orden(menu: Node) -> void:
	var van: Array = menu.get("historia")
	for i in van.size() - 1:
		var guion := (load("res://escenas/%s.tscn" % van[i].name) as PackedScene).instantiate()
		var codigo := ""
		var de := guion.get_script() as GDScript
		while de:
			codigo += de.source_code
			de = de.get_base_script()
		guion.free()
		_revisar("%s pasa a %s" % [van[i].text.strip_edges(), van[i + 1].text.strip_edges()], codigo.contains("escenas/%s.tscn" % van[i + 1].name))


func _opciones() -> void:
	var antes: bool = Opciones.balanceo
	Opciones.balanceo = not antes
	var datos := ConfigFile.new()
	datos.load(Opciones.ARCHIVO)
	_revisar("el balanceo de la cámara queda guardado", datos.get_value("camara", "balanceo", antes) == not antes)
	Opciones.balanceo = antes


func _rendimiento() -> void:
	var v := get_viewport()
	for i in 20:
		Rendimiento.ajustar(30.0)
	_revisar("si va lento baja la resolución, pero no del 72 %% (%.2f)" % v.scaling_3d_scale, is_equal_approx(v.scaling_3d_scale, Rendimiento.ESCALA_MINIMA))
	for i in 3:
		Rendimiento.ajustar(60.0)
	_revisar("si sobra, vuelve de a poco (%.2f)" % v.scaling_3d_scale, v.scaling_3d_scale > Rendimiento.ESCALA_MINIMA + 0.02 and v.scaling_3d_scale < 0.85)
	v.scaling_3d_scale = 1.0


func _ruta() -> String:
	return get_tree().current_scene.scene_file_path if get_tree().current_scene else ""


func _hasta(cumple: Callable) -> void:
	for i in 600:
		await get_tree().process_frame
		if cumple.call():
			return


func _revisar(que: String, bien: bool) -> void:
	print(("ok     " if bien else "FALLA  ") + que)
	if bien:
		_pasaron += 1
	else:
		_fallas += 1
