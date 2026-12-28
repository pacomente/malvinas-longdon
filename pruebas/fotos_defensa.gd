extends Node
## Mira "Defensa en la posición" de cerca.  godot --path . res://pruebas/fotos_defensa.tscn -- <carpeta> [vistas]
## Vistas: derrumbe, casco, cruza, cava, manos, puesto, beto, lista. Con DIA=1, luz pareja para revisar formas.

## Qué hace Sosa, si Beto está sentado, cuánto aclaró, desde dónde (altura sobre el suelo), hacia dónde y el campo.
const VISTAS := {
	"derrumbe": [0, false, 0.1, Vector3(-6.6, 1.5, -2.6), Vector3(-10.0, 0.4, -2.9), 65.0], "arriba": [0, false, 0.1, Vector3(-7.0, 5.0, 3.0), Vector3(-10.0, 0.0, -3.0), 60.0],
	"casco": [0, false, 0.2, Vector3(-11.5, 1.2, -1.6), Vector3(-12.8, 0.1, -2.6), 50.0], "cruza": [1, false, 0.1, Vector3(-7.2, 1.4, 0.4), Vector3(-8.9, 0.3, -3.1), 45.0],
	"cruza_lejos": [1, false, 0.1, Vector3(0.0, 1.4, 0.1), Vector3(-8.9, 0.5, -3.1), 60.0], "cava": [2, false, 0.25, Vector3(-10.0, 1.7, -3.6), Vector3(-12.0, 0.6, -2.7), 48.0], "manos": [2, false, 0.4, Vector3(-11.6, 1.9, -0.9), Vector3(-11.9, 0.5, -2.75), 42.0],
	"puesto": [0, true, 0.4, Vector3(-3.6, 1.6, -1.3), Vector3(-6.7, 0.4, -3.2), 58.0], "puesto2": [0, true, 0.4, Vector3(-6.0, 3.6, 0.2), Vector3(-6.6, 0.2, -3.2), 58.0], "alba": [0, true, 1.0, Vector3(1.5, 1.8, 3.4), Vector3(-1.0, 1.2, -6.0), 55.0],
}

var _m: LaDefensa


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	seed(5)
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().disable_3d = true
	_m = (load("res://escenas/la_defensa.tscn") as PackedScene).instantiate()
	_m.set_meta("quieto", true)
	add_child(_m)
	(_m.get_node("Pantalla") as Pantalla).sin_telon()
	(_m.get_node("Tablero") as CanvasLayer).hide()
	await _m._ataque.reconocer()
	for i in 20:
		await get_tree().process_frame
	_m._contraluz = Contraluz.new()
	_m._contraluz.aire = (_m.get_node("Ambiente") as WorldEnvironment).environment
	_m.add_child(_m._contraluz)
	if OS.has_environment("DIA"):
		var luz := DirectionalLight3D.new()
		luz.light_energy = 2.2
		luz.rotation = Vector3(-0.9, -0.5, 0)
		add_child(luz)
	else:
		var b := Bengala.lanzar(_m, Vector3(-14, -7, -112))
		b._prender()
		b._tiempo = 8.0
	var ojo := Camera3D.new()
	ojo.near = 0.05
	ojo.far = 900.0
	add_child(ojo)
	for cual: String in args.slice(1) if args.size() > 1 else VISTAS.keys():
		var v: Array = VISTAS[cual]
		_m.alba = v[2]
		_m._mostrar_a_beto(v[1])
		if v[1]:
			_m._casco.hide()
			_m._a_cargar()
			_m._quebrado.cuerpo.asentar()
			_m._que_sosa(LaDefensa.Sosa.PELEA)
			_m._sosa.ubicar()
		else:
			_m._que_sosa(v[0])
		if v[0] == 1:
			_m._cruzo = 2.6
		ojo.fov = v[5]
		ojo.make_current()
		ojo.look_at_from_position(_m._en_el_suelo(v[3]) + Vector3.UP * v[3].y, _m._en_el_suelo(v[4]) + Vector3.UP * v[4].y)
		for i in 70:
			_m._tapados = 1.0
			await get_tree().physics_frame
		get_viewport().disable_3d = false
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args[0], cual], 0.93)
		get_viewport().disable_3d = true
		print("foto ", cual)
	OS.kill(OS.get_process_id())
