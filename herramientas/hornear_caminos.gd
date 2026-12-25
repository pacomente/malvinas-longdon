extends SceneTree
## Calcula por dónde se puede caminar en el monte, para que los británicos rodeen las rocas. Hay que repetirlo si cambia monte.glb.
## godot --headless --path . -s herramientas/hornear_caminos.gd

const SALIDA := "res://assets/modelos/monte_caminos.res"


func _initialize() -> void:
	_hornear()


func _hornear() -> void:
	await process_frame
	var monte: Node3D = (load("res://assets/modelos/monte.glb") as PackedScene).instantiate()
	root.add_child(monte)
	await physics_frame
	var malla := NavigationMesh.new()
	malla.cell_size = 0.25
	malla.cell_height = 0.15
	malla.agent_radius = 0.5
	malla.agent_height = 1.65
	malla.agent_max_climb = 0.3
	malla.agent_max_slope = 40.0
	malla.region_min_size = 12
	malla.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	malla.filter_baking_aabb = AABB(Vector3(-36, -40, -73), Vector3(72, 60, 87))
	var datos := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(malla, datos, monte)
	NavigationServer3D.bake_from_source_geometry_data(malla, datos)
	ResourceSaver.save(malla, SALIDA)
	print("polígonos ", malla.get_polygon_count())
	quit()
