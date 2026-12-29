extends Node3D
## Saca la foto de la familia que Martín encuentra en el bolsillo: él, la mamá y el papá en la cocina, en marzo de 1976. Son los personajes del juego.
## Uso: godot --path . --resolution 1200x900 res://herramientas/foto_familia.tscn -- <familia.png>, y después revelar_familia.py.

const GENTE: Array[Array] = [["madre_pie", Vector3(-0.21, 0, -1.40), 0.20, "Sonrisa"], ["padre_pie", Vector3(0.29, 0, -1.46), -0.18, "Sonrisa"], ["martin", Vector3(0.03, 0, -1.16), 0.02, "Sonrisa"]]


func _ready() -> void:
	add_child((load("res://assets/modelos/cocina.glb") as PackedScene).instantiate())
	var ambiente := WorldEnvironment.new()
	var aire := Environment.new()
	aire.background_mode = Environment.BG_COLOR
	aire.background_color = Color(0.9, 0.85, 0.75)
	aire.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.ambient_light_color = Color(1.0, 0.85, 0.68)
	aire.ambient_light_energy = 0.55
	aire.tonemap_mode = Environment.TONE_MAPPER_ACES
	aire.ssao_enabled = true
	ambiente.environment = aire
	add_child(ambiente)
	for g in GENTE:
		var quien := (load("res://assets/modelos/%s.glb" % g[0]) as PackedScene).instantiate() as Node3D
		add_child(quien)
		quien.position = g[1]
		quien.rotation.y = g[2]
		var animador: AnimationPlayer = quien.find_children("*", "AnimationPlayer", true, false)[0]
		animador.play("Quieto")
		animador.advance(randf() * 2.0)
		animador.pause()
		var cara := Cara.en(quien)
		if cara:
			cara.gesto = g[3]
			cara.fuerza = 1.6
			cara.ademas = {"Enojo": -0.55, "Triste": 0.20}
	# El flash de la cámara del papá, apoyada en la heladera, y la lámpara de la cocina
	for l: Array in [[Vector3(-0.35, 1.75, 1.2), 0.95, 6.0, Color(1.0, 0.95, 0.88)], [Vector3(0.0, 2.1, -0.4), 0.55, 4.0, Color(1.0, 0.78, 0.55)]]:
		var luz := OmniLight3D.new()
		luz.position = l[0]
		luz.light_energy = l[1]
		luz.omni_range = l[2]
		luz.light_color = l[3]
		luz.light_size = 0.12
		luz.shadow_enabled = true
		add_child(luz)
	var camara := Camera3D.new()
	add_child(camara)
	camara.look_at_from_position(Vector3(-0.05, 1.42, 0.75), Vector3(0.03, 1.28, -1.3))
	camara.fov = 40.0
	camara.make_current()
	for i in 17:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	OS.kill(OS.get_process_id())
