class_name LaRadio
extends DespuesDeLaBatalla
## Capítulo IV de Malvinas 2.0, "La distancia de casa". Escena 5, "La radio": al atardecer, en el campamento, Sosa intenta escuchar una transmisión.
## Las líneas puesto_ son del autor, palabra por palabra. La antena caída, las granadas, la perilla, la foto que se vuela y todas las demás líneas las propuso Claude.

enum Rato { LLEGAR, NOTICIAS, ANTENA, BOMBAS, SINTONIA, CONFIRMADA, BETO, FOTO, FIN }

const EL_REPLIEGUE := "res://escenas/repliegue.tscn"
const AL_ATARDECER := "12 de junio de 1982, al atardecer"
const CIELO: Texture2D = preload("res://assets/texturas/cielo_amanecer.jpg")
const FOTO: Texture2D = preload("res://assets/texturas/foto_familia.jpg")
const MEDIDA_FOTO := Vector2(0.135, 0.098)
## De dónde viene el sol, que está por esconderse atrás de la loma.
const SOL := Vector3(-0.44, 0.235, 0.87)
## Dónde se sienta cada uno y hacia dónde mira, alrededor del receptor.
const SE_SIENTAN := {
	"Sosa": [Vector2(-5.32, -150.66), Vector2(-5.45, -149.55)],
	"Ramón": [Vector2(-6.42, -150.95), Vector2(-5.30, -149.70)],
	"Martín": [Vector2(-4.34, -151.10), Vector2(-5.10, -149.60)],
	"Beto": [Vector2(-3.42, -151.02), Vector2(-4.60, -149.40)],
}
const LLEGA_MARTIN := Vector2(0.9, -161.6)
const BETO_VIENE: Array[Vector2] = [Vector2(-0.2, -156.2), Vector2(-1.9, -153.2), Vector2(-3.0, -151.75)]
## Por dónde se vuela la foto: la suelta el parapeto, pasa por el pasto y se engancha en la mochila.
const VUELA: Array[Vector2] = [Vector2(-2.55, -145.55), Vector2(-5.9, -145.9), Vector2(-9.02, -149.02)]
const ALCANZA := 1.9
## Segundos para llegar a las bolsas desde que silba la primera.
const PARA_CUBRIRSE := 11.0
const CAEN := 5
## La emisora: en qué lugar del dial (de 0 a 1), cuánto perdona y cuántos segundos hay que sostenerla.
const EMISORA := 0.71
const ANCHO := 0.017
const SOSTENER := 2.4
const TROZOS: Array[String] = ["...das las uni...", "...antengan la...", "...guarden..."]
## Los que andan por el campamento: modelo, qué hacen, dónde y hacia dónde.
const OTROS: Array[Array] = [
	["monte_2", "ParadoCorrea", Vector2(0.75, -155.25), Vector2(0.23, -154.2)], ["monte_4", "ParadoCorrea", Vector2(1.45, -154.0), Vector2(0.23, -154.2)],
	["monte_3", "Sentado", Vector2(-13.5, -146.4), Vector2(-9.5, -145.2)], ["monte_1", "Marcha", Vector2(2.6, -138.0), Vector2(3.4, -165.0)],
]

var rato := Rato.LLEGAR
var sintonizando := false
## En qué lugar del dial está la aguja, de 0 a 1.
var dial := 0.12
var se_cubrio := false

var _puesto := PuestoDeRadio.new()
var _hablar := Gesto.new()
var _antena: Array[Gesto] = [Gesto.new(), Gesto.new(), Gesto.new()]
var _perilla := Gesto.new()
var _recoger := Gesto.new()
var _ver := {"mapa_1": Gesto.new(), "catres_1": Gesto.new(), "pava_1": Gesto.new(), "cartas_1": Gesto.new()}
var _beto_de_pie: InterpreteDePie
var _en_la_mano: EnLaMano
var _paso_foto := -1
var _otros: Array[Caminante] = []
var _pisado_antes: PackedVector3Array
var _rellenos: Array[OmniLight3D] = []


func _contar() -> void:
	await _llegar()
	await _hay_noticias()
	await _levantar_la_antena()
	await _las_granadas()
	await _sintonizar()
	await _confirmada()
	await _se_sienta_beto()
	await _buscar_la_foto()


func _pisado() -> Vector3:
	return Vector3(-5.6, -149.6, 7.4)


func _choques() -> Array[Array]:
	return [[Vector3(-14.6, 0, -150), Vector3(1, 80, 40)], [Vector3(6.2, 0, -150), Vector3(1, 80, 40)], [Vector3(-4, 0, -138.2), Vector3(40, 80, 1)], [Vector3(-4, 0, -163.4), Vector3(40, 80, 1)]] as Array[Array]


func _unhandled_input(evento: InputEvent) -> void:
	if sintonizando:
		if evento is InputEventMouseMotion:
			girar_perilla((evento as InputEventMouseMotion).relative.x * 0.00045)
		return
	super(evento)


func _exit_tree() -> void:
	super()
	if _pisado_antes:
		_paisaje.suelo.set_shader_parameter("pisado", _pisado_antes)


# --- El lugar

## El sol bajo, dorado, y del otro lado la noche que viene.
func _dar_luz() -> void:
	# El ambiente es el mismo recurso en todas las escenas de la huella: acá se usa una copia
	_aire = _aire.duplicate(true) as Environment
	(find_child("Ambiente") as WorldEnvironment).environment = _aire
	_paisaje.aire = _aire
	(_aire.sky.sky_material as PanoramaSkyMaterial).panorama = CIELO
	_aire.sky_rotation = Vector3(0.0, 0.95, 0.0)
	_luna.look_at_from_position(SOL * 60.0, Vector3.ZERO)
	_luna.light_angular_distance = 1.2
	_luna.shadow_blur = 1.2
	_luna.directional_shadow_max_distance = 60.0
	_paisaje.iluminar(0.50, 1.0, 2.9, Color(1.0, 0.70, 0.40), Color(0.50, 0.42, 0.40))
	# Lo que no toca el sol queda azulado, del color de la noche que viene
	_aire.ambient_light_color = Color(0.50, 0.64, 0.92)
	_aire.ambient_light_sky_contribution = 0.25
	_aire.fog_density = 0.0021
	_aire.fog_sun_scatter = 0.16
	_aire.tonemap_exposure = 1.45
	_aire.adjustment_saturation = 1.22
	_aire.adjustment_contrast = 1.06
	# Esta tarde no llueve
	_paisaje.clima.hide()


func _lugar_de_la_radio() -> Vector2:
	return Vector2(-6.12, -149.95)


func _armar_lugar() -> void:
	_pisado_antes = _paisaje.suelo.get_shader_parameter("pisado")
	var barro := _pisado_antes.duplicate()
	barro[2] = Vector3(-5.0, -151.0, 2.6)
	barro[3] = Vector3(-1.2, -153.6, 2.4)
	barro[4] = Vector3(-8.6, -147.0, 2.4)
	barro[5] = Vector3(-3.4, -144.6, 2.2)
	_paisaje.suelo.set_shader_parameter("pisado", barro)
	add_child(_puesto)
	await _puesto.armar(suelo_en)
	_poner_radio()
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", false, false):
		if m.material_override == _cable:
			m.custom_aabb = AABB(Vector3(-12, -14, -158), Vector3(14, 12, 18))
	var donde := _lugar_de_la_radio()
	_radio.position = _piso(donde.x, donde.y, -0.005)
	_radio.rotation = Vector3(-0.04, 2.75, 0.03)
	_horizonte.position = Vector3(-5.0, -3.5, -60.0)
	add_child(_horizonte)
	var camion := $Camion as Node3D
	camion.transform = Transform3D(Basis(Vector3.UP, 1.45), _piso(5.3, -157.0, 0.02))
	for i in 4:
		await get_tree().process_frame
	_poner_gesto(_hablar, "Hablar con Sosa", _piso(-5.35, -150.75, 0.75), Vector3(1.0, 1.3, 1.0))
	_poner_gesto(_perilla, "Sintonizar", _puesto.receptor.position + Vector3(0.15, 0.10, -0.30), Vector3(1.9, 0.8, 0.9))
	_poner_gesto(_antena[0], "Levantar la antena", _puesto.piso(PuestoDeRadio.ANTENA, 0.25), Vector3(1.3, 0.9, 1.3))
	for k in [1, 2]:
		var g: float = 0.5 + TAU * (k - 1) / 3.0
		_poner_gesto(_antena[k], "Atar el viento (%d de 2)" % k, _puesto.piso(PuestoDeRadio.ANTENA + Vector2(cos(g), sin(g)) * 2.5, 0.25), Vector3(0.8, 0.9, 0.8))
	_poner_gesto(_recoger, "Agarrar la foto", _piso(VUELA[2].x, VUELA[2].y, 0.25), Vector3(0.7, 0.7, 0.7))
	for v: Array in [["mapa_1", "Mirar el mapa", _puesto.mesa.position + Vector3.UP * 0.80, Vector3(1.9, 0.6, 1.6)], ["catres_1", "Mirar los catres", _puesto.piso(PuestoDeRadio.DORMITORIO, 0.55), Vector3(3.5, 1.4, 2.4)], ["pava_1", "Mirar la pava", _puesto.cocina.position, Vector3(1.0, 0.8, 1.0)], ["cartas_1", "Abrir la mochila", _puesto.piso(PuestoDeRadio.DORMITORIO + Vector2(-1.65, -1.35), 0.3), Vector3(0.8, 0.8, 0.8)]]:
		_poner_gesto(_ver[v[0]], v[1], v[2], v[3])


# --- Los cuatro, y los demás

func _nuevo(_quien: String) -> Interprete:
	return Interprete.new()


func _ocupar_lugares() -> void:
	for quien: String in _gente:
		var i := _gente[quien]
		i.poner_red()
		i.vapor = 0.010
		i.apagar_ojos()
		i.cara.gesto = "Triste"
		i.cara.fuerza = 0.24
		_mudar(i, SE_SIENTAN[quien][0], SE_SIENTAN[quien][1])
		i.cuerpo.tirita = 0.3
		i.cuerpo.torso = Vector3(0.10, 0, 0)
	_beto_de_pie = InterpreteDePie.new()
	_beto_de_pie.suelo = suelo_en
	_beto_de_pie.nombre = "Beto"
	_beto_de_pie.formas = load("res://assets/modelos/beto_cuadra.glb")
	_beto_de_pie.piel = load("res://assets/modelos/beto_pozo.glb")
	add_child(_beto_de_pie)
	_beto_de_pie.poner_red()
	_beto_de_pie.apagar_ojos()
	_beto_de_pie.hide()
	_esconder("Beto")
	_esconder("Martín")
	var ramon := _gente["Ramón"]
	ramon.cuerpo.pie_l = Vector3(0.16, 0.085, 0.64)
	ramon.cuerpo.manos("juntas", 0.0)
	ramon.cuerpo.movimiento = "ParadoSin_2"
	ramon.cuerpo.mirar(_puesto.receptor)
	_sosa_escucha(0.0)
	_asentar_a_todos()
	for i in 3:
		await get_tree().process_frame
	_tomar_el_tubo()
	for o: Array in OTROS:
		var c := Caminante.new()
		c.modelo = load("res://assets/modelos/%s.glb" % o[0])
		c.con_correa = true
		add_child(c)
		var hacia: Vector2 = o[3] - o[2]
		c.poner_en(Vector3(o[2].x, 0, o[2].y), atan2(-hacia.x, -hacia.y))
		_otros.append(c)
		if o[1] == "Sentado":
			c.sentarse()
		elif o[1] == "Marcha":
			_patrullar(c, o[2], o[3])
		else:
			c.hacer("ParadoSin" if o[0] == "monte_2" else "ParadoCorrea")
		await get_tree().process_frame


func _patrullar(c: Caminante, desde: Vector2, hasta: Vector2) -> void:
	c.ir_a(Vector3(hasta.x, 0, hasta.y))
	c.llego.connect(func() -> void:
		await _esperar(4.0)
		var lejos := Vector2(c.global_position.x, c.global_position.z).distance_to(hasta) < 1.0
		var a := desde if lejos else hasta
		c.ir_a(Vector3(a.x, 0, a.y)))


func _sosa_escucha(segundos: float) -> void:
	var sosa := _gente["Sosa"]
	sosa.cuerpo.mano("l", "rodillas", segundos)
	sosa.cuerpo.mano("r", "oreja", segundos)
	sosa.cuerpo.torso = Vector3(0.14, 0.08, 0)
	sosa.cuerpo.movimiento = "Escucha"
	sosa.cuerpo.mirar(_puesto.receptor, 2.0)
	sosa.cara.gesto = "Enojo"
	sosa.cara.fuerza = 0.18


func _esconder(quien: String) -> void:
	_gente[quien].hide()
	# El cuerpo que no deja pasar se va con él
	_gente[quien].position = Vector3(-40.0, -40.0, -120.0)


func _sentar_a(quien: String) -> void:
	var i := _gente[quien]
	i.show()
	_mudar(i, SE_SIENTAN[quien][0], SE_SIENTAN[quien][1])
	i.cuerpo.asentar()


## El farol y el cielo del este les levantan la sombra de la cara.
func _poner_luces_de_cara() -> void:
	for datos: Array in [[Vector3(-5.0, 1.3, -149.2), Color(1.0, 0.72, 0.46), 0.55, 3.4], [Vector3(-3.2, 1.5, -152.9), Color(0.72, 0.74, 0.86), 0.26, 3.8], [Vector3(-6.9, 1.4, -152.2), Color(0.66, 0.72, 0.92), 0.35, 3.2]]:
		var l := OmniLight3D.new()
		l.light_color = datos[1]
		l.light_energy = datos[2]
		l.omni_range = datos[3]
		l.light_size = 0.8
		l.light_specular = 0.05
		l.light_volumetric_fog_energy = 0.0
		l.light_cull_mask = ~2
		add_child(l)
		l.position = _piso(datos[0].x, datos[0].z, datos[0].y)
		_rellenos.append(l)


# --- 1. La vuelta al campamento

func _llegar() -> void:
	rato = Rato.LLEGAR
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	Sonidos.bucle(&"viento_suave", 2.5)
	Sonidos.bucle(&"lona_golpea", 3.0)
	Sonidos.bucle(&"batalla_lejana", 4.0)
	await _pausa(1.6)
	Sonidos.bucle(&"radio_estatica", 1.5)
	await _pausa(1.4)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	_cine.plano(_piso(1.2, -164.2, 4.3), _piso(-5.2, -150.0, 1.2), 50.0, _puesto.farol, 11.0, _piso(-0.9, -161.0, 2.5), _piso(-5.3, -149.5, 1.0))
	await _pantalla.abrir_telon(2.4 if not _apurado else 0.1)
	_subtitular(AL_ATARDECER)
	await _pausa(5.0)
	_subtitular("")
	await _pausa(2.4)
	_receptor_de_cerca()
	await _pausa(4.2)
	_a_sosa_escuchando()
	await _pausa(3.6)
	await _pantalla.cerrar_telon(0.6)
	_apurado = false
	_ser_martin(LLEGA_MARTIN, _piso(-5.2, -150.0, 1.1))
	_jugador.altura_ojos = 1.55
	await _pantalla.abrir_telon(0.9)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Buscá a Sosa en el puesto de radio")
	await _hacer(_hablar)


func _receptor_de_cerca() -> void:
	var r := _puesto.receptor.global_transform
	_cine.plano(r * Vector3(-0.55, 0.38, 0.62), r * Vector3(0.05, 0.16, 0.05), 36.0, r * Vector3(0.05, 0.20, 0.13), 8.0, r * Vector3(-0.36, 0.34, 0.60))


func _a_sosa_escuchando() -> void:
	var ojos := _gente["Sosa"].ojos()
	_cine.plano(ojos + Vector3(0.24, 0.05, 1.16), ojos + Vector3(-0.02, -0.11, 0.0), 34.0, _gente["Sosa"], 10.0, ojos + Vector3(0.20, 0.04, 1.02))


# --- 2. Las primeras líneas del autor

func _hay_noticias() -> void:
	await _pasar_a_la_escena()
	rato = Rato.NOTICIAS
	var martin := _gente["Martín"]
	var sosa := _gente["Sosa"]
	_sentar_a("Martín")
	martin.cuerpo.manos("rodillas", 0.0)
	martin.cuerpo.movimiento = "ParadoSin_1"
	martin.cuerpo.mirar(sosa)
	_asentar_a_todos()
	await get_tree().process_frame
	_el_grupo()
	await _pantalla.abrir_telon(0.9)
	await _pausa(2.0)
	_primer_plano("Martín", "Sosa", 0.92, 0.50, 0.02, 32.0)
	await _pausa(0.6)
	await _decir("puesto_1")
	await _pausa(0.5)
	_a_sosa_escuchando()
	await _pausa(1.0)
	sosa.cuerpo.mirar(martin, 2.0)
	await _pausa(0.7)
	await _decir("puesto_2")
	await _pausa(0.9)
	Sonidos.parar(&"radio_estatica", 1.0)
	_cine.plano(_piso(-11.0, -139.5, 0.75), _piso(-7.2, -144.2, 0.35), 46.0, _piso(-9.6, -141.3, 0.1), 8.0, _piso(-10.8, -139.9, 0.70))
	await _pausa(0.6)
	await _decir("antena_1")
	await _pausa(0.7)


func _el_grupo() -> void:
	_cine.plano(_piso(-2.5, -152.9, 1.35), _piso(-5.5, -150.1, 0.62), 44.0, _gente["Sosa"], 10.0, _piso(-2.75, -152.7, 1.28))


# --- 3. La antena

func _levantar_la_antena() -> void:
	await _pantalla.cerrar_telon(0.5)
	_apurado = false
	rato = Rato.ANTENA
	_esconder("Martín")
	_gente["Sosa"].cuerpo.mirar(_puesto.receptor, 2.0)
	_ser_martin(Vector2(-4.5, -151.9), _puesto.piso(PuestoDeRadio.ANTENA, 0.5))
	await _pantalla.abrir_telon(0.7)
	create_tween().tween_property(_jugador, "altura_ojos", 1.55, 1.2).set_trans(Tween.TRANS_SINE)
	await _esperar(0.9)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Seguí el cable y levantá la antena")
	await _hacer(_antena[0])
	_jugador.libre = false
	_jugador.girar_hacia(_puesto.piso(PuestoDeRadio.ANTENA, 1.6))
	Sonidos.tocar_en(&"antena_toca", _puesto.antena.position)
	await _esperar(0.5)
	Sonidos.tocar_en(&"antena_encastra", _puesto.antena.position + Vector3.UP)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(_puesto.antena, "rotation", Vector3(0.10, 0.0, -0.26), 2.6)
	await t.finished
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Se cae: atá los vientos en las estacas")
	for k in [1, 2]:
		await _hacer(_antena[k])
		_jugador.libre = false
		_jugador.girar_hacia(_antena[k].global_position)
		create_tween().tween_property(_jugador, "altura_ojos", 0.95, 0.5)
		await _esperar(0.6)
		Sonidos.tocar_en(&"antena_toca", _antena[k].global_position)
		if k == 1:
			create_tween().tween_property(_puesto.antena, "rotation", Vector3(0.07, 0.0, -0.10), 0.9).set_trans(Tween.TRANS_BACK)
		else:
			_puesto.parar_antena(0.9)
			_jugador.girar_hacia(_puesto.piso(PuestoDeRadio.ANTENA, 3.4))
		await _esperar(1.0)
		create_tween().tween_property(_jugador, "altura_ojos", 1.55, 0.5)
		_jugador.libre = true
	_pantalla.mostrar_objetivo("")
	Sonidos.bucle(&"radio_estatica", 0.4)
	_dialogo.empezar("antena_2")
	await _callarse(0.4)


# --- 4. Las granadas

func a_cubierto() -> bool:
	return Vector2(_jugador.global_position.x, _jugador.global_position.z).distance_to(PuestoDeRadio.PARAPETO) < 1.0


func _las_granadas() -> void:
	rato = Rato.BOMBAS
	se_cubrio = false
	_taparse(true)
	_jugador.puede_correr = true
	_jugador.libre = true
	_granada(Vector2(8.0, -118.0), 1.6)
	_dialogo.empezar("antena_3")
	_pantalla.mostrar_objetivo("¡Tirate atrás de las bolsas de arena! (Shift: correr)")
	var reloj := 0.0
	var cae := 1.6
	while reloj < PARA_CUBRIRSE and not a_cubierto():
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		reloj += delta
		cae -= delta
		if cae <= 0.0:
			cae = randf_range(1.3, 1.9)
			_granada(_donde_cae(lerpf(38.0, 19.0, reloj / PARA_CUBRIRSE)), 1.2)
	if not a_cubierto():
		await _me_dio()
		return
	_agacharse(true)
	_pantalla.mostrar_objetivo("Quedate agachado")
	for i in CAEN:
		_granada(_donde_cae(randf_range(11.0, 15.0)), 1.5)
		var falta := randf_range(1.5, 2.1)
		while falta > 0.0:
			await get_tree().physics_frame
			falta -= get_physics_process_delta_time()
			if not a_cubierto():
				await _me_dio()
				return
	await _esperar(2.6)
	if not a_cubierto():
		await _me_dio()
		return
	se_cubrio = true
	_taparse(false)
	_agacharse(false)
	_jugador.puede_correr = false
	_pantalla.mostrar_objetivo("")
	_dialogo.empezar("antena_4")
	await _callarse(0.3)


func _agacharse(si: bool) -> void:
	if si:
		# Asoma apenas los ojos: se ve caer todo sobre la loma
		_jugador.girar_hacia(_jugador.global_position + Vector3(0.6, 1.5, 12.0))
	create_tween().tween_property(_jugador, "altura_ojos", 0.98 if si else 1.55, 0.35 if si else 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Sosa y Ramón se cubren la cabeza donde están.
func _taparse(si: bool) -> void:
	for quien: String in ["Sosa", "Ramón"]:
		var i := _gente[quien]
		if si:
			i.cuerpo.manos("casco", 0.35)
			i.cuerpo.torso = Vector3(0.52, 0, 0)
			i.cara.gesto = "Miedo"
			i.cara.fuerza = 0.5
		elif quien == "Ramón":
			i.cuerpo.manos("juntas", 1.2)
			i.cuerpo.torso = Vector3(0.10, 0, 0)
			i.cara.gesto = "Triste"
			i.cara.fuerza = 0.24
		else:
			_sosa_escucha(1.2)
	if si:
		_soltar_tubo_al_lado()
	else:
		_agarrar_el_tubo()


func _soltar_tubo_al_lado() -> void:
	var sosa := _gente["Sosa"]
	if sosa.cuerpo.acomodado.is_connected(_llevar_el_tubo):
		sosa.cuerpo.acomodado.disconnect(_llevar_el_tubo)
	_tubo_en_el_suelo = Transform3D(Basis.from_euler(Vector3(1.5, 0.7, 0.0)), _piso(-5.92, -150.28, 0.045))
	_soltar_el_tubo()


func _agarrar_el_tubo() -> void:
	await _esperar(1.3)
	_gente["Sosa"].cuerpo.acomodado.connect(_llevar_el_tubo)


## Siempre del lado de la loma: el puesto queda a salvo.
func _donde_cae(lejos: float) -> Vector2:
	var g := randf_range(0.10, PI - 0.55)
	return Vector2(_jugador.global_position.x, _jugador.global_position.z) + Vector2(cos(g), sin(g)) * lejos


func _granada(donde: Vector2, avisa: float) -> void:
	var p := _piso(donde.x, donde.y)
	Sonidos.tocar_en(&"silbido", p + Vector3(0, 6, 0))
	await _esperar(avisa)
	if not is_inside_tree():
		return
	Explosion.en(self, p)
	_sacudir(clampf(1.25 - p.distance_to(_jugador.global_position) / 26.0, 0.10, 0.9))


func _sacudir(fuerza: float) -> void:
	var camara := _jugador.camara()
	if not camara.current:
		return
	var t := camara.create_tween()
	for i in 10:
		var cuanto := fuerza * (0.075 if Opciones.balanceo else 0.012) * (1.0 - i / 10.0)
		t.tween_property(camara, "h_offset", randf_range(-1, 1) * cuanto, 0.055)
		t.parallel().tween_property(camara, "v_offset", randf_range(-1, 1) * cuanto, 0.055)
	t.tween_property(camara, "h_offset", 0.0, 0.06)
	t.parallel().tween_property(camara, "v_offset", 0.0, 0.06)


## No llegó a cubrirse: vuelve a empezar al pie de la antena.
func _me_dio() -> void:
	_jugador.libre = false
	_dialogo.cortar()
	var adelante := _jugador.global_position - _jugador.global_basis.z * 5.0
	Explosion.en(self, _piso(adelante.x, adelante.z))
	await _esperar(0.12)
	await _pantalla.cerrar_telon(0.15)
	_pantalla.mostrar_objetivo("")
	_pantalla.mostrar_titulo("El parapeto de bolsas está entre la antena y la radio.")
	await _esperar(3.2)
	_ser_martin(PuestoDeRadio.ANTENA + Vector2(1.6, -1.2), _puesto.piso(PuestoDeRadio.PARAPETO, 0.5))
	_jugador.altura_ojos = 1.55
	await _pantalla.abrir_telon(0.5)
	await _las_granadas()


# --- 5. La perilla

func girar_perilla(cuanto: float) -> void:
	dial = clampf(dial + cuanto, 0.0, 1.0)


## Cuán bien entra la emisora, de 0 a 1.
func senal() -> float:
	return exp(-pow((dial - EMISORA) / ANCHO, 2.0))


func _sintonizar() -> void:
	rato = Rato.SINTONIA
	_pantalla.mostrar_objetivo("Volvé a la radio")
	await _hacer(_perilla)
	await _pasar_a_la_escena()
	_sentar_a("Martín")
	_gente["Martín"].cuerpo.manos("rodillas", 0.0)
	_gente["Martín"].cuerpo.mirar(_puesto.receptor)
	_asentar_a_todos()
	Sonidos.parar(&"radio_estatica", 0.5)
	Sonidos.bucle(&"radio_perilla", 0.3)
	Sonidos.bucle(&"radio_voces", 0.01)
	var r := _puesto.receptor.global_transform
	_mover_aguja()
	_cine.plano(r * Vector3(0.02, 0.30, 0.56), r * Vector3(0.02, 0.168, 0.10), 40.0, r * Vector3(0.05, 0.20, 0.14), 30.0, r * Vector3(0.03, 0.27, 0.50))
	await _pantalla.abrir_telon(0.6)
	_dialogo.empezar("sintonia_1")
	_pantalla.mostrar_objetivo("Buscá la señal: mové el mouse, o A y D")
	sintonizando = true
	var sostiene := 0.0
	var pasa := 0.0
	var trozo := -1
	while sostiene < SOSTENER:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		pasa += delta
		girar_perilla(Input.get_axis("izquierda", "derecha") * delta * (0.05 if senal() > 0.05 else 0.13))
		# La onda se corre sola un poquito: hay que ir siguiéndola
		girar_perilla(sin(pasa * 1.7) * 0.0035 * delta)
		var s := senal()
		_mover_aguja()
		_puesto.escala = 0.45 + 0.75 * s
		_volumen(&"radio_perilla", -9.0 - 11.0 * s)
		_volumen(&"radio_voces", lerpf(-46.0, -3.0, sqrt(s)))
		sostiene = sostiene + delta if s > 0.45 else maxf(0.0, sostiene - delta * 1.5)
		var va := int(pasa / 1.1) % TROZOS.size() if s > 0.18 else -1
		if va != trozo and not _dialogo.activo():
			trozo = va
			_pantalla.mostrar_subtitulo(TROZOS[va] if va >= 0 else "", "Radio" if va >= 0 else "")
	sintonizando = false
	_pantalla.mostrar_objetivo("")
	_pantalla.mostrar_subtitulo("")
	if _dialogo.activo():
		_dialogo.cortar()
	_apurado = false
	await _decir("sintonia_2")


func _volumen(id: StringName, db: float) -> void:
	if Sonidos.sonando(id):
		Sonidos._bucles[id].volume_db = db


func _mover_aguja() -> void:
	(_puesto.receptor.get_node("Aguja") as Node3D).position.x = lerpf(-0.0625, 0.1725, dial)
	(_puesto.receptor.get_node("Sintonia") as Node3D).rotation.z = -dial * 14.0


# --- 6. Lo que sigue del autor

func _confirmada() -> void:
	rato = Rato.CONFIRMADA
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	Sonidos.parar(&"radio_voces", 0.15)
	_volumen(&"radio_perilla", -4.0)
	_puesto.escala = 0.35
	_a_sosa_escuchando()
	await _pausa(0.9)
	Sonidos.parar(&"radio_perilla", 1.2)
	Sonidos.bucle(&"radio_estatica", 1.0)
	await _pausa(0.8)
	await _decir("sintonia_3")
	await _pausa(0.6)
	_primer_plano("Ramón", "Sosa", 0.90, -0.46, 0.02, 32.0)
	ramon.cuerpo.mirar(sosa, 1.8)
	await _pausa(1.1)
	await _decir("puesto_3")
	await _pausa(0.6)
	_a_sosa_escuchando()
	sosa.cuerpo.mirar(ramon, 2.0)
	await _pausa(1.2)
	await _decir("puesto_4")
	await _pausa(1.2)
	sosa.cuerpo.mirar(_puesto.receptor, 1.4)
	await _pausa(1.2)


# --- 7. Beto

func _se_sienta_beto() -> void:
	rato = Rato.BETO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	Sonidos.parar(&"radio_estatica", 4.0)
	_beto_de_pie.show()
	_beto_de_pie.poner_en(BETO_VIENE[0], _piso(BETO_VIENE[1].x, BETO_VIENE[1].y))
	_beto_de_pie.ir_por(BETO_VIENE.slice(1))
	_cine.plano(_piso(-5.4, -152.6, 1.25), _piso(-1.4, -153.9, 1.15), 42.0, _beto_de_pie, 8.0, _piso(-5.3, -152.5, 1.2), _piso(-2.5, -152.0, 1.1))
	martin.cuerpo.mirar(_beto_de_pie, 1.6)
	while _beto_de_pie.caminando() and not _apurado:
		await get_tree().process_frame
	await _pausa(0.3)
	_beto_de_pie.hide()
	_beto_de_pie.position.y -= 40.0
	_sentar_a("Beto")
	beto.cuerpo.manos("rodillas", 0.0)
	beto.cuerpo.movimiento = "ParadoSin_1"
	beto.cuerpo.torso = Vector3(0.14, 0.06, 0)
	beto.cuerpo.mirar(_puesto.receptor)
	martin.cuerpo.torso = Vector3(0.10, -0.06, 0)
	martin.cuerpo.mirar(beto, 1.8)
	_los_dos_sentados()
	await _pausa(2.6)
	beto.cuerpo.mirar(martin, 1.8)
	await _pausa(1.0)
	await _decir("puesto_5")
	await _pausa(0.5)
	_primer_plano("Martín", "Beto", 0.88, -0.66, 0.02, 30.0)
	await _pausa(0.5)
	await _decir("puesto_6")
	await _pausa(0.4)
	_primer_plano("Beto", "Martín", 0.86, 0.62, 0.02, 30.0)
	beto.cara.gesto = "Sonrisa"
	beto.cara.gesto_al_hablar = "Sonrisa"
	beto.cara.fuerza = 0.20
	await _pausa(0.7)
	await _decir("puesto_7")
	await _pausa(0.8)
	_primer_plano("Martín", "Sosa", 0.86, 0.50, 0.0, 30.0)
	martin.cuerpo.mirar(martin.ojos() + martin.global_basis * Vector3(-0.2, -0.45, 1.0), 1.4)
	await _pausa(1.5)
	await _decir("puesto_8")
	await _pausa(1.3)
	# Se toca el bolsillo donde la llevaba
	martin.cuerpo.mano("l", "pecho", 0.9)
	await _pausa(1.5)
	martin.cara.gesto = "Miedo"
	martin.cara.fuerza = 0.35
	await _decir("foto_1")
	await _pausa(0.8)


func _los_dos_sentados() -> void:
	var medio := (_gente["Martín"].ojos() + _gente["Beto"].ojos()) * 0.5
	_cine.plano(medio + Vector3(-0.75, 0.10, 2.0), medio + Vector3.DOWN * 0.18, 40.0, medio, 12.0, medio + Vector3(-0.60, 0.07, 1.7))


# --- 8. La foto

func _buscar_la_foto() -> void:
	await _pantalla.cerrar_telon(0.6)
	_apurado = false
	rato = Rato.FOTO
	_esconder("Martín")
	_puesto.soltar_foto(_piso(VUELA[0].x, VUELA[0].y, 0.05))
	_puesto.foto.rotation = Vector3(-1.2, 0.5, 0.1)
	_paso_foto = 0
	_gente["Beto"].cuerpo.mirar(_horizonte)
	_ser_martin(Vector2(-4.1, -152.1), _puesto.piso(PuestoDeRadio.PARAPETO, 0.6))
	await _pantalla.abrir_telon(0.8)
	create_tween().tween_property(_jugador, "altura_ojos", 1.55, 1.2).set_trans(Tween.TRANS_SINE)
	await _esperar(1.0)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Recorré el campamento y buscá la foto")
	_pantalla.mostrar_mensaje("Se te debe haber caído cuando te tiraste en las bolsas", 6.0)
	for id: String in _ver:
		_mirar_cosa(id)
	await _perseguirla()
	await _hacer(_recoger)
	rato = Rato.FIN
	for id: String in _ver:
		_ver[id].habilitado = false
		_ver[id].collision_layer = 0
	await _la_foto_en_la_mano()


func _mirar_cosa(id: String) -> void:
	var g: Gesto = _ver[id]
	await _hacer(g)
	if rato != Rato.FOTO:
		return
	await _acercar(g.global_position, 1.35)
	await _esperar(0.9)
	_dialogo.empezar(id)
	await _callarse(0.9)
	await _alejar()
	_pantalla.mostrar_objetivo("Recorré el campamento y buscá la foto")


## Las dos primeras veces que se acerca, una ráfaga se la lleva más allá.
func _perseguirla() -> void:
	while _paso_foto < VUELA.size() - 1:
		await get_tree().physics_frame
		if not _jugador.libre or _jugador.global_position.distance_to(_puesto.foto.position) > ALCANZA:
			continue
		_paso_foto += 1
		await _volar_la_foto(VUELA[_paso_foto])


func _volar_la_foto(hasta: Vector2) -> void:
	var foto := _puesto.foto
	var desde := foto.position
	var final := _paso_foto == VUELA.size() - 1
	var llega := _piso(hasta.x, hasta.y, 0.30 if final else 0.05)
	var giro := foto.rotation
	_jugador.girar_hacia(desde.lerp(llega, 0.4))
	Aliento.soplar(self, desde, Vector3(-1.0, 0.3, 0.0), 0.3)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		foto.position = desde.lerp(llega, k) + Vector3(0, sin(k * PI) * 0.85 + sin(k * 17.0) * 0.06, sin(k * 9.0) * 0.16)
		foto.rotation = giro + Vector3(k * 9.0, k * 5.0, k * 7.0), 0.0, 1.0, 1.9).set_trans(Tween.TRANS_SINE)
	await t.finished
	foto.rotation = Vector3(-0.35, 2.55, 0.12) if final else Vector3(-1.25, 1.7, 0.1)


func _la_foto_en_la_mano() -> void:
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_jugador.girar_hacia(_puesto.foto.position)
	create_tween().tween_property(_jugador, "altura_ojos", 0.95, 0.8).set_trans(Tween.TRANS_SINE)
	await _esperar(0.9)
	_puesto.foto.hide()
	_en_la_mano = (load("res://escenas/foto_en_la_mano.tscn") as PackedScene).instantiate() as EnLaMano
	_en_la_mano.cerca = Vector3(0.0, 0.035, -0.27)
	_jugador.camara().add_child(_en_la_mano)
	# Se para de cara al sol, para verla bien
	_jugador.girar_hacia(_jugador.global_position + Vector3(7.0, 1.2, 30.0))
	create_tween().tween_property(_jugador, "altura_ojos", 1.50, 1.8).set_trans(Tween.TRANS_SINE)
	_cine.cerrar_franjas(true)
	($Pantalla/Punto as Control).hide()
	await _esperar(0.9)
	await _en_la_mano.levantar(FOTO, MEDIDA_FOTO, 1.6)
	await _esperar(0.8)
	_dialogo.empezar("foto_2")
	Sonidos.parar(&"batalla_lejana", 7.0)
	Sonidos.parar(&"lona_golpea", 7.0)
	# El color de la foto empieza a ganarle al campamento: ahí sigue la escena 6
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(_aire, "adjustment_saturation", 1.42, 7.0)
	t.tween_property(_aire, "tonemap_exposure", 1.75, 7.0)
	t.tween_property(_luna, "light_color", Color(1.0, 0.72, 0.42), 7.0)
	t.tween_property(_jugador.camara(), "fov", _campo * 0.72, 7.5)
	await _esperar(8.5)
	Sonidos.parar(&"viento_suave", 3.0)
	await _pantalla.cerrar_telon(3.0)
	terminado = true
	# El repliegue no lo vuelve a despertar
	Decisiones.viene_del_amanecer = true
	await _esperar(1.2)
	_pantalla.mostrar_final("Seguir: el repliegue", EL_REPLIEGUE)
