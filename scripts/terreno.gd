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


## Las paredes, los panes de turba y el techo del refugio. El suelo no hace sombra: la hacen las paredes, que son mucho más livianas.
static func vestir_trinchera(modelo: Node3D, paredes: Material) -> void:
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var nombre := String(malla.name)
		if ["Pared", "Tepes", "Techo"].any(func(n: String) -> bool: return nombre.begins_with(n)):
			malla.material_override = paredes
		elif nombre.begins_with("Suelo") or nombre.contains("Menudo"):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _pisar_sobre(malla: MeshInstance3D, pisadas: AudioStream) -> void:
	var piso := Piso.new()
	piso.pasos = pisadas
	piso.collision_layer = 4
	piso.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.shape = malla.mesh.create_trimesh_shape()
	piso.add_child(forma)
	malla.add_child(piso)
