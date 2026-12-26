class_name Granada
extends RigidBody3D
## Una granada de mano: rebota, rueda y explota a los pocos segundos. Empuja lo que está suelto alrededor.

const MECHA := 3.6
const ALCANCE := 9.0
const EMPUJE := 26.0

signal exploto(donde: Vector3)

static var _malla: Mesh


static func lanzar(mundo: Node3D, desde: Vector3, velocidad: Vector3) -> Granada:
	var nueva := Granada.new()
	mundo.add_child(nueva)
	nueva.global_position = desde
	nueva.reset_physics_interpolation()
	nueva.linear_velocity = velocidad
	nueva.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9))
	return nueva


func _ready() -> void:
	mass = 0.45
	collision_layer = 0
	collision_mask = 1
	continuous_cd = true
	# El pasto la frena: no se va rodando ladera abajo
	angular_damp = 7.0
	linear_damp = 0.25
	var agarre := PhysicsMaterial.new()
	agarre.bounce = 0.28
	agarre.friction = 0.9
	physics_material_override = agarre
	var forma := CollisionShape3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 0.035
	forma.shape = bola
	add_child(forma)
	var cuerpo := MeshInstance3D.new()
	cuerpo.mesh = _modelo()
	add_child(cuerpo)
	get_tree().create_timer(MECHA, false).timeout.connect(_explotar)


static func _modelo() -> Mesh:
	if _malla:
		return _malla
	var ovalo := SphereMesh.new()
	ovalo.radius = 0.032
	ovalo.height = 0.09
	ovalo.radial_segments = 16
	ovalo.rings = 8
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = Color(0.10, 0.12, 0.06)
	pintura.roughness = 0.6
	ovalo.material = pintura
	_malla = ovalo
	return _malla


func _explotar() -> void:
	var donde := global_position
	Explosion.en(get_parent(), donde, true)
	var consulta := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = ALCANCE
	consulta.shape = bola
	consulta.transform = Transform3D(Basis.IDENTITY, donde)
	consulta.collision_mask = 1
	for toque in get_world_3d().direct_space_state.intersect_shape(consulta, 48):
		var suelto := toque.collider as RigidBody3D
		if suelto:
			var va := suelto.global_position - donde
			suelto.freeze = false
			suelto.apply_impulse((va.normalized() + Vector3.UP * 0.7) * EMPUJE * (1.0 - minf(va.length() / ALCANCE, 0.95)) * minf(suelto.mass, 3.0), Vector3(randf_range(-0.1, 0.1), 0.05, randf_range(-0.1, 0.1)))
	exploto.emit(donde)
	queue_free()
