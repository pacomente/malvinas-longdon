extends Node3D
## El polvo y las chispas de los tiros, de cerca y con poca luz.  godot --path . res://pruebas/fotos_impacto.tscn -- <carpeta>


func _ready() -> void:
	var camara := Camera3D.new()
	camara.position = Vector3(0, 1.2, 4.5)
	add_child(camara)
	var aire := WorldEnvironment.new()
	aire.environment = Environment.new()
	aire.environment.background_mode = Environment.BG_COLOR
	aire.environment.background_color = Color(0.09, 0.10, 0.13)
	aire.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.environment.ambient_light_color = Color(0.35, 0.4, 0.5)
	aire.environment.ambient_light_energy = 0.6
	add_child(aire)
	var luna := DirectionalLight3D.new()
	luna.rotation = Vector3(-0.6, 0.7, 0)
	luna.light_energy = 0.6
	add_child(luna)
	var pared := StaticBody3D.new()
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	(malla.mesh as BoxMesh).size = Vector3(8, 0.1, 4)
	pared.add_child(malla)
	add_child(pared)
	var efectos := EfectosTiro.new()
	add_child(efectos)
	for i in 4:
		efectos.impacto(Vector3(-2.4 + i * 1.6, 0.06, 0.5), Vector3.UP, pared, ["tierra", "roca", "chapa", "madera"][i])
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/impacto.png" % OS.get_cmdline_user_args()[0])
	print("dibujos impacto")
	get_tree().quit()
