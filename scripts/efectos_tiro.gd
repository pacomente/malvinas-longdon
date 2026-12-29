class_name EfectosTiro
extends Node3D
## Lo que deja un disparo: fogonazo, humo, vaina que salta, tierra o chispas y el agujero. Todo se reutiliza, así no crece sin fin.

const AGUJEROS := 80
const VAINAS := 30
const SALPICADURAS := 12
## Metros por segundo: el golpe de un tiro lejano se escucha después.
const SONIDO := 340.0
## Fogonazos y trazadoras de los demás que se pueden ver a la vez.
const AJENOS := 10
const TRAZADORAS := 28
const RAPIDEZ_TRAZADORA := 260.0
const LARGO_TRAZADORA := 6.5
## A esta distancia la trazadora tiene su tamaño; más cerca se afina y se acorta, para que sea un chispazo y no un rayo.
const TRAZADORA_ENTERA := 26.0

@export var golpe_tierra: AudioStream
@export var golpe_chapa: AudioStream
@export var golpe_madera: AudioStream
@export var golpe_roca: AudioStream
@export var vaina_cae: AudioStream

var _agujeros: Array[MeshInstance3D] = []
var _malla_agujero: QuadMesh
var _vainas: Array[RigidBody3D] = []
var _salpicaduras: Array[GPUParticles3D] = []
var _turno := {"agujero": 0, "vaina": 0, "salpicadura": 0, "ajeno": 0, "trazadora": 0}
var _fogonazo: MeshInstance3D
var _chispas: GPUParticles3D
var _luz: OmniLight3D
var _humo: GPUParticles3D
var _apagar := 0.0
var _cuadro := 0
var _ajenos: Array[Node3D] = []
var _trazadoras: Array[MeshInstance3D] = []


func _ready() -> void:
	var quemado := StandardMaterial3D.new()
	quemado.albedo_texture = _mancha([Color(0.01, 0.01, 0.01, 1), Color(0.02, 0.02, 0.02, 0.9), Color(0.05, 0.045, 0.04, 0.0)], [0.0, 0.45, 1.0])
	quemado.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quemado.roughness = 1.0
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(0.035, 0.035)
	cuadro.material = quemado
	_malla_agujero = cuadro
	for i in AGUJEROS:
		_agujeros.append(_crear_agujero())
	_preparar_vainas()
	for i in SALPICADURAS:
		_salpicaduras.append(_particulas(16, 0.9, true))
	_chispas = _particulas(14, 0.3)
	var c := _chispas.process_material as ParticleProcessMaterial
	c.color = Color(4.0, 2.4, 0.9, 1.0)
	c.initial_velocity_min = 2.5
	c.initial_velocity_max = 8.0
	c.spread = 55.0
	c.scale_min = 0.5
	c.scale_max = 1.3
	# Rayitas en la dirección en que vuelan
	_chispas.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var raya := (_chispas.draw_pass_1 as QuadMesh).duplicate() as QuadMesh
	raya.size = Vector2(0.007, 0.11)
	var brasa := (raya.material as StandardMaterial3D).duplicate() as StandardMaterial3D
	brasa.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	brasa.cull_mode = BaseMaterial3D.CULL_DISABLED
	brasa.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	raya.material = brasa
	_chispas.draw_pass_1 = raya
	_preparar_fogonazo()
	_preparar_ajenos()


func _process(delta: float) -> void:
	_apagar -= delta
	# Aunque la computadora vaya lenta, cada fogonazo se dibuja al menos una vez
	if _apagar <= 0.0 and _fogonazo.visible and Engine.get_process_frames() > _cuadro:
		_fogonazo.hide()
		_luz.hide()
	for f in _ajenos:
		if f.visible and Engine.get_process_frames() > int(f.get_meta("cuadro")) and Time.get_ticks_msec() > int(f.get_meta("hasta")):
			f.hide()
	for t in _trazadoras:
		if t.visible:
			_volar(t, delta)


func _crear_agujero() -> MeshInstance3D:
	var agujero := MeshInstance3D.new()
	agujero.mesh = _malla_agujero
	agujero.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agujero.hide()
	add_child(agujero)
	return agujero


## De qué está hecho lo que tocó la bala: elige la salpicadura y el ruido.
static func material_de(contra: Node3D) -> String:
	for grupo: String in ["madera", "chapa", "roca"]:
		if contra.is_in_group(grupo):
			return grupo
	return "tierra"


## Fogonazo y humo en la boca del caño.
func fogonazo(boca: Vector3, hacia: Vector3, tamano: float) -> void:
	_fogonazo.global_position = boca + hacia * 0.05
	_fogonazo.scale = Vector3.ONE * tamano * randf_range(0.6, 0.95)
	(_fogonazo.material_override as StandardMaterial3D).uv1_offset.x = randi() % 2 * 0.5
	_luz.global_position = boca + hacia * 0.15
	_luz.light_energy = 2.2 * tamano
	_luz.omni_range = 5.0 * maxf(1.0, tamano)
	_fogonazo.show()
	_luz.show()
	_apagar = 0.035
	_cuadro = Engine.get_process_frames()
	_humo.global_position = boca + hacia * 0.05
	(_humo.process_material as ParticleProcessMaterial).direction = hacia
	_humo.restart()


## El fogonazo de otro. De lejos se agranda un poco: de noche es lo que muestra dónde está.
func fogonazo_ajeno(boca: Vector3, hacia: Vector3) -> void:
	var f := _ajenos[_siguiente("ajeno", AJENOS)]
	var lejos := boca.distance_to(get_viewport().get_camera_3d().global_position)
	f.global_position = boca + hacia * 0.06
	f.get_child(0).scale = Vector3.ONE * (0.9 + lejos * 0.065) * randf_range(0.8, 1.2)
	f.reset_physics_interpolation()
	f.set_meta("cuadro", Engine.get_process_frames())
	f.set_meta("hasta", Time.get_ticks_msec() + 45)
	f.show()


## Una bala que deja una raya de luz hasta donde pega.
func trazadora(desde: Vector3, hasta: Vector3, color: Color) -> void:
	var largo := desde.distance_to(hasta)
	if largo < 3.0:
		return
	var t := _trazadoras[_siguiente("trazadora", TRAZADORAS)]
	t.set_meta("viaje", [desde, hasta, 0.0])
	(t.material_override as StandardMaterial3D).albedo_color = color
	_volar(t, 0.0)
	t.show()


func _volar(t: MeshInstance3D, delta: float) -> void:
	var viaje: Array = t.get_meta("viaje")
	var desde: Vector3 = viaje[0]
	var hacia: Vector3 = viaje[1] - desde
	var va: float = viaje[2]
	var largo := minf(LARGO_TRAZADORA, hacia.length() - va)
	if largo <= 0.05:
		t.hide()
		return
	var rumbo := hacia.normalized()
	var camara := get_viewport().get_camera_3d()
	var chico := 1.0
	if camara:
		var en := camara.global_position
		var lejos := en.distance_to(Geometry3D.get_closest_point_to_segment(en, desde + rumbo * va, desde + rumbo * (va + largo)))
		chico = clampf(lejos / TRAZADORA_ENTERA, 0.06, 1.0)
	largo *= lerpf(0.3, 1.0, chico)
	t.global_transform = Transform3D(Basis.looking_at(rumbo, Vector3.UP if absf(rumbo.y) < 0.95 else Vector3.RIGHT).scaled_local(Vector3(chico, chico, largo)), desde + rumbo * (va + largo * 0.5))
	viaje[2] = va + RAPIDEZ_TRAZADORA * delta


## La bala saca chispas de la piedra: de noche es lo que muestra dónde pegó.
func _chispear(punto: Vector3, normal: Vector3) -> void:
	_chispas.global_position = punto
	(_chispas.process_material as ParticleProcessMaterial).direction = normal
	_chispas.restart()


func vaina(desde: Vector3, empuje: Vector3, largo: float) -> void:
	var v := _vainas[_siguiente("vaina", VAINAS)]
	v.freeze = false
	v.global_transform = Transform3D(Basis.from_euler(Vector3(randf() * 0.4, randf() * TAU, PI / 2)).scaled_local(Vector3.ONE), desde)
	v.get_child(0).scale = Vector3.ONE * largo / 0.05
	v.reset_physics_interpolation()
	v.linear_velocity = empuje
	v.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
	v.set_meta("sono", false)
	v.show()


## Dónde pegó. El agujero queda agarrado de lo que tocó, así cae con la chapa.
func impacto(punto: Vector3, normal: Vector3, contra: Node3D, tipo: String) -> void:
	var hondo := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var base := Basis(hondo, normal.cross(hondo).normalized(), normal).orthonormalized()
	if tipo != "tierra":
		var indice := _siguiente("agujero", AGUJEROS)
		var a := _agujeros[indice]
		# El objeto impactado puede desaparecer; en ese caso Godot libera también el agujero.
		# Se reconstruye esa entrada del conjunto antes de volver a utilizarla.
		if not is_instance_valid(a):
			a = _crear_agujero()
			_agujeros[indice] = a
		a.reparent(contra, false)
		a.global_transform = Transform3D(base, punto + normal * 0.004)
		a.show()
	var s := _salpicaduras[_siguiente("salpicadura", SALPICADURAS)]
	s.global_position = punto + normal * 0.03
	var m := s.process_material as ParticleProcessMaterial
	m.direction = normal
	m.color = {"tierra": Color(0.20, 0.15, 0.10, 0.8), "chapa": Color(0.25, 0.25, 0.25, 0.35), "madera": Color(0.42, 0.32, 0.2, 0.9), "roca": Color(0.55, 0.53, 0.5, 0.55)}[tipo]
	m.initial_velocity_max = 5.0 if tipo in ["chapa", "roca"] else 3.2
	m.scale_min = 0.4
	m.scale_max = 1.5
	s.lifetime = 0.5 if tipo == "chapa" else 0.9
	s.restart()
	if tipo in ["roca", "chapa"]:
		_chispear(punto + normal * 0.02, normal)
	var lejos := punto.distance_to(get_viewport().get_camera_3d().global_position)
	await get_tree().create_timer(lejos / SONIDO, false).timeout
	_sonar({"tierra": golpe_tierra, "chapa": golpe_chapa, "madera": golpe_madera, "roca": golpe_roca}[tipo], punto, 14.0 if tipo == "chapa" else 6.0, 0.0)


## Donde le pega a alguien: apenas polvo de la ropa.
func polvo(punto: Vector3, normal: Vector3) -> void:
	var s := _salpicaduras[_siguiente("salpicadura", SALPICADURAS)]
	s.global_position = punto + normal * 0.05
	var m := s.process_material as ParticleProcessMaterial
	m.direction = normal
	m.color = Color(0.42, 0.41, 0.38, 0.7)
	m.initial_velocity_max = 1.6
	m.scale_min = 0.5
	m.scale_max = 1.1
	s.lifetime = 0.6
	s.restart()


func _sonar(sonido: AudioStream, donde: Vector3, alcance: float, volumen: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = sonido
	p.unit_size = alcance
	p.volume_db = volumen
	p.max_db = 3.0
	p.pitch_scale = randf_range(0.92, 1.08)
	add_child(p)
	p.global_position = donde
	p.finished.connect(p.queue_free)
	p.play()


func _siguiente(cual: String, cuantos: int) -> int:
	_turno[cual] = (_turno[cual] + 1) % cuantos
	return _turno[cual]


func _mancha(colores: Array[Color], lugares: Array[float]) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	g.offsets = PackedFloat32Array(lugares)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _preparar_vainas() -> void:
	var laton := StandardMaterial3D.new()
	laton.albedo_color = Color(0.72, 0.52, 0.22)
	laton.metallic = 1.0
	laton.roughness = 0.3
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.0045
	tubo.bottom_radius = 0.0058
	tubo.height = 0.05
	tubo.radial_segments = 10
	tubo.rings = 1
	tubo.material = laton
	var caja := CapsuleShape3D.new()
	caja.radius = 0.006
	caja.height = 0.045
	for i in VAINAS:
		var v := RigidBody3D.new()
		v.mass = 0.012
		v.collision_layer = 0
		v.collision_mask = 1
		v.continuous_cd = true
		v.contact_monitor = true
		v.max_contacts_reported = 1
		v.freeze = true
		v.angular_damp = 3.0
		var m := MeshInstance3D.new()
		m.mesh = tubo
		v.add_child(m)
		var f := CollisionShape3D.new()
		f.shape = caja
		v.add_child(f)
		v.hide()
		add_child(v)
		v.body_entered.connect(_al_caer_vaina.bind(v))
		_vainas.append(v)


func _al_caer_vaina(_con: Node, v: RigidBody3D) -> void:
	if not v.get_meta("sono", true):
		v.set_meta("sono", true)
		_sonar(vaina_cae, v.global_position, 1.2, -6.0)


## es_polvo: nubecitas que toman la luz del lugar, en vez de puntos que brillan solos.
func _particulas(cuantas: int, duran: float, es_polvo := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = cuantas
	p.lifetime = duran
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.spread = 32.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 3.2
	m.gravity = Vector3(0, -6.0, 0)
	m.damping_min = 1.0
	m.damping_max = 3.0
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.alpha_curve = ct
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _mancha([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)], [0.0, 0.4, 1.0])
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mat
	if es_polvo:
		q.size = Vector2(0.45, 0.45)
		var nube := Mancha.animado(Mancha.BOCANADAS, true, 2)
		nube.proximity_fade_distance = 0.25
		q.material = nube
		m.anim_offset_max = 1.0
		m.angle_max = 360.0
		var crece := Curve.new()
		crece.add_point(Vector2(0, 0.25))
		crece.add_point(Vector2(1, 1))
		var textura := CurveTexture.new()
		textura.curve = crece
		m.scale_curve = textura
	p.draw_pass_1 = q
	add_child(p)
	return p


func _preparar_fogonazo() -> void:
	_fogonazo = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 0.26)
	_fogonazo.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _estrella()
	m.albedo_color = Color(2.6, 1.7, 0.8)
	m.uv1_scale = Vector3(0.5, 1, 1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	_fogonazo.material_override = m
	_fogonazo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fogonazo.hide()
	add_child(_fogonazo)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.72, 0.38)
	_luz.omni_range = 5.0
	_luz.hide()
	add_child(_luz)
	_humo = _particulas(9, 1.1, true)
	var h := _humo.process_material as ParticleProcessMaterial
	h.color = Color(0.42, 0.42, 0.42, 0.09)
	h.gravity = Vector3(0.25, 0.35, 0)
	h.spread = 14.0
	h.scale_min = 1.2
	h.scale_max = 2.2


func _preparar_ajenos() -> void:
	for i in AJENOS:
		var f := Node3D.new()
		var estrella := _fogonazo.duplicate() as MeshInstance3D
		estrella.show()
		f.add_child(estrella)
		var luz := OmniLight3D.new()
		luz.light_color = _luz.light_color
		luz.light_energy = 7.0
		luz.omni_range = 13.0
		f.add_child(luz)
		f.hide()
		add_child(f)
		_ajenos.append(f)
	var raya := BoxMesh.new()
	raya.size = Vector3(0.034, 0.034, 1.0)
	for i in TRAZADORAS:
		var t := MeshInstance3D.new()
		t.mesh = raya
		var m := StandardMaterial3D.new()
		# Pegada a la cara taparía media pantalla
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 1.5
		m.distance_fade_max_distance = 9.0
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true
		t.material_override = m
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		t.hide()
		add_child(t)
		_trazadoras.append(t)


## Dos fogonazos distintos, uno al lado del otro: puntas irregulares que se apagan hacia afuera.
func _estrella() -> ImageTexture:
	var azar := RandomNumberGenerator.new()
	azar.seed = 9
	var imagen := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	for k in 2:
		var puntas: Array[Vector3] = []
		for i in 7:
			puntas.append(Vector3(azar.randf() * TAU, azar.randf_range(0.45, 1.0), azar.randf_range(5.0, 14.0)))
		for x in 128:
			for y in 128:
				var p := Vector2(x - 63.5, y - 63.5) / 63.5
				var r := p.length()
				var brillo := exp(-r * r * 26.0) * 1.2
				for punta in puntas:
					brillo += exp(-pow(angle_difference(p.angle(), punta.x) * punta.z, 2.0)) * maxf(0.0, 1.0 - r / punta.y) * 0.75
				imagen.set_pixel(x + k * 128, y, Color(1, lerpf(0.75, 1.0, clampf(brillo, 0, 1)), lerpf(0.35, 1.0, clampf(brillo - 0.3, 0, 1)), clampf(brillo, 0.0, 1.0) * clampf((1.0 - r) * 4.0, 0, 1)))
	return ImageTexture.create_from_image(imagen)
