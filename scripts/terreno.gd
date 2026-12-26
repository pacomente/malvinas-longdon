class_name Terreno
## Viste los montes modelados por código: les pone el pasto y la roca del juego, y un piso que suena al caminar.


static func vestir(modelo: Node3D, suelo: Material, roca: Material, pisadas: AudioStream) -> void:
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var nombre := String(malla.name)
		if nombre.begins_with("Suelo"):
			malla.material_override = suelo
			_pisar_sobre(malla, pisadas)
		elif nombre.contains("Rocas") or nombre.contains("Piedras"):
			malla.material_override = roca
		elif nombre.contains("Terrones"):
			malla.material_override = suelo


static func _pisar_sobre(malla: MeshInstance3D, pisadas: AudioStream) -> void:
	var piso := Piso.new()
	piso.pasos = pisadas
	piso.collision_layer = 4
	piso.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.shape = malla.mesh.create_trimesh_shape()
	piso.add_child(forma)
	malla.add_child(piso)
