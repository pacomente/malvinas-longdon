extends Node
## El pozo de Longdon con el encuadre del boceto, para compararlos.  godot --path . res://pruebas/fotos_boceto.tscn -- <carpeta> [antes]

var _m: Longdon


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	seed(5)
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().disable_3d = true
	_m = (load("res://escenas/longdon.tscn") as PackedScene).instantiate()
	_m.set_meta("quieto", true)
	add_child(_m)
	(_m.get_node("Pantalla") as Pantalla).sin_telon()
	var martin := _m._martin
	for i in 6:
		await get_tree().physics_frame
	martin.libre = true
	martin.rotation.y = deg_to_rad(14.0)
	martin._ojos.rotation.x = deg_to_rad(-6.0)
	var sosa: Companero = _m._companeros[2]
	for c in _m._companeros:
		c.set_physics_process(false)
		c._pasar_a(Infante.Estado.ASOMADO)
	sosa.global_position = martin.global_position + Vector3(-0.8, 0.1, -1.15)
	sosa._pasar_a(Infante.Estado.CUBIERTO)
	sosa.rotation.y = deg_to_rad(-22.0)
	sosa.reset_physics_interpolation()
	martin.invulnerable = true
	await _m._ataque.reconocer()
	_m._ataque.mandar([0, 0, 1, 0, 0, 1, 0, 0] as Array[int])
	for i in int(args[1]) if args.size() > 1 else 78:
		await get_tree().process_frame
	var b := Bengala.lanzar(_m, Vector3(-14, -6, -95))
	b._prender()
	b._tiempo = 12.0
	for i in 12:
		await get_tree().process_frame
	get_viewport().disable_3d = false
	for i in 10:
		await RenderingServer.frame_post_draw
	Explosion.en(_m, _m._en_el_suelo(Vector3(9.5, 0, -27)))
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/boceto.jpg" % args[0], 0.95)
	print("dibujos boceto")
	get_tree().quit()

