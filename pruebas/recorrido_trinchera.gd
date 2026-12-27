extends Node
## Camina por adentro de la trinchera de "Los que quedan" y guarda los cuadros, para mostrar el lugar.
## godot --path . --fixed-fps 16 res://pruebas/recorrido_trinchera.tscn -- <carpeta> <toma> [cada cuántos cuadros] [desde qué segundo] [hasta qué segundo]

const CUADROS := 16
## Toma: por dónde pasa el ojo (x, altura sobre el piso, z), hacia dónde mira en cada punto y cuántos segundos dura.
const TOMAS := {
	"aire": {"seg": 4.0, "ojo": [Vector3(8.5, 4.6, 6.0), Vector3(4.5, 3.6, 5.0)], "mira": [Vector3(-1.5, 0.4, -2.0), Vector3(-4.0, 0.4, -2.2)]},
	"ramon": {"seg": 6.0,
		"ojo": [Vector3(10.3, 1.5, -2.5), Vector3(8.4, 1.5, -2.95), Vector3(6.5, 1.5, -2.5), Vector3(5.3, 1.5, -1.3), Vector3(3.3, 1.5, -1.25), Vector3(1.8, 1.5, 0.1)],
		"mira": [Vector3(8.3, 0.7, -3.7), Vector3(6.2, 0.7, -3.2), Vector3(4.2, 0.6, -1.4), Vector3(2.8, 0.6, -1.2), Vector3(0.8, 0.6, -0.1), Vector3(-0.8, 0.7, -0.3)]},
	"beto": {"seg": 8.0,
		"ojo": [Vector3(0.2, 1.5, 0.1), Vector3(-1.4, 1.5, 0.0), Vector3(-3.0, 1.5, -0.65), Vector3(-4.3, 1.5, -2.05), Vector3(-6.0, 1.5, -2.6), Vector3(-8.2, 1.5, -3.5), Vector3(-9.8, 1.5, -2.2)],
		"mira": [Vector3(-2.4, 0.6, -0.4), Vector3(-3.8, 0.6, -1.4), Vector3(-5.2, 0.7, -3.0), Vector3(-6.6, 0.7, -3.5), Vector3(-8.4, 0.6, -3.7), Vector3(-10.6, 0.6, -2.6), Vector3(-12.2, 0.7, -2.8)]},
	"refugio": {"seg": 4.5, "ojo": [Vector3(-3.2, 1.5, 0.6), Vector3(-4.3, 1.5, 2.2), Vector3(-4.9, 1.45, 3.2)], "mira": [Vector3(-4.9, 0.9, 4.0), Vector3(-5.3, 0.8, 5.5), Vector3(-5.3, 0.7, 6.5)]},
}

var _m: Longdon


func _curva(puntos: Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.05
	for i in puntos.size():
		var p: Vector3 = _m._en_el_suelo(puntos[i]) + Vector3.UP * puntos[i].y
		var antes: Vector3 = puntos[maxi(i - 1, 0)]
		var despues: Vector3 = puntos[mini(i + 1, puntos.size() - 1)]
		var va := Vector3(despues.x - antes.x, 0, despues.z - antes.z) / 6.0
		c.add_point(p, -va, va)
	return c


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var toma: Dictionary = TOMAS[args[1]]
	var total := int(toma["seg"] * CUADROS)
	var cada := int(args[2]) if args.size() > 2 else 1
	var desde := int(float(args[3]) * CUADROS) if args.size() > 3 else 0
	var hasta := mini(int(float(args[4]) * CUADROS), total) if args.size() > 4 else total
	seed(5)
	get_viewport().scaling_3d_scale = 1.0
	if OS.has_environment("LOD"):
		get_viewport().mesh_lod_threshold = float(OS.get_environment("LOD"))
	get_viewport().disable_3d = true
	_m = (load("res://escenas/el_ataque.tscn") as PackedScene).instantiate()
	_m.set_meta("quieto", true)
	add_child(_m)
	(_m.get_node("Pantalla") as Pantalla).sin_telon()
	(_m.get_node("Tablero") as CanvasLayer).hide()
	await _m._ataque.reconocer()
	_m._martin._soldado.solo_sombra(true)
	_m._martin._manos.hide()
	for i in 30:
		await get_tree().process_frame
	var b := Bengala.lanzar(_m, Vector3(-14, -7, -112))
	b._prender()
	b._tiempo = 8.0
	var ojo := Camera3D.new()
	ojo.near = 0.05
	ojo.far = 900.0
	ojo.fov = 68.0
	add_child(ojo)
	ojo.make_current()
	var camino := _curva(toma["ojo"])
	var mira := _curva(toma["mira"])
	for i in hasta:
		# El mismo paso todo el camino, y la mirada va a la par del ojo
		var u := i / float(total - 1)
		var alza := 0.0 if args[1] == "aire" else sin(i / float(CUADROS) * TAU * 1.7) * 0.014
		ojo.look_at_from_position(camino.sample_baked(u * camino.get_baked_length(), true) + Vector3.UP * alza, mira.sample_baked(u * mira.get_baked_length(), true))
		var dibuja := i >= desde and (i - desde) % cada == 0
		get_viewport().disable_3d = not dibuja
		await RenderingServer.frame_post_draw
		if dibuja:
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [args[0], args[1], i], 0.95)
	print("listo ", args[1])
	OS.kill(OS.get_process_id())
