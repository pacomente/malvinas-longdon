class_name PuestoDeRadio
extends Node3D
## El campamento donde está la radio, al costado de la huella: el toldo con el receptor, la antena, la mesa con el croquis, los catres, la cocina y el parapeto de bolsas.
## Las medidas son metros del mundo (x, z). Lo arma la escena cuando el suelo ya se puede tocar.

const MODELOS: PackedScene = preload("res://assets/modelos/puesto.glb")
const COMUNES := "res://assets/modelos/comunes/"

const RECEPTOR := Vector2(-5.25, -149.55)
const MESA := Vector2(-8.55, -153.3)
const ANTENA := Vector2(-10.3, -141.2)
const PARAPETO := Vector2(-3.3, -143.4)
const DORMITORIO := Vector2(-11.0, -147.4)
## Carpas y bultos: metros de la huella, cuánto al costado y giro. Del lado del pueblo queda la mitad de siempre.
const CARPAS := [
	["CarpaGrande", 141.0, 9.2, -0.5], ["CarpaGrande", 148.5, 11.5, -0.2], ["CarpaGrande", 139.0, 15.8, 0.2], ["CarpaGrande", 168.0, 11.0, 0.15], ["CarpaChica", 134.0, 7.4, 0.9], ["CarpaChica", 160.0, 8.0, 0.7],
	["CarpaGrande", 152.0, -17.0, -1.45], ["CarpaGrande", 160.5, -12.4, -0.5], ["CarpaGrande", 139.0, -19.5, -1.2], ["CarpaChica", 158.6, -6.6, 0.3], ["CarpaChica", 163.0, -5.2, 0.15], ["CarpaChica", 135.2, -9.0, 0.5], ["CarpaChica", 133.6, -14.6, 0.2],
	["Tambor", 140.4, 5.2, 0.0], ["Tambor", 140.9, 5.9, 2.0], ["Tambor", 141.4, 5.2, 4.0], ["Tambor", 139.9, 5.9, 1.0], ["Tambor", 157.4, -5.6, 1.0], ["Tambor", 157.9, -6.1, 2.4],
	["Bidon", 139.7, 5.1, 0.4], ["Bidon", 139.4, 5.4, 0.9], ["Bidon", 155.9, -3.6, 1.2], ["Bidon", 155.5, -3.3, 1.5], ["Bidon", 149.0, -10.2, 0.4],
	["CajonMilitar", 142.0, 5.0, 0.2], ["CajonMilitar", 138.2, 6.9, 1.3], ["CajonMilitar", 154.9, -4.9, 0.35], ["CajonMilitar", 152.6, -12.9, 1.45], ["CajonMilitar", 145.6, -5.0, 0.9],
	["Estufa", 154.2, -4.0, 0.0], ["Estufa", 142.4, 6.4, 0.0],
]
## Los catres del toldo grande: corrido a lo largo, a lo ancho, giro y cuál.
const CATRES := [[-1.05, 0.0, 0.03, "Catre"], [0.0, 0.10, -0.04, "CatreVacio"], [1.05, -0.05, 0.05, "Catre"]]

var receptor: Node3D
var antena: Node3D
var farol: Node3D
var foto: MeshInstance3D
var mesa: Node3D
var cocina: Node3D
## Cuánto prende la escala del receptor, de 0 a 1.
var escala := 0.0:
	set(cuanto):
		escala = cuanto
		if _dial:
			_dial.emission_energy_multiplier = 0.10 + 0.55 * cuanto
			_brillo.light_energy = 0.55 * cuanto

var _dial: StandardMaterial3D
var _brillo := OmniLight3D.new()
var _faroles: Array[OmniLight3D] = []
var _materiales := {}
var _piezas: Node3D
var _suelo_en: Callable
var _vientos := Node3D.new()
var _tiempo := 0.0


func _exit_tree() -> void:
	if _piezas:
		_piezas.free()
		_piezas = null


func _process(delta: float) -> void:
	_tiempo += delta
	for i in _faroles.size():
		_faroles[i].light_energy = 1.15 * (0.90 + 0.07 * sin(_tiempo * 6.1 + i * 2.0) * sin(_tiempo * 3.7 + i) + 0.04 * sin(_tiempo * 15.0 + i))


## Tarda unos cuadros: todo junto traba el dibujo.
func armar(suelo_en: Callable) -> void:
	_suelo_en = suelo_en
	_piezas = MODELOS.instantiate()
	var carpas := Campamento.new()
	add_child(carpas)
	carpas.armar(CARPAS)
	await get_tree().process_frame
	_poner_receptor()
	_poner_bolsas()
	await get_tree().process_frame
	_poner_antena()
	_poner_mesa()
	await get_tree().process_frame
	_poner_dormitorio()
	_poner_cocina()
	await get_tree().process_frame
	_tender_ropa()
	_chocar()


func piso(donde: Vector2, alto := 0.0) -> Vector3:
	return Vector3(donde.x, _suelo_en.call(donde.x, donde.y) + alto, donde.y)


# --- Las piezas y de qué están hechas

func pieza(cual: String) -> MeshInstance3D:
	var m := (_piezas.find_child(cual, true, false) as MeshInstance3D).duplicate() as MeshInstance3D
	for i in m.mesh.get_surface_count():
		m.set_surface_override_material(i, _material(m.mesh.surface_get_material(i)))
	return m


func _material(de: Material) -> Material:
	var nombre := de.resource_name
	if nombre in _materiales:
		return _materiales[nombre]
	var m := de.duplicate() as StandardMaterial3D
	match nombre:
		"tabla": _vestir(m, "weathered_planks_diff_5d7c9e70", "weathered_planks_nor_119541f6", Color(0.78, 0.72, 0.62))
		"lona": _vestir(m, "lona_color_ce0f8a64", "lona_normal_7d5968b0", Color(0.92, 0.92, 0.80))
		"frazada": _vestir(m, "frazada_color_f2649e4e", "frazada_normal_e88e78f3", Color(0.95, 0.86, 0.72))
		"arpillera": _vestir(m, "hessian_230_diff_6d2cee5f", "hessian_230_nor_468a884f", Color(0.62, 0.62, 0.52))
		"chapa_verde":
			m.roughness_texture = load(COMUNES + "worn_corrugated_iron_rough_1567492c.jpg")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 2.2
			m.roughness = 0.8
			# La pintura gastada y la tierra que se le pegó
			m.albedo_color = Color(0.20, 0.23, 0.13)
			m.albedo_texture = _gastado()
		"marfil": m.albedo_color = Color(0.40, 0.37, 0.28)
		"mapa":
			m.albedo_color = Color(0.72, 0.72, 0.72)
			m.albedo_texture = load("res://assets/texturas/croquis_malvinas.jpg")
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"dial":
			m.albedo_color = Color(0.72, 0.70, 0.64)
			m.albedo_texture = load("res://assets/texturas/escala_receptor.jpg")
			m.emission_enabled = true
			m.emission = Color(1.0, 0.72, 0.36)
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_texture = m.albedo_texture
			_dial = m
		"vidrio":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.86, 0.88, 0.84, 0.13)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.08
			m.metallic_specular = 0.8
		"mecha":
			m.emission_enabled = true
			m.emission = Color(1.0, 0.56, 0.20)
			m.emission_energy_multiplier = 6.0
	_materiales[nombre] = m
	return m


func _gastado() -> NoiseTexture2D:
	var ruido := FastNoiseLite.new()
	ruido.seed = 5
	ruido.frequency = 0.035
	ruido.fractal_octaves = 5
	var tonos := Gradient.new()
	tonos.offsets = PackedFloat32Array([0.0, 0.36, 0.62, 0.74, 1.0])
	tonos.colors = PackedColorArray([Color(0.66, 0.60, 0.50), Color(0.86, 0.84, 0.78), Color.WHITE, Color(0.96, 0.98, 0.95), Color(1.0, 0.96, 0.88)])
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = ruido
	t.color_ramp = tonos
	return t


func _vestir(m: StandardMaterial3D, color: String, relieve: String, tinte: Color) -> void:
	m.albedo_color = tinte
	m.albedo_texture = load(COMUNES + color + ".jpg")
	m.normal_enabled = true
	m.normal_texture = load(COMUNES + relieve + ".jpg")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED


func _tabla() -> Material:
	return _material((_piezas.find_child("Mesa", true, false) as MeshInstance3D).mesh.surface_get_material(0))


func _dejar(cual: String, donde: Vector3, giro := Vector3.ZERO, en: Node3D = self) -> MeshInstance3D:
	var m := pieza(cual)
	en.add_child(m)
	m.position = donde
	m.rotation = giro
	return m


## Un farol prendido, con su luz.
func _prender_farol(donde: Vector3, alcance := 5.5, giro := 0.4) -> Node3D:
	var f := Node3D.new()
	add_child(f)
	f.position = donde
	f.rotation.y = giro
	for p: String in ["Farol", "FarolVidrio", "FarolLlama"]:
		_dejar(p, Vector3.ZERO, Vector3.ZERO, f).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.60, 0.27)
	l.omni_range = alcance
	l.omni_attenuation = 1.2
	l.light_size = 0.05
	l.light_specular = 0.25
	l.light_volumetric_fog_energy = 0.4
	l.position.y = 0.16
	f.add_child(l)
	_faroles.append(l)
	return f


func _palo(desde: Vector3, hasta: Vector3, grueso: float, de: Material, en: Node3D = self) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = grueso
	c.bottom_radius = grueso
	c.height = desde.distance_to(hasta)
	c.radial_segments = 8
	c.rings = 1
	c.material = de
	var m := MeshInstance3D.new()
	m.mesh = c
	en.add_child(m)
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, (hasta - desde).normalized())), (desde + hasta) * 0.5)
	return m


func _soga() -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.20, 0.17, 0.11)
	s.roughness = 0.95
	return s


## Un poncho grande de techo, con sus palos y sus vientos.
func _toldo(donde: Vector2, medida: Vector2, alto: float, giro: Vector3) -> void:
	var tela := ShaderMaterial.new()
	tela.shader = preload("res://shaders/toldo.gdshader")
	tela.set_shader_parameter("tela", load(COMUNES + "poncho_a1709794.jpg"))
	tela.set_shader_parameter("trama", load(COMUNES + "lona_normal_7d5968b0.jpg"))
	tela.set_shader_parameter("cuelga", 0.22)
	tela.set_shader_parameter("trasluz", 5.0)
	var plano := PlaneMesh.new()
	plano.size = medida
	plano.subdivide_width = 44
	plano.subdivide_depth = 38
	plano.material = tela
	var t := MeshInstance3D.new()
	t.mesh = plano
	add_child(t)
	t.position = piso(donde, alto)
	t.rotation = giro
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var punta := t.transform * Vector3(medida.x * x, 0.0, medida.y * z)
			var lejos := t.transform * Vector3(medida.x * x * 1.35, 0.0, medida.y * z * 1.65)
			_palo(piso(Vector2(punta.x, punta.z), -0.05), punta + Vector3.UP * 0.07, 0.020, _tabla())
			_palo(punta, piso(Vector2(lejos.x, lejos.z)), 0.0035, _soga())


# --- El receptor, debajo del toldo

func _poner_receptor() -> void:
	_toldo(RECEPTOR + Vector2(0.25, 0.10), Vector2(4.7, 2.4), 1.98, Vector3(-0.16, 0.06, 0.04))
	var cajon := Campamento.pieza("CajonMilitar")
	add_child(cajon)
	cajon.position = piso(RECEPTOR, -0.02)
	cajon.rotation.y = 0.06
	var alto := cajon.position.y + 0.462
	receptor = Node3D.new()
	add_child(receptor)
	receptor.position = Vector3(RECEPTOR.x - 0.36, alto, RECEPTOR.y)
	receptor.rotation.y = PI + 0.10
	for p: String in ["Receptor", "Dial", "VidrioDial", "Aguja", "Sintonia"]:
		var m := pieza(p)
		m.name = p
		receptor.add_child(m)
	_brillo.light_color = Color(1.0, 0.68, 0.34)
	_brillo.omni_range = 1.5
	_brillo.light_specular = 0.1
	receptor.add_child(_brillo)
	_brillo.position = Vector3(0.05, 0.24, 0.34)
	escala = 0.35
	farol = _prender_farol(Vector3(RECEPTOR.x + 0.48, alto, RECEPTOR.y - 0.05))
	_dejar("Jarro", Vector3(RECEPTOR.x + 0.24, alto, RECEPTOR.y - 0.16), Vector3(0, 1.9, 0))
	# Las baterías al pie, y el cable que se va para la antena
	for x: float in [0.0, 0.34]:
		var b := Campamento.pieza("CajonMilitar")
		add_child(b)
		b.scale = Vector3(0.24, 0.50, 0.42)
		b.position = piso(RECEPTOR + Vector2(0.86 + x, 0.16))
		b.rotation.y = x * 0.5
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.03, 0.03, 0.03)
	negro.roughness = 0.6
	var desde := receptor.transform * Vector3(0.18, 0.33, -0.08)
	_cable([desde, piso(RECEPTOR + Vector2(-0.7, 0.55), 0.02), piso(Vector2(-6.9, -147.4), 0.015), piso(Vector2(-7.5, -145.3), 0.015), piso(Vector2(-9.1, -143.4), 0.015), piso(ANTENA + Vector2(0.25, -0.12), 0.05)] as Array[Vector3], negro)


## Un cable flojo por esos puntos, apoyado en el piso.
func _cable(puntos: Array[Vector3], de: Material) -> void:
	var curva := Curve3D.new()
	for i in puntos.size():
		var t := (puntos[mini(i + 1, puntos.size() - 1)] - puntos[maxi(i - 1, 0)]) * 0.22
		curva.add_point(puntos[i], -t, t)
	var largo := curva.get_baked_length()
	var antes := curva.sample_baked(0.0)
	var cuantos := int(largo / 0.16)
	var arma := SurfaceTool.new()
	arma.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, cuantos + 1):
		var p := curva.sample_baked(largo * i / cuantos)
		if i > 3:
			p.y = maxf(p.y, _suelo_en.call(p.x, p.z) + 0.012)
		p += Vector3(sin(i * 0.9), 0.0, cos(i * 0.7)) * 0.035 * float(i < cuantos)
		var eje := (p - antes).normalized()
		var lado := eje.cross(Vector3.UP).normalized() * 0.007
		for k in 4:
			var a := lado.rotated(eje, k * PI / 2)
			var b := lado.rotated(eje, (k + 1) * PI / 2)
			for v: Array in [[antes + a, a], [antes + b, b], [p + b, b], [antes + a, a], [p + b, b], [p + a, a]]:
				arma.set_normal(v[1].normalized())
				arma.add_vertex(v[0])
		antes = p
	var m := MeshInstance3D.new()
	m.mesh = arma.commit()
	m.material_override = de
	add_child(m)


## Las paredes de bolsas del puesto y el parapeto redondo donde hay que tirarse.
func _poner_bolsas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 1982
	var donde: Array[Transform3D] = []
	var tramo := func(a: Vector2, b: Vector2, filas: int) -> void:
		var largo := a.distance_to(b)
		var g := atan2(-(b - a).y, (b - a).x)
		for f in filas:
			var n := int(largo / 0.46) - f % 2
			for k in n:
				var p := a.lerp(b, (k + 0.5 + 0.5 * (f % 2)) * 0.46 / largo)
				donde.append(Transform3D(Basis.from_euler(Vector3(azar.randf_range(-0.06, 0.06), g + azar.randf_range(-0.10, 0.10), azar.randf_range(-0.05, 0.05))), piso(p + Vector2(azar.randf_range(-0.02, 0.02), azar.randf_range(-0.02, 0.02)), 0.08 + f * 0.160)))
	tramo.call(Vector2(-7.15, -150.9), Vector2(-7.0, -148.4), 4)
	tramo.call(Vector2(-6.9, -148.1), Vector2(-3.9, -147.95), 2)
	tramo.call(Vector2(-3.55, -149.9), Vector2(-3.45, -148.2), 3)
	for f in 5:
		for k in 13:
			# La entrada queda del lado del puesto
			var g := -0.38 + (k + 0.5 * (f % 2)) * 0.40
			if g > 3.55:
				continue
			var d := Vector2(cos(g), sin(g))
			donde.append(Transform3D(Basis.from_euler(Vector3(azar.randf_range(-0.06, 0.06), PI / 2 - g + azar.randf_range(-0.10, 0.10), azar.randf_range(-0.05, 0.05))), piso(PARAPETO + d * (1.18 - f * 0.02), 0.08 + f * 0.158)))
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	var una := pieza("Bolsa")
	m.mesh = una.mesh
	m.instance_count = donde.size()
	for i in donde.size():
		m.set_instance_transform(i, donde[i].scaled_local(Vector3.ONE * azar.randf_range(0.96, 1.06)))
		m.set_instance_color(i, Color.WHITE * azar.randf_range(0.72, 1.05))
	var mat := una.get_surface_override_material(0).duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	una.free()
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = m
	nodo.material_override = mat
	add_child(nodo)
	# Lo que quedó adentro del parapeto: un cajón para apoyarse y dos latas
	for p: Array in [["Lata", Vector2(0.52, 0.30), 0.0], ["Lata", Vector2(0.62, 0.12), 1.4]]:
		_dejar(p[0], piso(PARAPETO + p[1], 0.04 if p[2] else 0.0), Vector3(p[2], 0.6, 0))


# --- La antena

func _poner_antena() -> void:
	antena = Node3D.new()
	add_child(antena)
	antena.position = piso(ANTENA, -0.02)
	_dejar("Antena", Vector3.ZERO, Vector3.ZERO, antena)
	add_child(_vientos)
	var arriba := piso(ANTENA, 3.30)
	for k in 3:
		var g := 0.5 + TAU * k / 3.0
		var estaca := piso(ANTENA + Vector2(cos(g), sin(g)) * 2.5)
		_palo(arriba, estaca, 0.004, _soga(), _vientos)
		_palo(estaca + Vector3.DOWN * 0.1, estaca + Vector3.UP * 0.18, 0.016, _tabla())
	tumbar_antena()


## Como la dejó el viento: acostada, apenas apoyada en una piedra.
func tumbar_antena() -> void:
	antena.rotation = Vector3(0.0, 0.0, -1.47)
	_vientos.hide()


func parar_antena(segundos: float) -> void:
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(antena, "rotation", Vector3(0.012, 0.0, -0.018), segundos)
	await t.finished
	_vientos.show()


# --- La mesa, los catres y la cocina

func _poner_mesa() -> void:
	mesa = Node3D.new()
	add_child(mesa)
	mesa.position = piso(MESA)
	mesa.rotation.y = 0.62
	_dejar("Mesa", Vector3.ZERO, Vector3.ZERO, mesa)
	_dejar("Mapa", Vector3(-0.05, 0.0, 0.0), Vector3(0, 0.03, 0), mesa)
	_dejar("Jarro", Vector3(-0.56, 0.752, 0.20), Vector3(0, 0.6, 0), mesa)
	_dejar("Lata", Vector3(0.50, 0.752, 0.26), Vector3.ZERO, mesa)
	var t := mesa.transform * Vector3(0.52, 0.752, -0.20)
	_prender_farol(t, 3.4, 1.2)
	for c: Array in [[Vector2(1.15, 0.5), 0.4], [Vector2(-0.9, -0.95), 1.9]]:
		var silla := Campamento.pieza("CajonMilitar")
		add_child(silla)
		silla.scale = Vector3(0.62, 0.95, 0.9)
		silla.position = piso(MESA + c[0], -0.02)
		silla.rotation.y = c[1]


func _poner_dormitorio() -> void:
	var giro := 0.12
	_toldo(DORMITORIO, Vector2(4.3, 3.0), 1.92, Vector3(-0.13, giro, -0.06))
	var base := Transform3D(Basis(Vector3.UP, giro), Vector3.ZERO)
	for c: Array in CATRES:
		var p := base * Vector3(c[0], 0, c[1])
		_dejar(c[3], piso(DORMITORIO + Vector2(p.x, p.z), 0.0), Vector3(0.0, giro + c[2], 0.0))
	for m: Array in [[Vector2(-1.65, -1.35), 2.4, -0.25], [Vector2(1.75, -1.20), 0.5, -0.30]]:
		var mochila := PaisajeHuella.mochila()
		add_child(mochila)
		mochila.position = piso(DORMITORIO + m[0], 0.21)
		mochila.rotation = Vector3(m[2], m[1], 0.10)
	var par := (load("res://assets/modelos/borcegos.glb") as PackedScene).instantiate() as Node3D
	add_child(par)
	par.position = piso(DORMITORIO + Vector2(0.55, -1.25))
	par.rotation.y = 2.9
	_prender_farol(piso(DORMITORIO + Vector2(-0.52, -0.85)), 4.6, 0.1)


func _poner_cocina() -> void:
	cocina = Node3D.new()
	add_child(cocina)
	var estufa := Repliegue.en_la_huella(154.2, -4.0)
	cocina.position = piso(Vector2(estufa.x, estufa.z), 0.835)
	_dejar("Pava", Vector3(0.0, 0.0, 0.02), Vector3(0, 2.1, 0), cocina)
	var fuego := OmniLight3D.new()
	fuego.light_color = Color(1.0, 0.45, 0.16)
	fuego.omni_range = 3.2
	fuego.position = Vector3(0.1, -0.45, -0.45)
	cocina.add_child(fuego)
	_faroles.append(fuego)
	var cajon := Repliegue.en_la_huella(154.9, -4.9)
	var alto := piso(Vector2(cajon.x, cajon.z), 0.462)
	for p: Array in [["Jarro", Vector3(-0.35, 0, 0.05)], ["Jarro", Vector3(-0.18, 0, -0.09)], ["Plato", Vector3(0.12, 0, 0.02)], ["Plato", Vector3(0.13, 0.012, 0.03)], ["Lata", Vector3(0.42, 0, -0.06)]]:
		_dejar(p[0], alto + p[1], Vector3(0, p[1].x * 9.0, 0))


## Dos frazadas puestas a secar entre dos palos: el viento las mueve todo el tiempo.
func _tender_ropa() -> void:
	var a := piso(Vector2(-13.3, -155.6), 1.72)
	var b := piso(Vector2(-10.1, -157.4), 1.78)
	_palo(a + Vector3.DOWN * 1.8, a + Vector3.UP * 0.05, 0.022, _tabla())
	_palo(b + Vector3.DOWN * 1.8, b + Vector3.UP * 0.05, 0.022, _tabla())
	_palo(a, b, 0.004, _soga())
	for c: Array in [[0.28, 1.25, "frazada_color_f2649e4e"], [0.70, 1.05, "lana_mostaza_color_e7d83037"]]:
		var tela := ShaderMaterial.new()
		tela.shader = preload("res://shaders/frazada_tendida.gdshader")
		tela.set_shader_parameter("tela", load(COMUNES + c[2] + ".jpg"))
		var plano := PlaneMesh.new()
		plano.orientation = PlaneMesh.FACE_Z
		plano.size = Vector2(c[1], 1.15)
		plano.subdivide_width = 20
		plano.subdivide_depth = 24
		plano.material = tela
		var m := MeshInstance3D.new()
		m.mesh = plano
		add_child(m)
		m.position = a.lerp(b, c[0]) + Vector3.DOWN * 0.575
		m.rotation.y = atan2(-(b - a).z, (b - a).x)


# --- Por dónde no se puede pasar

func _en_la_huella(metros: float, costado: float) -> Vector2:
	var p := Repliegue.en_la_huella(metros, costado)
	return Vector2(p.x, p.z)


func _chocar() -> void:
	for c: Array in [[RECEPTOR + Vector2(0.2, 0.1), Vector2(1.9, 0.9), 0.06], [Vector2(-7.08, -149.6), Vector2(0.5, 2.7), 0.0], [Vector2(-5.4, -148.0), Vector2(3.2, 0.5), 0.0], [Vector2(-3.5, -149.0), Vector2(0.5, 1.9), 0.0], [MESA, Vector2(1.5, 0.9), 0.62], [DORMITORIO, Vector2(3.1, 2.0), 0.12], [Vector2(cocina.position.x, cocina.position.z), Vector2(0.6, 0.6), 0.0], [_en_la_huella(154.9, -4.9), Vector2(1.3, 0.6), 0.35]]:
		_caja(c[0], c[1], c[2])
	for k in 11:
		var g := -0.30 + k * 0.42
		if g < 3.50:
			_caja(PARAPETO + Vector2(cos(g), sin(g)) * 1.2, Vector2(0.55, 0.40), PI / 2 - g)


func _caja(donde: Vector2, medida: Vector2, giro: float) -> void:
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(medida.x, 1.7, medida.y)
	forma.shape = caja
	cuerpo.add_child(forma)
	add_child(cuerpo)
	cuerpo.position = piso(donde, -0.05)
	cuerpo.rotation.y = giro


# --- La foto

## La foto de la familia, apoyada en el pasto.
func soltar_foto(donde: Vector3) -> void:
	if not foto:
		var hoja := QuadMesh.new()
		hoja.size = Vector2(0.135, 0.098)
		var papel := StandardMaterial3D.new()
		papel.albedo_texture = load("res://assets/texturas/foto_familia.jpg")
		papel.roughness = 0.35
		papel.cull_mode = BaseMaterial3D.CULL_DISABLED
		papel.emission_enabled = true
		papel.emission_texture = papel.albedo_texture
		papel.emission_energy_multiplier = 0.12
		hoja.material = papel
		foto = MeshInstance3D.new()
		foto.mesh = hoja
		add_child(foto)
	foto.show()
	foto.position = donde
