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
	martin.rotation.y = deg_to_rad(4.0)
	martin._ojos.rotation.x = deg_to_rad(-6.0)
	var sosa: Companero = _m._companeros[2]
	for c in _m._companeros:
		c.set_physics_process(false)
		c._pasar_a(Infante.Estado.ASOMADO)
	sosa.global_position = martin.global_position + Vector3(-0.95, 0.12, -0.75)
	sosa._pasar_a(Infante.Estado.CUBIERTO)
	sosa.rotation.y = deg_to_rad(-22.0)
	sosa.reset_physics_interpolation()
	if "prueba" in args:
		_probar()
	var b := Bengala.lanzar(_m, Vector3(6, -6, -95))
	b._prender()
	b._tiempo = 12.0
	for i in 12:
		await get_tree().process_frame
	get_viewport().disable_3d = false
	for i in 14:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/boceto.jpg" % args[0], 0.95)
	print("dibujos boceto")
	get_tree().quit()


func _probar() -> void:
	var aire := (_m.get_node("Ambiente") as WorldEnvironment).environment
	aire.background_energy_multiplier = 0.03
	aire.ambient_light_energy = 0.05
	aire.fog_light_color = Color(0.012, 0.016, 0.026)
	aire.fog_density = 0.006
	aire.volumetric_fog_density = 0.010
	aire.volumetric_fog_albedo = Color(0.55, 0.66, 0.85)
	aire.adjustment_contrast = 1.12
	aire.adjustment_saturation = 0.9
	(_m.get_node("Luna") as DirectionalLight3D).light_energy = 0.12
	(_m.get_node("Clima") as Clima).iluminar(Color(0.16, 0.20, 0.28), 0.5)
	for r: ShaderMaterial in (_m.get_node("Pedregal") as Pedregal)._vestidas.values():
		r.set_shader_parameter("tinte", Vector3(0.38, 0.38, 0.40))
		r.set_shader_parameter("mojada", 1.0)
	(_m.suelo as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.45, 0.44, 0.44))
	(_m.suelo as ShaderMaterial).set_shader_parameter("mojado", 1.0)
	(_m.get_node("Matorral").pasto as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.36, 0.38, 0.28))
