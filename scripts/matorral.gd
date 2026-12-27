class_name Matorral
extends Node3D
## Matas de pasto y arbustos escaneados, en parches: cerca se ven enteros y lejos con menos caras.

const MODELOS := "res://assets/escaneados/matas.glb"
const PARCHE := 9.0

@export var cantidad := 9500
@export var arbustos := 0
@export var zona := Rect2(-34, -70, 68, 88)
@export var pasto: Material
@export var arbusto: Material
## Sin matas a esta distancia del origen.
@export var pelado := 2.4
## Otro lugar pisado, sin matas: x, z y radio.
@export var pisado := Vector3.ZERO
@export var semilla := 12
## Con esto, las matas acompañan la huella del repliegue y dejan libre este medio ancho.
@export var huella := 0.0


func _ready() -> void:
	# El choque del terreno recién se puede consultar después del primer paso de física
	for i in 2:
		await get_tree().physics_frame
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 0.09
	var modelos := (load(MODELOS) as PackedScene).instantiate()
	for grupo: Array in [["Pasto_", cantidad, pasto, Vector2(1.1, 2.4)], ["Arbusto_d", arbustos, arbusto, Vector2(0.7, 1.5)]]:
		var mallas := modelos.find_children(grupo[0] + "*", "MeshInstance3D").map(func(m: MeshInstance3D) -> Mesh: return m.mesh)
		var parches := {}
		for i in grupo[1]:
			# Más tupido cerca del pozo, que es donde se mira de cerca
			var p := Vector2(azar.randf_range(zona.position.x, zona.end.x), azar.randf_range(zona.position.y, zona.end.y))
			var cerca := 1.0 if azar.randf() < 0.55 else 0.45
			if huella > 0.0:
				p.x *= cerca
				if absf(p.x) < huella:
					continue
				p.x += Repliegue.medio(-p.y)
			else:
				p *= cerca
			if p.distance_to(Vector2(pisado.x, pisado.y)) < pisado.z:
				continue
			if p.length() < pelado or ruido.get_noise_2dv(p) + azar.randf_range(-0.25, 0.25) < -0.12:
				continue
			var toque := _tocar(p)
			if not toque or toque.normal.y < 0.7:
				continue
			var cual := azar.randi() % mallas.size()
			var alto := azar.randf_range(grupo[3].x, grupo[3].y)
			var t := Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto, alto * azar.randf_range(0.7, 1.1), alto)), toque.position - Vector3(0, 0.03, 0))
			(parches.get_or_add([cual, floori(p.x / PARCHE), floori(p.y / PARCHE)], []) as Array).append(t)
		for clave: Array in parches:
			_poner(mallas[clave[0]], parches[clave], grupo[2])
	modelos.free()


func _tocar(p: Vector2) -> Dictionary:
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 30, p.y), Vector3(p.x, -40, p.y), 1 | 4))
	if toque and (toque.collider.is_in_group("roca") or toque.collider.is_in_group("madera") or toque.collider.is_in_group("chapa") or not toque.collider is StaticBody3D and not toque.collider is Area3D):
		return {}
	return toque


func _poner(malla: Mesh, donde: Array, material: Material) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = malla
	m.instance_count = donde.size()
	for i in donde.size():
		m.set_instance_transform(i, donde[i])
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = m
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
