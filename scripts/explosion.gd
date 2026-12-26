class_name Explosion
extends Node3D
## Un impacto de artillería: destello, tierra que vuela y humo que queda. Se borra sola.

const SEGUNDOS := 9.0


## Una granada de mano es más chica y aturde solo de cerca.
const DE_MANO := 0.5
const ATURDE_DE_MANO := 9.0
const DE_AVION := 2.0

var _medida := 1.0


## Explota en ese punto, con su sonido.
static func en(mundo: Node3D, donde: Vector3, de_mano := false, aturde := Sonidos.EXPLOSION_CERCA) -> Explosion:
	var nueva := Explosion.new()
	nueva._medida = DE_MANO if de_mano else 1.0
	nueva.position = mundo.global_transform.affine_inverse() * donde
	mundo.add_child(nueva)
	Sonidos.explosion(donde, ATURDE_DE_MANO if de_mano else aturde)
	return nueva


## La bomba de un avión: el doble de grande. No aturde, para que se siga oyendo a los demás.
static func bomba(mundo: Node3D, donde: Vector3) -> Explosion:
	var nueva := Explosion.new()
	nueva._medida = DE_AVION
	nueva.position = mundo.global_transform.affine_inverse() * donde
	mundo.add_child(nueva)
	Sonidos.explosion(donde, 0.0)
	return nueva


func _ready() -> void:
	_destello()
	_bola_de_fuego()
	# Terrones, la tierra que salta en chorros y el humo que queda: cada uno más liviano y más lento que el anterior
	_terrones()
	_nube(64, 2.6, 2.3, Vector2(4, 19), -9.0, 22.0, Color(0.30, 0.24, 0.18, 0.85), Vector2(0.4, 1.3), 0.3)
	_nube(26, 3.6, 3.4, Vector2(3, 8), -1.5, 80.0, Color(0.36, 0.31, 0.26, 0.5), Vector2(0.5, 1.2), 0.5)
	_nube(34, SEGUNDOS - 0.5, 5.0, Vector2(0.8, 8.0), 0.4, 32.0, Color(0.38, 0.36, 0.34, 0.42), Vector2(0.5, 1.4), 0.9)
	_brasas()
	get_tree().create_timer(SEGUNDOS, false).timeout.connect(queue_free)


## La llamarada simulada: dos planos que miran a la cámara, uno grande y otro más bajo y corrido.
func _bola_de_fuego() -> void:
	for datos: Array in [[11.0, 1.35, Vector3(0, 3.4, 0)], [7.0, 1.0, Vector3(randf_range(-1.5, 1.5), 2.0, randf_range(-1.0, 1.0))]]:
		var plano := MeshInstance3D.new()
		var cuadro := QuadMesh.new()
		cuadro.size = Vector2.ONE * datos[0] * _medida
		plano.mesh = cuadro
		var mat := Mancha.animado(Mancha.FUEGO, false)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_color = Color(1.9, 1.55, 1.25)
		mat.uv1_scale = Vector3(1.0 / Mancha.HOJA, 1.0 / Mancha.HOJA, 1)
		mat.particles_anim_h_frames = 1
		mat.particles_anim_v_frames = 1
		plano.material_override = mat
		plano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plano.position = datos[2] * _medida
		plano.scale.x = [-1.0, 1.0].pick_random()
		add_child(plano)
		var t := create_tween()
		t.tween_method(_pasar_cuadro.bind(mat), 2.0, 35.0, datos[1] * 1.7)
		t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.7).set_delay(datos[1] * 1.7 - 0.7)
		t.tween_callback(plano.queue_free)


func _pasar_cuadro(cual: float, mat: StandardMaterial3D) -> void:
	var c := int(cual)
	mat.uv1_offset = Vector3(float(c % Mancha.HOJA), float(c / Mancha.HOJA), 0) / Mancha.HOJA


## Pedazos encendidos que caen lejos.
func _brasas() -> void:
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 60.0
	m.initial_velocity_min = 8.0
	m.initial_velocity_max = 24.0 * sqrt(_medida)
	m.gravity = Vector3(0, -9.8, 0)
	m.damping_min = 0.5
	m.damping_max = 2.0
	m.scale_min = 0.4
	m.scale_max = 1.2
	m.color = Color(3.4, 1.3, 0.35)
	m.alpha_curve = _curva([Vector2(0, 1), Vector2(0.35, 0.7), Vector2(1, 0)])
	# Rayitas en el sentido en que vuelan
	m.particle_flag_align_y = true
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(0.035, 0.42)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = Mancha.redonda([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)], [0.0, 0.45, 1.0])
	cuadro.material = mat
	_soltar(46, 1.5, m, cuadro)


## Pedazos de turba y piedra, con bulto.
func _terrones() -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.7
	m.direction = Vector3.UP
	m.spread = 34.0
	m.initial_velocity_min = 6.0 * sqrt(_medida)
	m.initial_velocity_max = 19.0 * sqrt(_medida)
	m.gravity = Vector3(0, -9.8, 0)
	m.particle_flag_align_y = true
	m.scale_min = 0.2
	m.scale_max = 1.2
	var terron := SphereMesh.new()
	terron.radius = 0.05
	terron.height = 0.14
	terron.radial_segments = 5
	terron.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.075, 0.058, 0.042)
	mat.roughness = 1.0
	terron.material = mat
	_soltar(120, 2.8, m, terron)


func _destello() -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.55, 0.22)
	luz.light_energy = 46.0
	luz.light_volumetric_fog_energy = 1.6
	luz.omni_range = 70.0 * _medida
	luz.position.y = 1.2
	add_child(luz)
	var bola := MeshInstance3D.new()
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(5, 5)
	bola.mesh = cuadro
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fuego.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fuego.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fuego.billboard_keep_scale = true
	fuego.albedo_texture = Mancha.resplandor()
	fuego.albedo_color = Color(4.0, 2.8, 1.6)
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
	t.tween_property(luz, "light_energy", 0.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(fuego, "albedo_color", Color(0, 0, 0), 0.16)
	t.tween_property(bola, "scale", Vector3.ONE * resplandor * 1.4, 0.16)
	t.chain().tween_callback(bola.hide)
	t.chain().tween_callback(luz.hide)


func _nube(cuantas: int, duran: float, medida: float, rapidez: Vector2, cae: float, abre: float, color: Color, crece: Vector2, desorden: float) -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = desorden * _medida
	m.direction = Vector3.UP
	m.spread = abre
	m.initial_velocity_min = rapidez.x * sqrt(_medida)
	m.initial_velocity_max = rapidez.y * sqrt(_medida)
	m.gravity = Vector3(0.5, cae, 0)
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.angle_max = 360.0
	m.scale_min = crece.x
	m.scale_max = crece.y
	m.color = color
	m.scale_curve = _curva([Vector2(0, 0.2), Vector2(0.25, 0.75), Vector2(1, 1.0)])
	m.alpha_curve = _curva([Vector2(0, 1), Vector2(0.35, 0.8), Vector2(1, 0)])
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * medida * _medida
	# Cada una con otra forma y girando despacio, para que no se vean repetidas
	m.anim_offset_max = 1.0
	m.color_initial_ramp = _tonos()
	m.angular_velocity_min = -14.0
	m.angular_velocity_max = 14.0
	cuadro.material = Mancha.animado(Mancha.BOCANADAS, true, 2)
	_soltar(cuantas, duran, m, cuadro)


## Bocanadas más claras y más oscuras mezcladas: sin eso el humo se ve como una mancha lisa.
func _tonos() -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.4, 0.4, 0.4, 1.0), Color(0.85, 0.84, 0.82, 0.9), Color(1.5, 1.5, 1.5, 0.7)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var t := GradientTexture1D.new()
	t.gradient = g
	t.use_hdr = true
	return t


func _soltar(cuantas: int, duran: float, m: ParticleProcessMaterial, malla: Mesh) -> void:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = duran
	p.one_shot = true
	p.explosiveness = 0.97
	p.visibility_aabb = AABB(Vector3(-24, -3, -24), Vector3(48, 36, 48))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_material = m
	p.draw_pass_1 = malla
	add_child(p)
	p.emitting = true


func _curva(puntos: Array[Vector2]) -> CurveTexture:
	var curva := Curve.new()
	for punto in puntos:
		curva.add_point(punto)
	var textura := CurveTexture.new()
	textura.curve = curva
	return textura
