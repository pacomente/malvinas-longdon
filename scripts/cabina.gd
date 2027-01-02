class_name Cabina
extends Node3D
## La cabina por dentro, para cuando el jugador vuela en primera persona: tablero con relojes que andan, mira, marcos, palanca y piernas.
## Va colgada del avión, con el origen en los ojos del piloto y mirando a -Z. La armó Claude: los modelos de los aviones traen el interior vacío.

const NEGRO := Color(0.022, 0.023, 0.022)
const VERDE := Color(0.115, 0.135, 0.105)
const MAMELUCO := Color(0.17, 0.19, 0.105)
const GUANTE := Color(0.20, 0.175, 0.125)
const BLANCO := Color(0.85, 0.84, 0.78)

var instrumentos := Instrumentos.new()
var con_marcos := true

var _palanca := Node3D.new()
var _acelerador := Node3D.new()
var _vidrio := ShaderMaterial.new()
var _antes := Vector3.ZERO
var _carga := 1.0
var _dano_antes := 0.0
var _espejos: Array[ShaderMaterial] = []
var _aviso := OmniLight3D.new()
var _chispas: GPUParticles3D
var _corrido := 0.0


func _ready() -> void:
	if con_marcos:
		instrumentos.matricula = "3-A-202"
	add_child(instrumentos)
	_tablero()
	_mira()
	_marcos()
	_costados()
	if con_marcos:
		_trompa()
	_piloto()
	_acrilico()
	# La claridad que rebota adentro: sin esto, lo que no toca el sol queda negro
	var claridad := OmniLight3D.new()
	claridad.light_color = Color(0.80, 0.90, 1.0)
	claridad.light_energy = 0.22
	claridad.omni_range = 1.6
	claridad.light_specular = 0.2
	add_child(claridad)
	claridad.position = Vector3(0, 0.12, 0.05)
	_aviso.light_color = Color(1.0, 0.10, 0.04)
	_aviso.light_energy = 0.0
	_aviso.omni_range = 1.3
	add_child(_aviso)
	_aviso.position = Vector3(0.12, -0.20, -0.45)
	_chispas = _saltan_chispas()
	add_child(_chispas)
	_chispas.position = Vector3(0.10, -0.30, -0.62)
	for m: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
		m.layers |= 2


## Lo que está haciendo el avión, a las agujas y a la palanca.
func seguir(vuelo: Vuelo, mando: Vector2, sobre_el_piso: float, crucero: Vector2, delta: float) -> void:
	var g := vuelo.giro
	var i := instrumentos
	i.velocidad = vuelo.rapidez * 1.944
	i.altura = vuelo.altura * 3.281
	i.sobre_el_piso = sobre_el_piso * 3.281
	i.rumbo = fposmod(-vuelo.rumbo + deg_to_rad(105.0), TAU)
	i.cabeceo = g.x
	i.rolido = g.z
	i.trepa = lerpf(i.trepa, sin(g.x) * vuelo.rapidez * 196.9, 1.0 - exp(-3.0 * delta))
	i.motor = lerpf(i.motor, remap(vuelo.rapidez, crucero.x, crucero.y, 0.88, 0.99), 1.0 - exp(-2.0 * delta))
	# Las fuerzas G: lo que tira la trompa para arriba más lo que aprieta el viraje
	var sube := (g.x - _antes.x) / maxf(delta, 0.001) * vuelo.rapidez / 9.8
	_antes = g
	_carga = lerpf(_carga, clampf(sube * 0.5 + 1.0 / maxf(cos(g.z), 0.35), -2.0, 8.0), 1.0 - exp(-4.0 * delta))
	i.carga = _carga
	_palanca.rotation = _palanca.rotation.lerp(Vector3(mando.y * 0.20, 0, -mando.x * 0.26), 1.0 - exp(-9.0 * delta))
	_acelerador.rotation.x = lerpf(_acelerador.rotation.x, remap(vuelo.rapidez, crucero.x, crucero.y, 0.25, -0.35), 1.0 - exp(-4.0 * delta))
	_vidrio.set_shader_parameter("hacia_el_sol", vuelo._sol.global_basis.z)
	_vidrio.set_shader_parameter("dano", i.dano)
	_corrido = fposmod(_corrido + vuelo.rapidez * delta, 100000.0)
	for e in _espejos:
		e.set_shader_parameter("avion", vuelo.avion(vuelo.mio).global_basis.orthonormalized())
		e.set_shader_parameter("corrido", _corrido)
		e.set_shader_parameter("dano", i.dano)
		e.set_shader_parameter("alto", maxf(sobre_el_piso, 4.0))
		e.set_shader_parameter("mar", 0.0 if vuelo.tierra(vuelo.lugar()) > 0.0 else 1.0)
	# La luz roja del aviso tiñe toda la cabina
	var late := 0.5 + 0.5 * sin(i.tiempo * 16.0)
	_aviso.light_energy = (0.55 * late) if i.misil else (0.10 * late if i.dano > 0.5 else 0.0)
	if i.dano > _dano_antes:
		_chispas.restart()
	_dano_antes = i.dano


## Cuando le dan, salta un manojo de chispas del tablero.
func _saltan_chispas() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 46
	p.lifetime = 0.7
	p.explosiveness = 0.9
	p.local_coords = true
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(-0.6, 0.8, 0.25)
	m.spread = 55.0
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 2.2
	m.gravity = Vector3(0, -4.0, 0)
	m.particle_flag_align_y = true
	m.color = Color(6.0, 3.4, 1.2)
	m.scale_min = 0.4
	p.process_material = m
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.vertex_color_use_as_albedo = true
	luz.disable_fog = true
	var palo := _caja(Vector3(0.0007, 0.0065, 0.0007))
	palo.material = luz
	p.draw_pass_1 = palo
	p.visibility_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	return p


static func _mate(c: Color, aspero := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = aspero
	m.metallic = metal
	return m


## Pintura con grano y raspones: nada en una cabina de quince años es de un solo color.
static func _pintura(c: Color, aspero := 0.62, medida := 2.2) -> StandardMaterial3D:
	var m := _mate(c, aspero)
	m.albedo_texture = _grano()
	m.normal_enabled = true
	if _poros == null:
		_poros = Vuelo._textura(0.09, 4, true)
	m.normal_texture = _poros
	m.normal_scale = 0.22
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * medida
	return m


static var _hoja: ImageTexture
static var _poros: Texture2D

static func _grano() -> ImageTexture:
	if _hoja:
		return _hoja
	var n := FastNoiseLite.new()
	n.seed = 51
	n.frequency = 0.02
	n.fractal_octaves = 5
	var foto := n.get_seamless_image(256, 256)
	foto.convert(Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var v := foto.get_pixel(x, y).r
			var c := lerpf(0.62, 1.12, v)
			if v > 0.80:
				c = 2.2
			foto.set_pixel(x, y, Color(c, c, c) * 0.8)
	foto.generate_mipmaps()
	_hoja = ImageTexture.create_from_image(foto)
	return _hoja


func _poner(malla: Mesh, m: Material, donde: Vector3, gira := Vector3.ZERO, padre: Node3D = self) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = malla
	p.material_override = m
	padre.add_child(p)
	p.position = donde
	p.rotation = gira
	return p


static func _caja(mide: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = mide
	return b


static func _tubo(r: float, alto: float, arriba := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if arriba < 0.0 else arriba
	c.height = alto
	c.radial_segments = 24
	return c


## Un perfil (ancho, grueso) que sigue una línea.
static func _barra(linea: PackedVector3Array, ancho: float, grueso: float, afuera := Vector3(0, -0.25, 0)) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var filas: Array[PackedVector3Array] = []
	for i in linea.size():
		var va := (linea[mini(i + 1, linea.size() - 1)] - linea[maxi(i - 1, 0)]).normalized()
		var n := linea[i] - afuera
		n = (n - va * n.dot(va)).normalized()
		var l := va.cross(n).normalized()
		var f := PackedVector3Array()
		# Cantos matados: ocho lados
		for e: Vector2 in [Vector2(-1, -0.6), Vector2(-0.75, -1), Vector2(0.75, -1), Vector2(1, -0.6), Vector2(1, 0.6), Vector2(0.75, 1), Vector2(-0.75, 1), Vector2(-1, 0.6)]:
			f.append(linea[i] + l * e.x * ancho * 0.5 + n * e.y * grueso * 0.5)
		filas.append(f)
	for i in filas.size() - 1:
		for k in 8:
			var a := filas[i][k]
			var b := filas[i][(k + 1) % 8]
			var c := filas[i + 1][k]
			var d := filas[i + 1][(k + 1) % 8]
			var n := (b - a).cross(c - a).normalized()
			if n.dot((a + b) * 0.5 - linea[i]) < 0.0:
				n = -n
			for v: Vector3 in [a, b, c, b, d, c]:
				s.set_normal(n)
				s.add_vertex(v)
	return s.commit()


# --- Adelante

func _tablero() -> void:
	var chapa := StandardMaterial3D.new()
	chapa.albedo_texture = instrumentos.get_texture()
	chapa.roughness = 0.42
	# Las luces del tablero: se lee aunque quede a la sombra
	chapa.emission_enabled = true
	chapa.emission_texture = instrumentos.get_texture()
	chapa.emission_energy_multiplier = 0.42
	var cara := QuadMesh.new()
	cara.size = Vector2(0.68, 0.408)
	_poner(cara, chapa, Vector3(0, -0.405, -0.70), Vector3(-0.16, 0, 0))
	var negro := _pintura(NEGRO, 0.85, 5.0)
	# Aros de los relojes, con volumen
	var aro := StandardMaterial3D.new()
	aro.albedo_color = Color(0.03, 0.03, 0.03)
	aro.roughness = 0.35
	var plano := Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, -0.405, -0.70))
	for d: Vector3 in [Vector3(20, 14, 4.4), Vector3(50.5, 14, 4.4), Vector3(20, 26.5, 3.9), Vector3(50.5, 26.5, 3.9), Vector3(35, 13.4, 6.3), Vector3(35, 27.6, 5.3), Vector3(7.4, 12.6, 3.0), Vector3(7.4, 21.6, 3.0), Vector3(62.4, 10.2, 3.5), Vector3(62.4, 19.2, 3.0), Vector3(62.4, 27.4, 3.0)]:
		var t := TorusMesh.new()
		var r := d.z / 70.0 * 0.68
		t.inner_radius = r * 0.985
		t.outer_radius = r + 0.0062
		t.rings = 40
		t.ring_segments = 10
		var p := _poner(t, aro, Vector3.ZERO)
		p.transform = plano * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((d.x / 70.0 - 0.5) * 0.68, (0.5 - d.y / 42.0) * 0.408, 0.002))
	# La visera de cuero que tapa el sol, curva
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil := func(u: float, k: int) -> Vector3:
		var x := u * 0.37
		var y := -0.172 - 0.075 * absf(u) ** 2.6
		return [Vector3(x, y - 0.030, -0.585), Vector3(x, y - 0.006, -0.575), Vector3(x, y + 0.004, -0.60), Vector3(x * 0.98, y + 0.002, -0.80), Vector3(x * 0.92, y - 0.03, -1.05)][k]
	for i in 32:
		for k in 4:
			var a: Vector3 = perfil.call(i / 16.0 - 1.0, k)
			var b: Vector3 = perfil.call((i + 1) / 16.0 - 1.0, k)
			var c: Vector3 = perfil.call(i / 16.0 - 1.0, k + 1)
			var d: Vector3 = perfil.call((i + 1) / 16.0 - 1.0, k + 1)
			for v: Vector3 in [a, c, b, b, c, d]:
				s.add_vertex(v)
	s.index()
	s.generate_normals()
	var cuero := negro.duplicate() as StandardMaterial3D
	cuero.cull_mode = BaseMaterial3D.CULL_DISABLED
	cuero.uv1_scale = Vector3.ONE * 9.0
	cuero.normal_scale = 0.5
	_poner(s.commit(), cuero, Vector3.ZERO)
	# Costura
	var hilo := _mate(Color(0.16, 0.15, 0.12))
	for i in 40:
		var u := (i + 0.5) / 20.0 - 1.0
		_poner(_caja(Vector3(0.011, 0.0012, 0.0018)), hilo, (perfil.call(u, 2) as Vector3) + Vector3(0, 0.001, -0.006), Vector3(0, 0, -signf(u) * 0.195 * absf(u) ** 1.6))


func _mira() -> void:
	var negro := _mate(Color(0.03, 0.03, 0.032), 0.45)
	_poner(_caja(Vector3(0.105, 0.055, 0.13)), negro, Vector3(0, -0.150, -0.70))
	_poner(_tubo(0.034, 0.018), negro, Vector3(0, -0.118, -0.70))
	_poner(_tubo(0.028, 0.004), _mate(Color(0.10, 0.05, 0.02), 0.05), Vector3(0, -0.108, -0.70))
	for x: float in [-0.050, 0.050]:
		_poner(_caja(Vector3(0.006, 0.115, 0.014)), negro, Vector3(x, -0.066, -0.715), Vector3(-0.60, 0, 0))
		_poner(_tubo(0.010, 0.022), _mate(Color(0.12, 0.12, 0.12), 0.4, 0.6), Vector3(x * 1.25, -0.145, -0.65), Vector3(0, 0, PI * 0.5))
	var vidrio := QuadMesh.new()
	vidrio.size = Vector2(0.094, 0.118)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/mira.gdshader")
	m.render_priority = 6
	# La inclinación va en la malla: el sombreador necesita los ejes del avión
	var s := SurfaceTool.new()
	s.append_from(vidrio, 0, Transform3D(Basis(Vector3.RIGHT, -0.60), Vector3.ZERO))
	var v := _poner(s.commit(), m, Vector3(0, -0.060, -0.715))
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Brújula de emergencia colgada del marco
	_poner(_caja(Vector3(0.05, 0.036, 0.04)), negro, Vector3(0.155, -0.125, -0.66), Vector3(0, -0.2, 0))


## Los marcos del parabrisas y de la cúpula. Son lo que dice "estás adentro".
func _marcos() -> void:
	var m := _pintura(Color(0.055, 0.062, 0.055), 0.6, 6.0)
	# El arco grande, donde termina el parabrisas
	var arco := PackedVector3Array()
	for i in 29:
		var a := lerpf(-1.92, 1.92, i / 28.0)
		arco.append(Vector3(sin(a) * 0.385, 0.29 * cos(a) - 0.085, -0.60 + 0.05 * cos(a)))
	if con_marcos:
		_poner(_barra(arco, 0.040, 0.022), m, Vector3.ZERO)
	# Los dos parantes del vidrio plano de adelante
	for s: float in [-1.0, 1.0]:
		var p := PackedVector3Array()
		for i in 9:
			var u := i / 8.0
			p.append(Vector3(s * lerpf(0.245, 0.150, u ** 1.2), lerpf(-0.235, 0.165, u), lerpf(-1.12, -0.575, u)))
		if con_marcos:
			_poner(_barra(p, 0.024, 0.020, Vector3(0, -0.1, -0.6)), m, Vector3.ZERO)
		# El borde donde apoya la cúpula
		if not con_marcos:
			continue
		_poner(_barra(PackedVector3Array([Vector3(s * 0.392, -0.205, -0.62), Vector3(s * 0.405, -0.20, 0.0), Vector3(s * 0.40, -0.19, 0.7)]), 0.036, 0.040), m, Vector3.ZERO)
		_poner(_barra(PackedVector3Array([Vector3(s * 0.392, -0.215, -0.62), Vector3(s * 0.33, -0.235, -0.95), Vector3(s * 0.24, -0.25, -1.16)]), 0.030, 0.030), m, Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		_poner(_caja(Vector3(0.085, 0.040, 0.010)), m, Vector3(s * 0.165, 0.092, -0.535), Vector3(0.25, -s * 0.35, -s * 0.35))
		var espejo := QuadMesh.new()
		espejo.size = Vector2(0.076, 0.032)
		var e := ShaderMaterial.new()
		e.shader = load("res://shaders/espejo.gdshader")
		e.set_shader_parameter("ruido", Vuelo._textura(0.02, 4, false))
		e.set_shader_parameter("lado", s)
		_espejos.append(e)
		_poner(espejo, e, Vector3(s * 0.1625, 0.0905, -0.5272), Vector3(0.25, -s * 0.35, -s * 0.35))
	if not con_marcos:
		return
	# Remaches en el arco
	var chapa := _mate(Color(0.16, 0.165, 0.15), 0.4, 0.5)
	for i in 27:
		var a := lerpf(-1.75, 1.75, i / 26.0)
		_poner(_tubo(0.0032, 0.003), chapa, Vector3(sin(a) * 0.371, 0.277 * cos(a) - 0.085, -0.585 + 0.05 * cos(a)), Vector3(0, 0, -a))


## El modelo del Super Étendard es macizo: desde adentro se saca entero y acá van la trompa y el piso.
func _trompa() -> void:
	var gris := _pintura(Color(0.235, 0.32, 0.41), 0.55, 1.5)
	var bola := SphereMesh.new()
	bola.is_hemisphere = true
	bola.radius = 0.5
	bola.height = 0.5
	var t := _poner(bola, gris, Vector3(0, -0.66, -0.98), Vector3(-PI * 0.5, 0, 0))
	t.scale = Vector3(0.95, 5.2, 0.86)
	var negro := _pintura(NEGRO, 0.9)
	_poner(_caja(Vector3(0.72, 0.8, 0.03)), negro, Vector3(0, -0.70, -0.95))
	_poner(_caja(Vector3(0.80, 0.03, 1.9)), negro, Vector3(0, -0.98, 0.0))
	for s: float in [-1.0, 1.0]:
		_poner(_caja(Vector3(0.09, 0.03, 1.7)), gris, Vector3(s * 0.365, -0.235, 0.02), Vector3(0, 0, -s * 0.2))


# --- Los costados

func _costados() -> void:
	var m := _pintura(VERDE, 0.7, 3.0)
	var negro := _pintura(NEGRO * 1.4, 0.7, 5.0)
	var azar := RandomNumberGenerator.new()
	azar.seed = 9
	var perilla := _mate(Color(0.02, 0.02, 0.02), 0.35)
	var metal := _mate(Color(0.55, 0.55, 0.52), 0.35, 0.8)
	for s: float in [-1.0, 1.0]:
		_poner(_caja(Vector3(0.022, 0.62, 1.7)), m, Vector3(s * 0.326, -0.545, 0.0), Vector3(0, 0, s * 0.02))
		_poner(_caja(Vector3(0.114, 0.20, 1.10)), m, Vector3(s * 0.258, -0.57, -0.10))
		_poner(_caja(Vector3(0.106, 0.008, 1.04)), negro, Vector3(s * 0.258, -0.467, -0.10))
		# Chapas con perillas y llaves
		for i in 6:
			var z := -0.53 + i * 0.155
			_poner(_caja(Vector3(0.098, 0.006, 0.140)), negro, Vector3(s * 0.258, -0.461, z))
			for k in 5:
				var donde := Vector3(s * 0.258 + azar.randf_range(-0.034, 0.034), -0.456, z + azar.randf_range(-0.05, 0.05))
				if k % 2:
					_poner(_tubo(0.010, 0.016), perilla, donde + Vector3.UP * 0.008)
					_poner(_caja(Vector3(0.0016, 0.001, 0.009)), _mate(BLANCO), donde + Vector3(0, 0.0166, -0.004))
				else:
					_poner(_tubo(0.0022, 0.020), metal, donde + Vector3.UP * 0.01, Vector3(azar.randf_range(-0.4, 0.4), 0, 0))
		# Caños y mangueras contra la pared
		for k in 3:
			var c := PackedVector3Array()
			for i in 13:
				c.append(Vector3(s * 0.306, -0.27 - k * 0.028 + 0.010 * sin(i * 0.9 + k), -0.62 + i * 0.1))
			_poner(_barra(c, 0.011, 0.011, Vector3(0, -0.3, 0)), _mate([Color(0.09, 0.09, 0.09), Color(0.24, 0.23, 0.20), Color(0.05, 0.05, 0.05)][k], 0.6), Vector3.ZERO)
	# La manija de eyección, con las rayas de advertencia
	_poner(_caja(Vector3(0.62, 0.02, 0.5)), _pintura(NEGRO, 0.9), Vector3(0, -0.90, -0.45))
	add_child(_acelerador)
	_acelerador.position = Vector3(-0.252, -0.50, -0.30)
	_poner(_caja(Vector3(0.018, 0.14, 0.024)), metal, Vector3(0, 0.07, 0), Vector3.ZERO, _acelerador)
	var mango := CapsuleMesh.new()
	mango.radius = 0.020
	mango.height = 0.105
	_poner(mango, perilla, Vector3(0.012, 0.145, 0), Vector3(0, 0, PI * 0.5), _acelerador)



# --- El que vuela

func _piloto() -> void:
	var tela := _pintura(MAMELUCO, 0.95, 7.0)
	tela.normal_scale = 0.8
	var guante := _pintura(GUANTE, 0.8, 9.0)
	guante.normal_scale = 0.6
	var negro := _mate(Color(0.02, 0.02, 0.022), 0.45)
	for s: float in [-1.0, 1.0]:
		var muslo := CapsuleMesh.new()
		muslo.radius = 0.082
		muslo.height = 0.50
		_poner(muslo, tela, Vector3(s * 0.130, -0.655, -0.24), Vector3(PI * 0.5 + 0.16, s * 0.10, 0))
		var pierna := CapsuleMesh.new()
		pierna.radius = 0.060
		pierna.height = 0.48
		_poner(pierna, tela, Vector3(s * 0.150, -0.78, -0.60), Vector3(0.75, 0, 0))
	# El anotador en el muslo, con el rumbo a mano
	var papel := _mate(Color(0.80, 0.77, 0.66), 0.95)
	_poner(_caja(Vector3(0.10, 0.006, 0.145)), negro, Vector3(0.135, -0.578, -0.27), Vector3(0.16, -0.1, 0.0))
	_poner(_caja(Vector3(0.088, 0.003, 0.130)), papel, Vector3(0.135, -0.573, -0.27), Vector3(0.16, -0.1, 0.0))
	var tinta := _mate(Color(0.10, 0.12, 0.25))
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	for i in 9:
		_poner(_caja(Vector3(azar.randf_range(0.03, 0.07), 0.0004, 0.0016)), tinta, Vector3(0.130, -0.5712 + (i - 4) * 0.0021, -0.27 + (i - 4) * 0.0125), Vector3(0.16, -0.1 + azar.randf_range(-0.03, 0.03), 0.0))
	# La palanca, con la mano derecha
	add_child(_palanca)
	_palanca.position = Vector3(0, -0.80, -0.36)
	_poner(_tubo(0.013, 0.30), negro, Vector3(0, 0.13, 0), Vector3(0.10, 0, 0), _palanca)
	_poner(_tubo(0.040, 0.05, 0.02), _mate(Color(0.03, 0.03, 0.03), 0.9), Vector3(0, 0.0, 0), Vector3.ZERO, _palanca)
	var puno := CapsuleMesh.new()
	puno.radius = 0.021
	puno.height = 0.135
	_poner(puno, negro, Vector3(0, 0.325, 0.015), Vector3(0.24, 0, 0), _palanca)
	_poner(_tubo(0.007, 0.012), _mate(Color(0.70, 0.05, 0.03), 0.4), Vector3(-0.012, 0.396, 0.026), Vector3(0.24, 0, 0), _palanca)
	_mano(_palanca, Transform3D(Basis.from_euler(Vector3(0.24, 0, 0)), Vector3(0, 0.325, 0.015)), 1.0, guante)
	_brazo(Vector3(0.050, -0.478, -0.315), Vector3(0.33, -0.50, 0.16), tela, guante)
	_mano(_acelerador, Transform3D(Basis.from_euler(Vector3(0, 0, PI * 0.5)), Vector3(0.012, 0.145, 0)), -1.0, guante)
	_brazo(Vector3(-0.232, -0.350, -0.235), Vector3(-0.29, -0.42, 0.20), tela, guante)


## Una mano cerrada sobre un mango vertical: cuatro dedos que lo rodean, el pulgar arriba y el dorso.
func _mano(de: Node3D, donde: Transform3D, lado: float, guante: Material) -> void:
	var m := Node3D.new()
	de.add_child(m)
	m.transform = donde
	for i in 4:
		var y := 0.034 - i * 0.0215
		var r := 0.0112 - i * 0.0007
		var dedo := PackedVector3Array()
		for k in 9:
			var a := lerpf(-0.6, 3.5, k / 8.0)
			dedo.append(Vector3(cos(a) * 0.031 * lado, y + 0.004 * sin(a * 1.5), -sin(a) * 0.033))
		_poner(_redonda(dedo, r), guante, Vector3.ZERO, Vector3.ZERO, m)
	_poner(_redonda(PackedVector3Array([Vector3(0.026 * lado, 0.022, 0.026), Vector3(0.004 * lado, 0.047, 0.034), Vector3(-0.020 * lado, 0.058, 0.020), Vector3(-0.030 * lado, 0.062, -0.002)]), 0.0125), guante, Vector3.ZERO, Vector3.ZERO, m)
	var palma := SphereMesh.new()
	palma.radius = 0.5
	palma.height = 1.0
	var p := _poner(palma, guante, Vector3(0.034 * lado, -0.002, 0.026), Vector3(0, -0.7 * lado, 0), m)
	p.scale = Vector3(0.042, 0.098, 0.080)


func _brazo(mano: Vector3, codo: Vector3, tela: Material, guante: Material) -> void:
	var va := codo - mano
	_poner(_redonda(PackedVector3Array([mano, mano + va * 0.10, mano + va * 0.2]), 0.036, 0.042), guante, Vector3.ZERO)
	_poner(_redonda(PackedVector3Array([mano + va * 0.17, mano + va * 0.4, mano + va * 0.7, codo]), 0.043, 0.066), tela, Vector3.ZERO)


## Un caño redondo que sigue una línea, con las puntas redondeadas.
static func _redonda(linea: PackedVector3Array, r: float, hasta := -1.0) -> ArrayMesh:
	const LADOS := 14
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centros: Array[Vector3] = []
	var radios: Array[float] = []
	var n := linea.size()
	var fin := r if hasta < 0.0 else hasta
	var va0 := (linea[1] - linea[0]).normalized()
	var va1 := (linea[n - 1] - linea[n - 2]).normalized()
	for k in 4:
		var a := (1.0 - k / 4.0) * PI * 0.5
		centros.append(linea[0] - va0 * r * sin(a))
		radios.append(maxf(r * cos(a), 0.0002))
	for i in n:
		centros.append(linea[i])
		radios.append(lerpf(r, fin, i / float(n - 1)))
	for k in range(1, 5):
		var a := k / 4.0 * PI * 0.5
		centros.append(linea[n - 1] + va1 * fin * sin(a))
		radios.append(maxf(fin * cos(a), 0.0002))
	var lado := va0.cross(Vector3(0.31, 0.87, 0.39)).normalized()
	for i in centros.size():
		var va := (centros[mini(i + 1, centros.size() - 1)] - centros[maxi(i - 1, 0)]).normalized()
		lado = (lado - va * lado.dot(va)).normalized()
		var otro := va.cross(lado)
		for k in LADOS:
			var d := lado * cos(TAU * k / LADOS) + otro * sin(TAU * k / LADOS)
			s.set_normal(d)
			s.add_vertex(centros[i] + d * radios[i])
	for i in centros.size() - 1:
		for k in LADOS:
			var a := i * LADOS + k
			var b := i * LADOS + (k + 1) % LADOS
			for v: int in [a, a + LADOS, b, b, a + LADOS, b + LADOS]:
				s.add_index(v)
	return s.commit()


func _acrilico() -> void:
	_vidrio.shader = load("res://shaders/acrilico.gdshader")
	_vidrio.set_shader_parameter("ruido", Vuelo._textura(0.02, 5, false))
	_vidrio.render_priority = 5
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(i: int, k: int) -> Vector3:
		var a := lerpf(-1.9, 1.9, i / 28.0)
		var z: float = [-1.16, -0.60, -0.2, 0.3, 0.7][k]
		var g: float = [0.42, 1.0, 1.08, 1.1, 1.0][k]
		return Vector3(sin(a) * 0.395 * lerpf(g, 1.0, 0.4), 0.30 * cos(a) * g - 0.085, z)
	for i in 28:
		for k in 4:
			for v: Vector3 in [punto.call(i, k), punto.call(i, k + 1), punto.call(i + 1, k), punto.call(i + 1, k), punto.call(i, k + 1), punto.call(i + 1, k + 1)]:
				s.add_vertex(v)
	s.index()
	s.generate_normals()
	_poner(s.commit(), _vidrio, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
