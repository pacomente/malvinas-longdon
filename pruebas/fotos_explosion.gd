extends Node3D
## Una explosión cuadro por cuadro y un fuego a lo lejos.  godot --path . res://pruebas/fotos_explosion.tscn -- <carpeta> <dia|noche>

const MOMENTOS := [2, 4, 8, 14, 26, 50]


func _ready() -> void:
	var dato := OS.get_cmdline_user_args()
	var noche := dato.size() > 1 and dato[1] == "noche"
	var camara := Camera3D.new()
	camara.position = Vector3(0, 1.6, 0)
	add_child(camara)
	var aire := WorldEnvironment.new()
	var e := Environment.new()
	aire.environment = e
	var cielo := PanoramaSkyMaterial.new()
	cielo.panorama = load("res://assets/texturas/cielo_amanecer.jpg")
	e.sky = Sky.new()
	e.sky.sky_material = cielo
	e.background_mode = Environment.BG_COLOR if noche else Environment.BG_SKY
	e.background_color = Color(0.02, 0.025, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.55, 0.65)
	e.ambient_light_energy = 0.12 if noche else 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	add_child(aire)
	var luz := DirectionalLight3D.new()
	luz.look_at_from_position(Vector3(-10, 8, 38), Vector3.ZERO)
	luz.light_energy = 0.1 if noche else 0.9
	add_child(luz)
	var suelo := MeshInstance3D.new()
	suelo.mesh = PlaneMesh.new()
	(suelo.mesh as PlaneMesh).size = Vector2(400, 400)
	var turba := StandardMaterial3D.new()
	turba.albedo_color = Color(0.16, 0.14, 0.09)
	suelo.material_override = turba
	add_child(suelo)
	Fuego.en(self, Vector3(-28, 0, -60), 1.6)
	for i in 3:
		await RenderingServer.frame_post_draw
	Explosion.en(self, Vector3(2.5, 0, -11))
	for i in MOMENTOS[-1] + 1:
		await RenderingServer.frame_post_draw
		if i in MOMENTOS:
			get_viewport().get_texture().get_image().save_jpg("%s/x%02d.jpg" % [dato[0], i])
	print("dibujos explosion")
	get_tree().quit()
