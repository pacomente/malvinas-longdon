class_name Campamento
extends Node3D
## Las carpas y las cosas de la compañía, a los costados de la huella donde se forma. Las posiciones son metros recorridos y cuánto al costado.

const COSAS: PackedScene = preload("res://assets/modelos/campamento.glb")
## Qué, dónde y cuánto girado.
const LUGARES := [
	["CarpaGrande", 141.0, 9.2, -0.5], ["CarpaGrande", 146.5, 11.5, -0.2], ["CarpaGrande", 139.0, 15.8, 0.2], ["CarpaGrande", 141.5, -14.0, 0.4], ["CarpaGrande", 149.0, -14.5, 0.2], ["CarpaGrande", 163.0, -13.0, -0.1], ["CarpaGrande", 168.0, 11.0, 0.15],
	["CarpaChica", 137.6, 10.4, 0.9], ["CarpaChica", 135.0, 12.6, 0.7], ["CarpaChica", 134.0, -11.0, 0.5], ["CarpaChica", 137.0, -12.4, 0.35], ["CarpaChica", 146.0, 5.8, 0.2],
	["Tambor", 140.4, 5.2, 0.0], ["Tambor", 140.9, 5.9, 2.0], ["Tambor", 141.4, 5.2, 4.0], ["Tambor", 139.9, 5.9, 1.0],
	["Bidon", 139.7, 5.1, 0.4], ["Bidon", 139.4, 5.4, 0.9], ["Bidon", 141.9, -4.4, 1.2], ["Bidon", 141.6, -4.1, 1.5],
	["CajonMilitar", 142.0, -5.0, 0.2], ["CajonMilitar", 142.9, -4.6, 0.5], ["CajonMilitar", 138.2, 6.9, 1.3], ["CajonMilitar", 138.9, 7.4, 1.1], ["CajonMilitar", 140.2, -10.6, 0.7],
	["Estufa", 142.4, 6.4, 0.0],
]


## Una sola cosa del campamento, para usarla en otro lado.
static func pieza(cual: String) -> MeshInstance3D:
	var modelos := COSAS.instantiate()
	var copia := (modelos.find_child(cual, true, false) as MeshInstance3D).duplicate() as MeshInstance3D
	modelos.free()
	return copia


## Hay que llamarla cuando el suelo ya tiene sus choques.
## Con otros lugares se arma otro campamento, y sin estufa no hay humo.
func armar(lugares: Array = LUGARES) -> void:
	for l: Array in lugares:
		var cosa := pieza(l[0])
		add_child(cosa)
		var donde := Repliegue.en_la_huella(l[1], l[2])
		cosa.global_position = Vector3(donde.x, _suelo(donde), donde.z)
		cosa.rotation.y = l[3]
		if l[0] == "Estufa":
			add_child(_humo(cosa.position + Vector3.UP))


func _suelo(p: Vector3) -> float:
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 40.0, p + Vector3.DOWN * 60.0, Caminante.SUELO))
	return toque.position.y if toque else p.y


## El hilo de humo de la estufa, volcado por el viento.
func _humo(desde: Vector3) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.3, 1, 0)
	m.spread = 8.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.0
	m.gravity = Vector3(0.7, 0.15, 0.2)
	m.angle_max = 360.0
	m.scale_min = 0.5
	m.scale_max = 1.0
	m.scale_curve = Aliento.curva([Vector2(0, 0.15), Vector2(1, 1)])
	m.alpha_curve = Aliento.curva([Vector2(0, 0), Vector2(0.1, 1), Vector2(1, 0)])
	m.color = Color(0.62, 0.64, 0.66, 0.30)
	m.anim_offset_max = 1.0
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * 2.4
	cuadro.material = Mancha.animado(Mancha.BOCANADAS, true, 2)
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = m
	p.draw_pass_1 = cuadro
	p.position = desde
	return p
