class_name Pastizal
extends MultiMeshInstance3D
## Matas de pasto repartidas al azar por el terreno, menos donde se camina.

@export var cantidad := 16000
@export var hojas_por_mata := 16
@export var material: Material
## Hasta dónde hay pasto, en metros. Empieza en desde_z, donde es más tupido, y va hacia adelante.
@export var medio_ancho := 24.0
@export var desde_z := 9.0
@export var largo := 104.0
## Donde el pasto ya no crece de tanto pisar.
@export var pelado := Rect2(-5.5, -3.5, 11.0, 200.0)
## Junto a lo que se camina, hasta esta distancia del medio, el pasto es más ralo y más bajo.
@export var medio_gastado := 8.0
## Entre qué alturas puede estar el terreno.
@export var techo := 12.0
@export var fondo := -3.0


func _ready() -> void:
	# El choque del terreno recién se puede consultar después del primer paso de física
	await get_tree().physics_frame
	await get_tree().physics_frame
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	var espacio := get_world_3d().direct_space_state
	var lugares: Array[Transform3D] = []
	for i in cantidad:
		var x := azar.randf_range(-medio_ancho, medio_ancho)
		var z := -pow(azar.randf(), 1.7) * largo + desde_z
		if pelado.has_point(Vector2(x, z)) or (absf(x) < medio_gastado and azar.randf() < 0.4):
			continue
		var toque := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, techo, z), Vector3(x, fondo, z), 1))
		if not toque or toque.normal.y < 0.6 or toque.collider.is_in_group("chapa") or toque.collider.is_in_group("madera") or toque.collider.is_in_group("cemento") or toque.collider.is_in_group("roca") or toque.collider is PhysicsBody3D and not toque.collider is StaticBody3D or toque.collider is Interactuable:
			continue
		var alto := azar.randf_range(0.6, 1.5) * (0.6 if absf(x) < medio_gastado else 1.0)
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
	add_to_group(Rendimiento.GRUPO_MATAS)
	Rendimiento.ralear(self)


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
