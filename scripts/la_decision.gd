class_name LaDecision
extends LosCompaneros
## "Los que quedan", escena 6: "La decisión". Hay que bajar, porque con la primera luz van a tirar sobre la loma, y Ramón se queda.
## Martín elige dos veces: con palabras, cómo acompañar a Ramón; y con el cuerpo, a quién cubrir cuando cae la primera, porque Beto no oye y Ramón no se mueve.
## Lo que elige cambia lo que se dicen acá y en el repliegue. No se muere ninguno: los cuatro bajan. La situación es del texto del autor; los diálogos los escribió Claude.

enum Tramo { QUEDO_YO, HABLARLE, A_SU_MODO, CAE, DESPUES, FIN }

const MODOS: Array[String] = ["Quedarse", "Rastra", "Carta"]
## Martín enfrente de Ramón, y sentado al lado (x, z).
const ENFRENTE := Vector2(2.05, 4.50)
const A_SU_LADO := Vector2(3.10, 4.20)
## Dónde está Beto cuando cae: a la vista, de espaldas y en lo abierto. Y Sosa, más lejos.
const BETO_AFUERA := Vector2(-1.90, 8.30)
const SOSA_AFUERA := Vector2(1.90, 10.4)
## Del lado de Ramón hasta Beto, saliendo entre las dos piedras.
const HASTA_BETO: Array[Vector2] = [Vector2(0.95, 4.45), Vector2(-0.30, 4.42), Vector2(-1.25, 4.70), Vector2(-1.85, 7.40)]
## Después, si Martín corrió hasta Beto: Ramón salió a buscarlo y quedó afuera del reparo.
const RAMON_SALIO := Vector2(-1.35, 5.05)
## Desde que se oye la primera hasta que cae la que mata.
const HAY_TIEMPO := 13.0
const SILBA := 2.15
## Las que caen mientras corre: a los cuántos segundos silba cada una, y dónde pega. Cada una más cerca.
const CAEN: Array[Vector3] = [Vector3(-9.0, 0.3, 25.0), Vector3(3.6, 2.2, 22.5), Vector3(-10.0, 4.8, 19.0), Vector3(8.5, 7.6, 17.5)]
## La que les toca: entre el reparo y Beto.
const LA_QUE_PEGA := Vector2(1.4, 7.2)
## Cuánto se acerca la vista a Ramón mientras habla, en grados de campo.
const DE_CERCA := 34.0
const POLVO := Color(0.20, 0.19, 0.18, 0.5)

@export var beto_de_pie: PackedScene
@export var sosa_de_pie: PackedScene

var tramo := Tramo.QUEDO_YO
## Quedarse, Rastra o Carta; y Beto, Ramon o Nadie.
var modo := ""
var fue_a := ""

var _beto := Caminante.new()
var _sosa := Caminante.new()
var _agacharse := Gesto.new()
var _tirarlo := Gesto.new()
var _cubrirlo := Gesto.new()
var _encontrar := Gesto.new()
var _choque_de_beto := StaticBody3D.new()
var _sobre: Node3D
var _eligiendo := false
var _campo := 0.0
var _hoyos := PackedVector3Array(CRATERES)


func _choques() -> Array[Array]:
	# El reparo y el claro de atrás, hasta donde está Beto
	return [[Vector3(-3.6, 0, 6), Vector3(1, 40, 24)], [Vector3(4.3, 0, 6), Vector3(1, 40, 24)], [Vector3(0, 0, 11.4), Vector3(24, 40, 1)], [Vector3(0, 0, 1.8), Vector3(24, 40, 1)]] as Array[Array]


func _contar() -> void:
	_preparar_lugar()
	await _quedo_yo()
	await _hablarle_a_ramon()
	await _a_su_modo()
	await _cae_la_primera()
	await _despues()


func _unhandled_input(evento: InputEvent) -> void:
	# Lo que hay que elegir no se saltea
	if not _eligiendo:
		super(evento)


# --- El lugar

## Como los dejó la escena 5: los cuatro alrededor de la lata, y Ramón que acaba de decir que se queda.
func _ocupar_lugares() -> void:
	super()
	for quien: String in LUGARES:
		_al_reparo(quien)
	_fusil_de_ramon.hide()
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	for i: Interprete in [martin, beto, sosa]:
		i.cuerpo.torso = Vector3(0.30, 0, 0)
		i.cuerpo.manos("rodillas", 0.0)
		i.cuerpo.mirar(ramon)
		i.cuerpo.tirita = 0.45
		i.cara.gesto = "Miedo"
		i.cara.gesto_al_hablar = ""
		i.cara.fuerza = 0.4
	martin.cuerpo.manias = true
	sosa.cara.gesto = "Triste"
	ramon.cuerpo.manos("falda", 0.0)
	ramon.cuerpo.torso = Vector3(0.14, 0, 0)
	await _pausa(0.5)
	_seguirlo()
	ramon.cuerpo.tirita = 0.1
	ramon.cuerpo.respira = 10.0
	ramon.cuerpo.vida = 0.4
	ramon.cuerpo.mirar(_brasas)
	ramon.cara.gesto = "Triste"
	ramon.cara.gesto_al_hablar = ""
	ramon.cara.fuerza = 0.2
	_asentar_a_todos()


func _preparar_lugar() -> void:
	super()
	Sonidos.temblo.connect(_sacudir)
	_campo = _jugador.camara().fov
	_brasas.vivas = SOPLIDOS[-1]
	_poner_gesto(_agacharse, "Agacharte con Ramón", _piso(LUGARES["Ramón"][0].x, LUGARES["Ramón"][0].y, 0.6), Vector3(0.9, 1.3, 0.9))
	_poner_gesto(_cubrirlo, "Cubrir a Ramón con el cuerpo", _agacharse.global_position, Vector3(0.9, 1.4, 0.9))
	_poner_gesto(_tirarlo, "Tirar a Beto al suelo", _piso(BETO_AFUERA.x, BETO_AFUERA.y, 1.0), Vector3(1.2, 2.0, 1.2))
	_poner_gesto(_encontrar, "", _piso(RAMON_SALIO.x, RAMON_SALIO.y, 0.5), Vector3(0.8, 1.4, 0.8))
	for datos: Array in [[_beto, "Beto", beto_de_pie], [_sosa, "Sosa", sosa_de_pie]]:
		var c := datos[0] as Caminante
		c.nombre = datos[1]
		c.modelo = datos[2]
		add_child(c)
		c.hide()
	# Para que Martín, corriendo, no lo atraviese
	var bulto := CollisionShape3D.new()
	var tubo := CylinderShape3D.new()
	tubo.radius = 0.28
	tubo.height = 1.7
	bulto.shape = tubo
	_choque_de_beto.add_child(bulto)
	add_child(_choque_de_beto)
	_choque_de_beto.position = Vector3(0, -50, 0)


## Uno de los dos deja de estar sentado y pasa a estar de pie, o al revés.
func _parar(quien: Caminante, si: bool) -> void:
	quien.visible = si
	var sentado := _gente[quien.nombre]
	sentado.visible = not si
	for forma: CollisionShape3D in sentado.find_children("*", "CollisionShape3D", true, false):
		forma.disabled = si
	_dialogo.lugares[quien.nombre] = quien if si else _gente[quien.nombre]


# --- 1. "Quedo yo"

func _quedo_yo() -> void:
	tramo = Tramo.QUEDO_YO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	Sonidos.bucle(&"viento_suave", 3.0)
	_los_cuatro()
	await _pausa(1.0)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	await _pantalla.abrir_telon(1.8 if not _apurado else 0.1)
	await _pausa(3.0)
	# A Beto no le llegó: le estaba mirando las manos
	_primer_plano("Beto", "Martín", 0.80, 0.62, 0.02, 30.0)
	beto.cuerpo.mirar(martin, 3.0)
	await _pausa(1.0)
	await _decir("de_queda_1")
	martin.cuerpo.mirar(beto, 2.6)
	await _pausa(0.4)
	_primer_plano("Martín", "Beto", 0.78, -0.55, 0.02, 29.0)
	await _pausa(0.6)
	await _decir("de_queda_2")
	_primer_plano("Beto", "Martín", 0.76, 0.62, 0.01, 28.0)
	await _pausa(0.8)
	await _decir("de_queda_3")
	beto.cuerpo.mirar(ramon, 1.8)
	beto.cara.gesto = "Triste"
	await _pausa(1.6)
	_hombro_de_sosa()
	_poste.hide()
	sosa.cuerpo.mirar(ramon, 2.4)
	sosa.cuerpo.mano("r", "abierta", 1.0)
	await _pausa(0.6)
	await _decir("de_queda_4")
	sosa.cuerpo.mano("r", "rodillas", 1.0)
	await _pausa(0.8)
	_primer_plano("Ramón", "Sosa", 0.76, 0.50, 0.0, 28.0, 12.0, 0.16)
	ramon.cuerpo.mirar(sosa, 1.4)
	await _pausa(1.6)
	await _decir("de_queda_5")
	await _pausa(2.0)
	_poste.show()
	await _fuego_propio()
	await _se_van_a_buscar_la_bajada()


## La radio que ordenó bajar ahora avisa por qué.
func _fuego_propio() -> void:
	var martin := _gente["Martín"]
	var sosa := _gente["Sosa"]
	_prender_radio(true)
	_los_dos_de_la_radio()
	for i: Interprete in [martin, sosa]:
		i.cuerpo.mirar(_radio, 4.0)
	await _pausa(1.2)
	_decir("de_radio_1")
	await _pausa(2.5)
	# Mientras habla la radio: Ramón la oye y no se mueve, y Beto la lee en la cara de Sosa
	var ramon := _gente["Ramón"]
	_primer_plano("Ramón", "Sosa", 0.78, 0.50, 0.0, 28.0, 10.0)
	ramon.cuerpo.mirar(_radio, 1.6)
	await _pausa(1.9)
	_gente["Beto"].cuerpo.mirar(sosa, 2.6)
	_primer_plano("Beto", "Sosa", 0.80, -0.55, 0.01, 29.0)
	while _dialogo.activo() and not _apurado:
		await get_tree().process_frame
	await _pausa(0.5)
	_primer_plano("Martín", "Sosa", 0.78, 0.55, 0.01, 28.0)
	martin.cuerpo.mirar(sosa, 3.0)
	martin.cara.fuerza = 0.6
	await _pausa(0.8)
	await _decir("de_radio_2")
	_primer_plano("Sosa", _radio.position + Vector3.UP * 0.5, 0.80, 0.55, 0.0, 29.0, 10.0, 0.14)
	await _pausa(1.4)
	await _decir("de_radio_3")
	await _pausa(0.5)
	sosa.cuerpo.mano("r", "oreja", 0.0)
	sosa.cuerpo.torso = Vector3(0.16, 0.05, 0)
	sosa.cuerpo.asentar()
	for i in 2:
		await get_tree().process_frame
	_tomar_el_tubo()
	_plano_de_la_radio()
	sosa.cara.gesto = "Enojo"
	sosa.cara.gesto_al_hablar = "Enojo"
	sosa.cara.fuerza = 0.55
	await _pausa(0.4)
	await _decir("de_radio_4")
	# Queda el soplido, y después ni eso
	await _pausa(2.6)
	_prender_radio(false)
	sosa.cuerpo.mano("r", "falda", 1.2)
	await _pausa(1.4)


func _se_van_a_buscar_la_bajada() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	_primer_plano("Sosa", "Beto", 0.86, 0.5, 0.0, 32.0)
	sosa.cara.gesto = "Miedo"
	sosa.cara.gesto_al_hablar = ""
	sosa.cara.fuerza = 0.3
	sosa.cuerpo.mirar(beto, 3.0)
	sosa.cuerpo.mano("l", "abierta", 0.7)
	await _pausa(0.6)
	await _decir("de_orden_1")
	sosa.cuerpo.mano("l", "rodillas", 0.8)
	_primer_plano("Beto", "Sosa", 0.80, -0.55, 0.01, 29.0)
	beto.cuerpo.mirar(martin, 2.4)
	await _pausa(0.6)
	beto.cuerpo.mirar(ramon, 2.4)
	await _pausa(0.8)
	await _decir("de_orden_2")
	await _pausa(0.6)
	_primer_plano("Sosa", "Martín", 0.76, -0.5, 0.0, 28.0, 11.0, 0.14)
	sosa.cuerpo.mirar(martin, 2.2)
	sosa.cara.gesto = "Triste"
	sosa.cara.gesto_al_hablar = "Triste"
	sosa.cara.fuerza = 0.45
	await _pausa(1.0)
	await _decir("de_orden_3")
	martin.cuerpo.mirar(ramon, 1.6)
	await _pausa(1.4)


# --- 2. Hablarle

func _hablarle_a_ramon() -> void:
	tramo = Tramo.HABLARLE
	var ramon := _gente["Ramón"]
	await _pasar_a_la_escena()
	_parar(_beto, true)
	_parar(_sosa, true)
	_beto.poner_en(_piso(-1.20, 4.95), 2.8)
	_sosa.poner_en(_piso(-0.95, 6.60), 2.6)
	_beto.ir_por(PackedVector3Array([_piso(-1.7, 6.6), _piso(BETO_AFUERA.x, BETO_AFUERA.y)]), 1.15)
	_sosa.ir_por(PackedVector3Array([_piso(0.2, 8.6), _piso(SOSA_AFUERA.x, SOSA_AFUERA.y)]), 1.15)
	ramon.cuerpo.mirar(ramon.global_transform * Vector3(0.2, 0.25, 0.9))
	ramon.cuerpo.asentar()
	_ser_martin(Vector2(0.72, 4.62), _beto.global_position + Vector3.UP * 1.3)
	await _pantalla.abrir_telon(0.7)
	create_tween().tween_property(_jugador, "altura_ojos", 1.5, 1.6).set_trans(Tween.TRANS_SINE)
	await _esperar(2.2)
	_jugador.girar_hacia(ramon.ojos())
	await _esperar(0.8)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Hablale a Ramón")
	await _hacer(_agacharse)
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	create_tween().tween_property(_jugador, "altura_ojos", 0.86, 1.1).set_trans(Tween.TRANS_SINE)
	await _esperar(0.7)
	_jugador.girar_hacia(ramon.ojos())
	# Desde que se fueron de espaldas no se dan vuelta
	_beto.mirar_a(_piso(-3.5, 16.0))
	_sosa.mirar_a(_piso(3.0, 18.0))
	await _esperar(0.9)
	_apurado = false
	var camara := _jugador.camara()
	create_tween().tween_property(camara, "fov", DE_CERCA, 9.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _decir("de_por_1")
	await _pausa(1.6)
	ramon.cuerpo.mirar(LADERA, 1.4)
	ramon.cuerpo.manos("juntas", 1.4)
	ramon.cara.gesto_al_hablar = "Triste"
	await _pausa(1.2)
	_seguirlo()
	await _decir("de_por_2")
	await _pausa(1.6)
	ramon.cara.fuerza = 0.45
	ramon.cuerpo.torso = Vector3(0.26, 0, 0)
	_seguirlo()
	await _decir("de_por_3")
	# Se tapa la oreja: todavía lo oye
	ramon.cuerpo.mano("l", "casco", 1.2)
	await _pausa(1.6)
	ramon.cuerpo.manos("abrazo", 1.3)
	ramon.cuerpo.torso = Vector3(0.14, 0, 0)
	ramon.cuerpo.mirar(_jugador.camara(), 1.6)
	ramon.cuerpo.tirita = 0.5
	ramon.cara.fuerza = 0.7
	await _decir("de_por_4")
	_seguirlo()
	await _pausa(0.9)
	await _elegir_como()


## La vista de Martín no se le va de la cara mientras se acerca.
func _seguirlo() -> void:
	_jugador.girar_hacia(_gente["Ramón"].ojos() + Vector3.DOWN * 0.10)


func _elegir_como() -> void:
	_eligiendo = true
	_apurado = false
	_dialogo.elegida.connect(func(cual: int) -> void:
		modo = MODOS[cual]
		Decisiones.guardar(Decisiones.COMO_LO_ACOMPANO, modo)
		_eligiendo = false, CONNECT_ONE_SHOT)
	await _decir("de_elige")


# --- 3. A su modo

func _a_su_modo() -> void:
	tramo = Tramo.A_SU_MODO
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	await _pasar_a_la_escena()
	_jugador.camara().fov = _campo
	_mudar(martin, A_SU_LADO if modo == "Quedarse" else ENFRENTE, LUGARES["Ramón"][1] + Vector2(0.4, -0.7) if modo == "Quedarse" else LUGARES["Ramón"][0])
	martin.show()
	martin.cuerpo.manias = false
	martin.cuerpo.tirita = 0.3
	martin.cuerpo.torso = Vector3(0.12, 0, 0)
	martin.cuerpo.manos("rodillas", 0.0)
	martin.cuerpo.mirar(ramon)
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = ""
	martin.cara.fuerza = 0.3
	ramon.cuerpo.mirar(martin)
	martin.cuerpo.asentar()
	ramon.cuerpo.asentar()
	_poste.hide()
	match modo:
		"Quedarse": await _me_quedo_con_vos()
		"Rastra": await _a_la_rastra()
		_: await _quien_la_lleva()
	_poste.show()


func _de_costado(lado := 1.0, lejos := 1.75) -> void:
	var a := _gente["Martín"].ojos()
	var b := _gente["Ramón"].ojos()
	var medio := (a + b) * 0.5
	var eje := (b - a).normalized().cross(Vector3.UP) * lado
	_cine.plano(medio + eje * lejos + Vector3.UP * 0.12, medio + Vector3.DOWN * 0.20, 38.0, medio, 14.0, medio + eje * (lejos - 0.25) + Vector3.UP * 0.08)


## Los dos sentados, hombro con hombro, vistos desde la lata.
func _hombro_con_hombro() -> void:
	var medio := (_gente["Martín"].ojos() + _gente["Ramón"].ojos()) * 0.5
	var adelante := (_gente["Ramón"].global_basis.z + _gente["Martín"].global_basis.z).normalized()
	_cine.plano(medio + adelante * 1.75 + Vector3.UP * 0.10, medio + Vector3.DOWN * 0.16, 36.0, medio, 14.0, medio + adelante * 1.50 + Vector3.UP * 0.06)


func _me_quedo_con_vos() -> void:
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	_hombro_con_hombro()
	await _pantalla.abrir_telon(0.6)
	await _pausa(0.6)
	await _decir("de_quedo_1")
	martin.cuerpo.manos("abrazo", 1.4)
	martin.cuerpo.mirar(_brasas, 1.6)
	await _pausa(0.6)
	await _decir("de_quedo_2")
	await _pausa(3.2)
	_primer_plano("Ramón", "Martín", 0.78, 0.60, 0.0, 28.0, 12.0)
	ramon.cuerpo.mirar(martin, 1.8)
	await _pausa(1.4)
	await _decir("de_quedo_3")
	_primer_plano("Martín", _brasas.position + Vector3.UP * 0.4, 0.78, -0.45, 0.0, 28.0, 10.0)
	await _pausa(0.9)
	await _decir("de_quedo_4")
	await _pausa(1.2)
	_primer_plano("Ramón", "Martín", 0.74, 0.60, 0.0, 28.0)
	ramon.cara.gesto = "Enojo"
	ramon.cara.gesto_al_hablar = "Enojo"
	ramon.cara.fuerza = 0.35
	await _pausa(0.5)
	await _decir("de_quedo_5")
	_primer_plano("Martín", "Ramón", 0.76, -0.60, 0.0, 28.0)
	martin.cuerpo.mirar(ramon, 2.0)
	await _pausa(1.4)
	await _decir("de_quedo_6")
	await _pausa(0.8)
	# Eso no se lo esperaba
	_primer_plano("Ramón", _brasas.position, 0.72, 0.40, 0.0, 27.0, 13.0, 0.16)
	ramon.cuerpo.mirar(ramon.global_transform * Vector3(0.0, 0.35, 0.7), 1.2)
	ramon.cara.gesto = "Triste"
	ramon.cara.gesto_al_hablar = "Triste"
	ramon.cara.fuerza = 0.75
	ramon.cuerpo.respira = 20.0
	await _pausa(2.8)
	await _decir("de_quedo_7")
	await _pausa(0.8)
	_hombro_con_hombro()
	martin.cuerpo.mirar(_brasas, 1.6)
	await _pausa(0.9)
	await _decir("de_quedo_8")
	await _pausa(3.0)


func _a_la_rastra() -> void:
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	martin.cara.gesto = "Enojo"
	martin.cara.gesto_al_hablar = "Enojo"
	martin.cara.fuerza = 0.6
	martin.cuerpo.torso = Vector3(0.34, 0, 0)
	martin.cuerpo.asentar()
	_de_costado()
	await _pantalla.abrir_telon(0.4)
	# Lo agarra de la campera, con las dos manos
	var pecho := ramon.cuerpo.hueso("spine_03").origin
	var hacia := (pecho - martin.global_position) * Vector3(1, 0, 1)
	hacia = hacia.normalized()
	var costado := Vector3.UP.cross(hacia)
	for lado: String in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		martin.cuerpo.tocar(lado, pecho - hacia * 0.27 + costado * s * 0.11 + Vector3.UP * 0.02, hacia + Vector3.UP * 0.35, -costado * s, 0.45, 0.85)
	await _pausa(0.45)
	ramon.cuerpo.sobresaltar(0.5)
	ramon.cuerpo.torso = Vector3(0.30, 0, 0)
	ramon.cara.gesto = "Miedo"
	ramon.cara.gesto_al_hablar = "Enojo"
	ramon.cara.fuerza = 0.5
	await _pausa(0.5)
	await _decir("de_rastra_1")
	await _pausa(0.3)
	_primer_plano("Martín", "Ramón", 0.74, -0.70, 0.02, 30.0)
	await _pausa(0.5)
	await _decir("de_rastra_2")
	_primer_plano("Ramón", "Martín", 0.74, 0.70, 0.02, 30.0)
	ramon.cara.gesto = "Enojo"
	ramon.cara.fuerza = 1.0
	ramon.cuerpo.tirita = 1.0
	ramon.cuerpo.respira = 28.0
	await _decir("de_rastra_3")
	_primer_plano("Martín", "Ramón", 0.70, -0.70, 0.01, 29.0)
	martin.cara.fuerza = 1.0
	await _decir("de_rastra_4")
	await _pausa(1.6)
	# Se oye gritar, y lo suelta
	_de_costado()
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = "Triste"
	martin.cara.fuerza = 0.5
	martin.cuerpo.manos("rodillas", 1.4)
	martin.cuerpo.torso = Vector3(0.10, 0, 0)
	ramon.cuerpo.torso = Vector3(0.16, 0, 0)
	ramon.cuerpo.manos("abrazo", 1.3)
	ramon.cuerpo.mirar(_brasas, 1.8)
	await _pausa(2.4)
	_primer_plano("Ramón", _brasas.position, 0.76, 0.45, 0.0, 28.0, 11.0)
	ramon.cara.gesto = "Triste"
	ramon.cara.gesto_al_hablar = "Triste"
	ramon.cara.fuerza = 0.7
	await _pausa(1.2)
	await _decir("de_rastra_5")
	await _pausa(0.9)
	_primer_plano("Martín", "Ramón", 0.76, -0.60, 0.0, 28.0, 11.0)
	await _pausa(0.8)
	await _decir("de_rastra_6")
	await _pausa(1.2)
	ramon.cuerpo.mirar(martin, 1.6)
	_primer_plano("Ramón", "Martín", 0.74, 0.60, 0.0, 28.0)
	await _pausa(2.6)


func _quien_la_lleva() -> void:
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	_primer_plano("Ramón", "Martín", 0.80, 0.60, 0.0, 30.0, 12.0)
	await _pantalla.abrir_telon(0.6)
	await _pausa(1.0)
	# La tenía encima, no en la mochila
	ramon.cuerpo.mano("r", "pecho", 1.2)
	ramon.cuerpo.mirar(ramon.global_transform * Vector3(-0.05, 0.40, 0.4), 1.8)
	await _pausa(2.0)
	_sobre = _hacer_sobre()
	ramon.cuerpo.asentar()
	_dar_en_la_mano("Ramón", "r", _sobre, _palma("Ramón", "r", 0.062))
	_de_costado()
	ramon.cuerpo.mano("r", "abierta", 1.3)
	ramon.cuerpo.torso = Vector3(0.28, 0, 0)
	ramon.cuerpo.mirar(martin, 2.0)
	await _pausa(1.5)
	await _decir("de_carta_1")
	await _pausa(0.5)
	_ver_el_sobre()
	martin.cuerpo.mirar(_sobre, 2.0)
	await _pausa(2.6)
	_primer_plano("Martín", "Ramón", 0.76, -0.60, 0.0, 28.0, 10.0)
	await _pausa(0.6)
	await _decir("de_carta_2")
	_primer_plano("Ramón", "Martín", 0.76, 0.60, 0.0, 28.0, 10.0)
	await _pausa(0.7)
	await _decir("de_carta_3")
	await _pausa(0.4)
	_primer_plano("Martín", "Ramón", 0.74, -0.60, 0.0, 28.0, 10.0)
	martin.cuerpo.mirar(LADERA, 1.8)
	await _pausa(1.2)
	await _decir("de_carta_4")
	martin.cuerpo.mirar(ramon, 1.8)
	# Mira para abajo, mira el sobre, y tarda
	_primer_plano("Ramón", LADERA, 0.74, 0.35, 0.0, 28.0, 14.0, 0.16)
	ramon.cuerpo.mirar(LADERA, 1.2)
	await _pausa(2.4)
	ramon.cuerpo.mirar(_sobre, 1.4)
	ramon.cara.gesto_al_hablar = "Triste"
	ramon.cara.fuerza = 0.8
	ramon.cuerpo.respira = 20.0
	await _pausa(2.4)
	await _decir("de_carta_5")
	await _pausa(1.0)
	_de_costado()
	# Le cierra la mano sobre el sobre
	var mano := ramon.cuerpo.muneca("r")
	var hacia := ((mano.origin - martin.global_position) * Vector3(1, 0, 1)).normalized()
	martin.cuerpo.tocar("l", mano.origin + Vector3.UP * 0.055 - hacia * 0.02, hacia, Vector3.DOWN, 1.3, 0.35)
	await _pausa(1.2)
	await _decir("de_carta_6")
	await _pausa(0.8)
	martin.cuerpo.mano("l", "rodillas", 1.4)
	ramon.cuerpo.mano("r", "pecho", 1.6)
	await _pausa(2.6)


func _ver_el_sobre() -> void:
	var en := _sobre.global_position
	var b := _gente["Ramón"].global_basis
	_cine.plano(en + b * Vector3(0.22, 0.34, 0.34), en, 32.0, en, 8.0, en + b * Vector3(0.18, 0.30, 0.30))


## Un sobre gastado, doblado al medio.
func _hacer_sobre() -> Node3D:
	var papel := StandardMaterial3D.new()
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.02
	var usado := Gradient.new()
	usado.colors = PackedColorArray([Color(0.30, 0.26, 0.19), Color(0.52, 0.47, 0.37)])
	var manchas := NoiseTexture2D.new()
	manchas.width = 128
	manchas.height = 128
	manchas.noise = ruido
	manchas.color_ramp = usado
	papel.albedo_texture = manchas
	papel.roughness = 1.0
	papel.metallic_specular = 0.1
	var forma := BoxMesh.new()
	forma.size = Vector3(0.082, 0.004, 0.125)
	forma.material = papel
	var m := MeshInstance3D.new()
	m.mesh = forma
	# Apoyado en la palma, atravesado
	var mano := _mano_abierta("Ramón", "r")
	m.basis = Basis(mano.x.normalized(), mano.y, mano.z)
	var sobre := Node3D.new()
	sobre.add_child(m)
	return sobre


# --- 4. Cae la primera

## Martín está con Ramón; Beto, de espaldas y en lo abierto. Hay tiempo para uno.
func _cae_la_primera() -> void:
	tramo = Tramo.CAE
	var ramon := _gente["Ramón"]
	await _pantalla.cerrar_telon(0.3)
	_apurado = false
	ramon.cuerpo.mirar(LADERA)
	ramon.cuerpo.manos("falda" if modo != "Carta" else "pecho", 0.0)
	ramon.cuerpo.asentar()
	_beto.poner_en(_piso(BETO_AFUERA.x, BETO_AFUERA.y), PI)
	_sosa.poner_en(_piso(SOSA_AFUERA.x, SOSA_AFUERA.y), PI)
	_ser_martin(Vector2(1.45, 4.98), ramon.ojos())
	_jugador.altura_ojos = 0.9
	await _pantalla.abrir_telon(0.4)
	await _esperar(1.4)
	await _silba_y_cae(Vector3(-30, 0, 34))
	for i: Interprete in [ramon]:
		i.cuerpo.torso = Vector3(0.34, 0, 0)
	_jugador.girar_hacia(_sosa.global_position + Vector3.UP * 1.4)
	_sosa.mirar_a(_jugador.global_position)
	_dialogo.empezar("de_cae_1")
	create_tween().tween_property(_jugador, "altura_ojos", 1.45, 0.8).set_trans(Tween.TRANS_SINE)
	await _esperar(1.5)
	_jugador.girar_hacia(_beto.global_position + Vector3.UP * 1.3)
	await _esperar(0.9)
	_jugador.puede_correr = true
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Beto no oye. Ramón no se mueve")
	_pantalla.mostrar_mensaje("Mayúsculas: correr", 4.0)
	_choque_de_beto.position = _piso(BETO_AFUERA.x, BETO_AFUERA.y, 0.85)
	await _para_uno_solo()
	_choque_de_beto.position = Vector3(0, -50, 0)
	_jugador.libre = false
	_jugador.puede_correr = false
	_pantalla.mostrar_objetivo("")
	($Pantalla/Punto as Control).hide()
	Decisiones.guardar(Decisiones.A_QUIEN_CUBRIO, fue_a)
	await _al_suelo()


func _para_uno_solo() -> void:
	fue_a = ""
	var va := func(quien: String) -> void:
		if fue_a == "":
			fue_a = quien
	_tirarlo.hecho.connect(va.bind("Beto"), CONNECT_ONE_SHOT)
	_cubrirlo.hecho.connect(va.bind("Ramon"), CONNECT_ONE_SHOT)
	for g: Gesto in [_tirarlo, _cubrirlo]:
		g.habilitado = true
		g.collision_layer = 2
	# Pegado a Beto alcanza con estar ahí: corriendo no hay que apuntarle justo
	var rayo := _jugador.camara().get_node("Rayo") as RayCast3D
	rayo.hit_from_inside = true
	var reloj := 0.0
	var van := 0
	var dicho := false
	while fue_a == "" and reloj < HAY_TIEMPO:
		await get_tree().process_frame
		reloj += get_process_delta_time()
		if not dicho and reloj > 1.0 and not _dialogo.activo():
			dicho = true
			_dialogo.empezar("de_cae_2")
		if van < CAEN.size() and reloj > CAEN[van].y:
			_silba_y_cae(CAEN[van])
			van += 1
	for g: Gesto in [_tirarlo, _cubrirlo]:
		g.habilitado = false
		g.collision_layer = 0
	rayo.hit_from_inside = false
	if fue_a == "":
		fue_a = "Nadie"


func _silba_y_cae(donde: Vector3) -> void:
	var en := _piso(donde.x, donde.z)
	Sonidos.tocar_en(&"silbido", en.lerp(_jugador.global_position, 0.6) + Vector3.UP * 6.0)
	# Sosa la oye venir y se agacha. Beto sigue parado
	if _sosa.visible and _sosa.modo == Caminante.Modo.QUIETO:
		_sosa.quieto(true)
	await _esperar(SILBA)
	# Sin aturdir: tiene que oírse venir la siguiente
	Explosion.en(self, en, false, 0.0)
	_hacer_hoyo(Vector3(en.x, en.z, 1.7))


## Un cráter más en el suelo. El dibujo del piso tiene lugar para dieciséis.
func _hacer_hoyo(cual: Vector3) -> void:
	_hoyos.append(cual)
	var todos := _hoyos.duplicate()
	todos.resize(16)
	(suelo as ShaderMaterial).set_shader_parameter("crateres", todos)


## Lo que pega cerca se siente en la vista del que juega. En los planos de cine ya lo hace la cámara de cine.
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


## Se tira encima del que eligió. Después, tierra y nada más.
func _al_suelo() -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sonidos.tocar_en(&"silbido", _jugador.global_position + Vector3(2, 5, 3))
	match fue_a:
		"Beto":
			var hacia := (_beto.global_position - _jugador.global_position) * Vector3(1, 0, 1)
			hacia = hacia.normalized()
			_jugador.girar_hacia(_beto.global_position + hacia * 0.5 + Vector3.UP * 0.7)
			t.tween_property(_jugador, "global_position", _beto.global_position - hacia * 0.10, 0.75).set_delay(0.12)
			t.tween_property(_jugador, "altura_ojos", 0.62, 0.80).set_delay(0.20)
			# Lo agarra de atrás y se van los dos para adelante
			_beto.mirar_a(Vector3.ZERO)
			var parado := _beto.quaternion
			var tirado := Quaternion(Vector3.UP.cross(hacia), 1.42) * parado
			t.tween_method(func(cuanto: float) -> void: _beto.quaternion = parado.slerp(tirado, cuanto), 0.0, 1.0, 0.78).set_delay(0.24)
		"Ramon":
			var ramon := _gente["Ramón"]
			_jugador.girar_hacia(ramon.ojos() + Vector3.DOWN * 0.35)
			t.tween_property(_jugador, "altura_ojos", 0.62, 0.7)
			t.tween_property(_jugador, "global_position", _jugador.global_position.lerp(ramon.global_position, 0.35), 0.7)
			ramon.cuerpo.manos("casco", 0.4)
			ramon.cuerpo.torso = Vector3(0.5, 0, 0)
			_sosa.ir_a(_beto.global_position, 3.4)
		_:
			# No supo para dónde ir. El que se levanta es Ramón
			_jugador.girar_hacia(_jugador.global_position + Vector3(0.6, 0.2, -0.8))
			t.tween_property(_jugador, "altura_ojos", 0.25, 0.6).set_delay(0.5)
			_sosa.ir_a(_beto.global_position, 3.4)
	await _esperar(1.05 if fue_a == "Beto" else 0.8)
	# Se llega a ver el fogonazo y la tierra encima
	Explosion.en(self, _piso(LA_QUE_PEGA.x, LA_QUE_PEGA.y))
	await _esperar(0.22)
	await _pantalla.cerrar_telon(0.05)
	Sonidos.parar(&"viento_suave", 0.1)
	_brasas.vivas = 0.0
	await _esperar(1.2)
	Sonidos.tocar_en(&"tierra_cayendo", _jugador.global_position)
	await _esperar(2.6)


# --- 5. Después

func _despues() -> void:
	tramo = Tramo.DESPUES
	_apurado = false
	_acomodar_despues()
	Sonidos.bucle(&"viento_suave", 5.0)
	Sonidos.bucle(&"respira_temblando", 2.0)
	_cine.cerrar_franjas(true, true)
	match fue_a:
		"Beto": await _fue_a_beto()
		"Ramon": await _cubrio_a_ramon()
		_: await _no_eligio()
	await _la_pierna()


## El humo que quedó, el pozo nuevo y cada uno donde cayó.
func _acomodar_despues() -> void:
	var humo := Humareda.new()
	humo.alto = 9.0
	humo.ancho = 1.6
	humo.color = POLVO
	add_child(humo)
	humo.position = _piso(LA_QUE_PEGA.x, LA_QUE_PEGA.y)
	_hacer_hoyo(Vector3(LA_QUE_PEGA.x, LA_QUE_PEGA.y, 1.5))
	_aire.fog_depth_end = 40.0
	_brasas.vivas = 0.0
	# Afuera del reparo no llega ninguna de las luces de adentro
	var l := OmniLight3D.new()
	l.light_color = Color(0.70, 0.79, 0.92)
	l.light_energy = 0.8
	l.omni_range = 6.0
	l.light_size = 0.8
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.light_cull_mask = ~2
	add_child(l)
	l.position = _piso(-2.6, 7.6, 2.4)
	_parar(_beto, false)
	_parar(_sosa, false)
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	martin.show()
	if fue_a == "Beto":
		_mudar(ramon, RAMON_SALIO, Vector2(-2.4, 6.6))
		_mudar(martin, Vector2(-2.25, 7.35), Vector2(-1.4, 7.9))
		_mudar(beto, Vector2(-1.45, 7.75), Vector2(-2.3, 7.4))
	else:
		_al_reparo("Ramón")
		_mudar(martin, A_SU_LADO, Vector2(2.2, 4.6))
		_mudar(beto, Vector2(1.20, 5.25), LUGARES["Ramón"][0])
	_mudar(sosa, Vector2(2.02, 4.10) if fue_a != "Beto" else Vector2(-2.35, 5.10), Vector2(ramon.position.x, ramon.position.z))
	for i: Interprete in _gente.values():
		i.cuerpo.manias = false
		i.cuerpo.tirita = 0.6
		i.cuerpo.respira = 26.0
		i.cuerpo.torso = Vector3(0.24, 0, 0)
		i.cuerpo.manos("rodillas", 0.0)
		i.cara.gesto = "Miedo"
		i.cara.gesto_al_hablar = ""
		i.cara.fuerza = 0.5
		i.cuerpo.mirar(ramon if i != ramon else martin)
	_agarrarse_la_pierna()
	_asentar_a_todos()


## Medio recostado, con la pierna estirada y las dos manos encima.
func _agarrarse_la_pierna() -> void:
	var ramon := _gente["Ramón"]
	ramon.cuerpo.recostado = 0.45
	ramon.cuerpo.torso = Vector3(0.12, 0, 0)
	ramon.cuerpo.pie_l = Vector3(0.16, 0.085, 0.66)
	ramon.cuerpo.pie_r = Vector3(-0.17, 0.09, 0.40)
	ramon.cuerpo.asentar()
	ramon.cuerpo.vida = 0.9
	# El dolor le mueve la espalda: es el movimiento de un herido que se agarra la pierna
	if not ramon.cuerpo.actor.has_animation_library("heridos"):
		ramon.cuerpo.actor.add_animation_library("heridos", Soldado.HERIDOS)
	ramon.cuerpo.movimiento = "heridos/HeridoSentado"
	ramon.cara.gesto = "Miedo"
	ramon.cara.fuerza = 0.8
	var b := ramon.global_basis
	for lado: String in ["l", "r"]:
		var s := 1.0 if lado == "l" else -1.0
		ramon.cuerpo.tocar(lado, ramon.global_transform * Vector3(0.13 + s * 0.06, 0.36 - s * 0.02, 0.24 + s * 0.05), b * Vector3(-s * 0.7, -0.3, 0.6), b * Vector3(-s * 0.3, -1.0, 0.0), 0.0, 0.45)


func _fue_a_beto() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	martin.cuerpo.mirar(beto)
	beto.cuerpo.mirar(martin)
	_asentar_a_todos()
	_primer_plano("Beto", "Martín", 0.84, 0.60, 0.0, 31.0, 10.0)
	await _pantalla.abrir_telon(0.8)
	await _pausa(1.0)
	await _decir("de_fue_1")
	beto.cuerpo.mirar(_piso(1.4, 7.2, 0.2), 2.2)
	beto.cara.fuerza = 0.8
	await _pausa(2.0)
	await _decir("de_fue_2")
	_primer_plano("Martín", "Beto", 0.80, -0.55, 0.0, 30.0, 10.0)
	await _pausa(0.8)
	await _decir("de_fue_3")
	# Y ahí se acuerda del otro
	martin.cuerpo.mirar(_piso(LUGARES["Ramón"][0].x, LUGARES["Ramón"][0].y, 0.6), 4.0)
	martin.cara.fuerza = 0.9
	await _pausa(1.6)
	await _buscar_entre_el_humo("Ramón", _piso(-2.05, 7.55), RAMON_SALIO)
	_mudar(martin, Vector2(-2.05, 5.95), RAMON_SALIO)
	martin.show()
	_mudar(beto, Vector2(-1.30, 6.45), RAMON_SALIO)
	martin.cuerpo.mirar(ramon)
	beto.cuerpo.mirar(ramon)
	_asentar_a_todos()
	_primer_plano("Ramón", "Martín", 0.84, 0.45, 0.02, 31.0, 14.0, 0.16)
	await _pantalla.abrir_telon(0.5)
	await _pausa(1.4)
	match modo:
		"Quedarse":
			await _decir("de_fue_quedo_1")
			await _pausa(0.6)
			_primer_plano("Martín", "Ramón", 0.78, -0.55, 0.0, 29.0)
			await _pausa(0.8)
			await _decir("de_fue_quedo_2")
			_primer_plano("Ramón", "Martín", 0.76, 0.45, 0.0, 28.0, 11.0)
			await _pausa(1.4)
			await _decir("de_fue_quedo_3")
		"Rastra":
			ramon.cara.gesto_al_hablar = "Sonrisa"
			await _decir("de_fue_rastra_1")
			await _pausa(0.4)
			_primer_plano("Martín", "Ramón", 0.76, -0.55, 0.0, 29.0)
			martin.cara.gesto = "Sonrisa"
			martin.cara.gesto_al_hablar = "Sonrisa"
			martin.cara.fuerza = 0.35
			await _pausa(0.8)
			await _decir("de_fue_rastra_2")
		_:
			await _decir("de_fue_carta_1")
			await _pausa(0.4)
			_primer_plano("Martín", "Ramón", 0.76, -0.55, 0.0, 29.0)
			await _pausa(0.8)
			await _decir("de_fue_carta_2")
			_primer_plano("Ramón", "Martín", 0.76, 0.45, 0.0, 28.0)
			await _pausa(0.8)
			await _decir("de_fue_carta_3")
	await _pausa(1.4)


func _cubrio_a_ramon() -> void:
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	_poste.hide()
	_primer_plano("Ramón", "Martín", 0.82, 0.55, 0.02, 31.0, 14.0, 0.16)
	await _pantalla.abrir_telon(0.8)
	await _pausa(1.6)
	match modo:
		"Quedarse":
			await _decir("de_cubre_quedo_1")
			_primer_plano("Martín", "Ramón", 0.78, -0.55, 0.0, 29.0)
			await _pausa(1.0)
			await _decir("de_cubre_quedo_2")
		"Rastra":
			await _decir("de_cubre_rastra_1")
			await _pausa(1.6)
			# Le dice que lo suelte, y el que agarra es él
			var manga := martin.cuerpo.hueso("lowerarm_r").origin
			ramon.cuerpo.tocar("l", manga, (manga - ramon.global_position).normalized(), Vector3.DOWN, 0.7, 0.8)
			await _pausa(0.8)
			await _decir("de_cubre_rastra_2")
		_:
			await _decir("de_cubre_carta_1")
			_primer_plano("Martín", "Ramón", 0.78, -0.55, 0.0, 29.0)
			await _pausa(1.0)
			await _decir("de_cubre_carta_2")
	await _pausa(1.2)
	await _le_reclama_beto()


## No se ve a un metro. Martín camina llamando al otro hasta que lo encuentra.
func _buscar_entre_el_humo(quien: String, desde: Vector3, esta: Vector2) -> void:
	await _pasar_a_la_escena()
	# Sosa todavía no llegó
	_gente["Sosa"].hide()
	_aire.fog_depth_begin = 0.4
	_aire.fog_depth_end = 6.5
	_aire.fog_density = 0.985
	_aire.fog_sky_affect = 1.0
	_ser_martin(Vector2(desde.x, desde.z), _piso(esta.x, esta.y, 0.5) + Vector3(1.6, 0.6, 0))
	_encontrar.global_position = _piso(esta.x, esta.y, 0.5)
	_encontrar.cartel = "Agacharte con %s" % quien
	await _pantalla.abrir_telon(0.4)
	create_tween().tween_property(_jugador, "altura_ojos", 1.5, 1.2).set_trans(Tween.TRANS_SINE)
	await _esperar(0.8)
	_dialogo.empezar("de_busca_" + quien.to_lower().replace("ó", "o"))
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Buscá a %s" % quien)
	await _hacer(_encontrar)
	await _pasar_a_la_escena()
	_gente["Sosa"].show()
	_aire.fog_depth_begin = 3.0
	_aire.fog_depth_end = 40.0
	_aire.fog_density = 0.93
	_aire.fog_sky_affect = 0.75


## A Beto lo tiró Sosa. Vio que Martín corría para el otro lado.
func _le_reclama_beto() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	_mudar(beto, Vector2(-1.45, 7.75), Vector2(-2.3, 7.4))
	_asentar_a_todos()
	await _buscar_entre_el_humo("Beto", _piso(1.45, 4.98), Vector2(-1.45, 7.75))
	_mudar(martin, Vector2(-2.25, 7.35), Vector2(-1.4, 7.9))
	martin.show()
	martin.cuerpo.mirar(beto)
	beto.cuerpo.mirar(martin)
	_asentar_a_todos()
	_primer_plano("Beto", "Martín", 0.82, 0.55, 0.0, 30.0, 12.0)
	await _pantalla.abrir_telon(0.4)
	beto.cara.gesto = "Triste"
	beto.cara.gesto_al_hablar = "Triste"
	await _pausa(1.2)
	await _decir("de_beto_1")
	martin.cuerpo.mirar(beto, 2.4)
	await _pausa(0.4)
	_primer_plano("Martín", "Beto", 0.78, -0.55, 0.0, 29.0, 10.0)
	martin.cara.gesto = "Triste"
	martin.cara.gesto_al_hablar = "Triste"
	await _pausa(1.4)
	await _decir("de_beto_2")
	await _pausa(0.6)
	_primer_plano("Beto", "Martín", 0.78, 0.62, 0.0, 29.0, 12.0)
	beto.cuerpo.mirar(_piso(LUGARES["Ramón"][0].x, LUGARES["Ramón"][0].y, 0.7), 1.8)
	await _pausa(1.8)
	await _decir("de_beto_3")
	await _pausa(1.4)
	# Vuelven los dos adonde está Ramón
	await _pantalla.cerrar_telon(0.5)
	_mudar(beto, Vector2(1.20, 5.25), LUGARES["Ramón"][0])
	_mudar(martin, A_SU_LADO, Vector2(2.2, 4.6))
	for i: Interprete in [martin, beto]:
		i.cuerpo.mirar(_gente["Ramón"])
	_asentar_a_todos()
	_primer_plano("Sosa", "Ramón", 0.84, -0.50, 0.02, 31.0)
	await _pantalla.abrir_telon(0.4)


func _no_eligio() -> void:
	var martin := _gente["Martín"]
	var ramon := _gente["Ramón"]
	_poste.hide()
	martin.cara.fuerza = 0.9
	_primer_plano("Martín", "Ramón", 0.82, -0.55, 0.0, 30.0, 10.0)
	await _pantalla.abrir_telon(0.8)
	await _pausa(1.8)
	await _decir("de_nadie_1")
	await _pausa(0.9)
	martin.cuerpo.mirar(martin.global_transform * Vector3(0, 0.35, 0.7), 1.8)
	await _decir("de_nadie_2")
	_primer_plano("Ramón", "Martín", 0.78, 0.55, 0.0, 29.0, 11.0)
	ramon.cara.gesto = "Triste"
	await _pausa(1.4)
	await _decir("de_nadie_3")
	await _pausa(1.6)


## Lo que cambia siempre: ahora Ramón quiere, y no puede.
func _la_pierna() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	sosa.cuerpo.mirar(ramon, 3.0)
	_primer_plano("Sosa", "Ramón", 0.84, -0.50, 0.02, 31.0)
	await _pausa(0.6)
	await _decir("de_pierna_1")
	_ver_la_pierna()
	ramon.cuerpo.mirar(ramon.global_transform * Vector3(0.12, 0.30, 0.5), 2.0)
	await _pausa(1.0)
	await _decir("de_pierna_2")
	await _pausa(1.0)
	_primer_plano("Sosa", "Ramón", 0.80, -0.50, 0.0, 29.0)
	sosa.cara.gesto = "Triste"
	sosa.cara.gesto_al_hablar = ""
	await _pausa(1.2)
	await _decir("de_pierna_3")
	_primer_plano("Ramón", "Sosa", 0.76, 0.45, 0.0, 28.0, 12.0, 0.16)
	for i: Interprete in [martin, beto]:
		i.cuerpo.mirar(ramon, 2.0)
	ramon.cuerpo.mirar(sosa, 1.6)
	await _pausa(2.4)
	await _decir("de_pierna_4")
	# Se incorpora, hace fuerza, y vuelve a caer
	ramon.cuerpo.recostado = 0.0
	ramon.cuerpo.torso = Vector3(0.52, 0, 0)
	ramon.cuerpo.pie_l = Vector3(0.16, 0.09, 0.42)
	ramon.cuerpo.manos("al_lado", 0.8)
	ramon.cara.fuerza = 1.0
	_los_que_miran()
	await _pausa(2.2)
	ramon.cuerpo.sobresaltar(0.7)
	ramon.cuerpo.recostado = 0.40
	ramon.cuerpo.torso = Vector3(0.10, 0, 0)
	ramon.cuerpo.pie_l = Vector3(0.16, 0.085, 0.62)
	await _pausa(1.4)
	await _decir("de_pierna_5")
	await _pausa(0.6)
	_primer_plano("Martín", "Ramón", 0.74, -0.55, 0.0, 28.0, 10.0, 0.14)
	martin.cara.gesto = "Enojo"
	martin.cara.gesto_al_hablar = ""
	martin.cara.fuerza = 0.25
	await _pausa(1.0)
	await _decir("de_pierna_6")
	await _pausa(0.4)
	# La última ya no los agarra lejos. En la escena 7, Sosa despierta a Martín
	Sonidos.tocar_en(&"silbido", martin.ojos() + Vector3(1, 3, 2))
	await _pausa(0.7)
	for i: Interprete in [martin, ramon]:
		i.cuerpo.mirar(martin.ojos() + Vector3(1.0, 3.0, 2.0), 5.0)
	await _pausa(SILBA - 0.9)
	tramo = Tramo.FIN
	parte = Parte.FIN
	await _pantalla.cerrar_telon(0.06)
	Explosion.en(self, martin.global_position + Vector3(1.0, 0, 2.5))
	Sonidos.ensordecer(3.0)
	Sonidos.parar(&"respira_temblando", 0.1)
	_poste.show()
	terminado = true
	await _esperar(3.4)
	_pantalla.mostrar_titulo("Ramón quiso levantarse.")
	Sonidos.parar(&"viento_suave", 4.0)
	await _esperar(4.0)
	_pantalla.mostrar_final("Seguir: los que quedan", EL_AMANECER)


func _ver_la_pierna() -> void:
	var ramon := _gente["Ramón"]
	var en := ramon.global_transform * Vector3(0.10, 0.34, 0.26)
	var b := ramon.global_basis
	_cine.plano(en + b * Vector3(0.45, 0.45, 0.62), en, 32.0, en, 8.0, en + b * Vector3(0.40, 0.40, 0.54))


## Los cuatro, desde enfrente de Ramón.
func _los_que_miran() -> void:
	var ramon := _gente["Ramón"]
	var en := ramon.global_position
	var b := ramon.global_basis
	_cine.plano(en + b * Vector3(-0.75, 1.15, 2.35), en + b * Vector3(0.05, 0.50, 0.1), 42.0, ramon, 12.0, en + b * Vector3(-0.65, 1.05, 2.05))
