class_name Terreno
## Viste los montes modelados por código: les pone el pasto y la roca del juego, y un piso que suena al caminar.

## Metros de cada pedazo de suelo, y desde cuántas caras conviene partirlo.
const PEDAZO := 24.0
const GRANDE := 20000


static func vestir(modelo: Node3D, suelo: Material, roca: Material, pisadas: AudioStream) -> void:
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var nombre := String(malla.name)
		if nombre.begins_with("Suelo"):
			malla.material_override = suelo
			_pisar_sobre(malla, pisadas)
			partir(malla)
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


## Parte un suelo grande en pedazos iguales a la vista, para que la placa dibuje solo los que se ven (y en las sombras, solo los de cerca).
## Entero, se dibujaba completo varias veces por cuadro. Va después de hacerle el choque, que sigue siendo uno solo.
static func partir(malla: MeshInstance3D) -> void:
	if malla.mesh.get_surface_count() != 1:
		return
	var todo := malla.mesh.surface_get_arrays(0)
	var caras: PackedInt32Array = todo[Mesh.ARRAY_INDEX]
	if caras.size() / 3 < GRANDE:
		return
	var puntos: PackedVector3Array = todo[Mesh.ARRAY_VERTEX]
	var total := puntos.size()
	var celdas: Dictionary[Vector2i, PackedInt32Array] = {}
	for k in range(0, caras.size(), 3):
		var p := puntos[caras[k]]
		var c := Vector2i(floori(p.x / PEDAZO), floori(p.z / PEDAZO))
		if not celdas.has(c):
			celdas[c] = PackedInt32Array()
		celdas[c].append(caras[k])
		celdas[c].append(caras[k + 1])
		celdas[c].append(caras[k + 2])
	var material := malla.mesh.surface_get_material(0)
	var nuevo := PackedInt32Array()
	nuevo.resize(total)
	for c in celdas:
		nuevo.fill(-1)
		var suyas := celdas[c]
		var viejos := PackedInt32Array()
		for k in suyas.size():
			var v := suyas[k]
			if nuevo[v] < 0:
				nuevo[v] = viejos.size()
				viejos.append(v)
			suyas[k] = nuevo[v]
		var parte := []
		parte.resize(Mesh.ARRAY_MAX)
		for t in Mesh.ARRAY_MAX:
			if todo[t] == null or t == Mesh.ARRAY_INDEX:
				continue
			var de: Variant = todo[t]
			var cada: int = de.size() / total
			var corto: Variant = de.duplicate()
			corto.resize(viejos.size() * cada)
			for i in viejos.size():
				for q in cada:
					corto[i * cada + q] = de[viejos[i] * cada + q]
			parte[t] = corto
		parte[Mesh.ARRAY_INDEX] = suyas
		var junta := ArrayMesh.new()
		junta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parte)
		junta.surface_set_material(0, material)
		var m := MeshInstance3D.new()
		m.name = "Suelo_%d_%d" % [c.x, c.y]
		m.mesh = junta
		m.material_override = malla.material_override
		m.cast_shadow = malla.cast_shadow
		malla.add_child(m)
	malla.mesh = ArrayMesh.new()
