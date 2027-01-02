class_name Matorral
extends Node3D
## Matas de pasto y arbustos escaneados, en parches: cerca se ven enteros y lejos con menos caras.

const MODELOS := "res://assets/escaneados/matas.glb"
const PARCHE := 9.0
## De lejos, los parches se juntan de a nueve en uno solo, que se dibuja de una vez y usa antes las matas con menos caras: a esa distancia
## una mata mide cuatro puntos en la pantalla. Cerca no cambia nada.
const PARCHE_LEJOS := PARCHE * 3.0
const LEJOS := 45.0
const DETALLE_LEJOS := 0.15
const DETALLE_CERCA := 0.35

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
## Un terreno con trinchera (el .json de sus rocas): adentro no crece nada, y en el borde quedan las matas que no pisaron.
@export_file("*.json") var terreno: String
@export var del_borde := 0
## Con esto, las matas acompañan la huella del repliegue y dejan libre este medio ancho.
@export var huella := 0.0


var _tramos: Array[PackedFloat32Array] = []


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
	if terreno:
		for t: Array in Pedregal.leer(terreno).trinchera:
			_tramos.append(PackedFloat32Array(t))
	for grupo: Array in [["Pasto_", cantidad, pasto, Vector2(1.1, 2.4)], ["Arbusto_d", arbustos, arbusto, Vector2(0.7, 1.5)]]:
		var mallas := modelos.find_children(grupo[0] + "*", "MeshInstance3D").map(func(m: MeshInstance3D) -> Mesh: return m.mesh)
		var parches := {}
		var grandes := {}
		var en_el_borde: int = del_borde if grupo[0] == "Pasto_" and _tramos else 0
		for i in grupo[1] + en_el_borde:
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
			if i >= grupo[1]:
				var t := _tramos[azar.randi() % _tramos.size()]
				p = Vector2(t[0], t[1]).lerp(Vector2(t[3], t[4]), azar.randf()) + Vector2.from_angle(azar.randf() * TAU) * (t[2] + azar.randf_range(0.10, 1.5))
				if _al_borde(p) < 0.10 or ruido.get_noise_2dv(p * 6.0) < -0.12:
					continue
			elif _tramos and _al_borde(p) < 0.55:
				continue
			elif p.length() < pelado or ruido.get_noise_2dv(p) + azar.randf_range(-0.25, 0.25) < -0.12:
				continue
			var toque := _tocar(p)
			if not toque or toque.normal.y < 0.7:
				continue
			var cual := azar.randi() % mallas.size()
			var alto := azar.randf_range(grupo[3].x, grupo[3].y) * (0.62 if i >= grupo[1] else 1.0)
			var t := Transform3D(Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(alto, alto * azar.randf_range(0.7, 1.1), alto)), toque.position - Vector3(0, 0.03, 0))
			(parches.get_or_add([cual, floori(p.x / PARCHE), floori(p.y / PARCHE)], []) as Array).append(t)
			(grandes.get_or_add([cual, floori(p.x / PARCHE_LEJOS), floori(p.y / PARCHE_LEJOS)], []) as Array).append(t)
		var juntos := {}
		for clave: Array in grandes:
			var g := _poner(mallas[clave[0]], grandes[clave], grupo[2])
			g.visibility_range_begin = LEJOS
			juntos[clave] = g
		for clave: Array in parches:
			# El de cerca aparece cuando el grande se esconde
			var m := _poner(mallas[clave[0]], parches[clave], grupo[2])
			# Los arbustos no: con menos caras se quedan sin hojas
			if grupo[0] == "Pasto_":
				m.lod_bias = DETALLE_CERCA
				juntos[[clave[0], floori(clave[1] / 3.0), floori(clave[2] / 3.0)]].lod_bias = DETALLE_LEJOS
			m.visibility_parent = m.get_path_to(juntos[[clave[0], floori(clave[1] / 3.0), floori(clave[2] / 3.0)]])
	modelos.free()


## Metros hasta el borde de la trinchera; negativo, adentro.
func _al_borde(p: Vector2) -> float:
	var mejor := INF
	for t in _tramos:
		var a := Vector2(t[0], t[1])
		var b := Vector2(t[3], t[4])
		var k := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		mejor = minf(mejor, p.distance_to(a.lerp(b, k)) - lerpf(t[2], t[5], k))
	return mejor


func _tocar(p: Vector2) -> Dictionary:
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 30, p.y), Vector3(p.x, -40, p.y), 1 | 4))
	if toque and (toque.collider.is_in_group("roca") or toque.collider.is_in_group("madera") or toque.collider.is_in_group("chapa") or toque.collider.is_in_group("bolsa") or not toque.collider is StaticBody3D and not toque.collider is Area3D):
		return {}
	return toque


func _poner(malla: Mesh, donde: Array, material: Material) -> MultiMeshInstance3D:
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
	nodo.add_to_group(Rendimiento.GRUPO_MATAS)
	add_child(nodo)
	return nodo
