class_name Vuelo
extends Node3D
## El cielo del capítulo IV: una escuadrilla de A-4B, el manto de nubes y el Atlántico abajo.
## La escuadrilla se queda en el origen y lo que corre es el mundo: así las cámaras se piensan alrededor de los aviones. Vuelan hacia -Z.

const AVION: PackedScene = preload("res://assets/modelos/skyhawk.glb")
const NUBES: Texture2D = preload("res://assets/texturas/nubes_volumen.png")
const REBANADAS := 64
const ISLAS_ALTURA: Texture2D = preload("res://assets/texturas/islas_altura.png")
const ISLAS_COLOR: Texture2D = preload("res://assets/texturas/islas_color.jpg")
const ISLAS_RELIEVE: Texture2D = preload("res://assets/texturas/islas_relieve.jpg")
## Metros tierra adentro y a lo largo, y cuántos puntos tiene en cada sentido.
const ISLAS_MIDEN := Vector2(8000, 20000)
const ISLAS_PUNTOS := Vector2i(513, 1281)
## Las islas van en pedazos de un kilómetro: los de cerca con un punto cada 15 metros, los de lejos cada 60 y los del horizonte cada 125.
## Con más puntos, allá cada triángulo es más chico que un punto de la pantalla y la placa dibuja todo varias veces.
const PEDAZO := 1000.0
const HASTA_FINO := 2300.0
const HASTA_MEDIO := 7000.0
## Lugar de cada uno: guía, dos, tres y cuatro.
const LUGARES: Array[Vector3] = [Vector3(0, 0, 0), Vector3(-17, -1.5, 16), Vector3(19, 1.0, 18), Vector3(37, 2.0, 37)]
const BASE := 900.0
const TECHO := 1650.0
## La tobera: alto, cuánto queda atrás y radio.
var boca := Vector3(-1.145, 5.45, 0.21)
## La punta del ala derecha.
var punta := Vector3(4.15, -1.72, 2.35)
## Los ojos del que maneja, y qué partes del modelo no se dibujan cuando se mira desde ahí.
var ojos := Vector3(0, -0.46, -2.12)
## El Skyhawk trae los marcos del vidrio; en el otro avión los pone la Cabina.
var trae_marcos := true
var de_la_cabina: Array[String] = ["M_A4_Interior", "M_A4_Asiento", "M_A4_Vidrio", "M_A4_CascoPiloto", "M_A4_Toberas"]
## Metros por segundo.
const RAPIDEZ := 215.0

## Cuánto corre el mundo por debajo, y quiénes vuelan.
var rapidez := RAPIDEZ
var lugares: Array[Vector3] = LUGARES
## A cuánto vuelan, en metros sobre el mar.
var altura := 2150.0
## Cuánto cabecean y se hamacan. Más abajo, más sacudido.
var sacudida := 1.0
## Hacia dónde se inclina toda la escuadrilla: x cabeceo, z rolido.
var inclina := Vector3.ZERO
var aire := Environment.new()
## El avión que maneja el jugador, que se queda en el origen. -1: los lleva la escena.
var mio := -1
## Para dónde vuela el mundo que corre (0 = -Z), y el cabeceo (x) y el rolido (z) del avión del jugador.
var rumbo := 0.0
var giro := Vector3.ZERO

var _aviones: Array[Node3D] = []
## De cada compañero: rumbo, altura y rolido que trae. Copia al jugador con demora.
var _traen: Array[Vector3] = []
var _avance := Vector3.ZERO
var _tiempo := 0.0
var _ruido := FastNoiseLite.new()
var _nubes := ShaderMaterial.new()
var _mar := ShaderMaterial.new()
var _cielo := ProceduralSkyMaterial.new()
var _sol := DirectionalLight3D.new()
var _relleno := DirectionalLight3D.new()
var _agua := MeshInstance3D.new()
var _manto := MeshInstance3D.new()
var _atardece := 0.0
## Material del modelo -> el que se pone en el juego.
var _pinturas: Dictionary[String, Material] = {}
var _islas := Node3D.new()
var _tierra := ShaderMaterial.new()
var _finos: Array[ArrayMesh] = []
var _caliente: ShaderMaterial
## Dónde quedan las islas en el mundo que corre.
var _donde_islas := Vector3.ZERO
## Las alturas de la textura, ya en metros, fila por fila.
var _alturas := PackedFloat32Array()
var _alturas_mide := Vector2i.ZERO
## Más costa alrededor de la bahía: el mismo relieve, corrido y girado. De cada una, el centro y el giro.
var _costas: Array[Node3D] = []
var _paisaje: Paisaje
var _aves: Aves
var _huesos: Skeleton3D
var estelas: Estelas
var _buques: Array[Node3D] = []
## La estela del primer buque: 0 si está anclado.
var navegan := 1.0
## Si está, las islas terminan en el mar también del lado donde la textura está cortada: quedan sueltas, con agua alrededor.
var cierran := false:
	set(si):
		cierran = si
		_tierra.set_shader_parameter("cierra", 1.0 if si else 0.0)


## Con qué altura y qué hora se pintó el cielo por última vez.
var _iluminado := Vector3.INF
## Lo que está explotando.
var brillos: Array[Dictionary] = []


func _ready() -> void:
	_ruido.frequency = 0.16
	_armar_pinturas()
	_armar_cielo()
	_armar_mar()
	_armar_islas()
	_armar_nubes()
	for i in lugares.size():
		_aviones.append(_poner_avion(i))
	for a in _aviones:
		for m: VisualInstance3D in a.find_children("*", "VisualInstance3D", true, false):
			m.layers |= 2
		_encender_motor(a)
	estelas = Estelas.new(self)
	add_child(estelas)
	atardecer(0.0)
	_process(0.0)


## Los cuatro, en orden: guía, dos, tres y cuatro.
func avion(cual: int) -> Node3D:
	return _aviones[cual]


## Dónde va la cabeza del piloto.
func piloto(cual: int) -> Vector3:
	return _aviones[cual].global_transform * Vector3(0.0, 1.02, -2.55)


## 0: la mañana fría de la ida, con el sol bajo, adelante y a la izquierda: las sombras de herramientas/generar_islas.py son de ese sol. 1: la última luz, a la vuelta.
func atardecer(cuanto: float) -> void:
	_atardece = cuanto
	_iluminado = Vector3.INF
	var hacia := Vector3(-0.62, 0.36, -0.70).lerp(Vector3(0.72, 0.13, -0.68), cuanto).normalized()
	_sol.look_at_from_position(hacia, Vector3.ZERO)
	_sol.light_color = Color(1.0, 0.91, 0.79).lerp(Color(1.0, 0.60, 0.33), cuanto)
	_nubes.set_shader_parameter("hacia_el_sol", hacia)
	_mar.set_shader_parameter("sol", hacia)
	_mar.set_shader_parameter("sol_color", _sol.light_color)
	_nubes.set_shader_parameter("luz", Color(1.0, 0.92, 0.78).lerp(Color(1.0, 0.60, 0.36), cuanto))
	_nubes.set_shader_parameter("sombra", Color(0.44, 0.52, 0.64).lerp(Color(0.22, 0.29, 0.50), cuanto))


## Los que siguen volando. A la vuelta falta uno.
func faltan(cual: int) -> void:
	_aviones[cual].hide()


func _armar_cielo() -> void:
	aire.background_mode = Environment.BG_SKY
	aire.sky = Sky.new()
	aire.sky.sky_material = _cielo
	# El cielo cambia al bajar, y los reflejos tienen que cambiar con él
	aire.sky.radiance_size = Sky.RADIANCE_SIZE_256
	aire.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	_cielo.sky_curve = 0.09
	_cielo.ground_curve = 0.03
	_cielo.sun_angle_max = 9.0
	_cielo.sun_curve = 0.12
	aire.tonemap_mode = Environment.TONE_MAPPER_AGX
	aire.tonemap_exposure = 1.12
	aire.ssao_enabled = true
	aire.glow_enabled = true
	aire.glow_intensity = 0.5
	aire.glow_bloom = 0.07
	aire.fog_enabled = true
	aire.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	aire.adjustment_enabled = true
	aire.adjustment_contrast = 1.12
	aire.adjustment_saturation = 1.20
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 140.0
	_sol.light_angular_distance = 0.5
	# De frente, el brillo en las alas las quemaba
	_sol.light_specular = 0.35
	add_child(_sol)
	# El cielo que rebota en los aviones: sin esto, a contraluz son una sombra. Solo los toca a ellos
	_relleno.light_color = Color(0.72, 0.84, 1.0)
	_relleno.light_energy = 0.55
	_relleno.light_specular = 0.6
	_relleno.light_cull_mask = 2
	_relleno.rotation = Vector3(-0.62, 0.35, 0)
	add_child(_relleno)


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


## La costa, a la derecha. La forma la levanta el sombreador, que lee las alturas de la textura.
func _armar_islas() -> void:
	_tierra.shader = load("res://shaders/islas.gdshader")
	_tierra.set_shader_parameter("alturas", ISLAS_ALTURA)
	_tierra.set_shader_parameter("color", ISLAS_COLOR)
	_tierra.set_shader_parameter("relieve", ISLAS_RELIEVE)
	_tierra.set_shader_parameter("pasto", load("res://assets/texturas/withered_grass_diff.jpg"))
	_tierra.set_shader_parameter("piedra", load("res://assets/texturas/rock_boulder_dry_diff.jpg"))
	_tierra.set_shader_parameter("pasto_relieve", load("res://assets/texturas/withered_grass_nor.jpg"))
	_tierra.set_shader_parameter("piedra_relieve", load("res://assets/texturas/rock_boulder_dry_nor.jpg"))
	_tierra.set_shader_parameter("ruido", _textura(0.010, 5, false))
	_poner_pedazos(_islas, true)
	_islas.hide()
	add_child(_islas)


## Las sombras de los cerros están calculadas para las islas derechas: en una costa girada no van.
func _poner_pedazos(en: Node3D, con_sombra: bool) -> void:
	if _finos.is_empty():
		_finos = [_malla_de_pedazo(64), _malla_de_pedazo(16), _malla_de_pedazo(8)]
	for i in int(ISLAS_MIDEN.x / PEDAZO):
		for k in int(ISLAS_MIDEN.y / PEDAZO):
			var medio := Vector2(i + 0.5, k + 0.5) * PEDAZO - ISLAS_MIDEN * 0.5
			for cual in 3:
				var m := MeshInstance3D.new()
				m.mesh = _finos[cual]
				m.material_override = _tierra
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.position = Vector3(medio.x, 0, medio.y)
				m.set_instance_shader_parameter("medio", medio)
				m.set_instance_shader_parameter("con_sombra", 1.0 if con_sombra else 0.0)
				m.visibility_range_begin = [0.0, HASTA_FINO, HASTA_MEDIO][cual]
				m.visibility_range_end = [HASTA_FINO, HASTA_MEDIO, 0.0][cual]
				en.add_child(m)


## Un cuadrado de tierra con un faldón que cuelga del borde: tapa la rendija entre un pedazo fino y uno grueso.
func _malla_de_pedazo(lados: int) -> ArrayMesh:
	var puntos := PackedVector3Array()
	var cuelga := PackedVector2Array()
	var caras := PackedInt32Array()
	for z in range(-1, lados + 2):
		for x in range(-1, lados + 2):
			var q := Vector2(clampi(x, 0, lados), clampi(z, 0, lados)) / lados - Vector2(0.5, 0.5)
			puntos.append(Vector3(q.x, 0, q.y) * PEDAZO)
			cuelga.append(Vector2(0.0 if x >= 0 and z >= 0 and x <= lados and z <= lados else 1.0, 0))
	var fila := lados + 3
	for z in lados + 2:
		for x in lados + 2:
			var i := z * fila + x
			caras.append_array([i, i + 1, i + fila, i + 1, i + fila + 1, i + fila])
	var arreglo := []
	arreglo.resize(Mesh.ARRAY_MAX)
	arreglo[Mesh.ARRAY_VERTEX] = puntos
	arreglo[Mesh.ARRAY_TEX_UV] = cuelga
	arreglo[Mesh.ARRAY_INDEX] = caras
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglo)
	malla.custom_aabb = AABB(Vector3(-PEDAZO * 0.5, -60, -PEDAZO * 0.5), Vector3(PEDAZO, 640, PEDAZO))
	return malla


## La altura de la tierra en ese punto del mundo que corre, en metros sobre el mar. Fuera de las islas, 0.
func tierra(p: Vector3) -> float:
	if not _islas.visible:
		return 0.0
	var alto := relieve(Vector2(p.x - _donde_islas.x, p.z - _donde_islas.z))
	for c in _costas:
		var q := (p - (c.get_meta("donde") as Vector3)).rotated(Vector3.UP, -c.rotation.y)
		alto = maxf(alto, relieve(Vector2(q.x, q.z)))
	return alto


## Lo mismo que hace shaders/islas.gdshader con cada vértice. El punto se cuenta desde el centro de las islas.
func relieve(p: Vector2) -> float:
	if _alturas.is_empty():
		var hoja := ISLAS_ALTURA.get_image()
		if hoja.is_compressed():
			hoja.decompress()
		_alturas_mide = hoja.get_size()
		hoja.clear_mipmaps()
		hoja.convert(Image.FORMAT_RG8)
		var datos := hoja.get_data()
		_alturas.resize(_alturas_mide.x * _alturas_mide.y)
		for i in _alturas.size():
			_alturas[i] = -40.0 + (datos[i * 2] * 256.0 + datos[i * 2 + 1]) / 65535.0 * 680.0
	var u := (p / ISLAS_MIDEN + Vector2(0.5, 0.5)) * Vector2(_alturas_mide - Vector2i.ONE)
	if u.x < 0.0 or u.y < 0.0 or u.x >= _alturas_mide.x - 1 or u.y >= _alturas_mide.y - 1:
		return 0.0
	var x := int(u.x)
	var i := int(u.y) * _alturas_mide.x + x
	var fx := u.x - x
	var alto := lerpf(lerpf(_alturas[i], _alturas[i + 1], fx), lerpf(_alturas[i + _alturas_mide.x], _alturas[i + _alturas_mide.x + 1], fx), u.y - int(u.y))
	if cierran:
		alto = lerpf(alto, -40.0, smoothstep(2700.0, 3800.0, p.x + sin(p.y * 0.0011) * 260.0 + sin(p.y * 0.0041) * 90.0))
	return maxf(0.0, alto)


## Suma un pedazo de costa. Con giro 0 el mar le queda a la izquierda.
func agregar_costa(centro: Vector3, gira: float) -> void:
	var c := Node3D.new()
	_poner_pedazos(c, false)
	c.rotation.y = gira
	c.set_meta("donde", centro)
	add_child(c)
	_costas.append(c)


## Matas, piedras, alambrados y casas a los lados de ese camino. Solo hacen falta cuando se vuela por adentro.
func poblar(camino: Callable) -> void:
	_paisaje = Paisaje.new(self, camino)
	animar()
	_islas.add_child(_paisaje)


## Las gaviotas y los chaparrones.
func animar(chaparrones := 0) -> void:
	if _aves == null:
		_aves = Aves.new(self, chaparrones)
		add_child(_aves)


func despoblar() -> void:
	if _aves:
		_aves.queue_free()
		_aves = null
	if _paisaje:
		_paisaje.queue_free()
		_paisaje = null


func quitar_costas() -> void:
	for c in _costas:
		c.queue_free()
	_costas.clear()


## Un lugar de las islas (x a la derecha, z hacia atrás, desde el centro) en el mundo que corre.
func en_las_islas(x: float, z: float) -> Vector3:
	return Vector3(_donde_islas.x + x, 0.0, _donde_islas.z + z)


## Pone la costa a la derecha: la punta que viene queda a esos metros por delante, y el mar libre hasta esos metros al costado.
func acercar_islas(adelante: float, al_costado: float) -> void:
	_donde_islas = Vector3(al_costado + ISLAS_MIDEN.x * 0.5, 0, _avance.z - adelante)
	_islas.show()


## El centro de las islas, en el mundo que corre.
func poner_islas(centro: Vector3) -> void:
	_donde_islas = centro
	_islas.show()


## Un buque que navega en un lugar del mundo que corre, con la proa hacia ese rumbo (0 = -Z).
func agregar_buque(modelo: PackedScene, animacion: String, donde: Vector3, hacia: float) -> Node3D:
	var b := Node3D.new()
	add_child(b)
	var m := modelo.instantiate() as Node3D
	m.rotation.y = PI * 0.5
	b.add_child(m)
	if animacion != "":
		(m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).play(animacion)
	for parte: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		parte.extra_cull_margin = 30.0
	b.rotation.y = hacia
	b.set_meta("donde", donde)
	_buques.append(b)
	return b


func quitar_buques() -> void:
	for b in _buques:
		b.queue_free()
	_buques.clear()


func alejar_islas() -> void:
	_islas.hide()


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
		m.set_instance_shader_parameter("cual", float(cual))
		for i in m.mesh.get_surface_count():
			var suyo := m.mesh.surface_get_material(i).resource_name
			if _pinturas.has(suyo):
				m.set_surface_override_material(i, _pinturas[suyo])
	_poner_piloto(modelo)
	return todo


## La boca de la tobera, al rojo adentro, y el aire que tiembla atrás.
func _encender_motor(avion_: Node3D) -> void:
	var brasa := MeshInstance3D.new()
	var disco := QuadMesh.new()
	disco.size = Vector2.ONE * boca.z * 2.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.9, 0.9, 0.9)
	m.albedo_texture = Mancha.redonda([Color(1.0, 0.72, 0.42, 1), Color(0.80, 0.30, 0.09, 0.6), Color(0.3, 0.07, 0.02, 0.25), Color(0, 0, 0, 0)] as Array[Color], [0.0, 0.35, 0.75, 1.0] as Array[float])
	disco.material = m
	brasa.mesh = disco
	brasa.position = Vector3(0, boca.x, boca.y + 0.02)
	brasa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	avion_.add_child(brasa)
	if _caliente == null:
		_caliente = ShaderMaterial.new()
		_caliente.shader = load("res://shaders/aire_caliente.gdshader")
		_caliente.set_shader_parameter("ruido", _textura(0.02, 3, false))
		_caliente.render_priority = 3
	var aire_ := QuadMesh.new()
	aire_.size = Vector2(2.4, 9.0)
	aire_.material = _caliente
	for gira: float in [0.0, PI * 0.5]:
		var a := MeshInstance3D.new()
		a.mesh = aire_
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.basis = Basis(Vector3.BACK, gira) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.RIGHT, PI)
		a.position = Vector3(0, boca.x, boca.y + 4.4)
		a.add_to_group(&"aire_que_tiembla")
		avion_.add_child(a)


func _armar_pinturas() -> void:
	var ruido := _textura(0.014, 5, false)
	var del_autor := {}
	var muestra := AVION.instantiate()
	for m: MeshInstance3D in muestra.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			del_autor[m.mesh.surface_get_material(i).resource_name] = m.mesh.surface_get_material(i)
	muestra.free()
	var suyo: BaseMaterial3D = del_autor["M_A4_Pintura"]
	var pintura := ShaderMaterial.new()
	pintura.shader = load("res://shaders/pintura_avion.gdshader")
	pintura.set_shader_parameter("ruido", ruido)
	pintura.set_shader_parameter("pintura", suyo.albedo_texture)
	pintura.set_shader_parameter("orm", suyo.roughness_texture)
	pintura.set_shader_parameter("relieve", suyo.normal_texture)
	_pinturas["M_A4_Pintura"] = pintura
	for datos: Array in [["M_A4_Tanque", Color(0.60, 0.65, 0.66), 0.9], ["M_A4_Bomba", Color(0.27, 0.28, 0.17), 0.7]]:
		var lisa := ShaderMaterial.new()
		lisa.shader = pintura.shader
		lisa.set_shader_parameter("ruido", ruido)
		lisa.set_shader_parameter("lisa", true)
		lisa.set_shader_parameter("tono", datos[1])
		lisa.set_shader_parameter("gastado", datos[2])
		_pinturas[datos[0]] = lisa
	var vidrio := ShaderMaterial.new()
	vidrio.shader = load("res://shaders/vidrio_cabina.gdshader")
	vidrio.render_priority = 2
	_pinturas["M_A4_Vidrio"] = vidrio
	for datos: Array in [["M_A4_Luz_Roja", Color(1.0, 0.10, 0.06)], ["M_A4_Luz_Verde", Color(0.10, 1.0, 0.35)]]:
		var luz: BaseMaterial3D = del_autor[datos[0]].duplicate()
		luz.emission_enabled = true
		luz.emission = datos[1]
		luz.emission_energy_multiplier = 3.0
		_pinturas[datos[0]] = luz


## El modelo trae el casco; acá van la visera, la máscara de oxígeno, el torso y los brazos.
func _poner_piloto(modelo: Node3D) -> void:
	for datos: Array in [
			[Vector3(2.088, 0.815, 0), Vector3(0.112, 0.070, 0.105), Color(0.02, 0.022, 0.025), 0.08, 0.0],
			[Vector3(2.150, 0.745, 0), Vector3(0.060, 0.055, 0.050), Color(0.10, 0.11, 0.10), 0.7, 0.0],
			[Vector3(2.00, 0.46, 0), Vector3(0.155, 0.25, 0.225), Color(0.23, 0.25, 0.15), 0.9, 0.0],
			[Vector3(2.10, 0.47, 0), Vector3(0.10, 0.17, 0.15), Color(0.48, 0.24, 0.10), 0.85, 0.0],
			[Vector3(2.16, 0.40, 0.21), Vector3(0.21, 0.065, 0.065), Color(0.23, 0.25, 0.15), 0.9, -0.3],
			[Vector3(2.16, 0.40, -0.21), Vector3(0.21, 0.065, 0.065), Color(0.23, 0.25, 0.15), 0.9, -0.3]]:
		var parte := MeshInstance3D.new()
		var bola := SphereMesh.new()
		bola.radius = 1.0
		bola.height = 2.0
		bola.radial_segments = 24
		bola.rings = 14
		var tela := StandardMaterial3D.new()
		tela.albedo_color = datos[2]
		tela.roughness = datos[3]
		bola.material = tela
		parte.mesh = bola
		parte.position = datos[0]
		parte.scale = datos[1]
		parte.rotation.z = datos[4]
		parte.add_to_group(&"piloto_de_afuera")
		modelo.add_child(parte)


## Saca (o vuelve a poner) el piloto, el asiento y el vidrio de afuera: adentro va la Cabina.
func vaciar_cabina(cual: int, si: bool) -> void:
	var nada := ShaderMaterial.new()
	nada.shader = load("res://shaders/nada.gdshader")
	for m: MeshInstance3D in _aviones[cual].find_children("*", "MeshInstance3D", true, false):
		if m.is_in_group(&"piloto_de_afuera"):
			m.visible = not si
			continue
		m.set_instance_shader_parameter("de_adentro", 1.0 if si else 0.0)
		for i in m.mesh.get_surface_count():
			var suyo := m.mesh.surface_get_material(i)
			if suyo and suyo.resource_name in de_la_cabina:
				m.set_surface_override_material(i, nada if si else _pinturas.get(suyo.resource_name))


func _process(delta: float) -> void:
	_tiempo += delta
	_avance += adelante() * rapidez * delta
	_avance.y = altura
	var camara := get_viewport().get_camera_3d()
	var ojo := camara.global_position if camara else Vector3.ZERO
	_agua.global_position = Vector3(ojo.x, global_position.y - altura, ojo.z)
	_agua.visible = altura < TECHO
	# El aire caliente copia lo que hay atrás, y las nubes se dibujan después: con nubes atrás se vería un cuadro celeste
	if is_inside_tree():
		get_tree().set_group(&"aire_que_tiembla", "visible", altura < BASE * 0.6)
	_mar.set_shader_parameter("avance", _avance)
	_islas.position = Vector3(_donde_islas.x - _avance.x, -altura, _donde_islas.z - _avance.z)
	_tierra.set_shader_parameter("avance", _avance)
	for c in _costas:
		var va := (c.get_meta("donde") as Vector3) - _avance
		c.position = Vector3(va.x, -altura, va.z)
	for b in _buques:
		b.position = (b.get_meta("donde") as Vector3) - _avance
	if not _buques.is_empty():
		var primero := _buques[0]
		var proa := primero.basis * Vector3.FORWARD
		_mar.set_shader_parameter("buque", Vector2(primero.global_position.x, primero.global_position.z))
		_mar.set_shader_parameter("proa", Vector2(proa.x, proa.z).normalized())
	_mar.set_shader_parameter("estela", 0.0 if _buques.is_empty() else navegan)
	_manto.global_position = ojo
	_nubes.set_shader_parameter("base", BASE - altura)
	_nubes.set_shader_parameter("techo", TECHO - altura)
	_nubes.set_shader_parameter("avance", _avance)
	_iluminar(ojo.y + altura)
	for i in _aviones.size():
		var s := i * 31.7
		var m := sacudida
		var va := Vector3(_ruido.get_noise_2d(_tiempo, s), _ruido.get_noise_2d(_tiempo, s + 9.0) * 0.7, _ruido.get_noise_2d(_tiempo * 0.6, s + 18.0) * 1.4) * 1.7
		_aviones[i].position = lugares[i] + va * (0.5 + 0.5 * m)
		var rolido := (_ruido.get_noise_2d(_tiempo + 1.2, s) - _ruido.get_noise_2d(_tiempo - 0.2, s)) * -0.42
		var tiembla := Vector3(_ruido.get_noise_2d(_tiempo * 7.0, s + 40.0), 0, _ruido.get_noise_2d(_tiempo * 6.0, s + 60.0)) * 0.012 * m
		_aviones[i].rotation = inclina + Vector3(_ruido.get_noise_2d(_tiempo, s + 9.0) * 0.03, 0, rolido) + tiembla
		if mio >= 0:
			_formar(i, va * (0.5 + 0.5 * m), rolido, tiembla, delta)


func hacia_el_sol() -> Vector3:
	return _sol.global_basis.z


func color_del_sol() -> Color:
	return _sol.light_color


## Algo explota ahí, en el mundo que corre: el resplandor lo pone LuzDeVuelo.
func brillar(p: Vector3, fuerza := 1.0, dura := 0.5) -> void:
	brillos.append({"p": p, "fuerza": fuerza, "dura": dura, "queda": dura})
	if brillos.size() > 12:
		brillos.pop_front()


func adelante() -> Vector3:
	return Basis(Vector3.UP, rumbo) * Vector3.FORWARD


## Dónde está el avión del jugador en el mundo que corre.
func lugar() -> Vector3:
	return _avance


func llevar(p: Vector3) -> void:
	_avance = p
	altura = p.y


## Empieza o termina de manejar el jugador.
func pilotear(cual: int) -> void:
	mio = cual
	if cual >= 0:
		_soltar_mandos(_aviones[cual])
	_traen.clear()
	for i in lugares.size():
		_traen.append(Vector3(rumbo, altura, 0.0))


## Los alerones, el timón y los elevadores del avión que maneja el jugador se mueven con su mando, y no con la animación del modelo.
func _soltar_mandos(avion_: Node3D) -> void:
	_huesos = null
	for a: AnimationPlayer in avion_.find_children("*", "AnimationPlayer", true, false):
		# Queda con el tren guardado
		a.seek(0.0, true)
		a.pause()
	for e: Skeleton3D in avion_.find_children("*", "Skeleton3D", true, false):
		for h in e.get_bone_count():
			if not e.get_bone_name(h).begins_with("Tren"):
				e.reset_bone_pose(h)
		_huesos = e


## palanca: x a la derecha, y para arriba. De -1 a 1.
func mover_mandos(palanca: Vector2) -> void:
	if _huesos == null:
		return
	for datos: Array in [["Aleron_L", palanca.x * 0.30], ["Aleron_R", -palanca.x * 0.30], ["Elevador_L", -palanca.y * 0.26], ["Elevador_R", -palanca.y * 0.26]]:
		var h := _huesos.find_bone(datos[0])
		if h >= 0:
			# El eje de la bisagra es el costado del avión
			var quieto := _huesos.get_bone_rest(h)
			var eje := _huesos.get_bone_global_rest(h).basis.inverse() * Vector3.BACK
			_huesos.set_bone_pose_rotation(h, (quieto.basis * Basis(eje.normalized(), datos[1])).get_rotation_quaternion())


## El del jugador hace lo que le piden; los otros lo acompañan, cada uno con su demora.
func _formar(i: int, va: Vector3, rolido: float, tiembla: Vector3, delta: float) -> void:
	if i == mio:
		_aviones[i].position = va * 0.12
		_aviones[i].basis = Basis(Vector3.UP, rumbo) * Basis.from_euler(giro + tiembla)
		return
	var trae := _traen[i]
	var antes := trae.x
	trae.x = lerp_angle(trae.x, rumbo, 1.0 - exp(-1.5 * delta))
	# Ninguno se lleva la tierra por delante
	var suyo := _avance + Basis(Vector3.UP, trae.x) * lugares[i]
	var piso := maxf(tierra(suyo), tierra(suyo + adelante() * rapidez * 0.7)) + 9.0
	trae.y = maxf(lerpf(clampf(trae.y, altura - 30.0, altura + 30.0), maxf(altura, piso), 1.0 - exp(-2.4 * delta)), tierra(suyo) + 6.0)
	var dobla := angle_difference(antes, trae.x) / maxf(delta, 0.001)
	trae.z = lerpf(trae.z, clampf(dobla * 3.2, -1.1, 1.1), 1.0 - exp(-3.0 * delta))
	_traen[i] = trae
	_aviones[i].position = Basis(Vector3.UP, trae.x) * (lugares[i] + va) + Vector3(0, trae.y - altura, 0)
	_aviones[i].basis = Basis(Vector3.UP, trae.x) * Basis.from_euler(Vector3(clampf((altura - trae.y) * 0.012, -0.25, 0.25), 0, trae.z + rolido) + tiembla)


## Arriba hay sol; adentro de la nube, un gris parejo; abajo, la luz apagada de un día cubierto.
## Falso si no hizo falta pintar: entonces el que lo amplía tampoco toca nada, o sus mezclas se sumarían en cada cuadro.
func _iluminar(ojo: float) -> bool:
	var arriba := smoothstep(BASE - 60.0, TECHO, ojo)
	var tarde := _atardece
	# Tocar el cielo obliga a la placa a calcular de nuevo todos los reflejos: solo cuando de verdad cambió
	var bajo := clampf(ojo / BASE, 0.0, 1.0)
	var hay := Vector3(arriba, tarde, bajo)
	if hay.distance_to(_iluminado) < 0.002:
		return false
	_iluminado = hay
	var alto := Color(0.10, 0.26, 0.55).lerp(Color(0.10, 0.20, 0.46), tarde)
	var borde := Color(0.58, 0.74, 0.90).lerp(Color(0.88, 0.56, 0.42), tarde)
	var gris := Color(0.27, 0.47, 0.74)
	_cielo.sky_top_color = (gris * 0.80).lerp(alto, arriba)
	_cielo.sky_horizon_color = Color(0.60, 0.69, 0.76).lerp(borde, arriba)
	_cielo.ground_horizon_color = _cielo.sky_horizon_color
	_cielo.ground_bottom_color = Color(0.20, 0.25, 0.28).lerp(Color(0.26, 0.37, 0.50).lerp(Color(0.26, 0.27, 0.40), tarde), arriba)
	_sol.light_energy = lerpf(3.25, 1.95 - 0.35 * tarde, arriba)
	# Mirando hacia el sol, el aire se enciende
	aire.fog_sun_scatter = lerpf(0.30, 0.0, arriba)
	aire.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	aire.ambient_light_energy = lerpf(0.82, 0.85, arriba)
	aire.fog_light_color = _cielo.sky_horizon_color
	aire.fog_density = lerpf(lerpf(0.000060, 0.00004, bajo), 0.00001, arriba)
	aire.fog_sky_affect = lerpf(0.35, 0.0, arriba)
	_nubes.set_shader_parameter("lejos", _cielo.sky_horizon_color.lerp(Color(0.80, 0.85, 0.90).lerp(Color(0.42, 0.44, 0.60), tarde), lerpf(0.22, 0.62, tarde) * arriba))
	_nubes.set_shader_parameter("cubre", lerpf(0.500, 0.62, arriba))
	_nubes.set_shader_parameter("fuerza", lerpf(1.06, 1.0, arriba))
	return true
