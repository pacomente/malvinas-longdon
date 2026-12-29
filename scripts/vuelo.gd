class_name Vuelo
extends Node3D
## El cielo del capítulo IV: una escuadrilla de A-4B, el manto de nubes y el Atlántico abajo.
## La escuadrilla se queda en el origen y lo que corre es el mundo: así las cámaras se piensan alrededor de los aviones. Vuelan hacia -Z.

const AVION: PackedScene = preload("res://assets/modelos/skyhawk.glb")
const NUBES: Texture2D = preload("res://assets/texturas/nubes_volumen.png")
const REBANADAS := 64
## Lugar de cada uno: guía, dos, tres y cuatro.
const LUGARES: Array[Vector3] = [Vector3(0, 0, 0), Vector3(-17, -1.5, 16), Vector3(19, 1.0, 18), Vector3(37, 2.0, 37)]
const BASE := 900.0
const TECHO := 1650.0
## Metros por segundo.
const RAPIDEZ := 215.0

## A cuánto vuelan, en metros sobre el mar.
var altura := 2150.0
## Cuánto cabecean y se hamacan. Más abajo, más sacudido.
var sacudida := 1.0
## Hacia dónde se inclina toda la escuadrilla: x cabeceo, z rolido.
var inclina := Vector3.ZERO
var aire := Environment.new()

var _aviones: Array[Node3D] = []
var _avance := Vector3.ZERO
var _tiempo := 0.0
var _ruido := FastNoiseLite.new()
var _nubes := ShaderMaterial.new()
var _mar := ShaderMaterial.new()
var _cielo := ProceduralSkyMaterial.new()
var _sol := DirectionalLight3D.new()
var _agua := MeshInstance3D.new()
var _manto := MeshInstance3D.new()
var _atardece := 0.0


func _ready() -> void:
	_ruido.frequency = 0.16
	_armar_cielo()
	_armar_mar()
	_armar_nubes()
	for i in LUGARES.size():
		_aviones.append(_poner_avion(i))
	atardecer(0.0)
	_process(0.0)


## Los cuatro, en orden: guía, dos, tres y cuatro.
func avion(cual: int) -> Node3D:
	return _aviones[cual]


## Dónde va la cabeza del piloto.
func piloto(cual: int) -> Vector3:
	return _aviones[cual].global_transform * Vector3(0.0, 1.02, -2.55)


## 0: la mañana fría de la ida. 1: la última luz, a la vuelta.
func atardecer(cuanto: float) -> void:
	_atardece = cuanto
	var hacia := Vector3(-0.66, 0.50, -0.35).lerp(Vector3(0.72, 0.13, -0.68), cuanto).normalized()
	_sol.look_at_from_position(hacia, Vector3.ZERO)
	_sol.light_color = Color(1.0, 0.95, 0.88).lerp(Color(1.0, 0.70, 0.46), cuanto)
	_nubes.set_shader_parameter("hacia_el_sol", hacia)
	_nubes.set_shader_parameter("luz", Color(1.0, 0.95, 0.88).lerp(Color(0.86, 0.60, 0.42), cuanto))
	_nubes.set_shader_parameter("sombra", Color(0.38, 0.46, 0.57).lerp(Color(0.15, 0.19, 0.29), cuanto))


## Los que siguen volando. A la vuelta falta uno.
func faltan(cual: int) -> void:
	_aviones[cual].hide()


func _armar_cielo() -> void:
	aire.background_mode = Environment.BG_SKY
	aire.sky = Sky.new()
	aire.sky.sky_material = _cielo
	aire.sky.radiance_size = Sky.RADIANCE_SIZE_128
	_cielo.sky_curve = 0.09
	_cielo.ground_curve = 0.03
	_cielo.sun_angle_max = 9.0
	_cielo.sun_curve = 0.12
	aire.tonemap_mode = Environment.TONE_MAPPER_AGX
	aire.tonemap_exposure = 1.12
	aire.ssao_enabled = true
	aire.glow_enabled = true
	aire.glow_intensity = 0.35
	aire.glow_bloom = 0.04
	aire.fog_enabled = true
	aire.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	aire.adjustment_enabled = true
	aire.adjustment_contrast = 1.06
	aire.adjustment_saturation = 0.78
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 140.0
	_sol.light_angular_distance = 0.5
	add_child(_sol)


## Una red redonda con el centro debajo de la cámara: fina cerca y cada vez más abierta hasta el horizonte.
func _armar_mar() -> void:
	const GAJOS := 220
	const VUELTAS := 230
	var puntos := PackedVector3Array()
	var caras := PackedInt32Array()
	for v in VUELTAS:
		var r := 1.2 * pow(26000.0 / 1.2, pow(v / float(VUELTAS - 1), 0.82))
		for g in GAJOS:
			var a := TAU * (g + 0.5 * (v % 2)) / GAJOS
			puntos.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for v in VUELTAS - 1:
		for g in GAJOS:
			var a := v * GAJOS + g
			var b := v * GAJOS + (g + 1) % GAJOS
			caras.append_array([a, a + GAJOS, b, b, a + GAJOS, b + GAJOS])
	var normales := PackedVector3Array()
	normales.resize(puntos.size())
	normales.fill(Vector3.UP)
	var arreglo := []
	arreglo.resize(Mesh.ARRAY_MAX)
	arreglo[Mesh.ARRAY_VERTEX] = puntos
	arreglo[Mesh.ARRAY_NORMAL] = normales
	arreglo[Mesh.ARRAY_INDEX] = caras
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglo)
	malla.custom_aabb = AABB(Vector3(-26000, -20, -26000), Vector3(52000, 40, 52000))
	_mar.shader = load("res://shaders/oceano.gdshader")
	_mar.set_shader_parameter("olas", _textura(0.012, 5, true))
	_mar.set_shader_parameter("ruido", _textura(0.010, 5, false))
	_agua.mesh = malla
	_agua.material_override = _mar
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_agua)


static func _textura(frecuencia: float, octavas: int, relieve: bool) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = 1982
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frecuencia
	n.fractal_octaves = octavas
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	t.as_normal_map = relieve
	t.bump_strength = 9.0
	t.noise = n
	return t


func _armar_nubes() -> void:
	var hoja := NUBES.get_image()
	if hoja.is_compressed():
		hoja.decompress()
	hoja.clear_mipmaps()
	hoja.convert(Image.FORMAT_RG8)
	var capas: Array[Image] = []
	for i in REBANADAS:
		capas.append(hoja.get_region(Rect2i(i % 8 * REBANADAS, i / 8 * REBANADAS, REBANADAS, REBANADAS)))
	var cubo := ImageTexture3D.new()
	cubo.create(Image.FORMAT_RG8, REBANADAS, REBANADAS, REBANADAS, false, capas)
	_nubes.shader = load("res://shaders/nubes.gdshader")
	_nubes.set_shader_parameter("volumen", cubo)
	_nubes.render_priority = 1
	var caja := BoxMesh.new()
	caja.size = Vector3.ONE * 400.0
	caja.material = _nubes
	_manto.mesh = caja
	_manto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_manto.extra_cull_margin = 16000.0
	add_child(_manto)


func _poner_avion(cual: int) -> Node3D:
	var todo := Node3D.new()
	add_child(todo)
	var modelo := AVION.instantiate() as Node3D
	# El modelo apunta a +X y tiene el origen debajo de la panza
	modelo.rotation.y = PI * 0.5
	modelo.position.y = -1.35
	todo.add_child(modelo)
	var animador: AnimationPlayer = modelo.find_children("*", "AnimationPlayer", true, false)[0]
	animador.get_animation("A_A4B_Vuelo").loop_mode = Animation.LOOP_LINEAR
	animador.play("A_A4B_Vuelo")
	animador.seek(cual * 1.3)
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 4.0
	return todo


func _process(delta: float) -> void:
	_tiempo += delta
	_avance += Vector3(0, 0, -RAPIDEZ * delta)
	_avance.y = altura
	var camara := get_viewport().get_camera_3d()
	var ojo := camara.global_position if camara else Vector3.ZERO
	_agua.global_position = Vector3(ojo.x, global_position.y - altura, ojo.z)
	_agua.visible = altura < TECHO
	_mar.set_shader_parameter("avance", _avance)
	_manto.global_position = ojo
	_nubes.set_shader_parameter("base", BASE - altura)
	_nubes.set_shader_parameter("techo", TECHO - altura)
	_nubes.set_shader_parameter("avance", _avance)
	_iluminar(ojo.y + altura)
	for i in _aviones.size():
		var s := i * 31.7
		var m := sacudida
		var va := Vector3(_ruido.get_noise_2d(_tiempo, s), _ruido.get_noise_2d(_tiempo, s + 9.0) * 0.7, _ruido.get_noise_2d(_tiempo * 0.6, s + 18.0) * 1.4) * 1.7
		_aviones[i].position = LUGARES[i] + va * (0.5 + 0.5 * m)
		var rolido := (_ruido.get_noise_2d(_tiempo + 1.2, s) - _ruido.get_noise_2d(_tiempo - 0.2, s)) * -0.42
		var tiembla := Vector3(_ruido.get_noise_2d(_tiempo * 7.0, s + 40.0), 0, _ruido.get_noise_2d(_tiempo * 6.0, s + 60.0)) * 0.012 * m
		_aviones[i].rotation = inclina + Vector3(_ruido.get_noise_2d(_tiempo, s + 9.0) * 0.03, 0, rolido) + tiembla


## Arriba hay sol; adentro de la nube, un gris parejo; abajo, la luz apagada de un día cubierto.
func _iluminar(ojo: float) -> void:
	var arriba := smoothstep(BASE - 60.0, TECHO, ojo)
	var tarde := _atardece
	var alto := Color(0.20, 0.33, 0.52).lerp(Color(0.17, 0.21, 0.36), tarde)
	var borde := Color(0.66, 0.76, 0.85).lerp(Color(0.60, 0.49, 0.42), tarde)
	var gris := Color(0.44, 0.49, 0.53)
	_cielo.sky_top_color = (gris * 0.80).lerp(alto, arriba)
	_cielo.sky_horizon_color = (gris * 1.12).lerp(borde, arriba)
	_cielo.ground_horizon_color = _cielo.sky_horizon_color
	_cielo.ground_bottom_color = Color(0.20, 0.25, 0.28).lerp(borde * 0.8, arriba)
	_sol.light_energy = lerpf(0.10, 1.75 - 0.5 * tarde, arriba)
	aire.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	aire.ambient_light_energy = lerpf(0.9, 0.85, arriba)
	aire.fog_light_color = _cielo.sky_horizon_color
	aire.fog_density = lerpf(lerpf(0.00040, 0.00010, clampf(ojo / BASE, 0.0, 1.0)), 0.00001, arriba)
	aire.fog_sky_affect = lerpf(0.35, 0.0, arriba)
	_nubes.set_shader_parameter("lejos", _cielo.sky_horizon_color)
	_nubes.set_shader_parameter("fuerza", lerpf(0.62, 1.0, arriba))
