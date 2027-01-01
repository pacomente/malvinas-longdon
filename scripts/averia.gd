class_name Averia
extends Node3D
## Lo que le queda a un buque donde le pegaron: el agujero, la pintura quemada, el fuego adentro y el humo.
## Cuelga de un hueso del modelo del autor, con X hacia la proa, Y para arriba y Z para afuera del casco.

## Lo que mide el fuego adentro del casco: alto y largo de la quemadura, en metros.
const QUEMADO := Vector2(20.0, 11.0)

var arde := 0.0
var ardor: float:
	get:
		return arde
	set(valor):
		arder(valor)
var con_llamas := true

var _fuego := OmniLight3D.new()
var _humos: Array[Humareda] = []
var _llama := MeshInstance3D.new()
var _llamas: Array[GPUParticles3D] = []
var _ruido := FastNoiseLite.new()
var _tiempo := 0.0


## La cuelga de ese hueso. de_babor: el costado izquierdo.
static func en(esqueleto: Skeleton3D, hueso: String, de_babor := false) -> Averia:
	var b := BoneAttachment3D.new()
	b.bone_name = hueso
	esqueleto.add_child(b)
	var a := Averia.new()
	b.add_child(a)
	a.basis = esqueleto.get_bone_global_rest(esqueleto.find_bone(hueso)).basis.inverse() * (Basis(Vector3.UP, PI) if de_babor else Basis.IDENTITY)
	return a


func _ready() -> void:
	_ruido.frequency = 0.16
	_fuego.light_color = Color(1.0, 0.42, 0.12)
	_fuego.omni_range = 34.0
	_fuego.light_energy = 0.0
	add_child(_fuego)
	_fuego.position = Vector3(0, 0.6, 3.0)


func _process(delta: float) -> void:
	_tiempo += delta
	var titila := 0.72 + 0.28 * _ruido.get_noise_2d(_tiempo * 40.0, 7.0) + 0.3 * _ruido.get_noise_2d(_tiempo * 14.0, 90.0)
	_fuego.light_energy = 7.0 * arde * titila
	_llama.visible = arde > 0.0
	_llama.transparency = clampf(1.0 - arde * titila, 0.0, 1.0)


## El agujero, la pintura quemada, el fuego adentro y el humo. cuanto: de 0 a 1.
func arder(cuanto: float) -> void:
	if arde <= 0.0 and cuanto > 0.0:
		_marcar()
	arde = cuanto
	for h in _humos:
		h.amount_ratio = clampf(cuanto, 0.05, 1.0)
	for f in _llamas:
		f.amount_ratio = clampf(cuanto, 0.05, 1.0)
		f.emitting = cuanto > 0.15


## El instante: un fogonazo corto, la nube que sale del casco y el humo que empieza.
func pegar() -> void:
	arder(0.02)
	create_tween().tween_property(self, "ardor", 1.0, 9.0).set_trans(Tween.TRANS_SINE)
	var destello := OmniLight3D.new()
	destello.light_color = Color(1.0, 0.72, 0.42)
	destello.omni_range = 90.0
	destello.light_energy = 60.0
	add_child(destello)
	destello.position = Vector3(0, 1.0, 5.0)
	create_tween().tween_property(destello, "light_energy", 0.0, 0.55).set_ease(Tween.EASE_OUT)
	for datos: Array in [[Mancha.FUEGO, 16.0, 0.9, 5, Color(1, 0.9, 0.8, 1), false], [Mancha.HUMO, 24.0, 4.5, 14, Color(0.30, 0.29, 0.28, 0.85), true]]:
		var bola := GPUParticles3D.new()
		bola.one_shot = true
		bola.explosiveness = 0.95
		bola.amount = datos[3]
		bola.lifetime = datos[2]
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = 1.8
		m.direction = Vector3(0, 0.55, 1.0)
		m.spread = 38.0
		m.initial_velocity_min = 5.0
		m.initial_velocity_max = 17.0
		m.damping_min = 5.0
		m.damping_max = 8.0
		m.gravity = Vector3(1.0, 1.6, 0.4)
		m.angle_max = 360.0
		m.scale_curve = Humareda._curva([Vector2(0, 0.3), Vector2(0.25, 0.8), Vector2(1, 1.2)] as Array[Vector2])
		m.alpha_curve = Humareda._curva([Vector2(0, 1.0), Vector2(0.35, 0.8), Vector2(1, 0.0)] as Array[Vector2])
		m.color = datos[4]
		m.anim_speed_min = 1.0
		m.anim_speed_max = 1.0
		bola.process_material = m
		var mat := Mancha.animado(datos[0], datos[5])
		mat.render_priority = 3
		var papel := QuadMesh.new()
		papel.size = Vector2.ONE * datos[1]
		papel.material = mat
		bola.draw_pass_1 = papel
		bola.visibility_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 120, 120))
		add_child(bola)
		bola.position = Vector3(0, 0.5, 2.0)
		bola.emitting = true


## Lo que entró y no explotó: el agujero, las astillas que saltan y nada de fuego.
func romper() -> void:
	if arde > 0.0 or has_node("Agujero"):
		return
	var mancha := Decal.new()
	mancha.name = "Agujero"
	mancha.texture_albedo = _quemadura()
	mancha.size = Vector3(6.5, 7.0, 4.4)
	mancha.rotation.x = PI * 0.5
	mancha.upper_fade = 0.05
	mancha.lower_fade = 0.05
	add_child(mancha)
	mancha.position = Vector3(0, 1.0, 0)
	for datos: Array in [[Mancha.HUMO, 9.0, 3.0, 12, Color(0.50, 0.49, 0.47, 0.8)], [Mancha.BOCANADAS, 5.0, 1.6, 14, Color(0.28, 0.25, 0.22, 0.9)]]:
		var p := GPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.95
		p.local_coords = true
		p.amount = datos[3]
		p.lifetime = datos[2]
		var m := ParticleProcessMaterial.new()
		m.direction = Vector3(0, 0.3, 1.0)
		m.spread = 34.0
		m.initial_velocity_min = 6.0
		m.initial_velocity_max = 22.0
		m.damping_min = 7.0
		m.damping_max = 11.0
		m.gravity = Vector3(1.0, 0.8, 0.3)
		m.angle_max = 360.0
		m.anim_offset_max = 1.0 if datos[0] == Mancha.BOCANADAS else 0.0
		m.anim_speed_min = 0.0 if datos[0] == Mancha.BOCANADAS else 1.0
		m.anim_speed_max = m.anim_speed_min
		m.scale_curve = Humareda._curva([Vector2(0, 0.25), Vector2(0.25, 0.9), Vector2(1, 1.5)] as Array[Vector2])
		m.alpha_curve = Humareda._curva([Vector2(0, 1.0), Vector2(0.3, 0.8), Vector2(1, 0.0)] as Array[Vector2])
		m.color = datos[4]
		p.process_material = m
		var mat := Mancha.animado(datos[0], true, 2 if datos[0] == Mancha.BOCANADAS else Mancha.HOJA)
		mat.render_priority = 3
		var papel := QuadMesh.new()
		papel.size = Vector2.ONE * datos[1]
		papel.material = mat
		p.draw_pass_1 = papel
		p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
		add_child(p)
		p.position = Vector3(0, 1.0, 1.0)
		p.emitting = true


## Un hilo de humo que sale del agujero.
func humo_fino() -> void:
	var h := Humareda.new()
	h.alto = 46.0
	h.ancho = 3.2
	h.color = Color(0.30, 0.29, 0.28, 0.30)
	h.viento = Vector3(14.0, 0, 5.0)
	add_child(h)
	h.position = Vector3(0, 2.0, 0.5)
	((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2


func _marcar() -> void:
	var mancha := Decal.new()
	mancha.texture_albedo = _quemadura()
	mancha.size = Vector3(QUEMADO.x, 7.0, QUEMADO.y)
	# La calcomanía mira por su eje Y: que entre por el costado
	mancha.rotation.x = PI * 0.5
	mancha.upper_fade = 0.05
	mancha.lower_fade = 0.05
	add_child(mancha)
	mancha.position = Vector3(-0.5, 1.4, 0.0)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(4.2, 2.2)
	var brasa := StandardMaterial3D.new()
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brasa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brasa.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	brasa.render_priority = 3
	brasa.albedo_color = Color(1.0, 0.40, 0.10)
	brasa.albedo_texture = Mancha.redonda([Color(1, 1, 1, 0.9), Color(1, 0.6, 0.4, 0.35), Color(1, 0.3, 0.1, 0.0)] as Array[Color], [0.0, 0.4, 1.0] as Array[float])
	cuadro.material = brasa
	_llama.mesh = cuadro
	add_child(_llama)
	_llama.position = Vector3(0, 0.1, 0.25)
	# Las llamas: en el agujero, y arriba, donde el fuego llegó a la cubierta
	for datos: Array in [[Vector3(0, 0.5, 0.3), Vector3(2.0, 0.5, 0.3), 5.0, 16], [Vector3(-6, 8.2, -5.0), Vector3(3.5, 0.4, 2.0), 6.5, 18], [Vector3(6, 8.6, -5.5), Vector3(2.5, 0.4, 2.0), 5.0, 14]]:
		_llamas.append(_fogata(datos[0], datos[1], datos[2], datos[3]))
	_llamas.append(_chispas())
	for datos: Array in [[Vector3(0, 2.2, 0.6), 150.0, 9.0, Color(0.10, 0.096, 0.093, 0.40)], [Vector3(-7, 9.0, -6.0), 190.0, 13.0, Color(0.13, 0.125, 0.12, 0.34)], [Vector3(6, 9.5, -5.0), 170.0, 10.0, Color(0.24, 0.235, 0.23, 0.26)]]:
		var h := Humareda.new()
		h.alto = datos[1]
		h.ancho = datos[2]
		h.color = datos[3]
		h.viento = Vector3(20.0, 0, 7.0)
		add_child(h)
		h.position = datos[0]
		h.preprocess = 0.0
		h.amount = 200
		((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2
		_humos.append(h)


## Llamas que suben y se deshacen, con la hoja de fuego simulado.
func _fogata(donde: Vector3, ancho: Vector3, tamano: float, cuantas: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = 1.3
	p.preprocess = 1.3
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = ancho
	m.direction = Vector3(0.25, 1.0, 0.1)
	m.spread = 12.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 5.5
	m.gravity = Vector3(2.5, 2.0, 0.8)
	m.angle_max = 360.0
	m.scale_min = 0.5
	m.scale_max = 1.1
	m.scale_curve = Humareda._curva([Vector2(0, 0.45), Vector2(0.3, 1.0), Vector2(1, 0.7)] as Array[Vector2])
	m.alpha_curve = Humareda._curva([Vector2(0, 0.0), Vector2(0.12, 1.0), Vector2(0.6, 0.7), Vector2(1, 0.0)] as Array[Vector2])
	m.color = Color(1.7, 1.15, 0.75, 0.95)
	m.anim_speed_min = 0.5
	m.anim_speed_max = 0.7
	m.anim_offset_max = 0.15
	p.process_material = m
	var mat := Mancha.animado(Mancha.FUEGO, false)
	mat.render_priority = 3
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * tamano
	papel.material = mat
	p.draw_pass_1 = papel
	p.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 40, 40))
	add_child(p)
	p.position = donde
	return p


## Brasas que se lleva el viento.
func _chispas() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 70
	p.lifetime = 3.0
	p.preprocess = 3.0
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(7, 4, 2)
	m.direction = Vector3(0.4, 1.0, 0.2)
	m.spread = 28.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 11.0
	m.gravity = Vector3(3.0, 0.6, 1.0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 2.0
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.alpha_curve = Humareda._curva([Vector2(0, 1.0), Vector2(0.6, 0.8), Vector2(1, 0.0)] as Array[Vector2])
	m.color = Color(3.0, 1.2, 0.35, 1.0)
	p.process_material = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.render_priority = 3
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * 0.16
	papel.material = mat
	p.draw_pass_1 = papel
	p.visibility_aabb = AABB(Vector3(-40, -8, -40), Vector3(90, 60, 90))
	add_child(p)
	p.position = Vector3(0, 5.0, 0.5)
	return p


## Ya venía quemándose de antes: el humo aparece hecho.
func humo_hecho() -> void:
	for h in _humos:
		h.preprocess = 16.0
		h.restart()


func viento_del_humo(hacia: Vector3) -> void:
	for h in _humos:
		(h.process_material as ParticleProcessMaterial).gravity = hacia


## Manchón negro de bordes irregulares, con el agujero en el medio.
static func _quemadura() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 80
	n.frequency = 0.022
	n.fractal_octaves = 5
	var foto := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var u := Vector2(x - 128, y - 128) / 128.0
			var r := n.get_noise_2d(x, y)
			# El hollín sube más de lo que baja
			var largo := Vector2(u.x, u.y * (0.95 if u.y < 0.0 else 1.7)).length()
			var hollin := smoothstep(0.98, 0.25, largo + r * 0.75)
			var hueco := smoothstep(0.215, 0.185, Vector2(u.x * 0.95, (u.y - 0.10) * 1.5).length() + r * 0.12)
			var c := Color(0.035, 0.030, 0.027).lerp(Color(0.16, 0.085, 0.045), smoothstep(0.1, 0.5, r) * 0.6).lerp(Color(0.002, 0.002, 0.002), hueco)
			foto.set_pixel(x, y, Color(c, maxf(hollin * 0.93, hueco)))
	foto.generate_mipmaps()
	return ImageTexture.create_from_image(foto)
