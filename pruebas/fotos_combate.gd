extends "res://pruebas/video_longdon.gd"
## Juega el primer ataque de verdad y saca una foto cada tanto.  godot --path . --fixed-fps 24 res://pruebas/fotos_combate.tscn -- <oleada> <hasta qué segundo> <desde> <carpeta>


func _ready() -> void:
	get_viewport().disable_3d = true
	_fotos()
	if OS.get_cmdline_user_args()[0] == "0":
		get_tree().create_timer(1.5).timeout.connect(func() -> void: _m._espera.cortar())
	super()


func _fotos() -> void:
	var args := OS.get_cmdline_user_args()
	var t := float(args[2])
	await get_tree().create_timer(t).timeout
	while true:
		get_viewport().disable_3d = false
		for i in 5:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/c%04.1f.jpg" % [args[3], t], 0.94)
		get_viewport().disable_3d = true
		print("foto ", t, " vivos ", _m._ataque.vivos.size())
		t += 2.5
		await get_tree().create_timer(2.5 - 5.0 / 24.0).timeout
