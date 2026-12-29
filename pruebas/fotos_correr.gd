extends "res://pruebas/video_longdon.gd"
## Martín corre por la ladera: ocho fotos seguidas de una zancada.  godot --path . --fixed-fps 24 res://pruebas/fotos_correr.tscn -- 0 60 <carpeta>


func _ready() -> void:
	seed(5)
	get_viewport().disable_3d = true
	_m = (load("res://escenas/longdon.tscn") as PackedScene).instantiate()
	_m.set_meta("quieto", true)
	add_child(_m)
	(_m.get_node("Pantalla") as Pantalla).sin_telon()
	_t = _m._martin
	for i in 6:
		await get_tree().physics_frame
	_t.libre = true
	_t.global_position = _m._en_el_suelo(Vector3(-6, 0, -12)) + Vector3.UP * 0.1
	_t.rotation.y = deg_to_rad(-20)
	var b := Bengala.lanzar(_m, Vector3(10, -6, -95))
	b._prender()
	b._tiempo = 6.0
	_apretar(KEY_W, true)
	_apretar(KEY_SHIFT, true)
	await _pasa(1.4)
	get_viewport().disable_3d = false
	await RenderingServer.frame_post_draw
	for i in 8:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/r%d.jpg" % [OS.get_cmdline_user_args()[2], i], 0.9)
		await RenderingServer.frame_post_draw
	print("foto corre ", _t._corriendo, " ", _t.velocity.length())
	get_tree().quit()
