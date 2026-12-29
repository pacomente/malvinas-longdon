class_name LosCompaneros
extends LaNocheCambia
## "Los que quedan", escena 5: "Los compañeros". Paró el fuego y los cuatro vuelven a encontrarse en el reparo donde empezó la noche.
## A cada uno le pega distinto: Beto, sordo, no para de hablar; Sosa cuenta y da tareas para que nadie se quede solo; Ramón no contesta. Hay que ir a buscarlo.
## La situación es del texto del autor. Los diálogos los escribió Claude.

enum Parte { SILENCIO, BETO, SOSA, RAMON, LATA, GRUPO, RADIO, FIN }

const LA_DECISION := "res://escenas/la_decision.tscn"
const EL_AMANECER := "res://escenas/el_amanecer.tscn"
const REPLIEGUE := "res://escenas/repliegue.tscn"
const DIA := "12 de junio de 1982, antes de que aclare"
## Martín al empezar, sentado en el fondo de su pozo; y él y Ramón, sentados en el borde de atrás de la trinchera (x, z).
const EN_EL_POZO := Vector2(0.10, 0.62)
const RAMON_AFUERA := Vector2(8.55, -2.05)
const AL_LADO := Vector2(7.72, -1.95)
## Adónde mira Ramón: la ladera por donde subieron.
const LADERA := Vector3(5.5, -3.0, -34.0)
## Del pozo al puesto de Ramón, por adentro de la trinchera.
const HASTA_RAMON: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.7, 0.2), Vector2(3.3, -1.3), Vector2(5.3, -1.3), Vector2(6.5, -2.8), Vector2(8.2, -3.5)]
## Los que levantan a los suyos: de a dos, con una camilla. Dónde empiezan (x, z), y para dónde caminan, en radianes.
const CAMILLEROS: Array[Vector3] = [Vector3(-7.5, -25.0, 1.62), Vector3(14.0, -35.0, -1.72), Vector3(-6.0, -46.0, 1.45)]
const PASO_CAMILLA := 0.62
const LARGO_CAMILLA := 2.15
const FUEGOS: Array[Vector3] = [Vector3(-26.0, -47.0, 1.0), Vector3(24.0, -58.0, 1.3)]
const CRATERES: Array[Vector3] = [Vector3(3.55, 1.9, 0.75), Vector3(-1.9, 6.6, 1.0), Vector3(5.9, -5.6, 1.1), Vector3(-3.2, -4.4, 1.2), Vector3(10.5, -8.0, 1.4), Vector3(1.2, -6.2, 0.9)]
## Del pozo al reparo.
const VUELTA: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.0, 1.2), Vector2(0.10, 2.75), Vector2(0.17, 3.15), Vector2(0.15, 4.0)]
## Cuántas veces hay que soplar, y cuánto queda prendido con cada una.
const SOPLIDOS: Array[float] = [0.08, 0.18, 0.32, 0.48]
## Cuánto se queda Martín al lado de Ramón sin decir nada.
const CALLADOS := 11.0

var parte := Parte.SILENCIO

var _sentarse := Gesto.new()
var _hablarle := Gesto.new()
var _fusil := Gesto.new()
var _quedarse := Gesto.new()
var _soplar := Gesto.new()
var _fusil_de_ramon: Node3D
var _tubo_en_el_suelo := Transform3D.IDENTITY
var _camillas: Array[Node3D] = []
## Lo que cada uno lleva en la mano: [quién, lado, cosa, corrida desde la muñeca].
var _llevan: Array[Array] = []


func _choques() -> Array[Array]:
	# Del reparo al pozo y por adentro de la trinchera hasta el puesto de Ramón
	return [[Vector3(-2.75, 0, 1), Vector3(1, 40, 24)], [Vector3(9.6, 0, 5.75), Vector3(11, 40, 11)], [Vector3(0, 0, 7.6), Vector3(24, 40, 1)], [Vector3(10.1, 0, -4), Vector3(1, 40, 14)], [Vector3(4, 0, -6.2), Vector3(24, 40, 1)]] as Array[Array]


func _contar() -> void:
	_preparar_lugar()
	await _silencio()
	await _los_que_llegaron()
	await _cuenta_de_sosa()
	await _ir_a_buscarlo()
	await _la_lata()
	await _para_los_cuatro()
	await _contesta_la_radio()


# --- El lugar

## Antes de que aclare: ni la noche del ataque ni el amanecer, que es de la escena 7. Gris, sin sombras y con bruma.
func _anochecer() -> void:
	($Clima as Clima).iluminar(Color(0.30, 0.34, 0.39), 0.35)
	for piedra: ShaderMaterial in ($Pedregal as Pedregal)._vestidas.values():
		piedra.set_shader_parameter("tinte", Vector3(0.58, 0.59, 0.61))
		piedra.set_shader_parameter("mojada", 0.85)
	var turba := suelo as ShaderMaterial
	turba.set_shader_parameter("tinte", Vector3(0.50, 0.49, 0.43))
	turba.set_shader_parameter("mojado", 0.9)
	var hoyos := PackedVector3Array(CRATERES)
	hoyos.resize(16)
	turba.set_shader_parameter("crateres", hoyos)
	(paredes as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.62, 0.60, 0.55))
	_aire.ambient_light_energy = 0.66
	_aire.background_energy_multiplier = 0.50
	_aire.fog_mode = Environment.FOG_MODE_DEPTH
	_aire.fog_depth_begin = 5.0
	_aire.fog_depth_end = 62.0
	_aire.fog_depth_curve = 0.75
	_aire.fog_density = 0.93
	_aire.fog_light_color = Color(0.205, 0.232, 0.265)
	_aire.fog_sky_affect = 0.75
	_aire.volumetric_fog_density = 0.006
	_luna.light_energy = 0.60
	_luna.rotation_degrees = Vector3(-34, 138, 0)
	_luna.light_color = Color(0.74, 0.83, 0.96)
	_luna.light_cull_mask = ~2


## De noche alcanzaba con la lata. Con el cielo gris, además, un relleno parejo: si no, las caras quedan en sombra debajo del casco.
func _poner_luces_de_cara() -> void:
	super()
	for donde: Vector3 in [Vector3(0.55, 1.95, 4.35), Vector3(2.0, 2.1, 4.35)]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.72, 0.80, 0.92)
		l.light_energy = 0.42
		l.omni_range = 3.6
		l.light_size = 0.8
		l.light_specular = 0.0
		l.light_volumetric_fog_energy = 0.0
		l.light_cull_mask = ~2
		add_child(l)
		l.position = donde


func _armar_reparo() -> void:
	# Del poncho queda atado un solo lado
	_toldo_lugar = Vector2(3.62, 5.62)
	_toldo_en = 0.98
	_toldo_giro = Vector3(-0.30, 0.42, -0.72)
	super()


func _preparar_lugar() -> void:
	_poner_gesto(_tapar, "Destapar las brasas", _brasas.position + Vector3.UP * 0.15, Vector3(0.7, 0.6, 0.7))
	_poner_gesto(_soplar, "Soplar", _brasas.position + Vector3.UP * 0.15, Vector3(0.7, 0.6, 0.7))
	_poner_gesto(_sentarse, "Sentarte con Beto", _piso(LUGARES["Martín"][0].x, LUGARES["Martín"][0].y, 0.4), Vector3(0.9, 1.0, 0.8))
	var pecho := _piso(RAMON_AFUERA.x, RAMON_AFUERA.y, 0.6)
	_poner_gesto(_hablarle, "Hablarle a Ramón", pecho, Vector3(0.9, 1.3, 0.8))
	_poner_gesto(_fusil, "Sacarle el fusil de las manos", pecho, Vector3(0.9, 1.3, 0.8))
	_poner_gesto(_quedarse, "Sentarte con él", _piso(AL_LADO.x, AL_LADO.y, 0.4), Vector3(0.7, 1.2, 0.9))
	# Del pozo se puede volver derecho, por entre las dos piedras
	_bulto_de_piedra = 0.45
	_chocar_piedras()
	_brasas.vivas = 0.02
	_poner_camilleros()
	for f in FUEGOS:
		var humo := Humareda.new()
		humo.alto = 38.0
		humo.ancho = 4.5 * f.z
		humo.color = Color(0.050, 0.052, 0.058, 0.42)
		add_child(humo)
		humo.position = _piso(f.x, f.y)


## Salieron a levantar a sus caídos. Se los ve chiquitos en la bruma: dos que caminan y, entre los dos, alguien tapado.
func _poner_camilleros() -> void:
	var lona := StandardMaterial3D.new()
	lona.albedo_color = Color(0.10, 0.11, 0.09)
	lona.roughness = 1.0
	for c in CAMILLEROS:
		var camilla := Node3D.new()
		add_child(camilla)
		for adelante: float in [1.0, 0.0]:
			var cuerpo := Britanico.MODELO.instantiate()
			cuerpo.set_script(preload("res://scripts/soldado.gd"))
			cuerpo.set("arma_inicial", "l1a1")
			var s := cuerpo as Soldado
			camilla.add_child(s)
			s.name = "Adelante" if adelante > 0.0 else "Atras"
			s.position.z = LARGO_CAMILLA * (adelante - 0.5)
			s.mover("Caminar", PASO_CAMILLA / 1.45)
			s.poner_arma("nada")
		var tela := CapsuleMesh.new()
		tela.radius = 0.21
		tela.height = 1.75
		var bulto := MeshInstance3D.new()
		bulto.name = "Bulto"
		bulto.mesh = tela
		bulto.material_override = lona
		bulto.rotation.x = PI / 2.0
		bulto.scale = Vector3(1.05, 1.0, 0.62)
		bulto.position.y = 0.84
		camilla.add_child(bulto)
		for lado: float in [-0.27, 0.27]:
			var palo := CylinderMesh.new()
			palo.top_radius = 0.02
			palo.bottom_radius = 0.02
			palo.height = LARGO_CAMILLA + 0.1
			palo.material = lona
			var p := MeshInstance3D.new()
			p.mesh = palo
			p.rotation.x = PI / 2.0
			p.position = Vector3(lado, 0.76, 0)
			camilla.add_child(p)
		_camillas.append(camilla)
	_traer_camilleros()


## Los pone donde se los ve desde el puesto de Ramón: caminan sin parar, y si no ya se habrían ido.
func _traer_camilleros() -> void:
	for i in _camillas.size():
		_camillas[i].position = _piso(CAMILLEROS[i].x, CAMILLEROS[i].y)
		_camillas[i].rotation.y = CAMILLEROS[i].z


func _process(delta: float) -> void:
	super(delta)
	if not is_inside_tree():
		return
	for c in _camillas:
		var va := c.global_position + c.global_basis.z * PASO_CAMILLA * delta
		c.global_position = Vector3(va.x, lerpf(c.global_position.y, suelo_en(va.x, va.z), 1.0 - exp(-4.0 * delta)), va.z)


## Cada uno como lo dejó la noche.
func _ocupar_lugares() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	# Con el cielo ya gris el vapor se ve mucho más que de noche, y les tapaba la boca al hablar
	for quien: Interprete in _gente.values():
		quien.vapor = 0.007
	for i: Interprete in _gente.values():
		i.poner_red()
		i.cuerpo.tirita = 0.55
		i.cara.fuerza = 0.45
	_mudar(martin, EN_EL_POZO, Vector2(0.02, -0.4))
	martin.cuerpo.manos("abierta", 0.0)
	martin.cuerpo.torso = Vector3(0.18, 0, 0)
	martin.cuerpo.mirar(martin.global_transform * Vector3(0.0, 0.45, 0.42))
	martin.cuerpo.movimiento = "Llora"
	martin.cuerpo.manias = false
	martin.cara.gesto = "Miedo"
	# Beto habla con las manos: no se queda quieto
	beto.cuerpo.manos("frotar", 0.0)
	beto.cuerpo.torso = Vector3(0.10, 0, 0)
	beto.cuerpo.movimiento = "ParadoSin_1"
	beto.cuerpo.enfasis = 1.4
	beto.cuerpo.vida = 1.25
	beto.cuerpo.mirar(_brasas)
	beto.cara.gesto = "Miedo"
	# Sosa ordena cargadores para tener algo que hacer
	sosa.cuerpo.manos("juntas", 0.0)
	sosa.cuerpo.torso = Vector3(0.20, 0, 0)
	sosa.cuerpo.movimiento = "Escucha"
	sosa.cuerpo.mirar(sosa.global_transform * Vector3(0.05, 0.4, 0.5))
	sosa.cuerpo.tirita = 0.9
	sosa.cara.gesto = "Enojo"
	sosa.cara.fuerza = 0.20
	# Ramón no está en ningún lado: mira la ladera y no parpadea casi
	_mudar(ramon, RAMON_AFUERA, Vector2(LADERA.x, LADERA.z))
	ramon.cuerpo.movimiento = "Llora"
	ramon.cuerpo.vida = 0.18
	ramon.cuerpo.manias = false
	ramon.cuerpo.tirita = 0.25
	ramon.cuerpo.respira = 9.0
	ramon.cuerpo.torso = Vector3(0.16, 0, 0)
	ramon.cuerpo.mirar(LADERA)
	ramon.cara.gesto = "Triste"
	ramon.cara.fuerza = 0.25
	_poner_fusil_de_ramon()
	_volcar_radio()
	for i: Interprete in _gente.values():
		i.cuerpo.asentar()
	for i in 3:
		await get_tree().process_frame


## Lo sienta en otro lado, mirando para ese punto.
func _mudar(quien: Interprete, donde: Vector2, hacia: Vector2) -> void:
	quien.position = _piso(donde.x, donde.y)
	var d := hacia - donde
	quien.rotation.y = atan2(d.x, d.y)


func _al_reparo(quien: String) -> void:
	_mudar(_gente[quien], LUGARES[quien][0], LUGARES[quien][1])


## El fusil parado entre las rodillas, agarrado con las dos manos.
func _poner_fusil_de_ramon() -> void:
	var ramon := _gente["Ramón"]
	if not _fusil_de_ramon:
		_fusil_de_ramon = Caminante.FUSIL.instantiate() as Node3D
		add_child(_fusil_de_ramon)
		_fusiles[2].hide()
	var arriba := (ramon.global_basis * Vector3(0.27, 1.0, -0.10)).normalized()
	var costado := arriba.cross(ramon.global_basis.z).normalized()
	_fusil_de_ramon.global_transform = Transform3D(Basis(costado, arriba.cross(costado), arriba).orthonormalized(), ramon.global_transform * Vector3(0.0, 0.42, 0.36))
	_agarrar_el_fusil(0.0)


func _agarrar_el_fusil(segundos: float) -> void:
	var ramon := _gente["Ramón"]
	for lado: String in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		var eje := _fusil_de_ramon.global_basis.z.normalized()
		var en := _fusil_de_ramon.global_position + eje * (0.20 if lado == "l" else 0.03)
		var b := ramon.global_basis
		ramon.cuerpo.tocar(lado, en + b * Vector3(s * 0.045, -0.01, -0.085), b * Vector3(-s * 0.35, 0.12, 1.0), b * Vector3(-s, -0.1, -0.2), segundos, 0.88)


## La radio quedó de costado, con el tubo tirado al lado.
func _volcar_radio() -> void:
	_radio.position = _piso(1.98, 3.36, 0.10)
	_radio.rotation = Vector3(-0.10, 0.85, 1.42)
	_tubo_en_el_suelo = Transform3D(Basis.from_euler(Vector3(1.45, 0.5, 0.2)), _piso(1.80, 3.62, 0.035))
	_soltar_el_tubo()


func _soltar_el_tubo() -> void:
	_tubo.global_transform = _tubo_en_el_suelo
	_tender_cable()


## Una cosa chica que va con la mano de alguien, corrida desde la muñeca.
func _dar_en_la_mano(quien: String, lado: String, cosa: Node3D, corrida: Vector3) -> void:
	if not cosa.is_inside_tree():
		add_child(cosa)
	_llevan = _llevan.filter(func(l: Array) -> bool: return l[2] != cosa)
	_llevan.append([quien, lado, cosa, corrida])
	var cuerpo := _gente[quien].cuerpo
	if not cuerpo.acomodado.is_connected(_llevar_cosas.bind(quien)):
		cuerpo.acomodado.connect(_llevar_cosas.bind(quien))


func _llevar_cosas(quien: String) -> void:
	for l in _llevan:
		if l[0] == quien:
			var m := _gente[quien].cuerpo.muneca(l[1])
			(l[2] as Node3D).global_transform = Transform3D(m.basis.orthonormalized(), m.origin).translated_local(l[3])


## Hay varios en el mismo lugar: el que no toca, no se interpone.
func _poner_gesto(g: Gesto, cartel: String, donde: Vector3, medida: Vector3) -> void:
	super(g, cartel, donde, medida)
	g.collision_layer = 0


func _hacer(g: Gesto) -> void:
	g.collision_layer = 2
	await super(g)
	g.collision_layer = 0


# --- 1. El silencio

func _silencio() -> void:
	parte = Parte.SILENCIO
	var martin := _gente["Martín"]
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	Sonidos.bucle(&"viento_suave", 4.0)
	await _pausa(1.6)
	_cine.plano(_piso(-3.4, 2.6, 1.55), _piso(2.4, -4.0, 0.1), 46.0, _piso(0, 0, 0.5), 13.0, _piso(-2.7, 2.2, 1.45))
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	await _pantalla.abrir_telon(3.0 if not _apurado else 0.1)
	_subtitular(DIA)
	await _pausa(5.0)
	_subtitular("")
	await _pausa(1.6)
	# Las manos que no paran
	Sonidos.bucle(&"respira_temblando", 3.0)
	var b := martin.global_basis
	var manos := martin.global_transform * Vector3(0.0, 0.50, 0.33)
	martin.cuerpo.tirita = 1.0
	_cine.plano(manos + b * Vector3(0.34, 0.30, 0.42), manos, 34.0, manos, 9.0, manos + b * Vector3(0.28, 0.27, 0.38))
	await _pausa(3.4)
	martin.cuerpo.manos("juntas", 1.4)
	await _pausa(2.4)
	_primer_plano("Martín", martin.ojos() + b * Vector3(0.0, -0.1, 3.0), 0.86, 0.55, 0.02, 32.0, 10.0)
	martin.cuerpo.mirar(martin.global_transform * Vector3(-0.6, 0.9, 3.0), 1.8)
	await _pausa(3.2)
	await _decir("co_llama_1")
	martin.cuerpo.mirar(_gente["Sosa"].ojos(), 2.4)
	await _pausa(1.6)
	await _pantalla.cerrar_telon(0.4)
	_apurado = false
	_ser_martin(Vector2(0.0, 0.10), Vector3(0.3, -0.35, -2.0))
	_jugador.altura_ojos = 0.70
	await _pantalla.abrir_telon(0.6)
	_jugador.girar_hacia(_gente["Sosa"].ojos())
	create_tween().tween_property(_jugador, "altura_ojos", 1.5, 1.9).set_trans(Tween.TRANS_SINE)
	await _esperar(1.5)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Volvé al reparo, atrás del pozo")


# --- 2. Beto

func _los_que_llegaron() -> void:
	parte = Parte.BETO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var sosa := _gente["Sosa"]
	while _jugador.global_position.distance_to(beto.global_position) > 3.0 and not _jugador.global_position.z > 3.0:
		await get_tree().process_frame
	beto.cuerpo.mirar(_jugador.camara(), 3.2)
	beto.cuerpo.mano("r", "abierta", 0.6)
	beto.cara.gesto = "Sonrisa"
	beto.cara.gesto_al_hablar = "Sonrisa"
	beto.cara.fuerza = 0.5
	_dialogo.empezar("co_llega_1")
	_pantalla.mostrar_objetivo("Sentate con Beto y con Sosa")
	await _hacer(_sentarse)
	await _pasar_a_la_escena()
	_al_reparo("Martín")
	martin.show()
	martin.cuerpo.torso = Vector3(0.12, 0, 0)
	martin.cuerpo.tirita = 0.6
	martin.cuerpo.manos("juntas", 0.0)
	martin.cuerpo.mirar(beto)
	beto.cuerpo.mirar(martin)
	beto.cuerpo.manos("rodillas", 0.0)
	_asentar_a_todos()
	_de_a_dos()
	await _pantalla.abrir_telon(0.7)
	await _pausa(1.2)
	beto.cuerpo.mano("l", "oreja", 0.8)
	await _pausa(0.5)
	await _decir("co_beto_1")
	# Sosa lo mira: se lo oye hasta el pueblo
	sosa.cuerpo.mirar(beto, 4.0)
	await _pausa(0.5)
	_primer_plano("Martín", "Beto", 0.82, -0.62, 0.03, 30.0)
	martin.cara.gesto = "Sonrisa"
	martin.cara.gesto_al_hablar = "Sonrisa"
	martin.cara.fuerza = 0.28
	await _pausa(0.8)
	await _decir("co_beto_2")
	_primer_plano("Beto", "Martín", 0.80, 0.62, 0.02, 30.0)
	beto.cuerpo.torso = Vector3(0.26, 0.10, 0)
	sosa.cuerpo.mirar(sosa.global_transform * Vector3(0.05, 0.4, 0.5), 2.0)
	await _pausa(0.7)
	await _decir("co_beto_3")
	await _pausa(0.4)
	_sobre_el_hombro()
	await _decir("co_beto_4")
	beto.cuerpo.mano("l", "juntas", 1.0)
	beto.cuerpo.mano("r", "abierta", 0.9)
	await _pausa(0.6)
	await _decir("co_beto_5")
	await _pausa(0.5)
	# Lo que le llega a Beto: la boca que se mueve, y nada más
	Sonidos.ensordecer(5.2)
	Sonidos.parar(&"respira_temblando", 0.2)
	_primer_plano("Martín", "Beto", 0.74, -0.40, 0.0, 27.0, 9.0, 0.16)
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = "Triste"
	martin.cara.fuerza = 0.35
	await _pausa(1.9)
	await _decir("co_beto_6")
	await _pausa(1.0)
	_primer_plano("Beto", "Martín", 0.76, 0.62, 0.02, 28.0, 14.0, 0.14)
	beto.cara.fuerza = 0.65
	await _pausa(1.0)
	await _decir("co_beto_7")
	await _pausa(1.2)
	# La sonrisa se le va, y él no se da cuenta
	beto.cara.gesto = "Triste"
	beto.cara.gesto_al_hablar = "Triste"
	beto.cara.fuerza = 0.5
	beto.cuerpo.mirar(_brasas, 1.4)
	beto.cuerpo.manos("juntas", 1.4)
	await _pausa(1.8)
	beto.cuerpo.mirar(martin, 2.4)
	await _decir("co_beto_8")
	await _pausa(1.6)


## Se corta a negro y la cámara deja de ser los ojos de Martín.
func _pasar_a_la_escena() -> void:
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	await _pantalla.cerrar_telon(0.5)
	_apurado = false
	if _dialogo.activo():
		_dialogo.cortar()
	($Pantalla/Punto as Control).hide()
	_cine.cerrar_franjas(true, true)


func _asentar_a_todos() -> void:
	for i: Interprete in _gente.values():
		i.cuerpo.asentar()


# --- 3. Sosa cuenta

func _cuenta_de_sosa() -> void:
	parte = Parte.SOSA
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var sosa := _gente["Sosa"]
	_primer_plano("Sosa", sosa.global_transform * Vector3(0.0, 0.7, 1.6), 0.88, 0.45, 0.0, 32.0, 11.0)
	sosa.cara.gesto_al_hablar = ""
	await _pausa(1.6)
	await _decir("co_falta_1")
	martin.cuerpo.mirar(sosa, 2.6)
	await _pausa(0.4)
	_primer_plano("Martín", "Sosa", 0.82, 0.55, 0.02, 30.0)
	martin.cara.fuerza = 0.25
	await _pausa(0.7)
	await _decir("co_falta_2")
	await _pausa(0.4)
	_primer_plano("Sosa", "Martín", 0.80, -0.5, 0.0, 29.0, 13.0, 0.14)
	sosa.cuerpo.mirar(martin, 2.6)
	sosa.cuerpo.torso = Vector3(0.12, -0.08, 0)
	sosa.cara.gesto = "Triste"
	sosa.cara.fuerza = 0.35
	await _pausa(1.4)
	sosa.cuerpo.mano("r", "abierta", 0.9)
	await _decir("co_falta_3")
	beto.cuerpo.mirar(sosa, 2.4)
	sosa.cuerpo.mano("r", "rodillas", 1.2)
	await _pausa(1.0)
	_los_cuatro()
	martin.cuerpo.torso = Vector3(0.26, 0, 0)
	await _pausa(0.7)
	await _decir("co_falta_4")
	await _pausa(0.5)
	_primer_plano("Sosa", "Martín", 0.78, -0.5, 0.0, 29.0)
	await _decir("co_falta_5")
	await _pausa(0.8)


# --- 4. Ramón

func _ir_a_buscarlo() -> void:
	parte = Parte.RAMON
	await _pantalla.cerrar_telon(0.4)
	_apurado = false
	_ser_martin(Vector2(0.10, 4.2), Vector3(0.1, 1.0, 2.2))
	_jugador.altura_ojos = 1.0
	_se_ocupan()
	await _pantalla.abrir_telon(0.5)
	create_tween().tween_property(_jugador, "altura_ojos", 1.5, 1.4).set_trans(Tween.TRANS_SINE)
	await _esperar(0.8)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Buscá a Ramón: está en la otra punta de la trinchera")
	Sonidos.bucle(&"viento_fuerte", 9.0)
	Sonidos.parar(&"respira_temblando", 5.0)
	await _hacer(_hablarle)
	await _no_contesta()
	await _hacer(_fusil)
	await _sacarle_el_fusil()
	await _hacer(_quedarse)
	await _al_lado_de_ramon()


## Mientras Martín va y viene, cada uno sigue con lo suyo.
func _se_ocupan() -> void:
	var beto := _gente["Beto"]
	var sosa := _gente["Sosa"]
	beto.cuerpo.manos("abrazo", 1.0)
	beto.cuerpo.mirar(_brasas)
	sosa.cuerpo.manos("juntas", 1.0)
	sosa.cuerpo.mirar(sosa.global_transform * Vector3(0.05, 0.4, 0.5))


func _no_contesta() -> void:
	var ramon := _gente["Ramón"]
	_jugador.libre = false
	_traer_camilleros()
	_pantalla.mostrar_objetivo("")
	_jugador.girar_hacia(ramon.ojos())
	await _esperar(0.9)
	_dialogo.empezar("co_solo_1")
	await _callarse(2.6)
	_dialogo.empezar("co_solo_2")
	await _callarse(1.2)
	# Lo atraviesa con la mirada. Hay que darse vuelta para ver qué mira
	_jugador.girar_hacia(_en_la_ladera())
	await _esperar(4.6)
	_jugador.girar_hacia(ramon.ojos() + Vector3.DOWN * 0.25)
	await _esperar(1.0)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Sacale el fusil, despacio")


## Espera a que termine la charla, y un rato más.
func _callarse(segundos: float) -> void:
	while _dialogo.activo():
		await get_tree().process_frame
	await _esperar(segundos)


## Los dedos se le abren de a uno. Él sigue mirando para adelante.
func _sacarle_el_fusil() -> void:
	var ramon := _gente["Ramón"]
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_jugador.girar_hacia(_fusil_de_ramon.global_position + Vector3.UP * 0.15)
	_dialogo.empezar("co_fusil_1")
	await _esperar(1.4)
	var agarrado := _fusil_de_ramon.global_transform
	# Tira y no lo suelta
	var tira := func(k: float) -> void:
		_fusil_de_ramon.global_transform = agarrado.translated(ramon.global_basis.z * 0.035 * k)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_method(tira, 0.0, 1.0, 0.7)
	t.tween_method(tira, 1.0, 0.1, 0.5)
	await t.finished
	await _callarse(1.0)
	ramon.cuerpo.mano("l", "falda", 1.9)
	await _esperar(1.1)
	ramon.cuerpo.mano("r", "falda", 1.9)
	await _esperar(0.7)
	var va := create_tween().set_trans(Tween.TRANS_SINE)
	va.tween_property(_fusil_de_ramon, "global_position", agarrado.origin + ramon.global_basis * Vector3(-0.55, -0.28, 0.35), 1.3)
	va.parallel().tween_property(_fusil_de_ramon, "rotation:z", _fusil_de_ramon.rotation.z + 0.5, 1.3)
	await va.finished
	_fusil_de_ramon.hide()
	_jugador.girar_hacia(ramon.ojos())
	await _esperar(1.2)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("No lo dejes solo")


## Martín se sienta al lado y no dice nada: recién ahí Ramón habla.
func _al_lado_de_ramon() -> void:
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	await _pasar_a_la_escena()
	_mudar(martin, AL_LADO, Vector2(LADERA.x - 1.0, LADERA.z))
	martin.show()
	martin.cuerpo.manos("rodillas", 0.0)
	martin.cuerpo.torso = Vector3(0.12, 0, 0)
	martin.cuerpo.tirita = 0.4
	martin.cuerpo.mirar(LADERA)
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = "Triste"
	martin.cara.fuerza = 0.30
	ramon.cuerpo.asentar()
	martin.cuerpo.asentar()
	var luz := _luz_de_la_trinchera()
	_traer_camilleros()
	_de_espaldas()
	await _pantalla.abrir_telon(1.0)
	await _pausa(CALLADOS * 0.55)
	_los_dos_de_frente()
	await _pausa(CALLADOS * 0.25)
	martin.cuerpo.mirar(ramon, 1.6)
	await _pausa(CALLADOS * 0.20)
	martin.cuerpo.mirar(LADERA, 1.6)
	_primer_plano("Ramón", LADERA, 0.84, -0.48, 0.0, 30.0, 14.0, 0.14)
	ramon.cara.gesto_al_hablar = "Triste"
	await _pausa(2.0)
	await _decir("co_lado_1")
	await _pausa(0.6)
	# Lo que miran
	_cine.plano(_piso(8.1, -2.6, 1.35), _en_la_ladera(), 24.0, _en_la_ladera(), 11.0, _piso(8.1, -2.9, 1.35))
	await _pausa(1.8)
	await _decir("co_lado_2")
	await _pausa(2.6)
	_primer_plano("Ramón", LADERA, 0.76, -0.40, 0.0, 28.0, 18.0, 0.16)
	ramon.cara.fuerza = 0.45
	await _pausa(1.4)
	await _decir("co_lado_3")
	await _pausa(2.0)
	ramon.cuerpo.tirita = 0.8
	ramon.cuerpo.respira = 20.0
	ramon.cara.fuerza = 0.8
	ramon.cuerpo.mirar(ramon.global_transform * Vector3(0.0, 0.35, 0.6), 1.2)
	await _decir("co_lado_4")
	await _pausa(1.6)
	_los_dos_de_frente()
	martin.cuerpo.mirar(ramon, 1.8)
	await _pausa(1.2)
	# Una mano en el hombro. No hay nada para decirle
	var hombro := ramon.cuerpo.hueso("upperarm_l").origin
	martin.cuerpo.tocar("r", hombro + Vector3(-0.13, 0.05, 0.05), Vector3(1.0, 0.15, -0.1), Vector3(0.3, -0.9, -0.3), 1.6, 0.25)
	await _pausa(3.4)
	await _decir("co_lado_5")
	await _pausa(1.2)
	_de_espaldas()
	await _pausa(4.0)
	await _pantalla.cerrar_telon(1.0)
	luz.queue_free()


func _en_la_ladera() -> Vector3:
	return _camillas[0].global_position + Vector3.UP * 0.9


func _luz_de_la_trinchera() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(0.60, 0.72, 0.92)
	l.light_energy = 0.9
	l.omni_range = 5.5
	l.light_size = 0.4
	l.light_specular = 0.1
	l.light_volumetric_fog_energy = 0.0
	l.light_cull_mask = ~2
	add_child(l)
	l.position = _piso(7.2, -4.6, 1.9)
	return l


## Los dos de espaldas, y adelante la ladera con los que levantan a los suyos.
func _de_espaldas() -> void:
	var medio := (_gente["Martín"].ojos() + _gente["Ramón"].ojos()) * 0.5
	_cine.plano(medio + Vector3(0.35, 0.30, 2.25), medio + Vector3(-0.25, -0.10, -4.0), 44.0, medio, 15.0, medio + Vector3(0.20, 0.24, 1.95))


func _los_dos_de_frente() -> void:
	var medio := (_gente["Martín"].ojos() + _gente["Ramón"].ojos()) * 0.5
	_cine.plano(medio + Vector3(-0.55, 0.02, -1.85), medio + Vector3(0.0, -0.18, 0.0), 40.0, medio, 13.0, medio + Vector3(-0.40, 0.02, -1.65))


# --- 5. La lata

func _la_lata() -> void:
	parte = Parte.LATA
	_apurado = false
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	Sonidos.parar(&"viento_fuerte", 4.0)
	_brasas.vivas = 0.02
	# Vino. Pero no está
	_al_reparo("Ramón")
	ramon.cuerpo.manos("falda", 0.0)
	ramon.cuerpo.torso = Vector3(0.20, 0, 0.05)
	ramon.cuerpo.mirar(ramon.global_transform * Vector3(0.1, 0.25, 0.9))
	ramon.cuerpo.tirita = 0.5
	ramon.cuerpo.respira = 11.0
	ramon.cara.gesto = "Triste"
	ramon.cara.fuerza = 0.35
	beto.cuerpo.manos("abrazo", 0.0)
	beto.cuerpo.mirar(ramon)
	beto.cara.gesto = "Miedo"
	beto.cara.fuerza = 0.35
	sosa.cuerpo.manos("juntas", 0.0)
	sosa.cuerpo.mirar(ramon)
	_asentar_a_todos()
	_ser_martin(Vector2(0.70, 4.62), ramon.ojos() + Vector3.DOWN * 0.1)
	await _esperar(0.4)
	await _pantalla.abrir_telon(1.0)
	await _esperar(1.8)
	sosa.cuerpo.mirar(_jugador.camara(), 2.4)
	_jugador.girar_hacia(sosa.ojos())
	await _esperar(0.8)
	_dialogo.empezar("co_lata_1")
	await _callarse(0.2)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Destapá la lata")
	await _hacer(_tapar)
	Sonidos.tocar_en(&"tierra_cayendo", _brasas.position)
	create_tween().tween_property(_brasas, "vivas", 0.06, 1.0)
	await _esperar(1.0)
	_dialogo.empezar("co_lata_2")
	_pantalla.mostrar_objetivo("Soplá, despacio")
	for cuanto in SOPLIDOS:
		await _hacer(_soplar)
		await _avivar(cuanto)
	_pantalla.mostrar_objetivo("")
	_jugador.libre = false
	for i: Interprete in [beto, sosa]:
		i.cuerpo.mirar(_brasas, 2.0)
	beto.cuerpo.manos("brasas", 1.4)
	_jugador.girar_hacia(beto.ojos())
	beto.cara.gesto = "Sonrisa"
	beto.cara.gesto_al_hablar = "Sonrisa"
	beto.cara.fuerza = 0.35
	await _esperar(1.4)
	_dialogo.empezar("co_lata_3")
	await _callarse(1.2)


## Un soplido: la brasa se enciende, se pasa y se queda un poco más viva que antes.
func _avivar(cuanto: float) -> void:
	var ojos := _jugador.camara()
	Aliento.soplar(self, ojos.global_position + Vector3.DOWN * 0.08 - ojos.global_basis.z * 0.12, (_brasas.position - ojos.global_position).normalized(), 0.05)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_brasas, "vivas", minf(cuanto * 1.7, 1.0), 0.7).set_delay(0.25)
	t.tween_property(_brasas, "vivas", cuanto, 0.9)
	await t.finished


# --- 6. Para los cuatro

func _para_los_cuatro() -> void:
	parte = Parte.GRUPO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	await _pasar_a_la_escena()
	_brasas.vivas = SOPLIDOS[-1]
	_al_reparo("Martín")
	martin.show()
	martin.cuerpo.manos("brasas", 0.0)
	martin.cuerpo.torso = Vector3(0.14, 0, 0)
	martin.cuerpo.mirar(_brasas)
	martin.cuerpo.manias = true
	martin.cara.gesto = "Frio"
	martin.cara.gesto_al_hablar = ""
	martin.cara.fuerza = 0.3
	sosa.cuerpo.manos("juntas", 0.0)
	sosa.cuerpo.mirar(sosa.global_transform * Vector3(0.0, 0.42, 0.4))
	sosa.cara.gesto = ""
	_asentar_a_todos()
	var galletas := _partir_galleta()
	_los_cuatro()
	await _pantalla.abrir_telon(0.9)
	await _pausa(3.4)
	_primer_plano("Sosa", _brasas.position + Vector3.UP * 0.5, 0.84, 0.30, -0.06, 34.0, 10.0)
	sosa.cuerpo.mano("r", "abierta", 1.1)
	await _pausa(1.6)
	sosa.cuerpo.mirar(martin, 2.2)
	await _decir("co_pan_1")
	var suya := sosa.cuerpo.muneca("r").origin
	var b := sosa.global_basis
	_cine.plano(suya + b * Vector3(0.10, 0.35, 0.40), suya + b * Vector3(0, 0, 0.05), 32.0, suya, 8.0, suya + b * Vector3(0.08, 0.31, 0.36))
	await _pausa(2.4)
	_primer_plano("Beto", "Sosa", 0.80, -0.55, 0.02, 30.0)
	beto.cuerpo.mirar(sosa, 3.0)
	beto.cara.gesto = "Sonrisa"
	beto.cara.fuerza = 0.4
	await _pausa(0.9)
	await _decir("co_pan_2")
	_primer_plano("Sosa", "Beto", 0.92, 0.5, 0.0, 34.0)
	sosa.cuerpo.mirar(beto, 2.6)
	await _pausa(0.8)
	await _decir("co_pan_3")
	await _pausa(0.6)
	# El pedazo de Ramón, en la mano abierta. No lo come
	_repartir(galletas)
	ramon.cuerpo.mano("r", "abierta", 0.0)
	ramon.cuerpo.asentar()
	var mano := ramon.cuerpo.muneca("r").origin
	_ver_la_mano(mano)
	await _pausa(3.6)
	_primer_plano("Beto", _brasas.position + Vector3.UP * 0.5, 0.92, 0.95, 0.0, 32.0, 8.0)
	beto.cuerpo.mano("r", "nariz", 1.1)
	beto.cuerpo.mirar(ramon, 1.8)
	beto.cara.gesto = "Triste"
	await _pausa(3.0)
	await _las_reglas()
	await _el_frio()


func _ver_la_mano(mano: Vector3) -> void:
	var b := _gente["Ramón"].global_basis
	var centro := mano + b * Vector3(0.0, 0.02, 0.07)
	_cine.plano(centro + b * Vector3(0.10, 0.40, 0.34), centro, 32.0, centro, 9.0, centro + b * Vector3(0.08, 0.36, 0.30))


## La galleta en cuatro: un pedazo para cada uno.
func _partir_galleta() -> Array[MeshInstance3D]:
	var masa := StandardMaterial3D.new()
	# Tostada despareja, y del color de la masa: con la luz de la lata, una textura de tierra la dejaba negra
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.05
	var tostado := Gradient.new()
	tostado.colors = PackedColorArray([Color(0.62, 0.42, 0.22), Color(0.95, 0.78, 0.50)])
	var manchas := NoiseTexture2D.new()
	manchas.width = 128
	manchas.height = 128
	manchas.noise = ruido
	manchas.color_ramp = tostado
	masa.albedo_texture = manchas
	masa.roughness = 1.0
	masa.metallic_specular = 0.1
	var pedazos: Array[MeshInstance3D] = []
	for i in 4:
		var forma := BoxMesh.new()
		forma.size = Vector3(0.030, 0.009, 0.030)
		forma.material = masa
		var p := MeshInstance3D.new()
		p.mesh = forma
		pedazos.append(p)
		_dar_en_la_mano("Sosa", "r", p, _palma("Sosa", "r") + Vector3((i % 2) * 0.032 - 0.016, 0, (i / 2) * 0.032 - 0.016))
	return pedazos


## Dónde queda el hueco de la mano, visto desde la muñeca. despega: a cuánto de la palma, en metros.
func _palma(quien: String, lado: String, despega := 0.030) -> Vector3:
	var m := _mano_abierta(quien, lado)
	return m.x * 0.85 + m.y.normalized() * despega


## Los ejes de la mano, vistos desde la muñeca: x hacia los nudillos (y tan largo como la palma), y hacia donde mira la palma, z de costado.
func _mano_abierta(quien: String, lado: String) -> Basis:
	var e := _gente[quien].cuerpo.get_skeleton()
	var reposo := e.get_bone_global_rest(e.find_bone("hand_" + lado))
	var dedos := e.get_bone_global_rest(e.find_bone("middle_01_" + lado)).origin - reposo.origin
	var costado := e.get_bone_global_rest(e.find_bone("index_01_" + lado)).origin - e.get_bone_global_rest(e.find_bone("pinky_01_" + lado)).origin
	var afuera: Vector3 = (dedos.cross(costado) * Actuacion.LADOS[lado]).normalized()
	var a_la_muneca := reposo.basis.orthonormalized().inverse()
	return Basis(a_la_muneca * dedos, a_la_muneca * afuera, a_la_muneca * dedos.cross(afuera).normalized())


func _repartir(pedazos: Array[MeshInstance3D]) -> void:
	for i in 4:
		var de: String = ["Ramón", "Beto", "Martín", "Sosa"][i]
		_dar_en_la_mano(de, "r", pedazos[i], _palma(de, "r"))


func _las_reglas() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	_primer_plano("Sosa", _brasas.position + Vector3.UP * 0.5, 0.86, -0.42, 0.0, 31.0, 18.0, 0.18)
	sosa.cuerpo.torso = Vector3(0.20, 0, 0)
	sosa.cuerpo.mano("r", "juntas", 1.0)
	sosa.cuerpo.mirar(martin, 2.4)
	sosa.cara.gesto = "Enojo"
	sosa.cara.gesto_al_hablar = "Enojo"
	sosa.cara.fuerza = 0.18
	martin.cuerpo.mirar(sosa, 2.4)
	beto.cuerpo.mirar(sosa, 2.4)
	await _pausa(1.2)
	sosa.cuerpo.mano("l", "abierta", 0.9)
	await _decir("co_regla_1")
	await _pausa(0.5)
	sosa.cuerpo.mirar(beto, 2.4)
	await _decir("co_regla_2")
	sosa.cuerpo.mano("l", "juntas", 1.0)
	await _pausa(0.9)
	_los_cuatro()
	sosa.cuerpo.mirar(martin, 2.4)
	await _pausa(1.0)
	await _decir("co_regla_3")
	_primer_plano("Martín", "Sosa", 0.78, 0.55, 0.01, 28.0, 10.0)
	martin.cuerpo.mirar(_brasas, 1.6)
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = "Triste"
	martin.cara.fuerza = 0.4
	await _pausa(2.0)
	await _decir("co_regla_4")
	await _pausa(0.8)
	# A Beto no hace falta preguntarle
	_primer_plano("Beto", "Sosa", 0.78, -0.55, 0.01, 28.0, 10.0)
	beto.cuerpo.mano("r", "juntas", 1.0)
	beto.cara.gesto_al_hablar = "Triste"
	await _pausa(1.2)
	await _decir("co_regla_5")
	await _pausa(0.8)
	_hombro_de_sosa()
	_poste.hide()
	sosa.cuerpo.mirar(ramon, 2.2)
	await _pausa(1.0)
	await _decir("co_regla_6")
	for i: Interprete in [martin, beto]:
		i.cuerpo.mirar(ramon, 1.6)
	await _pausa(3.0)
	_primer_plano("Ramón", _brasas.position, 0.76, 0.40, -0.03, 28.0, 10.0, 0.14)
	await _pausa(3.8)
	_poste.show()
	_primer_plano("Sosa", "Ramón", 0.78, -0.62, 0.01, 29.0)
	sosa.cara.gesto = "Triste"
	sosa.cara.gesto_al_hablar = "Triste"
	sosa.cara.fuerza = 0.35
	await _pausa(1.4)
	await _decir("co_regla_7")
	await _pausa(1.4)


## Al que los sostiene a todos también le tiemblan las manos.
func _el_frio() -> void:
	var martin := _gente["Martín"]
	var sosa := _gente["Sosa"]
	sosa.cuerpo.tirita = 1.0
	sosa.cuerpo.manos("juntas", 0.8)
	sosa.cuerpo.mirar(_brasas, 1.4)
	martin.cuerpo.mirar(sosa.cuerpo.muneca("l").origin, 1.8)
	var manos := (sosa.cuerpo.muneca("l").origin + sosa.cuerpo.muneca("r").origin) * 0.5
	var b := sosa.global_basis
	_cine.plano(manos + b * Vector3(0.30, 0.22, 0.55), manos + Vector3.UP * 0.02, 30.0, manos, 9.0, manos + b * Vector3(0.25, 0.19, 0.48))
	Sonidos.bucle(&"respira_temblando", 2.0)
	await _pausa(3.4)
	_primer_plano("Martín", "Sosa", 0.80, 0.55, 0.01, 29.0)
	await _pausa(0.8)
	await _decir("co_frio_1")
	sosa.cuerpo.manos("abrazo", 0.6)
	await _pausa(0.3)
	_primer_plano("Sosa", "Martín", 0.78, -0.5, 0.0, 28.0, 10.0)
	await _pausa(1.2)
	await _decir("co_frio_2")
	await _pausa(0.6)
	sosa.cuerpo.mirar(martin, 1.8)
	await _pausa(0.9)
	_primer_plano("Martín", "Sosa", 0.74, 0.55, 0.0, 28.0)
	martin.cara.gesto = "Sonrisa"
	martin.cara.gesto_al_hablar = "Triste"
	martin.cara.fuerza = 0.2
	await _decir("co_frio_3")
	await _pausa(1.4)


# --- 7. La radio

func _contesta_la_radio() -> void:
	parte = Parte.RADIO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	Sonidos.parar(&"respira_temblando", 1.0)
	_los_dos_de_la_radio()
	await _pausa(1.4)
	_prender_radio(true)
	await _pausa(0.8)
	sosa.cuerpo.mirar(_radio, 5.0)
	martin.cuerpo.mirar(_radio, 4.0)
	await _decir("co_radio_1")
	sosa.cuerpo.tirita = 0.4
	# En el corte ya lo tiene en la oreja: el agarre se mide con la mano en su lugar
	sosa.cuerpo.mano("r", "oreja", 0.0)
	sosa.cuerpo.torso = Vector3(0.16, 0.05, 0)
	sosa.cuerpo.asentar()
	for i in 2:
		await get_tree().process_frame
	_tomar_el_tubo()
	_plano_de_la_radio()
	await _pausa(0.8)
	await _decir("co_radio_2")
	await _pausa(0.6)
	sosa.cara.gesto = ""
	sosa.cara.gesto_al_hablar = ""
	await _decir("co_radio_3")
	# Nadie del otro lado
	await _pausa(3.0)
	_prender_radio(false)
	sosa.cuerpo.mano("r", "falda", 1.4)
	_los_cuatro()
	await _pausa(1.6)
	sosa.cuerpo.mirar(beto, 2.4)
	beto.cuerpo.mirar(sosa, 2.6)
	martin.cuerpo.mirar(sosa, 2.6)
	await _decir("co_radio_4")
	for i: Interprete in [martin, beto, sosa]:
		i.cuerpo.torso = Vector3(0.34, 0, 0)
		i.cuerpo.manos("rodillas", 0.9)
	await _pausa(1.6)
	_hombro_de_sosa()
	_poste.hide()
	for i: Interprete in [martin, beto, sosa]:
		i.cuerpo.mirar(ramon, 2.4)
	await _pausa(0.9)
	await _decir("co_radio_5")
	await _pausa(2.0)
	_primer_plano("Ramón", "Sosa", 0.78, 0.50, 0.0, 28.0, 14.0, 0.18)
	# Por primera vez en toda la noche está tranquilo
	ramon.cuerpo.mirar(sosa, 1.2)
	ramon.cuerpo.tirita = 0.1
	ramon.cara.gesto = "Triste"
	ramon.cara.gesto_al_hablar = ""
	ramon.cara.fuerza = 0.2
	await _pausa(2.4)
	await _decir("co_radio_6")
	await _pausa(1.4)
	_primer_plano("Martín", "Ramón", 0.74, -0.50, 0.0, 27.0, 8.0)
	martin.cara.gesto = "Miedo"
	martin.cara.fuerza = 0.5
	await _pausa(2.8)
	parte = Parte.FIN
	await _pantalla.cerrar_telon(0.3)
	_poste.show()
	terminado = true
	await _esperar(1.4)
	_pantalla.mostrar_titulo("Ramón no se levantó.")
	Sonidos.parar(&"viento_suave", 5.0)
	await _esperar(4.0)
	_pantalla.mostrar_final("Seguir: la decisión", LA_DECISION)
