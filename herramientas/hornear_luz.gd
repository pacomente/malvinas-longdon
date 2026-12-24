extends Node
## Calcula cómo rebota la luz en la cocina y lo guarda. Hay que repetirlo si cambian los modelos.
## godot --path . res://herramientas/hornear_luz.tscn


func _ready() -> void:
	var escena: Node3D = (load("res://escenas/capitulo_1.tscn") as PackedScene).instantiate()
	escena.set_script(null)
	add_child(escena)
	for persona: String in ["Padre", "Madre", "Camion"]:
		escena.get_node(persona).free()
	var gi: VoxelGI = escena.get_node("Rebote")
	gi.data = null
	gi.bake(escena)
	var datos := gi.data
	datos.energy = 2.4
	datos.interior = true
	datos.use_two_bounces = true
	datos.dynamic_range = 2.0
	print("guardado: ", error_string(ResourceSaver.save(datos, "res://assets/modelos/cocina_rebote.res", ResourceSaver.FLAG_COMPRESS)))
	get_tree().quit()
