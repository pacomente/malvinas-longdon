extends Node
## Juega la misión sola, para filmarla: mueve la vista de a poco, como una mano en el mouse.
## godot --path . --write-movie x.avi --fixed-fps 30 res://pruebas/video_longdon.tscn -- <principio|cubrirse>

var _m: Longdon
var _t: Combatiente
var _meta := Vector2.ZERO
var _sigue := false


func _ready() -> void:
	get_viewport().scaling_3d_scale = 0.67
	seed(11)
	_m = (load("res://escenas/longdon.tscn") as PackedScene).instantiate()
	var parte := OS.get_cmdline_user_args()[0]
	if parte == "cubrirse":
		_m.set_meta("quieto", true)
	add_child(_m)
	_t = _m._martin
	if parte == "cubrirse":
		await _cubrirse()
	else:
		await _principio()
	get_tree().quit()


func _process(delta: float) -> void:
	if not _sigue:
		return
	var k := 1.0 - exp(-5.0 * delta)
	_t.rotation.y = lerp_angle(_t.rotation.y, _meta.y, k)
	_t._ojos.rotation.x = lerpf(_t._ojos.rotation.x, _meta.x, k)


func _pasa(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _mirar_a(punto: Vector3, arriba := 0.0) -> void:
	var d := punto - _t._ojos.global_position
	_meta = Vector2(atan2(d.y, Vector2(d.x, d.z).length()) + arriba, atan2(-d.x, -d.z))
	_sigue = true


func _boton(cual: MouseButton, si: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = cual
	e.pressed = si
	Input.parse_input_event(e)


func _tecla(cual: Key, segundos := 0.08) -> void:
	for si: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = cual
		e.keycode = cual
		e.pressed = si
		Input.parse_input_event(e)
		if si:
			await _pasa(segundos)


func _tirar(segundos := 0.07) -> void:
	_boton(MOUSE_BUTTON_LEFT, true)
	await _pasa(segundos)
	_boton(MOUSE_BUTTON_LEFT, false)


func _centro(cuerpo: RigidBody3D) -> Vector3:
	var malla: MeshInstance3D = cuerpo.get_children().filter(func(h: Node) -> bool: return h is MeshInstance3D)[0]
	return malla.global_transform * malla.mesh.get_aabb().get_center()


func _principio() -> void:
	while _m.paso == Longdon.Paso.DESPERTAR:
		await get_tree().process_frame
	await _pasa(4.5)
	var espacio := _m.get_world_3d().direct_space_state
	_boton(MOUSE_BUTTON_RIGHT, true)
	for lata: RigidBody3D in _m.get_node("Sueltos").get_children():
		if _m.paso != Longdon.Paso.LATAS or not lata.name.begins_with("Lata"):
			continue
		var toque := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(_t._ojos.global_position, _centro(lata) * 1.02 - _t._ojos.global_position * 0.02, 1, [_t.get_rid()]))
		if not toque or toque.collider != lata:
			continue
		for i in 3:
			_mirar_a(_centro(lata))
			await _pasa(1.0)
			_t._limpios = 0
			await _tirar()
			await _pasa(0.25)
			if lata in _m._tocadas:
				break
	_boton(MOUSE_BUTTON_RIGHT, false)
	await _pasa(0.8)
	_mirar_a(_centro(_m._tambores[0]))
	_meta.x = 0.35
	await _pasa(0.9)
	await _tecla(KEY_G)
	await _pasa(0.9)
	_mirar_a(_centro(_m._tambores[0]))
	await _pasa(4.4)


func _cubrirse() -> void:
	(_m.get_node("Pantalla") as Pantalla).sin_telon()
	Sonidos.bucle(&"viento_fuerte", 0.5)
	Sonidos.antes_del_ataque()
	_t.libre = true
	_m._ir_a(Longdon.Paso.CUBRIRSE)
	Bengala.lanzar(_m, Vector3(-14, -6, -78))
	_mirar_a(Vector3(-8, -2, -24))
	await _pasa(1.6)
	await _tecla(KEY_B)
	for x: float in [-6.0, 2.0]:
		_mirar_a(Vector3(x, -2.2, -26))
		await _pasa(0.8)
		_t._limpios = 0
		await _tirar(0.45)
	await _pasa(0.5)
	await _tecla(KEY_R)
	await _pasa(2.9)
	await _tecla(KEY_CTRL)
	await _pasa(0.9)
	await _tecla(KEY_Q, 1.1)
	await _pasa(0.3)
	await _tecla(KEY_E, 1.1)
	await _pasa(0.4)
	_t.trabar()
	await _pasa(0.5)
	await _tirar()
	await _pasa(0.7)
	await _tecla(KEY_R)
	await _pasa(1.7)
	await _tecla(KEY_CTRL)
	Explosion.en(_m, Vector3(-9, -1.5, -20))
	await _pasa(4.0)
