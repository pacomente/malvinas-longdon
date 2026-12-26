class_name Aliento
## El vapor que sale de la boca con el frío.


## Una bocanada que se lleva el viento. denso: cuánto se ve.
static func soplar(padre: Node3D, desde: Vector3, hacia: Vector3, denso := 0.075) -> void:
	var m := ParticleProcessMaterial.new()
	m.direction = hacia + Vector3.DOWN * 0.7
	m.spread = 17.0
	m.initial_velocity_min = 0.35
	m.initial_velocity_max = 0.8
	m.damping_min = 0.5
	m.damping_max = 0.8
	m.gravity = Vector3(0.22, 0.10, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.8
	m.scale_max = 1.9
	m.scale_curve = curva([Vector2(0, 0.25), Vector2(0.4, 0.8), Vector2(1, 1)])
	m.alpha_curve = curva([Vector2(0, 0), Vector2(0.15, 1), Vector2(1, 0)])
	m.color = Color(0.80, 0.88, 0.95, denso)
	m.anim_offset_min = 0.6
	m.anim_offset_max = 0.9
	m.anim_speed_min = 0.0
	m.anim_speed_max = 0.1
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * 0.19
	var mat := Mancha.animado(Mancha.HUMO)
	mat.proximity_fade_distance = 0.08
	cuadro.material = mat
	var p := GPUParticles3D.new()
	p.amount = 12
	p.lifetime = 1.5
	p.one_shot = true
	p.explosiveness = 0.72
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = m
	p.draw_pass_1 = cuadro
	p.finished.connect(p.queue_free)
	padre.add_child(p)
	p.global_position = desde
	p.emitting = true


static func curva(puntos: Array[Vector2]) -> CurveTexture:
	var c := Curve.new()
	for punto in puntos:
		c.add_point(punto)
	var textura := CurveTexture.new()
	textura.curve = c
	return textura
