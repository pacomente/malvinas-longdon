extends Node
## Capturas de la misión.  godot --path . res://pruebas/fotos_longdon.tscn -- <carpeta> [nombres...]

## Dónde está parado (x, z), giro e inclinación en grados, postura, si apunta y con bengala prendida.
const VISTAS := {
	"noche": [0.0, 0.1, 4.0, -8.0, 0, false, false], "pozo": [0.0, 0.1, 4.0, -8.0, 0, false, true], "mira": [0.0, 0.1, 6.0, -8.6, 0, true, true], "latas": [-2.0, -17.0, 0.0, -10.0, 1, true, true],
	"cajas": [2.0, -22.0, -12.0, -12.0, 0, false, true], "ladera": [-4.0, -38.0, 160.0, 8.0, 0, false, true], "asomado": [0.0, 0.1, 10.0, -6.0, 1, false, true], "tiro": [0.0, 0.1, 4.0, -8.0, 0, false, false], "granada": [0.0, 0.1, -14.0, -8.0, 0, false, false],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _foto(args[0], nombre, VISTAS[nombre])
	get_tree().quit()


func _foto(carpeta: String, nombre: String, v: Array) -> void:
	var m: Longdon = (load("res://escenas/longdon.tscn") as PackedScene).instantiate()
	m.set_meta("quieto", true)
	add_child(m)
	var martin := m._martin
	(m.get_node("Pantalla") as Pantalla).sin_telon()
	m._tablero.show()
	await get_tree().physics_frame
	var suelo := m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v[0], 30, v[1]), Vector3(v[0], -40, v[1]), 1, [martin.get_rid()]))
	martin.libre = true
	martin.ponerse(v[4])
	martin.global_position = suelo.position + Vector3(0, 0.05, 0)
	martin.reset_physics_interpolation()
	martin.rotation.y = deg_to_rad(v[2])
	martin._ojos.rotation.x = deg_to_rad(v[3])
	if v[5]:
		Input.action_press("apuntar")
	if nombre == "asomado":
		Input.action_press("asomar_derecha")
	if v[6]:
		var b := Bengala.lanzar(m, Vector3(-12, -6, -62))
		b._prender()
		b._tiempo = 3.0
	for i in 40:
		await get_tree().process_frame
	if nombre == "tiro":
		martin._disparar()
	elif nombre == "granada":
		Explosion.en(m, Vector3(6.0, -3.2, -27.0), true)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	print("dibujos ", nombre)
	Input.action_release("apuntar")
	Input.action_release("asomar_derecha")
	m.free()
