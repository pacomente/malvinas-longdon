extends Node3D
## Tira de cuadros de cómo se mueven los británicos, en un llano vacío y de día, para mirarlos de cerca.
## godot --path . --fixed-fps 60 res://pruebas/fotos_enemigos.tscn -- <carpeta> [caida corre cubierto pega herido]

const CUADROS := 12

## Un llano sin rocas ni pelea.
class Llano extends Ataque:
	func _ready() -> void:
		voces.ataque = self
		set_physics_process(false)
	func blanco() -> Vector3: return Vector3(0, 1.4, 14)
	func pedir_turno(b: Britanico) -> bool: return b.has_meta("tira")
	func soltar_turno(_b: Britanico) -> void: pass
	func dificultad_de(_q: CharacterBody3D) -> float: return 1.0
	func tiro_de(_q: Britanico, _d: Vector3, _h: Vector3, _t: bool, _s := true) -> void: pass
	func se_ve(_d: Vector3, _h: Vector3) -> bool: return true

class Meta extends CharacterBody3D:
	func pecho() -> Vector3: return Vector3(0, 1.4, 14)

var _llano := Llano.new()
var _meta := Meta.new()
var _carpeta := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_carpeta = args[0]
	seed(int(OS.get_environment("SEMILLA")) if OS.has_environment("SEMILLA") else 3)
	var piso := StaticBody3D.new()
	piso.collision_layer = 1 | 4
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	piso.add_child(forma)
	var malla := MeshInstance3D.new()
	malla.mesh = PlaneMesh.new()
	(malla.mesh as PlaneMesh).size = Vector2(60, 60)
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.32, 0.33, 0.27)
	malla.material_override = gris
	piso.add_child(malla)
	add_child(piso)
	# Como la ladera: sube hacia donde van
	piso.rotation.x = 0.12
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.7, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var aire := WorldEnvironment.new()
	aire.environment = Environment.new()
	aire.environment.background_mode = Environment.BG_COLOR
	aire.environment.background_color = Color(0.55, 0.6, 0.66)
	aire.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.environment.ambient_light_color = Color.WHITE
	aire.environment.ambient_light_energy = 0.6
	add_child(aire)
	add_child(_llano)
	add_child(_meta)
	var ojo := Camera3D.new()
	ojo.fov = 40
	add_child(ojo)
	ojo.make_current()
	for cual: String in args.slice(1) if args.size() > 1 else ["caida", "corre", "cubierto", "pega"]:
		await _tomar(cual, ojo)
	OS.kill(OS.get_process_id())


## Lo deja herido sin sortearlo.
func ataque_a(b: Britanico) -> void:
	b.estado = Britanico.Estado.CAIDO
	b._quedar_herido()


func _tomar(cual: String, ojo: Camera3D) -> void:
	var estan: Array[Britanico] = []
	for i in 3:
		var b := Britanico.new()
		b.ataque = _llano
		b.objetivo = _meta
		_llano.add_child(b)
		b.global_position = Vector3(i * 1.9 - 1.9, 0, 0)
		b.rotation.y = PI
		estan.append(b)
	ojo.look_at_from_position(Vector3(4.2, 1.9, 6.6), Vector3(0, 0.7, 0.4))
	ojo.fov = 24 if cual in ["caida", "pega"] else 40
	RenderingServer.render_loop_enabled = false
	for i in 40:
		await get_tree().physics_frame
	var cada := 6
	match cual:
		"caida":
			estan[1].correr_por(PackedVector3Array([Vector3(0, 0, 9)]))
			estan[0]._pasar_a(Britanico.Estado.ASOMADO)
			estan[0]._espera = 9.0
			estan[1].global_position.z = -1.8
			for i in 34:
				await get_tree().physics_frame
			for b in estan:
				b.lastimar(200.0, Vector3(0.5, 1, 14))
			cada = 9
		"herido":
			for b in estan:
				b._pasar_a(Britanico.Estado.ASOMADO)
			estan[0].correr_por(PackedVector3Array([estan[0].global_position + Vector3(0, 0, 9)]))
			estan[0].global_position.z -= 1.5
			for i in 30:
				await get_tree().physics_frame
			for b in estan:
				ataque_a(b)
			estan[0]._soldado.quejarse([["HeridoCae", 2.8], ["HeridoDeCostado", 2.0], ["HeridoSeArrastra", 12.0]])
			cada = 60
		"corre":
			for b in estan:
				b.global_position.z = -3.0
				b.correr_por(PackedVector3Array([b.global_position + Vector3(0, 0, 3), b.global_position + Vector3(-1.5, 0, 6.5)]))
			cada = 11
		"cubierto":
			estan[1].set_meta("tira", true)
			estan[2].set_meta("tira", true)
			cada = 30
		"pega":
			estan[1]._pasar_a(Britanico.Estado.ASOMADO)
			for i in 20:
				await get_tree().physics_frame
			for b in estan:
				b.lastimar(40.0, Vector3(0.5, 1, 14))
			cada = 4
	for k in CUADROS:
		for i in cada:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_carpeta, cual, k], 0.9)
		RenderingServer.render_loop_enabled = false
	for b in estan:
		b.queue_free()
