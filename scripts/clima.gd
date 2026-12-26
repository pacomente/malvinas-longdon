class_name Clima
extends Node3D
## La garúa que cae alrededor de la cámara y los bancos de bruma que cruza el viento. Sigue a la cámara para que siempre haya.

const VIENTO := Vector3(2.6, 0, 0.9)
const BANCOS := 16
const LEJOS := 62.0

var _garua := GPUParticles3D.new()
var _bruma: StandardMaterial3D
var _bancos: Array[MeshInstance3D] = []
var _gota := StandardMaterial3D.new()


func _ready() -> void:
	_armar_garua()
	_armar_bruma()
	# Garúa fría y bruma baja: la silueta del monte se pierde por capas, no en una niebla blanca uniforme.
	iluminar(Color(0.58, 0.68, 0.76), 0.24)


func _armar_garua() -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(9, 0.5, 9)
	m.direction = Vector3(VIENTO.x, -9.0, VIENTO.z).normalized()
	m.spread = 3.0
	m.initial_velocity_min = 8.0
	m.initial_velocity_max = 10.5
	m.gravity = Vector3.ZERO
	m.particle_flag_align_y = true
	_gota.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gota.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_gota.billboard_keep_scale = true
	_gota.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_gota.distance_fade_min_distance = 0.6
	_gota.distance_fade_max_distance = 2.2
	_gota.albedo_texture = Mancha.redonda([Color(1, 1, 1, 1), Color(1, 1, 1, 0)], [0.0, 1.0])
	var tira := QuadMesh.new()
	tira.size = Vector2(0.006, 0.26)
	tira.material = _gota
	_garua.amount = 1500
	_garua.lifetime = 1.1
	_garua.preprocess = 1.1
	_garua.visibility_aabb = AABB(Vector3(-14, -14, -14), Vector3(28, 28, 28))
	_garua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_garua.process_material = m
	_garua.draw_pass_1 = tira
	add_child(_garua)


func _armar_bruma() -> void:
	_bruma = StandardMaterial3D.new()
	_bruma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bruma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bruma.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_bruma.albedo_texture = Mancha.humo()
	_bruma.proximity_fade_enabled = true
	_bruma.proximity_fade_distance = 6.0
	_bruma.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_bruma.distance_fade_min_distance = 6.0
	_bruma.distance_fade_max_distance = 24.0
	for i in BANCOS:
		var banco := MeshInstance3D.new()
		var plano := QuadMesh.new()
		plano.size = Vector2(randf_range(26, 44), randf_range(7, 12))
		plano.material = _bruma
		banco.mesh = plano
		banco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		banco.position = Vector3(randf_range(-LEJOS, LEJOS), randf_range(1.0, 4.0), randf_range(-LEJOS, LEJOS))
		add_child(banco)
		_bancos.append(banco)


## De qué color es la bruma, y cuánta luz hay para que se vea la garúa.
func iluminar(bruma: Color, luz: float) -> void:
	_bruma.albedo_color = Color(bruma, 0.17)
	_gota.albedo_color = Color(bruma.lightened(0.45), 0.10 + 0.20 * clampf(luz, 0.0, 1.0))


func _process(delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if not camara:
		return
	var en := camara.global_position
	_garua.global_position = en + Vector3(-1.2, 5.0, 0) - camara.global_basis.z * 4.0
	for b in _bancos:
		b.global_position += VIENTO * 0.45 * delta
		# El que se va por un lado vuelve por el otro
		for eje in [0, 2]:
			b.global_position[eje] = en[eje] + wrapf(b.global_position[eje] - en[eje], -LEJOS, LEJOS)
