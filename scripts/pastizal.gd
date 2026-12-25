class_name Pastizal
extends MultiMeshInstance3D
## Matas de pasto repartidas al azar por el terreno, menos donde se camina y en la línea de tiro.

@export var cantidad := 16000
@export var hojas_por_mata := 16
@export var material: Material


func _ready() -> void:
	# El choque del terreno recién se puede consultar después del primer paso de física
	await get_tree().physics_frame
	await get_tree().physics_frame
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	var espacio := get_world_3d().direct_space_state
	var lugares: Array[Transform3D] = []
	for i in cantidad:
		var x := azar.randf_range(-24.0, 24.0)
		var z := -pow(azar.randf(), 1.7) * 104.0 + 9.0
		var pelado := absf(x) < 5.5 and z > -3.5
		if pelado or (absf(x) < 8.0 and azar.randf() < 0.4):
			continue
		var toque := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 12, z), Vector3(x, -3, z), 1))
		if not toque or toque.normal.y < 0.6 or toque.collider.is_in_group("chapa") or toque.collider.is_in_group("madera") or toque.collider.is_in_group("cemento"):
			continue
		var alto := azar.randf_range(0.6, 1.5) * (0.6 if absf(x) < 8.0 else 1.0)
		lugares.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(1.0, alto, 1.0)), toque.position - Vector3(0, 0.01, 0)))
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = _mata(azar)
	m.instance_count = lugares.size()
	for i in lugares.size():
		m.set_instance_transform(i, lugares[i])
		m.set_instance_color(i, Color(azar.randf_range(0.75, 1.25), azar.randf_range(0.8, 1.15), azar.randf_range(0.7, 1.1)))
	multimesh = m


## Hojas finas que se doblan hacia afuera.
func _mata(azar: RandomNumberGenerator) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in hojas_por_mata:
		var giro := azar.randf() * TAU
		var hacia := Vector3(cos(giro), 0, sin(giro))
		var lado := Vector3(-sin(giro), 0, cos(giro)) * azar.randf_range(0.005, 0.009)
		var pie := Vector3(azar.randfn(0, 0.09), 0, azar.randfn(0, 0.09))
		var alto := azar.randf_range(0.10, 0.27)
		var dobla := azar.randf_range(0.02, 0.10)
		var antes: Array[Vector3] = [pie - lado, pie + lado]
		for k in range(1, 3):
			var t := k / 2.0
			var c := pie + hacia * dobla * t * t + Vector3.UP * alto * t
			var ahora: Array[Vector3] = [c - lado * (1.0 - t), c + lado * (1.0 - t)]
			for v: Array in [[antes[0], t - 0.5], [antes[1], t - 0.5], [ahora[1], t], [antes[0], t - 0.5], [ahora[1], t], [ahora[0], t]].slice(0, 6 if k == 1 else 3):
				s.set_uv(Vector2(0, v[1]))
				s.set_normal(Vector3.UP)
				s.add_vertex(v[0])
			antes = ahora
	s.set_material(material)
	return s.commit()
