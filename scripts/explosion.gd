class_name Explosion
extends Node3D
## Un impacto de artillería: destello, tierra que vuela y humo que queda. Se borra sola.

const SEGUNDOS := 9.0


## Una granada de mano es más chica y aturde solo de cerca.
const DE_MANO := 0.5
const ATURDE_DE_MANO := 9.0

var _medida := 1.0


## Explota en ese punto, con su sonido.
static func en(mundo: Node3D, donde: Vector3, de_mano := false) -> Explosion:
	var nueva := Explosion.new()
	nueva._medida = DE_MANO if de_mano else 1.0
	nueva.position = mundo.global_transform.affine_inverse() * donde
	mundo.add_child(nueva)
	Sonidos.explosion(donde, ATURDE_DE_MANO if de_mano else Sonidos.EXPLOSION_CERCA)
	return nueva


func _ready() -> void:
	_destello()
	# Terrones, polvo y humo: cada uno más liviano y más lento que el anterior
	_nube(110, 2.6, 0.32, Vector2(7, 19), -9.8, 26.0, Color(0.045, 0.034, 0.024, 1.0), Vector2(0.3, 1.1), false)
	_nube(46, 3.2, 2.6, Vector2(2, 11), -3.0, 34.0, Color(0.1, 0.08, 0.06, 0.55), Vector2(0.6, 1.3), true)
	_nube(26, SEGUNDOS - 0.5, 4.4, Vector2(0.6, 3.2), 0.25, 60.0, Color(0.12, 0.115, 0.11, 0.26), Vector2(0.7, 1.5), true)
	get_tree().create_timer(SEGUNDOS, false).timeout.connect(queue_free)


func _destello() -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.62, 0.28)
	luz.light_energy = 55.0
	luz.omni_range = 70.0 * _medida
	luz.position.y = 1.2
	add_child(luz)
	var bola := MeshInstance3D.new()
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(10, 10)
	bola.mesh = cuadro
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fuego.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fuego.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fuego.billboard_keep_scale = true
	fuego.albedo_texture = Mancha.resplandor()
	fuego.albedo_color = Color(5.5, 4.2, 2.8)
	fuego.disable_fog = true
	fuego.render_priority = 10
	# Se funde con el suelo en vez de cortarse en línea recta
	fuego.proximity_fade_enabled = true
	fuego.proximity_fade_distance = 3.0
	bola.material_override = fuego
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bola.position.y = 0.9
	# De lejos lo que se ve es el resplandor en la bruma, por encima de las lomas
	var resplandor := maxf(1.0, global_position.distance_to(Sonidos.oyente()) * 0.03) * _medida
	bola.scale = Vector3.ONE * resplandor
	add_child(bola)
	var t := create_tween().set_parallel()
	t.tween_property(luz, "light_energy", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(fuego, "albedo_color", Color(0, 0, 0), 0.3)
	t.tween_property(bola, "scale", Vector3.ONE * resplandor * 1.5, 0.3)
	t.chain().tween_callback(bola.hide)
	t.chain().tween_callback(luz.hide)


func _nube(cuantas: int, duran: float, medida: float, rapidez: Vector2, cae: float, abre: float, color: Color, crece: Vector2, frena: bool) -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.7
	m.direction = Vector3.UP
	m.spread = abre
	m.initial_velocity_min = rapidez.x * sqrt(_medida)
	m.initial_velocity_max = rapidez.y * sqrt(_medida)
	m.gravity = Vector3(0.5 if frena else 0.0, cae, 0)
	m.damping_min = 2.0 if frena else 0.0
	m.damping_max = 4.0 if frena else 0.0
	m.angle_max = 360.0
	m.scale_min = crece.x
	m.scale_max = crece.y
	m.color = color
	if frena:
		m.scale_curve = _curva([Vector2(0, 0.25), Vector2(0.25, 0.8), Vector2(1, 1.0)])
	m.alpha_curve = _curva([Vector2(0, 1), Vector2(0.35, 0.8), Vector2(1, 0)])
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * medida * _medida
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Mancha.humo() if frena else Mancha.redonda([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)], [0.0, 0.5, 0.8])
	cuadro.material = mat
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = duran
	p.one_shot = true
	p.explosiveness = 0.97
	p.visibility_aabb = AABB(Vector3(-20, -3, -20), Vector3(40, 30, 40))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = m
	p.draw_pass_1 = cuadro
	add_child(p)
	p.emitting = true


func _curva(puntos: Array[Vector2]) -> CurveTexture:
	var curva := Curve.new()
	for punto in puntos:
		curva.add_point(punto)
	var textura := CurveTexture.new()
	textura.curve = curva
	return textura
