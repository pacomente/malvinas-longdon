class_name MarDeGuerra
extends Vuelo
## El mar de las escenas navales del capítulo IV: dos Super Étendard, el HMS Sheffield del autor y el misil.
## Igual que en Vuelo, lo que corre es el mundo. Acá "altura" es a cuánto está el origen sobre el agua.

const SUPER_ETENDARD: PackedScene = preload("res://assets/modelos/super_etendard.glb")
const SHEFFIELD: PackedScene = preload("res://assets/modelos/sheffield.glb")
const DOS: Array[Vector3] = [Vector3(0, 0, 0), Vector3(27, 1.5, 21)]
const MATRICULAS: Array[String] = ["202", "203"]
## Lo que mide el fuego adentro del casco: alto y largo de la quemadura, en metros.
const QUEMADO := Vector2(20.0, 11.0)

var barco := Node3D.new()
## El buque quieto en un lugar del mundo que corre, para cuando vuela el jugador. Infinito: lo ubica poner_barco.
var adonde := Vector3.INF
var misil := Node3D.new()

var _animador: AnimationPlayer
var _esqueleto: Skeleton3D
## Donde pega el misil, con X hacia la proa, Y para arriba y Z para afuera del casco.
var _golpe := Node3D.new()
var _fuego := OmniLight3D.new()
var _humos: Array[Humareda] = []
var _llama := MeshInstance3D.new()
var _llamas: Array[GPUParticles3D] = []
var _fuego_misil := MeshInstance3D.new()
var _luz_misil := OmniLight3D.new()
var _rastro := GPUParticles3D.new()
var _arde := 0.0
var ardor: float:
	get:
		return _arde
	set(valor):
		arder(valor)
## Cuánta estela deja el buque: 1 a toda marcha, 0 parado.
var deja_estela := 0.0


func _init() -> void:
	lugares = DOS
	boca = Vector3(0.03, 6.75, 0.38)
	punta = Vector3(4.75, 0.05, 2.6)
	ojos = Vector3(0, 0.87, -3.56)
	trae_marcos = false
	de_la_cabina = ["SE_Vidrio", "SE_Casco", "SE_Traje", "SE_Negro", "SE_Gris", "SE_Panza"]


func _ready() -> void:
	super()
	_armar_barco()
	_armar_misil()


# --- Los aviones

func _armar_pinturas() -> void:
	var ruido := _textura(0.014, 5, false)
	for datos: Array in [["SE_Gris", true, 0.75], ["SE_Panza", false, 0.6]]:
		var lisa := ShaderMaterial.new()
		lisa.shader = load("res://shaders/pintura_avion.gdshader")
		lisa.set_shader_parameter("ruido", ruido)
		lisa.set_shader_parameter("lisa", true)
		lisa.set_shader_parameter("dos_tonos", datos[1])
		lisa.set_shader_parameter("tono", Color(0.235, 0.32, 0.41) if datos[1] else Color(0.62, 0.66, 0.67))
		lisa.set_shader_parameter("tono_abajo", Color(0.62, 0.66, 0.67))
		lisa.set_shader_parameter("gastado", datos[2])
		_pinturas[datos[0]] = lisa
	var del_misil := (_pinturas["SE_Panza"] as ShaderMaterial).duplicate() as ShaderMaterial
	del_misil.set_shader_parameter("tono", Color(0.55, 0.55, 0.52))
	del_misil.set_shader_parameter("gastado", 0.8)
	_pinturas["SE_Misil"] = del_misil
	var vidrio := ShaderMaterial.new()
	vidrio.shader = load("res://shaders/vidrio_cabina.gdshader")
	vidrio.render_priority = 2
	_pinturas["SE_Vidrio"] = vidrio


func _poner_avion(cual: int) -> Node3D:
	var todo := Node3D.new()
	add_child(todo)
	var modelo := SUPER_ETENDARD.instantiate() as Node3D
	modelo.name = "Modelo"
	modelo.rotation.y = PI * 0.5
	todo.add_child(modelo)
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 4.0
		if m.name.begins_with("Num"):
			m.visible = m.name.contains(MATRICULAS[cual])
		for i in m.mesh.get_surface_count():
			var suyo := m.mesh.surface_get_material(i).resource_name
			if _pinturas.has(suyo):
				m.set_surface_override_material(i, _pinturas[suyo])
				m.set_instance_shader_parameter("cual", float(cual))
	return todo


## El misil que lleva colgado ese avión.
func colgado(cual: int) -> Node3D:
	return _aviones[cual].find_child("Exocet", true, false)


## Corre a toda la escuadrilla hacia un costado.
func desviar(cuanto: Vector3) -> void:
	var otros: Array[Vector3] = []
	for l in DOS:
		otros.append(l + cuanto)
	lugares = otros


func mostrar_aviones(si: bool) -> void:
	for a in _aviones:
		a.visible = si


# --- El buque

func _armar_barco() -> void:
	add_child(barco)
	var modelo := SHEFFIELD.instantiate() as Node3D
	modelo.rotation.y = PI * 0.5
	barco.add_child(modelo)
	_animador = modelo.find_children("*", "AnimationPlayer", true, false)[0]
	_esqueleto = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 30.0
	var hueso := BoneAttachment3D.new()
	hueso.bone_name = "Impacto_Estribor"
	_esqueleto.add_child(hueso)
	hueso.add_child(_golpe)
	_golpe.basis = _esqueleto.get_bone_global_rest(_esqueleto.find_bone("Impacto_Estribor")).basis.inverse()
	_fuego.light_color = Color(1.0, 0.42, 0.12)
	_fuego.omni_range = 34.0
	_fuego.light_energy = 0.0
	_golpe.add_child(_fuego)
	_fuego.position = Vector3(0, 0.6, 3.0)
	_animador.play("A_Sheffield_Navegar")
	barco.hide()


## Lo pone a la vista, con la proa hacia ese rumbo (0 = para donde corre el mundo), en ese lugar del agua.
func poner_barco(donde: Vector2, rumbo: float, estela: float) -> void:
	barco.show()
	barco.position = Vector3(donde.x, 0.0, donde.y)
	barco.rotation.y = rumbo
	deja_estela = estela


func quitar_barco() -> void:
	barco.hide()
	deja_estela = 0.0


## Un punto de la cubierta, que se hamaca con el buque. donde: X hacia la proa, Y para arriba y Z hacia estribor.
func en_cubierta(donde: Vector3) -> Node3D:
	var m := Marker3D.new()
	_golpe.add_child(m)
	m.position = donde - _esqueleto.get_bone_global_rest(_esqueleto.find_bone("Impacto_Estribor")).origin
	return m


## Dónde pega, en el mundo.
func punto_del_golpe() -> Vector3:
	return _golpe.global_position


## El agujero, la pintura quemada, el fuego adentro y el humo. cuanto: de 0 a 1.
func arder(cuanto: float) -> void:
	if _arde <= 0.0 and cuanto > 0.0:
		_marcar()
	_arde = cuanto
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
	_golpe.add_child(destello)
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
		_golpe.add_child(bola)
		bola.position = Vector3(0, 0.5, 2.0)
		bola.emitting = true


func _marcar() -> void:
	var mancha := Decal.new()
	mancha.texture_albedo = _quemadura()
	mancha.size = Vector3(QUEMADO.x, 7.0, QUEMADO.y)
	# La calcomanía mira por su eje Y: que entre por el costado
	mancha.rotation.x = PI * 0.5
	mancha.upper_fade = 0.05
	mancha.lower_fade = 0.05
	_golpe.add_child(mancha)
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
	_golpe.add_child(_llama)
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
		_golpe.add_child(h)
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
	_golpe.add_child(p)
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
	_golpe.add_child(p)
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


## Escorado, como quedó los últimos días. Usa el principio de la animación del autor.
func escorar(segundo: float) -> void:
	_animador.play("A_Sheffield_Hundirse")
	_animador.seek(segundo, true)
	_animador.speed_scale = 0.0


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


# --- El misil

func _armar_misil() -> void:
	add_child(misil)
	var forma := colgado(0).duplicate() as Node3D
	forma.position = Vector3.ZERO
	forma.rotation.y = PI * 0.5
	misil.add_child(forma)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE * 3.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	# Las nubes se dibujan sin mirar qué hay adelante: el humo y el fuego van después
	mat.render_priority = 2
	mat.albedo_texture = Mancha.redonda([Color(1, 1, 0.92, 1), Color(1, 0.74, 0.40, 0.42), Color(0.9, 0.42, 0.14, 0.07), Color(0.6, 0.2, 0.05, 0.0)] as Array[Color], [0.0, 0.16, 0.5, 1.0] as Array[float])
	cuadro.material = mat
	_fuego_misil.mesh = cuadro
	misil.add_child(_fuego_misil)
	_fuego_misil.position.z = 2.7
	_luz_misil.light_color = Color(1.0, 0.66, 0.34)
	_luz_misil.omni_range = 26.0
	_luz_misil.light_energy = 5.0
	misil.add_child(_luz_misil)
	_luz_misil.position.z = 4.0
	_rastro.amount = 420
	_rastro.lifetime = 2.6
	_rastro.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.BACK
	m.spread = 1.6
	m.gravity = Vector3(0, 0.5, 0)
	m.angle_max = 360.0
	m.scale_curve = Humareda._curva([Vector2(0, 0.14), Vector2(0.2, 0.5), Vector2(1, 1.5)] as Array[Vector2])
	m.alpha_curve = Humareda._curva([Vector2(0, 0.0), Vector2(0.03, 0.9), Vector2(0.4, 0.4), Vector2(1, 0.0)] as Array[Vector2])
	m.color = Color(0.80, 0.80, 0.79, 0.34)
	_rastro.process_material = m
	var nube := StandardMaterial3D.new()
	nube.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	nube.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nube.vertex_color_use_as_albedo = true
	nube.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	nube.albedo_texture = Mancha.humo()
	nube.render_priority = 2
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * 3.0
	papel.material = nube
	_rastro.draw_pass_1 = papel
	_rastro.visibility_aabb = AABB(Vector3(-400, -40, -900), Vector3(800, 120, 1800))
	misil.add_child(_rastro)
	_rastro.position.z = 3.0
	soltar_humo(0.0)
	misil.hide()


## Prende el motor. De muy lejos se agranda el resplandor: si no, a la distancia no se ve.
func encender(si: bool, tamano := 1.0) -> void:
	_fuego_misil.visible = si
	_luz_misil.visible = si
	_rastro.emitting = si
	_fuego_misil.scale = Vector3.ONE * tamano


## A cuánto queda atrás el humo, en metros por segundo: lo que corre el misil respecto de la cámara.
func soltar_humo(rapido: float) -> void:
	var m := _rastro.process_material as ParticleProcessMaterial
	m.initial_velocity_min = rapido * 0.985
	m.initial_velocity_max = rapido * 1.015


func _process(delta: float) -> void:
	super(delta)
	if not barco.is_inside_tree():
		return
	if adonde.is_finite():
		barco.position = adonde - lugar()
	barco.position.y = -altura
	_mar.set_shader_parameter("buque", Vector2(barco.global_position.x, barco.global_position.z))
	var hacia := barco.global_basis * Vector3.FORWARD
	_mar.set_shader_parameter("proa", Vector2(hacia.x, hacia.z).normalized())
	_mar.set_shader_parameter("estela", deja_estela if barco.visible else 0.0)
	var titila := 0.72 + 0.28 * _ruido.get_noise_2d(_tiempo * 40.0, 7.0) + 0.3 * _ruido.get_noise_2d(_tiempo * 14.0, 90.0)
	_fuego.light_energy = 7.0 * _arde * titila
	_llama.visible = _arde > 0.0
	_llama.transparency = clampf(1.0 - _arde * titila, 0.0, 1.0)
	_luz_misil.light_energy = 5.0 * titila


## De día, el sol bajo de mayo adelante y a la izquierda, metido entre las nubes.
func atardecer(cuanto: float) -> void:
	super(cuanto)
	if cuanto > 0.0:
		return
	var hacia := Vector3(-0.42, 0.30, -0.86).normalized()
	_sol.look_at_from_position(hacia, Vector3.ZERO)
	_sol.light_color = Color(1.0, 0.86, 0.66)
	_nubes.set_shader_parameter("hacia_el_sol", hacia)
	_nubes.set_shader_parameter("luz", Color(1.0, 0.88, 0.70))
	_nubes.set_shader_parameter("sombra", Color(0.34, 0.42, 0.55))
	_mar.set_shader_parameter("sol", hacia)
	_mar.set_shader_parameter("sol_color", _sol.light_color)


## De día hay claros con cielo azul. Al atardecer queda una franja cálida sobre el horizonte.
func _iluminar(ojo: float) -> bool:
	if not super(ojo):
		return false
	if _atardece <= 0.0:
		_cielo.sky_top_color = Color(0.10, 0.31, 0.64)
		_cielo.sky_horizon_color = Color(0.64, 0.73, 0.79)
		_cielo.ground_horizon_color = _cielo.sky_horizon_color
		_sol.light_energy = 3.0
		aire.fog_light_color = Color(0.62, 0.68, 0.71)
		aire.fog_sun_scatter = 0.38
		aire.ambient_light_energy = 1.05
		aire.fog_density = 0.00008
		aire.adjustment_saturation = 1.24
		aire.adjustment_contrast = 1.10
		_nubes.set_shader_parameter("lejos", Color(0.70, 0.73, 0.74))
		_nubes.set_shader_parameter("cubre", 0.490)
		_nubes.set_shader_parameter("fuerza", 1.05)
	else:
		aire.fog_sun_scatter = 0.0
		aire.adjustment_saturation = 1.18
		aire.adjustment_contrast = 1.08
	var t := _atardece * (1.0 - smoothstep(BASE - 60.0, TECHO, ojo))
	if t <= 0.0:
		return true
	var calido := Color(0.80, 0.56, 0.44)
	_cielo.sky_horizon_color = _cielo.sky_horizon_color.lerp(calido, t)
	_cielo.sky_top_color = _cielo.sky_top_color.lerp(Color(0.20, 0.28, 0.42), t)
	_cielo.ground_horizon_color = _cielo.sky_horizon_color
	aire.fog_light_color = _cielo.sky_horizon_color.lerp(Color(0.40, 0.42, 0.52), 0.35 * t)
	_nubes.set_shader_parameter("lejos", _cielo.sky_horizon_color.lerp(Color(0.42, 0.45, 0.55), 0.35))
	_nubes.set_shader_parameter("luz", Color(0.95, 0.62, 0.44))
	_nubes.set_shader_parameter("sombra", Color(0.27, 0.32, 0.44))
	_sol.light_energy = lerpf(_sol.light_energy, 1.5, t)
	return true
