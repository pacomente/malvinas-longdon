extends Node
## Filma a los heridos de noche en el monte, con una cámara aparte.
## PARTE=ingleses|ramon|hombro godot --path . --fixed-fps 16 [--write-movie x.avi] res://pruebas/video_heridos.tscn -- <carpeta> <segundos> [una foto cada tantos]

var _m: Longdon
var _ojo := Camera3D.new()


func _ready() -> void:
	seed(6)
	var args := OS.get_cmdline_user_args()
	get_viewport().disable_3d = true
	get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA")) if OS.has_environment("ESCALA") else 0.7
	_m = (load("res://escenas/longdon.tscn") as PackedScene).instantiate() as Longdon
	add_child(_m)
	await get_tree().create_timer(1.5).timeout
	_m._espera.cortar()
	await get_tree().create_timer(4.0).timeout
	_m._martin.invulnerable = true
	(_m.get_node("Pantalla") as CanvasLayer).hide()
	_m._tablero.hide()
	add_child(_ojo)
	_ojo.fov = 42.0
	var a := _m._ataque
	a.limpiar()
	var parte := OS.get_environment("PARTE")
	if parte == "ingleses":
		_ingleses(a)
	else:
		_ramon(parte)
	_ojo.make_current()
	_m._alumbrar()
	await get_tree().create_timer(0.8).timeout
	get_viewport().disable_3d = false
	var t := 0.0
	var proxima := 0.0
	while t < float(args[1]):
		var filma := args.size() < 3 or t >= proxima - 4.0 / 16.0
		get_viewport().disable_3d = not filma
		await RenderingServer.frame_post_draw
		if args.size() > 2 and t >= proxima:
			proxima += float(args[2])
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%04.1f.jpg" % [args[0], parte, t], 0.93)
		t += 1.0 / 16.0
	print("listo")
	get_tree().quit()


func _ingleses(a: Ataque) -> void:
	var penas := [[["HeridoCae", 2.8], ["HeridoDeCostado", 2.0], ["HeridoSeArrastra", 20.0]], [["HeridoCae", 2.8], ["HeridoDeCostado", 1.2], ["HeridoBocaArriba", 1.2], ["HeridoPideAyuda", 4.6], ["HeridoBocaArriba", 9.0]]]
	var medio := Vector3.ZERO
	for i in 2:
		var b := Britanico.new()
		b.ataque = a
		a.add_child(b)
		a.todos.append(b)
		var donde := Vector3([-1.6, 0.6][i], 0, [-15.2, -14.4][i])
		while not b._entra_acostado(_m._en_el_suelo(donde)):
			donde += Vector3(0.1, 0, -0.3)
		b.global_position = _m._en_el_suelo(donde)
		medio += b.global_position / 2.0
		b.rotation.y = PI
		b._pasar_a(Infante.Estado.ASOMADO)
		b._espera = 99.0
		get_tree().create_timer(1.2 + i * 0.7).timeout.connect(func() -> void:
			b.estado = Infante.Estado.CAIDO
			b._quedar_herido()
			b._soldado.quejarse(penas[i])
			for malla: MeshInstance3D in b._soldado.find_children("*", "MeshInstance3D", true, false):
				malla.material_overlay = null)
	_mirar(medio, Vector3(1.8, 1.4, -4.4), 0.45)
	print(medio)


func _ramon(parte: String) -> void:
	var ramon := _m._ramon
	ramon.global_position = _m._en_el_suelo(Longdon.DONDE_CAE)
	ramon.rotation.y = 0.3
	ramon._cartel.hide()
	ramon.set_physics_process(true)
	if parte == "hombro":
		_m._martin.global_position = ramon.global_position
		_m._martin.rotation.y = PI
		_m._martin.llevar(ramon)
		var tecla := InputEventKey.new()
		tecla.physical_keycode = KEY_W
		tecla.pressed = true
		Input.parse_input_event(tecla)
	else:
		ramon._pasar_a(Infante.Estado.CORRE)
		ramon._soldado.quejarse([["HeridoCae", 2.8], ["HeridoDeCostado", 1.2], ["HeridoBocaArriba", 0.7], ["HeridoPideAyuda", 4.6], ["HeridoSentado", 0.0]])
		ramon.estado = Infante.Estado.CAIDO
	_mirar(ramon.global_position, Vector3(2.0, 1.2, -3.4), 0.5)
	if parte == "hombro":
		_seguir()


func _seguir() -> void:
	while true:
		_mirar(_m._martin.global_position + Vector3(0, 0, 0.6), Vector3(3.0, 1.4, -2.6), 0.9)
		await get_tree().process_frame


func _mirar(a_que: Vector3, desde: Vector3, alto: float) -> void:
	var en := a_que + desde
	en.y = maxf(en.y, _m._ataque.suelo_en(en) + 0.9)
	_ojo.look_at_from_position(en, a_que + Vector3.UP * alto)
