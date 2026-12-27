extends SceneTree
## Calcula por dónde se puede caminar en el monte y en la huella, para que los británicos rodeen las rocas. Hay que repetirlo si cambia monte.glb o huella.glb.
## godot --headless --path . -s herramientas/hornear_caminos.gd [-- monte_trinchera]

const TERRENOS := {"monte": AABB(Vector3(-36, -40, -73), Vector3(72, 60, 87)), "monte_trinchera": AABB(Vector3(-40, -40, -75), Vector3(80, 60, 93)), "huella": AABB(Vector3(-52, -40, -134), Vector3(104, 60, 152))}

## Lo que el contraataque pone encima de la huella: el parapeto del nido (centro, radio, desde y hasta qué ángulo) y el camión quemado.
const NIDO := [Vector3(1.648, 0, -4.0), Vector2(0.95, 1.95), -2.45, 1.25]
const CAMION := [Vector3(-8.62, 0, -96.5), Vector2(1.5, 3.4), 1.15]


func _initialize() -> void:
	# Sin nada, todos; si no, los que se piden después de --
	var pedidos := OS.get_cmdline_user_args()
	for cual: String in TERRENOS:
		if pedidos and cual not in pedidos:
			continue
		await _hornear(cual)
	quit()


func _hornear(cual: String) -> void:
	await process_frame
	var monte: Node3D = (load("res://assets/modelos/%s.glb" % cual) as PackedScene).instantiate()
	root.add_child(monte)
	await physics_frame
	var malla := NavigationMesh.new()
	malla.cell_size = 0.25
	malla.cell_height = 0.15
	# La trinchera es angosta: con 0.5 no entraría nadie
	malla.agent_radius = 0.25 if cual == "monte_trinchera" else 0.5
	malla.agent_height = 1.65
	malla.agent_max_climb = 0.3
	malla.agent_max_slope = 40.0
	malla.region_min_size = 12
	malla.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	malla.filter_baking_aabb = TERRENOS[cual]
	var datos := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(malla, datos, monte)
	if cual == "huella":
		_tapar(datos)
	NavigationServer3D.bake_from_source_geometry_data(malla, datos)
	ResourceSaver.save(malla, "res://assets/modelos/%s_caminos.res" % cual)
	print(cual, " polígonos ", malla.get_polygon_count())
	monte.free()


func _tapar(datos: NavigationMeshSourceGeometryData3D) -> void:
	for i in 12:
		var esquinas := PackedVector3Array()
		for e: Vector2 in [Vector2(i, NIDO[1].x), Vector2(i + 1, NIDO[1].x), Vector2(i + 1, NIDO[1].y), Vector2(i, NIDO[1].y)]:
			var angulo := lerpf(NIDO[2], NIDO[3], e.x / 12.0)
			esquinas.append(NIDO[0] + Vector3(sin(angulo), 0, -cos(angulo)) * e.y)
		datos.add_projected_obstruction(esquinas, -40.0, 60.0, true)
	var chapa := PackedVector3Array()
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		chapa.append(CAMION[0] + Vector3(e.x * CAMION[1].x, 0, e.y * CAMION[1].y).rotated(Vector3.UP, CAMION[2]))
	datos.add_projected_obstruction(chapa, -40.0, 60.0, true)
