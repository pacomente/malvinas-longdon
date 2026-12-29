class_name LosQueQuedan
extends Capitulo
## Capítulo III de Malvinas 2.0, "Los que quedan". Escena 1, "La calma antes de la tormenta": la noche del 11 de junio, un rato antes del ataque.
## Martín y Beto hablan junto a la lata, Ramón trata de dormir y Sosa escucha la radio. Manda el viento.
## Las líneas de Beto con Martín y de Sosa con Ramón son del autor, palabra por palabra.

enum Paso { APERTURA, BETO, RECUERDO, RADIO, RAMON, FIN }

## Nombre, modelo del que sale la cara y modelo del que sale la piel sucia.
const GENTE: Array[Array] = [["Martín", "martin_81", "monte_1"], ["Beto", "beto_cuadra", "beto_pozo"], ["Ramón", "ramon_cuadra", "ramon_pozo"], ["Sosa", "sosa", "sosa_longdon"]]
const SIGUE := "res://escenas/la_noche_cambia.tscn"
const CAPITULO := "Capítulo III\nLOS QUE QUEDAN"
const FECHA := "Monte Longdon, 11 de junio de 1982"
const VISTA := 900.0
const LA_LATA := Vector2(1.50, 4.35)
## Dónde está sentado cada uno (x, z) y hacia dónde mira.
const LUGARES := {
	"Martín": [Vector2(0.86, 5.02), Vector2(1.52, 4.30)],
	"Beto": [Vector2(0.80, 3.74), Vector2(1.56, 4.42)],
	"Ramón": [Vector2(2.83, 4.88), Vector2(1.62, 4.42)],
	"Sosa": [Vector2(2.42, 3.40), Vector2(1.72, 4.30)],
}
## Al empezar, todavía con luz: en fila, mirando el valle.
const MIRANDO := {
	"Martín": [Vector2(-1.15, 6.25), Vector2(-1.3, 0.0)],
	"Beto": [Vector2(-0.45, 5.75), Vector2(-0.6, 0.0)],
	"Ramón": [Vector2(0.35, 5.95), Vector2(0.4, 0.0)],
	"Sosa": [Vector2(-2.05, 5.70), Vector2(-2.3, 0.0)],
}
const BANDERA := Vector2(3.4, -9.0)
## Las piedras que cierran el reparo: cuál, x, z, giro, medida y cuánto se hunde.
const PIEDRAS: Array[Array] = [
	["Roca04", 0.55, 2.62, 1.75, 0.62, 0.05], ["Roca10", -0.35, 3.45, 0.4, 0.66, 0.10], ["Roca12", 2.05, 2.55, 0.15, 0.74, 0.08], ["Roca03", 3.30, 2.95, 2.2, 0.62, 0.06],
	["Roca09", 3.52, 5.12, 0.8, 0.70, 0.08], ["Roca06", -0.42, 5.30, 1.2, 0.62, 0.05], ["Roca07", 2.05, 5.75, 0.6, 0.70, 0.04], ["Roca11", 3.35, 5.75, 0.9, 0.85, 0.10], ["Roca08", 1.42, 4.98, 2.4, 0.16, 0.0], ["Roca07", 1.80, 3.86, 0.3, 0.20, 0.0],
]
const RECUERDO := Vector3(600, 0, 0)
const NOCHE := 0.115
const LUNA := 0.30

@export var suelo: Material
@export var roca: Material
@export var pisadas: AudioStream
@export var paredes: Material

var paso := Paso.APERTURA
var terminado := false

var _gente: Dictionary[String, Interprete] = {}
var _cine := Cine.new()
var _brasas := Brasas.new()
var _apurado := false
var _se_adelanta := true
var _radio: Node3D
var _tubo: Node3D
var _agarre := Transform3D.IDENTITY
var _cable := ShaderMaterial.new()
var _mochila: Node3D
var _bandera := Node3D.new()
var _poste: MeshInstance3D
## Dónde está atado el poncho, a qué altura y cómo se inclina.
var _toldo_lugar := Vector2(2.95, 5.25)
var _toldo_en := 1.62
var _toldo_giro := Vector3(-0.20, 0.32, -0.20)
var _fusiles: Array[Node3D] = []
var _gesto := Gesto.new()

@onready var _aire: Environment = (find_child("Ambiente") as WorldEnvironment).environment
@onready var _luna := find_child("Luna") as DirectionalLight3D


func _ready() -> void:
	preparar(_choques())
	Terreno.vestir($Monte, suelo, roca, pisadas)
	Terreno.vestir_trinchera($Monte, paredes)
	_anochecer()
	for i in 3:
		await get_tree().physics_frame
	_armar_reparo()
	_sentar()
	add_child(_cine)
	_cine.pulso = 1.0
	_jugador.libre = false
	_jugador.camara().near = 0.05
	_jugador.camara().far = VISTA
	_poner_luces_de_cara()
	_ocupar_lugares()
	if has_meta("quieto"):
		return
	await _contar()


## La escena, de punta a punta.
func _contar() -> void:
	await _apertura()
	await _con_beto()
	await _recordar()
	await _ir_a_la_radio()
	await _con_ramon()
	await _se_calla()


## Hasta dónde puede caminar Martín.
func _choques() -> Array[Array]:
	return [[Vector3(-2.2, 0, 3), Vector3(1, 40, 24)], [Vector3(4.1, 0, 3), Vector3(1, 40, 24)], [Vector3(0, 0, 7.6), Vector3(24, 40, 1)], [Vector3(0, 0, 1.4), Vector3(24, 40, 1)]] as Array[Array]


func _unhandled_input(evento: InputEvent) -> void:
	# Espacio adelanta la escena hasta que Martín se puede mover
	if evento.is_action_pressed("saltar") and not _jugador.libre and not terminado:
		_apurado = true
		_dialogo.cortar()


# --- El lugar

func _anochecer() -> void:
	($Clima as Clima).iluminar(Color(0.15, 0.18, 0.23), 0.75)
	for piedra: ShaderMaterial in ($Pedregal as Pedregal)._vestidas.values():
		piedra.set_shader_parameter("tinte", Vector3(0.50, 0.49, 0.50))
		piedra.set_shader_parameter("mojada", 0.9)
	var turba := suelo as ShaderMaterial
	turba.set_shader_parameter("tinte", Vector3(0.30, 0.29, 0.25))
	turba.set_shader_parameter("mojado", 0.9)
	(paredes as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.46, 0.44, 0.40))
	_aire.ambient_light_energy = NOCHE
	_aire.background_energy_multiplier = 0.06
	_aire.fog_light_color = Color(0.020, 0.026, 0.036)
	_aire.volumetric_fog_density = 0.012
	_luna.light_energy = LUNA
	# Pega desde atrás del valle: les recorta los cascos y los hombros
	_luna.rotation_degrees = Vector3(-27, 152, 0)
	_luna.light_color = Color(0.62, 0.76, 0.98)
	_luna.light_cull_mask = ~2


func _atardecer() -> void:
	($Clima as Clima).iluminar(Color(0.50, 0.54, 0.60), 0.5)
	for piedra: ShaderMaterial in ($Pedregal as Pedregal)._vestidas.values():
		piedra.set_shader_parameter("tinte", Vector3(0.80, 0.80, 0.80))
	var turba := suelo as ShaderMaterial
	turba.set_shader_parameter("tinte", Vector3(0.62, 0.60, 0.50))
	(paredes as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.72, 0.70, 0.62))
	_aire.ambient_light_energy = 0.55
	_aire.background_energy_multiplier = 0.72
	_aire.fog_light_color = Color(0.26, 0.29, 0.34)
	_aire.volumetric_fog_density = 0.004
	_luna.light_energy = 0.75
	_luna.rotation_degrees = Vector3(-24, 118, 0)
	_luna.light_color = Color(0.80, 0.86, 0.95)


func suelo_en(x: float, z: float) -> float:
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 30, z), Vector3(x, -30, z), 4))
	return toque.position.y if toque else 0.0


func _piso(x: float, z: float, alto := 0.0) -> Vector3:
	return Vector3(x, suelo_en(x, z) + alto, z)


func _armar_reparo() -> void:
	var rocas := (load("res://assets/escaneados/rocas.glb") as PackedScene).instantiate()
	for p in PIEDRAS:
		var malla := (rocas.find_child(p[0]) as MeshInstance3D).mesh
		var piedra := MeshInstance3D.new()
		piedra.mesh = malla
		piedra.material_override = ($Pedregal as Pedregal)._mojar(malla.surface_get_material(0))
		(piedra.material_override as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.50, 0.49, 0.50))
		add_child(piedra)
		piedra.scale = Vector3.ONE * p[4]
		piedra.rotation = Vector3(0.12 * sin(p[1] * 7.0), p[3], 0.10 * cos(p[2] * 5.0))
		piedra.position = _piso(p[1], p[2], malla.get_aabb().size.y * 0.5 * p[4] - p[5])
	rocas.free()
	_brasas.position = _piso(LA_LATA.x, LA_LATA.y, 0.015)
	add_child(_brasas)
	_poner_toldo()
	_poner_radio()
	_poner_mochila()
	_apoyar_fusiles()
	_poner_bandera()


## Un poncho atado entre las piedras y dos palos. Tapa la mitad de atrás: del lado del valle queda abierto.
func _poner_toldo() -> void:
	var tela := ShaderMaterial.new()
	tela.shader = preload("res://shaders/toldo.gdshader")
	tela.set_shader_parameter("tela", load("res://assets/modelos/comunes/poncho_a1709794.jpg"))
	tela.set_shader_parameter("trama", load("res://assets/modelos/comunes/lona_normal_7d5968b0.jpg"))
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.1, 2.0)
	plano.subdivide_width = 40
	plano.subdivide_depth = 34
	plano.material = tela
	var toldo := MeshInstance3D.new()
	toldo.mesh = plano
	add_child(toldo)
	toldo.position = _piso(_toldo_lugar.x, _toldo_lugar.y, _toldo_en)
	toldo.rotation = _toldo_giro
	var madera := StandardMaterial3D.new()
	madera.albedo_texture = load("res://assets/modelos/comunes/madera_silla_color_15e2835e.jpg")
	madera.albedo_color = Color(0.42, 0.37, 0.30)
	madera.roughness = 0.9
	var soga := StandardMaterial3D.new()
	soga.albedo_color = Color(0.16, 0.14, 0.09)
	for esquina: Vector2 in [Vector2(-1.05, -1.0), Vector2(-1.05, 1.0), Vector2(1.05, -1.0), Vector2(1.05, 1.0)]:
		var arriba := toldo.global_transform * Vector3(esquina.x, 0.0, esquina.y)
		var lejos := arriba + toldo.global_basis * Vector3(esquina.x, 0, esquina.y) * 0.75
		if esquina == Vector2(-1.05, -1.0):
			# La punta de la lata va atada a la piedra de atrás de Sosa: un palo ahí taparía a todos
			_palo(arriba, _piso(2.0, 2.55, 0.55), 0.003, soga)
			continue
		if esquina.x < 0.0:
			_poste = _palo(_piso(arriba.x - 0.05, arriba.z), arriba + Vector3.UP * 0.05, 0.016, madera)
		_palo(arriba, _piso(lejos.x, lejos.z), 0.003, soga)


func _palo(desde: Vector3, hasta: Vector3, grueso: float, de: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = grueso
	c.bottom_radius = grueso
	c.height = desde.distance_to(hasta)
	c.radial_segments = 8
	c.material = de
	var m := MeshInstance3D.new()
	m.mesh = c
	add_child(m)
	var eje := (hasta - desde).normalized()
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, eje)), (desde + hasta) * 0.5)
	return m


func _poner_radio() -> void:
	_radio = (load("res://assets/modelos/radio_campana.glb") as PackedScene).instantiate()
	add_child(_radio)
	_radio.position = _piso(1.98, 3.36, -0.005)
	_radio.rotation = Vector3(-0.06, 0.85, 0.03)
	_tubo = _radio.find_child("Tubo", true, false)
	_tubo.top_level = true
	_cable.shader = preload("res://shaders/cable.gdshader")
	var cable := MeshInstance3D.new()
	cable.mesh = _malla_del_cable()
	cable.material_override = _cable
	cable.custom_aabb = AABB(Vector3(-3, -1, 0), Vector3(8, 5, 8))
	add_child(cable)
	_gesto.cartel = "Escuchar la radio"
	_gesto.collision_layer = 2
	_gesto.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.1, 1.0, 0.9)
	forma.shape = caja
	_gesto.add_child(forma)
	add_child(_gesto)
	_gesto.position = _piso(2.25, 3.35, 0.45)


## La mochila de Ramón, que le sirve de respaldo. Es la malla del soldado, sin el soldado.
func _poner_mochila() -> void:
	var de := Interprete.CUERPO.instantiate()
	var suya := de.find_child("Mochila", true, false) as MeshInstance3D
	var m := MeshInstance3D.new()
	m.mesh = suya.mesh
	var caja := suya.mesh.get_aabb()
	m.position = -caja.get_center()
	_mochila = Node3D.new()
	_mochila.add_child(m)
	add_child(_mochila)
	_mochila.position = _piso(2.62, 5.30, caja.size.y * 0.5 - 0.04)
	_mochila.rotation = Vector3(0.22, -2.0, 0.10)
	de.free()


func _poner_bandera() -> void:
	var pano := PlaneMesh.new()
	pano.size = Vector2(1.5, 0.95)
	pano.subdivide_width = 30
	pano.subdivide_depth = 10
	pano.orientation = PlaneMesh.FACE_Z
	pano.center_offset = Vector3(0.75, 0, 0)
	var tela := ShaderMaterial.new()
	tela.shader = preload("res://shaders/bandera.gdshader")
	tela.set_shader_parameter("agite", 1.5)
	# Gastada por el viento y la lluvia
	tela.set_shader_parameter("franjas", Color(0.40, 0.58, 0.72))
	tela.set_shader_parameter("centro", Color(0.74, 0.74, 0.72))
	pano.material = tela
	var m := MeshInstance3D.new()
	m.mesh = pano
	add_child(_bandera)
	_bandera.position = _piso(BANDERA.x, BANDERA.y)
	_bandera.add_child(m)
	m.position.y = 3.5
	var palo := CylinderMesh.new()
	palo.top_radius = 0.025
	palo.bottom_radius = 0.035
	palo.height = 4.4
	var p := MeshInstance3D.new()
	p.mesh = palo
	p.position.y = 1.85
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.13, 0.11, 0.09)
	p.material_override = madera
	_bandera.add_child(p)
	_bandera.hide()


func _apoyar_fusiles() -> void:
	# Pie, hacia dónde se inclina y cuánto
	for f: Array in [[Vector2(0.28, 3.42), Vector3(-0.35, 1, -0.32)], [Vector2(0.30, 5.38), Vector3(-0.45, 1, 0.10)], [Vector2(2.92, 3.32), Vector3(0.38, 1, -0.25)], [Vector2(3.36, 4.42), Vector3(0.34, 1, 0.05)]]:
		var fusil := Caminante.FUSIL.instantiate() as Node3D
		add_child(fusil)
		_fusiles.append(fusil)
		var arriba := (f[1] as Vector3).normalized()
		# El caño del modelo apunta a +Z
		fusil.global_transform = Transform3D(Basis(arriba.cross(Vector3.FORWARD).normalized(), arriba.cross(arriba.cross(Vector3.FORWARD).normalized()), arriba).orthonormalized(), _piso(f[0].x, f[0].y) + arriba * 0.42)


# --- Los cuatro

## Con qué cuerpo actúa cada uno. En esta escena, todos sentados.
func _nuevo(_quien: String) -> Interprete:
	return Interprete.new()

func _sentar() -> void:
	for datos: Array in GENTE:
		var i := _nuevo(datos[0])
		i.nombre = datos[0]
		i.name = String(datos[0]).replace("í", "i").replace("ó", "o")
		i.formas = load("res://assets/modelos/%s.glb" % datos[1])
		i.piel = load("res://assets/modelos/%s.glb" % datos[2])
		if datos[0] == "Martín":
			i.tono = Color(0.74, 0.66, 0.60)
		add_child(i)
		i.cara.abre = 0.68
		var lugar: Array = LUGARES[datos[0]]
		i.position = _piso(lugar[0].x, lugar[0].y)
		var hacia: Vector2 = lugar[1] - lugar[0]
		i.rotation.y = atan2(hacia.x, hacia.y)
		_gente[datos[0]] = i
		_dialogo.lugares[datos[0]] = i
		# Que Martín no los atraviese al caminar
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var tubo := CylinderShape3D.new()
		tubo.radius = 0.30
		tubo.height = 1.6
		forma.shape = tubo
		cuerpo.add_child(forma)
		if datos[0] != "Martín":
			i.add_child(cuerpo)
		else:
			cuerpo.free()
	_dialogo.lugares["Radio"] = _radio


## Cómo está cada uno cuando empieza.
func _ocupar_lugares() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	var lata := _brasas.position + Vector3.UP * 0.16
	martin.cuerpo.manos("juntas", 0.0)
	martin.cuerpo.torso = Vector3(0.10, 0, 0)
	martin.cuerpo.mirar(lata)
	martin.cuerpo.movimiento = "Llora"
	martin.cara.gesto = "Triste"
	martin.cara.fuerza = 0.35
	beto.cuerpo.manos("frotar", 0.0)
	beto.cuerpo.torso = Vector3(0.16, 0, 0)
	beto.cuerpo.mirar(lata)
	beto.cuerpo.movimiento = "ParadoSin_1"
	beto.cara.gesto = "Frio"
	beto.cara.fuerza = 0.5
	beto.cuerpo.pie_r = Vector3(-0.21, 0.09, 0.34)
	ramon.cuerpo.manos("abrazo", 0.0)
	ramon.cuerpo.recostado = 0.62
	ramon.cuerpo.pie_l = Vector3(0.17, 0.085, 0.60)
	ramon.cuerpo.pie_r = Vector3(-0.17, 0.09, 0.42)
	ramon.cuerpo.ladeo = 0.22
	ramon.cuerpo.tirita = 0.8
	ramon.cuerpo.respira = 11.0
	ramon.cuerpo.vida = 0.5
	ramon.cuerpo.movimiento = "Llora"
	ramon.cuerpo.mirar(lata)
	ramon.cara.cerrados = true
	ramon.cara.gesto = "Miedo"
	ramon.cara.fuerza = 0.30
	sosa.cuerpo.mano("l", "rodillas", 0.0)
	sosa.cuerpo.mano("r", "oreja", 0.0)
	sosa.cuerpo.torso = Vector3(0.12, 0.10, 0)
	sosa.cuerpo.mirar(_radio.position + Vector3(0, 0.15, 0))
	sosa.cuerpo.movimiento = "Escucha"
	sosa.cuerpo.tirita = 0.25
	sosa.cara.gesto = "Enojo"
	sosa.cara.fuerza = 0.22
	for i: Interprete in _gente.values():
		i.cuerpo.asentar()
	for i in 3:
		await get_tree().process_frame
	_tomar_el_tubo()


## El tubo queda bien puesto en la oreja de Sosa; de ahí en más va con la mano.
func _tomar_el_tubo() -> void:
	var sosa := _gente["Sosa"]
	var oreja := sosa._en_la_cabeza(Vector3(-0.088, 0.088, 0.034))
	var derecho := oreja.basis.orthonormalized()
	var abajo := (derecho * Vector3(0.10, -0.86, 0.50)).normalized()
	var adentro := (derecho * Vector3(1.0, 0.0, 0.0))
	adentro = (adentro - abajo * adentro.dot(abajo)).normalized()
	_agarre = sosa.cuerpo.muneca("r").affine_inverse() * Transform3D(Basis((-abajo).cross(adentro), -abajo, adentro), oreja.origin)
	if not sosa.cuerpo.acomodado.is_connected(_llevar_el_tubo):
		sosa.cuerpo.acomodado.connect(_llevar_el_tubo)


## Dos luces que siguen al que se filma: un relleno azul muy bajo del lado de la noche y un contraluz.
func _poner_luces_de_cara() -> void:
	for datos: Array in [[Vector3(0.3, 2.3, 7.2), Color(0.46, 0.62, 0.88), 0.28, 6.0], [Vector3(2.2, 2.4, 1.2), Color(0.52, 0.68, 0.95), 1.1, 6.5], [Vector3(-1.6, 2.0, 4.4), Color(0.50, 0.66, 0.92), 0.32, 5.0]]:
		var l := OmniLight3D.new()
		l.light_color = datos[1]
		l.light_energy = datos[2]
		l.omni_range = datos[3]
		l.light_size = 0.4
		# Con el brillo entero los ojos parecen linternas
		l.light_specular = 0.12
		l.light_volumetric_fog_energy = 0.0
		l.light_cull_mask = ~2
		l.shadow_enabled = true
		l.position = datos[0]
		add_child(l)


func _llevar_el_tubo() -> void:
	_tubo.global_transform = _gente["Sosa"].cuerpo.muneca("r") * _agarre
	_tender_cable()


## El cable en espiral, del tubo a la caja. Lo dibuja el shader: rehacer la malla en cada cuadro es carísimo.
func _tender_cable() -> void:
	_cable.set_shader_parameter("desde", _tubo.global_transform * Vector3(0, -0.225, -0.008))
	_cable.set_shader_parameter("hasta", _radio.global_transform * Vector3(0.112, 0.275, -0.022))


func _malla_del_cable() -> ArrayMesh:
	var arma := SurfaceTool.new()
	arma.begin(Mesh.PRIMITIVE_TRIANGLES)
	var puntos := 320
	for i in puntos:
		for k in 5:
			for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				arma.set_uv(Vector2((i + v.x) / puntos, (k + v.y) / 5.0))
				arma.add_vertex(Vector3.ZERO)
	return arma.commit()


# --- Los tiempos

## Espera esos segundos, salvo que se haya adelantado con Espacio.
func _pausa(segundos: float) -> void:
	var falta := segundos
	var arbol := get_tree()
	while falta > 0.0 and not _apurado:
		await arbol.process_frame
		falta -= get_process_delta_time()


func _decir(id: String) -> void:
	if _apurado:
		return
	_dialogo.empezar(id)
	while _dialogo.activo() and not _apurado:
		await get_tree().process_frame


## Un plano de la cara de alguien que mira a otro (o a un punto). lado: cuánto se corre la cámara de esa mirada, en radianes; alto: respecto de los ojos.
func _primer_plano(quien: String, a_quien: Variant, lejos: float, lado: float, alto: float, campo: float, segundos := 9.0, se_acerca := 0.12) -> void:
	var i := _gente[quien]
	var ojos := i.ojos()
	var mira := (_gente[a_quien].ojos() if a_quien is String else a_quien as Vector3) - ojos
	var hacia := Basis(Vector3.UP, atan2(mira.x, mira.z) + lado) * Vector3.BACK
	var desde := ojos + hacia * lejos + Vector3.UP * alto
	var centro := ojos + Vector3.DOWN * 0.04
	_cine.plano(desde, centro, campo, i, segundos, desde - hacia * se_acerca, centro)
	_cine.seguir(i)


# --- 1. El viento, el monte y los cuatro

func _apertura() -> void:
	paso = Paso.APERTURA
	Sonidos.bucle(&"viento_fuerte", 4.0)
	Sonidos.bucle(&"llovizna", 6.0)
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	_ponerse_a_mirar(true)
	_plano_del_valle()
	_pantalla.mostrar_titulo(CAPITULO)
	await _pausa(4.2)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	await _pantalla.abrir_telon(3.0 if not _apurado else 0.1)
	_subtitular(FECHA)
	await _pausa(5.0)
	_subtitular("")
	await _pausa(1.0)
	# Se hace de noche
	await _pantalla.cerrar_telon(1.6 if not _apurado else 0.1)
	_ponerse_a_mirar(false)
	_plano_del_monte()
	await _pantalla.abrir_telon(1.8 if not _apurado else 0.1)
	await _pausa(3.4)
	Sonidos.bucle(&"respira_temblando", 3.0)
	_plano_de_la_lata()
	Sonidos.tocar_en(&"se_frota_las_manos", _brasas.position)
	await _pausa(5.0)
	_primer_plano("Ramón", _brasas.position, 0.80, 0.42, 0.0, 30.0, 8.0)
	await _pausa(3.2)
	# No duerme: abre los ojos y se queda mirando el toldo
	_gente["Ramón"].cara.cerrados = false
	_gente["Ramón"].cuerpo.mirar(_gente["Ramón"].ojos() + Vector3(-1.6, 0.55, -0.2), 1.6)
	await _pausa(3.4)
	_plano_de_la_radio()
	_prender_radio(true)
	await _pausa(1.8)
	await _decir("radio_1")
	_gente["Sosa"].cuerpo.mirar(Vector3(-2.0, 0.9, -14.0), 1.8)
	await _pausa(2.6)


## El cuadro 1 de la lámina del autor: con la última luz, los cuatro de espaldas mirando el valle y la bandera al fondo.
func _ponerse_a_mirar(si: bool) -> void:
	_bandera.visible = si
	_brasas.visible = not si
	_atardecer() if si else _anochecer()
	for quien: String in _gente:
		var i := _gente[quien]
		var lugar: Array = MIRANDO[quien] if si else LUGARES[quien]
		i.position = _piso(lugar[0].x, lugar[0].y)
		var hacia: Vector2 = lugar[1] - lugar[0]
		i.rotation.y = atan2(hacia.x, hacia.y)
		i.mostrar_parte("Mochila", si)
	if si:
		_gente["Martín"].cuerpo.mirar(Vector3(-3.0, 1.0, -30.0))
		_gente["Beto"].cuerpo.mirar(_gente["Martín"])
		_gente["Ramón"].cuerpo.mirar(Vector3(2.0, -1.0, -12.0))
		_gente["Sosa"].cuerpo.mirar(Vector3(-14.0, 0.0, -24.0))
		for i: Interprete in _gente.values():
			i.cara.cerrados = false
			i.cuerpo.asentar()
	else:
		_ocupar_lugares()


func _plano_del_valle() -> void:
	var c := _piso(-0.70, 8.75, 1.18)
	_cine.plano(c, c + Vector3(0.0, -0.28, -5.0), 40.0, c + Vector3(0.0, 0.0, -6.5), 14.0, c + Vector3(0.05, 0.06, -0.55))


## El valle a oscuras y, chiquita entre las piedras, la única luz.
func _plano_del_monte() -> void:
	_cine.plano(Vector3(-5.2, 1.75, 9.6), Vector3(1.4, 0.95, 4.2), 38.0, _brasas.position, 12.0, Vector3(-3.7, 1.45, 8.4))


func _plano_de_la_lata() -> void:
	var c := _brasas.position
	_cine.plano(c + Vector3(0.62, 0.46, 0.50), c + Vector3(-0.16, 0.30, -0.12), 34.0, c + Vector3(-0.12, 0.30, -0.12), 7.0, c + Vector3(0.50, 0.44, 0.56))


func _plano_de_la_radio() -> void:
	var ojos := _gente["Sosa"].ojos()
	_cine.plano(ojos + Vector3(-0.95, -0.12, 0.62), ojos + Vector3(-0.05, -0.10, 0.0), 34.0, _gente["Sosa"], 9.0, ojos + Vector3(-0.82, -0.08, 0.66))


func _subtitular(texto: String) -> void:
	_pantalla.mostrar_subtitulo(texto if not _apurado else "")


func _prender_radio(si: bool) -> void:
	if si:
		Sonidos.bucle(&"radio_estatica", 1.2)
	else:
		Sonidos.parar(&"radio_estatica", 1.5)


# --- 2. Beto y Martín

func _con_beto() -> void:
	paso = Paso.BETO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	_prender_radio(false)
	martin.cuerpo.manos("brasas", 1.6)
	beto.cuerpo.manos("soplar", 1.2)
	_de_a_dos()
	await _pausa(2.4)
	beto.cuerpo.manos("frotar", 1.0)
	await _pausa(1.4)
	beto.cuerpo.mirar(martin)
	await _pausa(0.9)
	beto.cara.gesto = "Sonrisa"
	beto.cara.gesto_al_hablar = "Sonrisa"
	beto.cara.fuerza = 0.35
	beto.cuerpo.mano("r", "abierta", 1.0)
	beto.cuerpo.torso = Vector3(0.12, 0.10, 0)
	await _decir("beto_1")
	beto.cuerpo.manos("juntas", 1.4)
	# Martín tarda: estaba en otra cosa
	_primer_plano("Martín", "Beto", 0.82, -0.62, 0.03, 30.0)
	await _pausa(0.9)
	martin.cuerpo.mirar(beto, 3.4)
	await _pausa(0.9)
	await _decir("beto_2")
	await _pausa(0.5)
	_primer_plano("Beto", "Martín", 0.80, 0.62, 0.02, 30.0)
	beto.cuerpo.manos("abrazo", 1.3)
	beto.cuerpo.torso = Vector3(-0.06, 0.05, 0.05)
	beto.cuerpo.mirar(beto.ojos() + Vector3(1.0, 0.45, 0.6), 2.0)
	await _pausa(1.1)
	await _decir("beto_3")
	beto.cara.fuerza = 0.75
	beto.cuerpo.mirar(martin, 3.0)
	await _pausa(1.0)
	_primer_plano("Martín", "Beto", 0.78, -0.62, 0.02, 28.0)
	martin.cara.gesto = "Sonrisa"
	martin.cara.gesto_al_hablar = "Sonrisa"
	martin.cara.fuerza = 0.45
	martin.cuerpo.ladeo = 0.10
	await _pausa(0.8)
	await _decir("beto_4")
	martin.cuerpo.mirar(_brasas, 2.0)
	await _pausa(1.2)
	# La sonrisa se le va antes de preguntar
	_sobre_el_hombro()
	beto.cara.fuerza = 0.15
	beto.cuerpo.manos("juntas", 1.5)
	beto.cuerpo.torso = Vector3(0.18, 0.12, 0)
	await _pausa(1.6)
	await _decir("beto_5")
	await _pausa(0.7)
	_primer_plano("Martín", "Beto", 0.72, -0.62, 0.01, 27.0, 14.0, 0.10)
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = "Triste"
	martin.cara.fuerza = 0.55
	martin.cuerpo.ladeo = 0.0
	martin.cuerpo.manos("juntas", 1.8)
	await _pausa(1.5)
	await _decir("beto_6")
	await _pausa(2.2)
	_primer_plano("Beto", "Martín", 0.74, 0.62, 0.01, 28.0, 10.0)
	beto.cara.gesto = "Triste"
	beto.cara.gesto_al_hablar = ""
	beto.cara.fuerza = 0.30
	await _pausa(1.3)
	martin.cuerpo.mirar(beto, 2.6)
	await _decir("beto_7")
	await _pausa(1.0)


## Los dos de perfil, con la lata en el medio.
func _de_a_dos() -> void:
	var medio := (_gente["Martín"].ojos() + _gente["Beto"].ojos()) * 0.5
	_cine.plano(medio + Vector3(2.05, 0.10, -0.12), medio + Vector3(0.0, -0.27, 0.0), 38.0, medio + Vector3(0.1, 0, 0), 14.0, medio + Vector3(1.80, 0.06, 0.05))


## Beto, visto por encima del hombro de Martín.
func _sobre_el_hombro() -> void:
	var de := _gente["Martín"].ojos()
	var a := _gente["Beto"].ojos()
	var eje := (a - de).normalized()
	var lado := eje.cross(Vector3.UP)
	_cine.plano(de - eje * 0.42 + lado * 0.30 + Vector3.UP * 0.06, a + Vector3(0, -0.06, 0) - lado * 0.02, 34.0, _gente["Beto"], 12.0, de - eje * 0.36 + lado * 0.31 + Vector3.UP * 0.06)


# --- 3. La cocina de 1976

func _recordar() -> void:
	paso = Paso.RECUERDO
	var martin := _gente["Martín"]
	# La cámara se queda sobre Martín
	_primer_plano("Martín", "Beto", 0.74, -0.62, 0.0, 27.0, 11.0, 0.20)
	await _pausa(1.4)
	martin.cuerpo.mirar(_brasas, 1.3)
	martin.cuerpo.vida = 0.5
	await _pausa(5.4)
	if _apurado:
		return
	var recuerdo := Recuerdo.new()
	recuerdo.position = RECUERDO
	add_child(recuerdo)
	Sonidos.parar(&"viento_fuerte", 2.2)
	Sonidos.parar(&"llovizna", 1.5)
	Sonidos.parar(&"respira_temblando", 1.0)
	await _pantalla.cerrar_telon(0.9)
	_afuera(false)
	_pantalla.abrir_telon(1.3)
	await recuerdo.pasar(_cine, _pausa)
	await _pantalla.cerrar_telon(0.9)
	_afuera(true)
	recuerdo.terminar(_cine)
	martin.cuerpo.asentar()
	_primer_plano("Martín", "Beto", 0.66, -0.62, 0.0, 27.0, 9.0, -0.10)
	Sonidos.bucle(&"viento_fuerte", 3.0)
	Sonidos.bucle(&"llovizna", 3.0)
	_pantalla.abrir_telon(1.6)
	martin.cara.gesto = "Sonrisa"
	martin.cara.fuerza = 0.22
	await _pausa(3.8)
	martin.cara.gesto = "Frio"
	martin.cara.fuerza = 0.5
	martin.cuerpo.vida = 1.0
	await _pausa(1.6)


## Mientras recuerda no hay luna, ni lluvia, ni bruma.
func _afuera(si: bool) -> void:
	_luna.visible = si
	($Clima as Node3D).visible = si
	($Clima as Node).process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED


# --- 4. Martín se levanta y va a la radio

func _ir_a_la_radio() -> void:
	paso = Paso.RADIO
	await _pantalla.cerrar_telon(0.5)
	_apurado = false
	var martin := _gente["Martín"]
	martin.hide()
	_jugador.global_position = _piso(0.70, 4.62, 0.05)
	_jugador.velocity = Vector3.ZERO
	_jugador.altura_ojos = 0.95
	_jugador.reset_physics_interpolation()
	_jugador.orientar(Basis.looking_at(_gente["Sosa"].ojos() - _jugador.global_position - Vector3.UP * 0.95))
	_jugador.camara().make_current()
	_cine.cerrar_franjas(false)
	_prender_radio(true)
	var sosa := _gente["Sosa"]
	sosa.cuerpo.mirar(_radio, 2.0)
	_gente["Beto"].cuerpo.manos("frotar", 1.2)
	_gente["Beto"].cuerpo.mirar(_brasas)
	_gente["Ramón"].cuerpo.mirar(sosa)
	await _pantalla.abrir_telon(0.7)
	create_tween().tween_property(_jugador, "altura_ojos", 1.5, 1.8).set_trans(Tween.TRANS_SINE)
	await _esperar(1.2)
	($Pantalla/Punto as Control).show()
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Acercate a Sosa y escuchá la radio")
	_gesto.habilitado = true
	await _gesto.hecho
	_gesto.habilitado = false
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	($Pantalla/Punto as Control).hide()
	sosa.cuerpo.mirar(_jugador.camara(), 3.0)
	await create_tween().tween_property(_jugador, "altura_ojos", 0.92, 1.1).set_trans(Tween.TRANS_SINE).finished
	_jugador.girar_hacia(sosa.ojos())
	await _esperar(0.9)
	await _decir("radio_2")
	await _pausa(1.6)


# --- 5. Sosa y Ramón

func _con_ramon() -> void:
	paso = Paso.RAMON
	await _pantalla.cerrar_telon(0.6)
	_apurado = false
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	martin.show()
	martin.cuerpo.manos("abrazo", 0.0)
	martin.cuerpo.torso = Vector3(0.14, 0, 0)
	martin.cuerpo.mirar(_brasas)
	martin.cuerpo.asentar()
	sosa.cuerpo.mirar(_radio)
	_cine.cerrar_franjas(true, true)
	_prender_radio(false)
	Sonidos.bucle(&"respira_temblando", 3.0)
	_los_dos_de_la_radio()
	await _pantalla.abrir_telon(1.0)
	await _pausa(2.0)
	# Ramón se incorpora: así no va a dormir
	ramon.cuerpo.vida = 1.0
	ramon.cuerpo.recostado = 0.10
	ramon.cuerpo.torso = Vector3(0.10, -0.10, 0)
	ramon.cuerpo.ladeo = 0.0
	ramon.cuerpo.pie_l = Vector3(0.16, 0.09, 0.46)
	ramon.cuerpo.respira = 19.0
	ramon.cuerpo.manos("rodillas", 1.8)
	await _pausa(2.4)
	ramon.cuerpo.mirar(sosa, 2.2)
	await _pausa(1.3)
	_primer_plano("Ramón", "Sosa", 0.80, 0.62, 0.02, 30.0, 12.0)
	ramon.cara.gesto = "Miedo"
	ramon.cara.gesto_al_hablar = "Miedo"
	ramon.cara.fuerza = 0.55
	await _pausa(1.2)
	await _decir("ramon_1")
	await _pausa(0.6)
	_primer_plano("Sosa", "Ramón", 0.84, -0.62, 0.02, 30.0, 14.0, 0.14)
	await _pausa(1.0)
	# Baja el tubo antes de contestar
	sosa.cuerpo.mano("r", "falda", 1.7)
	sosa.cuerpo.torso = Vector3(0.06, 0.24, 0)
	sosa.cuerpo.mirar(ramon, 2.2)
	sosa.cara.gesto = "Triste"
	sosa.cara.fuerza = 0.25
	await _pausa(2.2)
	sosa.cuerpo.mano("l", "abierta", 1.5)
	await _decir("ramon_2")
	sosa.cuerpo.mano("l", "rodillas", 1.6)
	await _pausa(1.6)
	_hombro_de_sosa()
	# En este plano el palo del toldo queda justo al lado de Ramón
	_poste.hide()
	ramon.cara.gesto = "Triste"
	ramon.cara.gesto_al_hablar = "Triste"
	ramon.cuerpo.mirar(_mochila, 1.9)
	await _pausa(1.4)
	ramon.cuerpo.tocar("r" if _del_lado(ramon, _mochila.global_position) < 0.0 else "l", _mochila.global_position + Vector3(-0.10, 0.17, -0.10), Vector3(0.6, -0.35, 0.75), Vector3(0.2, -1.0, 0.1), 1.6)
	await _pausa(1.2)
	ramon.cuerpo.mirar(sosa, 3.0)
	await _pausa(0.8)
	await _decir("ramon_3")
	await _pausa(0.9)
	_poste.show()
	_primer_plano("Sosa", "Ramón", 0.76, -0.62, 0.01, 28.0)
	sosa.cuerpo.ladeo = 0.08
	await _pausa(0.7)
	await _decir("ramon_4")
	await _pausa(0.5)
	_primer_plano("Ramón", "Sosa", 0.70, 0.62, 0.01, 27.0, 14.0, 0.12)
	ramon.cuerpo.mirar(_brasas, 1.4)
	await _pausa(1.9)
	await _decir("ramon_5")
	ramon.cara.fuerza = 0.75
	await _pausa(3.0)
	# Silencio: queda el viento
	Sonidos.parar(&"respira_temblando", 2.0)
	_los_cuatro()
	sosa.cuerpo.mirar(_brasas, 1.2)
	await _pausa(7.0)


func _del_lado(quien: Node3D, punto: Vector3) -> float:
	return quien.to_local(punto).x


func _los_dos_de_la_radio() -> void:
	var medio := (_gente["Sosa"].ojos() + _gente["Ramón"].ojos()) * 0.5
	_cine.plano(medio + Vector3(-2.0, 0.22, 0.35), medio + Vector3(0, -0.18, 0), 38.0, medio, 14.0, medio + Vector3(-1.75, 0.16, 0.22))


func _hombro_de_sosa() -> void:
	var de := _gente["Sosa"].ojos()
	var a := _gente["Ramón"].ojos()
	var eje := (a - de).normalized()
	var lado := eje.cross(Vector3.UP)
	_cine.plano(de - eje * 0.40 + lado * 0.32 + Vector3.UP * 0.08, a + Vector3(0, -0.10, 0), 30.0, _gente["Ramón"], 13.0, de - eje * 0.34 + lado * 0.33 + Vector3.UP * 0.07)


## Los cuatro alrededor de la lata, desde afuera del reparo.
func _los_cuatro() -> void:
	var c := _brasas.position
	_cine.plano(c + Vector3(-2.35, 0.95, 0.75), c + Vector3(0.25, 0.42, -0.05), 44.0, c + Vector3(0, 0.4, 0), 14.0, c + Vector3(-3.1, 1.15, 1.0))


# --- 6. El viento para

func _se_calla() -> void:
	paso = Paso.FIN
	Sonidos.parar(&"viento_fuerte", 5.0)
	Sonidos.parar(&"llovizna", 4.0)
	var sosa := _gente["Sosa"]
	var martin := _gente["Martín"]
	await _pausa(3.6)
	_primer_plano("Sosa", "Ramón", 0.80, -0.62, 0.0, 30.0, 9.0)
	sosa.cara.gesto = "Miedo"
	sosa.cara.fuerza = 0.4
	sosa.cuerpo.torso = Vector3(-0.02, -0.1, 0)
	sosa.cuerpo.mirar(Vector3(-3.0, 1.0, -20.0), 3.6)
	await _pausa(2.6)
	for quien: String in ["Beto", "Ramón"]:
		_gente[quien].cuerpo.mirar(sosa, 3.0)
	_primer_plano("Martín", "Beto", 0.68, -0.62, 0.0, 27.0, 8.0, 0.14)
	martin.cara.gesto = "Miedo"
	martin.cara.fuerza = 0.45
	martin.cuerpo.manos("juntas", 1.0)
	await _pausa(1.0)
	martin.cuerpo.mirar(Vector3(-2.0, 1.1, -20.0), 3.2)
	await _pausa(3.4)
	_brasas.vivas = 0.0
	await _pantalla.cerrar_telon(0.25)
	terminado = true
	await _esperar(1.0)
	_seguir_en(SIGUE)


func _exit_tree() -> void:
	Sonidos.callar()
