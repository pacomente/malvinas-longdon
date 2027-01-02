class_name DespuesDeLaBatalla
extends LosCompaneros
## Capítulo IV de Malvinas 2.0, "La distancia de casa". Escena 1, "Después de la batalla": los cuatro ya bajaron de la loma y descansan entre las piedras, donde empieza la huella al pueblo.
## Las líneas del principio (beto_, sosa_1 y ramon_) son del autor, palabra por palabra. Las charlas mientras se recorre y el avión las escribió Claude.

enum Tiempo { PAISAJE, JUNTOS, RECORRER, AVION, FIN }

const EL_CAPITULO := "Capítulo IV\nLA DISTANCIA DE CASA"
const EL_CIELO := "res://escenas/el_cielo_en_guerra.tscn"
const CUANDO := "12 de junio de 1982, a la mañana"
## Dónde está cada uno (x, z) y hacia dónde mira.
const ESTAN := {
	"Martín": [Vector2(-4.55, 0.60), Vector2(-3.1, -5.0)],
	"Beto": [Vector2(-3.55, 0.30), Vector2(-2.7, -5.0)],
	"Ramón": [Vector2(-1.75, -2.60), Vector2(0.6, -30.0)],
}
const SOSA_VIENE: Array[Vector2] = [Vector2(0.6, -7.4), Vector2(-1.6, -4.4), Vector2(-3.05, -1.75)]
const SOSA_ESPERA := Vector2(-3.95, -2.60)
const RADIO := Vector2(-5.05, -1.55)
const MOCHILA := Vector2(1.05, 0.55)
const BORCEGOS := Vector2(-5.50, -2.75)
const DESDE_DONDE_SE_VE_EL_MONTE := Vector2(-0.6, 2.75)
## Las piedras donde se apoyan: cuál, x, z, giro, medida y cuánto se hunde.
const RESPALDOS: Array[Array] = [["Roca04", -4.75, 1.62, 1.75, 0.70, 0.10], ["Roca12", -3.35, 1.32, 0.15, 0.78, 0.12], ["Roca09", -5.95, 0.85, 0.8, 0.72, 0.10], ["Roca06", -6.15, -3.35, 1.2, 0.72, 0.16], ["Roca07", -2.15, 1.75, 0.6, 0.55, 0.05]]
## El humo que queda arriba, en la loma: x, z y tamaño.
const HUMO_ARRIBA: Array[Vector3] = [Vector3(-10.0, 27.0, 1.0), Vector3(3.0, 30.0, 0.8), Vector3(15.0, 26.0, 1.2)]
## Donde se sentaron no quedó pasto: x, z y radio.
const DONDE_PISARON := Vector3(-3.7, -0.7, 2.0)
const CHARLAS := 3

var tiempo := Tiempo.PAISAJE

var _hablo := 0
var _llamo := false
var _con := {"Beto": Gesto.new(), "Ramón": Gesto.new(), "Sosa": Gesto.new()}
var _mirar_radio := Gesto.new()
var _mirar_mochila := Gesto.new()
var _mirar_borcegos := Gesto.new()
var _mirar_monte := Gesto.new()
var _juntarse := Gesto.new()
var _vistas: Array[Gesto] = []
var _cielo := Marker3D.new()
var _horizonte := Marker3D.new()
## El campo de visión de siempre de Martín, para volver a él después de mirar algo.
var _campo := 0.0

@onready var _paisaje: PaisajeHuella = $Paisaje


func _ready() -> void:
	preparar(_choques())
	_luna = _paisaje.luz
	(_paisaje.get_node("Matorral") as Matorral).pisado = _pisado()
	for i in 4:
		await get_tree().physics_frame
	_dar_luz()
	await _armar_lugar()
	_sentar()
	add_child(_cine)
	_cine.pulso = 1.0
	_jugador.libre = false
	_campo = _jugador.camara().fov
	_jugador.camara().near = 0.05
	_jugador.camara().far = Repliegue.VISTA
	_poner_luces_de_cara()
	await _ocupar_lugares()
	if has_meta("quieto"):
		return
	await _contar()


func _contar() -> void:
	await _despues()
	await _los_cuatro_juntos()
	await _recorrer()
	await _se_juntan()


## Hasta dónde puede ir Martín: "nadie se separa del grupo".
func _choques() -> Array[Array]:
	return [[Vector3(-7.6, 0, -2), Vector3(1, 40, 24)], [Vector3(4.6, 0, -2), Vector3(1, 40, 24)], [Vector3(-1, 0, 4.4), Vector3(24, 40, 1)], [Vector3(-1, 0, -8.8), Vector3(24, 40, 1)]] as Array[Array]


func _pisado() -> Vector3:
	return DONDE_PISARON


# --- El lugar

## La mañana gris del repliegue, con la bruma más baja y más cerrada.
func _dar_luz() -> void:
	_paisaje.iluminar(0.86, 0.50, 0.62, Color(0.94, 0.95, 0.92), Color(0.52, 0.56, 0.56))
	_aire.fog_density = 0.0052
	_aire.adjustment_saturation = 0.66


func _lugar_de_la_radio() -> Vector2:
	return RADIO


func _armar_lugar() -> void:
	var rocas := (load("res://assets/escaneados/rocas.glb") as PackedScene).instantiate()
	for p in RESPALDOS:
		var malla := (rocas.find_child(p[0]) as MeshInstance3D).mesh
		var piedra := MeshInstance3D.new()
		piedra.mesh = malla
		piedra.material_override = (_paisaje.get_node("Pedregal") as Pedregal)._mojar(malla.surface_get_material(0))
		add_child(piedra)
		piedra.scale = Vector3.ONE * p[4]
		piedra.rotation = Vector3(0.10 * sin(p[1] * 7.0), p[3], 0.08 * cos(p[2] * 5.0))
		piedra.position = _piso(p[1], p[2], malla.get_aabb().size.y * 0.5 * p[4] - p[5])
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var tubo := CylinderShape3D.new()
		tubo.radius = 0.5 * p[4]
		tubo.height = 3.0
		forma.shape = tubo
		cuerpo.add_child(forma)
		add_child(cuerpo)
		cuerpo.position = _piso(p[1], p[2], 1.0)
	rocas.free()
	_poner_radio()
	var donde := _lugar_de_la_radio()
	_radio.position = _piso(donde.x, donde.y, -0.005)
	_radio.rotation = Vector3(-0.05, 0.55, 0.04)
	_tubo_en_el_suelo = _radio.global_transform * Transform3D(Basis.from_euler(Vector3(1.50, 0.35, 0.0)), Vector3(0.05, 0.0, 0.30))
	_tubo_en_el_suelo.origin.y = suelo_en(_tubo_en_el_suelo.origin.x, _tubo_en_el_suelo.origin.z) + 0.04
	_soltar_el_tubo()
	_mochila = PaisajeHuella.mochila()
	add_child(_mochila)
	_mochila.rotation = Vector3(-0.30, 2.6, 0.22)
	_mochila.position = _piso(MOCHILA.x, MOCHILA.y, 0.22)
	_poner_borcegos()
	for h in HUMO_ARRIBA:
		var humo := Humareda.new()
		humo.alto = 26.0 * h.z
		humo.ancho = 3.4 * h.z
		humo.color = Color(0.20, 0.20, 0.20, 0.34)
		add_child(humo)
		humo.position = _piso(h.x, h.y)
	($Camion as Node3D).position.y = suelo_en($Camion.position.x, $Camion.position.z) - 0.18
	_cielo.position = Vector3(6.0, 42.0, -46.0)
	add_child(_cielo)
	_horizonte.position = Vector3(3.0, -4.0, -120.0)
	add_child(_horizonte)
	_poner_gesto(_mirar_radio, "Escuchar la radio", _radio.position + Vector3.UP * 0.18, Vector3(0.6, 0.6, 0.6))
	_poner_gesto(_mirar_mochila, "Mirar la mochila", _mochila.position, Vector3(0.7, 0.6, 0.7))
	_poner_gesto(_mirar_borcegos, "Mirar los borceguíes", _piso(BORCEGOS.x, BORCEGOS.y, 0.25), Vector3(0.7, 0.7, 0.7))
	_poner_gesto(_mirar_monte, "Mirar el monte", _piso(DESDE_DONDE_SE_VE_EL_MONTE.x, DESDE_DONDE_SE_VE_EL_MONTE.y + 1.0, 1.7), Vector3(3.4, 2.4, 0.3))
	_poner_gesto(_juntarse, "Sentarte con Beto", _piso(ESTAN["Martín"][0].x, ESTAN["Martín"][0].y, 0.45), Vector3(0.7, 0.9, 0.7))


## Un par parado contra la piedra, con las puntas para afuera.
func _poner_borcegos() -> void:
	var par := (load("res://assets/modelos/borcegos.glb") as PackedScene).instantiate() as Node3D
	add_child(par)
	par.position = _piso(BORCEGOS.x, BORCEGOS.y, 0.0)
	par.rotation = Vector3(0.0, 0.55, 0.0)


# --- Los cuatro

func _nuevo(quien: String) -> Interprete:
	if quien != "Sosa":
		return super(quien)
	var parado := InterpreteDePie.new()
	parado.suelo = suelo_en
	return parado


func _sosa() -> InterpreteDePie:
	return _gente["Sosa"] as InterpreteDePie


func _ocupar_lugares() -> void:
	for quien: String in _gente:
		var i := _gente[quien]
		i.poner_red()
		i.vapor = 0.006
		i.apagar_ojos()
		i.cara.gesto = "Triste"
		i.cara.fuerza = 0.28
		if quien == "Sosa":
			continue
		_mudar(i, ESTAN[quien][0], ESTAN[quien][1])
		i.cuerpo.tirita = 0.35
		i.cuerpo.respira = 13.0
		i.cuerpo.torso = Vector3(0.10, 0, 0)
	_sosa().poner_en(SOSA_VIENE[0], _piso(SOSA_VIENE[1].x, SOSA_VIENE[1].y))
	var martin := _gente["Martín"]
	martin.cuerpo.manos("rodillas", 0.0)
	martin.cuerpo.movimiento = "Llora"
	martin.cuerpo.mirar(martin.global_transform * Vector3(-0.1, 0.62, 1.8))
	var beto := _gente["Beto"]
	beto.cuerpo.manos("abrazo", 0.0)
	beto.cuerpo.movimiento = "ParadoSin_1"
	beto.cuerpo.mirar(_horizonte)
	# Le duele la pierna: la tiene estirada y se la agarra
	var ramon := _gente["Ramón"]
	ramon.cuerpo.pie_l = Vector3(0.16, 0.085, 0.64)
	ramon.cuerpo.manos("juntas", 0.0)
	ramon.cuerpo.movimiento = "ParadoSin_2"
	ramon.cuerpo.torso = Vector3(0.04, 0, 0)
	ramon.cuerpo.manias = false
	ramon.cuerpo.mirar(_horizonte)
	_asentar_a_todos()
	for i in 3:
		await get_tree().process_frame


## El cielo gris les deja la cara en sombra debajo del casco: un relleno parejo, de adelante.
func _poner_luces_de_cara() -> void:
	for datos: Array in [[Vector3(-3.6, 1.7, -1.5), 0.42, 3.4], [Vector3(-0.9, 1.05, -4.2), 0.85, 3.0], [Vector3(-3.9, 2.1, -0.1), 0.34, 3.2]]:
		var l := OmniLight3D.new()
		l.light_color = Color(0.86, 0.90, 0.94)
		l.light_energy = datos[1]
		l.omni_range = datos[2]
		l.light_size = 0.8
		l.light_specular = 0.05
		l.light_volumetric_fog_energy = 0.0
		l.light_cull_mask = ~2
		add_child(l)
		l.position = _piso(datos[0].x, datos[0].z, datos[0].y)


# --- 1. Negro, y el paisaje

func _despues() -> void:
	tiempo = Tiempo.PAISAJE
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	# Si viene del final del capítulo III, el nombre ya se vio
	if not Decisiones.viene_del_amanecer:
		_pantalla.mostrar_titulo(EL_CAPITULO)
	Decisiones.viene_del_amanecer = false
	Sonidos.bucle(&"viento_suave", 3.0)
	await _pausa(1.8)
	Sonidos.bucle(&"radio_estatica", 1.5)
	Sonidos.bucle(&"radio_voces", 2.5)
	await _pausa(2.0)
	if not _apurado:
		Sonidos.tocar(&"pasos_piedra")
	await _pausa(5.4)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	# De arriba de la loma, por donde bajaron, hasta el pueblo que no se ve
	_cine.plano(_piso(1.4, 9.6, 3.7), _piso(-2.3, -8.0, 0.6), 46.0, _piso(-2.0, -4.0), 13.0, _piso(0.9, 7.6, 3.2), _piso(-2.4, -7.0, 0.7))
	await _pantalla.abrir_telon(3.2 if not _apurado else 0.1)
	Sonidos.parar(&"radio_voces", 5.0)
	_subtitular(CUANDO)
	await _pausa(5.4)
	_subtitular("")
	await _pausa(2.0)
	# Lo que quedó tirado
	var m := _mochila.position
	_cine.plano(m + Vector3(-0.85, 0.36, 1.45), m + Vector3(0.05, 0.16, -0.6), 40.0, m, 9.0, m + Vector3(-0.60, 0.33, 1.30))
	await _pausa(3.4)
	_cine.enfocar(_horizonte)
	await _pausa(3.6)
	# La loma, a sus espaldas
	_cine.plano(_piso(-1.4, -7.2, 1.0), _piso(-3.0, 14.0, 0.9), 44.0, _gente["Beto"], 11.0, _piso(-1.8, -6.5, 1.0), _piso(-3.1, 14.0, 0.6))
	await _pausa(6.0)


# --- 2. Las líneas del autor

func _los_cuatro_juntos() -> void:
	tiempo = Tiempo.JUNTOS
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _sosa()
	Sonidos.parar(&"radio_estatica", 3.0)
	_de_frente_los_dos()
	await _pausa(2.2)
	beto.cuerpo.mirar(martin, 2.0)
	beto.cuerpo.torso = Vector3(0.12, 0.10, 0.0)
	await _pausa(1.3)
	await _decir("beto_1")
	await _pausa(0.7)
	_primer_plano("Martín", "Beto", 0.84, 0.62, 0.02, 30.0)
	await _pausa(0.5)
	martin.cuerpo.mirar(beto, 2.2)
	martin.cara.fuerza = 0.16
	await _pausa(0.9)
	await _decir("beto_2")
	await _pausa(0.4)
	_primer_plano("Beto", "Martín", 0.82, -0.62, 0.02, 30.0)
	await _pausa(0.9)
	beto.cara.gesto = "Sonrisa"
	beto.cara.gesto_al_hablar = "Sonrisa"
	beto.cara.fuerza = 0.22
	await _decir("beto_3")
	await _pausa(1.2)
	# Sosa vuelve de mirar el camino
	sosa.ir_por([SOSA_VIENE[1], SOSA_VIENE[2]] as Array[Vector2])
	if not _apurado:
		Sonidos.tocar_en(&"pasos_sosa", _piso(-1.6, -4.0))
	beto.cuerpo.mirar(sosa, 2.2)
	martin.cuerpo.mirar(sosa, 1.8)
	_cine.plano(_piso(-5.35, 1.05, 1.18), _piso(-2.0, -4.0, 1.0), 42.0, sosa, 9.0, _piso(-5.25, 0.95, 1.16), _piso(-2.7, -2.4, 1.05))
	beto.cara.gesto = "Triste"
	beto.cara.gesto_al_hablar = ""
	while sosa.caminando() and not _apurado:
		await get_tree().process_frame
	if _apurado:
		sosa.poner_en(SOSA_VIENE[2], beto.global_position)
	sosa.dar_frente((martin.global_position + beto.global_position) * 0.5)
	sosa.mirar(_cabeza_de(beto))
	await _pausa(0.9)
	_a_sosa()
	await _pausa(1.0)
	await _decir("sosa_1")
	sosa.mirar(_cabeza_de(ramon))
	await _pausa(1.6)
	# Ramón ni se dio vuelta
	_ramon_y_el_horizonte()
	await _pausa(3.2)
	martin.cuerpo.mirar(ramon, 2.0)
	_primer_plano("Martín", "Ramón", 0.86, 0.50, 0.02, 30.0)
	await _pausa(0.9)
	await _decir("ramon_1")
	await _pausa(0.4)
	_primer_plano("Ramón", _horizonte.position, 0.84, 0.48, -0.10, 30.0, 14.0, 0.14)
	await _pausa(1.6)
	ramon.cuerpo.mirar(ramon.ojos() + ramon.global_basis * Vector3(0.7, -0.5, 1.2), 1.4)
	await _pausa(1.2)
	await _decir("ramon_2")
	ramon.cuerpo.mirar(_horizonte, 1.2)
	await _pausa(2.8)


## Algo que se mueve con la cabeza de alguien, para que otro lo pueda mirar.
func _cabeza_de(quien: Interprete) -> Node3D:
	if quien.has_node("Mirame"):
		return quien.get_node("Mirame")
	var m := Marker3D.new()
	m.name = "Mirame"
	quien.add_child(m)
	m.global_position = quien.ojos()
	return m


func _de_frente_los_dos() -> void:
	var medio := (_gente["Martín"].ojos() + _gente["Beto"].ojos()) * 0.5
	var c := medio + Vector3(0.75, 0.04, -2.05)
	_cine.plano(c, medio + Vector3.DOWN * 0.20, 40.0, medio, 13.0, c + (medio - c) * 0.16)


## Sosa parado, visto desde donde están sentados.
func _a_sosa() -> void:
	var ojos := _sosa().ojos()
	var lado := (_gente["Beto"].ojos() - ojos) * Vector3(1, 0, 1)
	var c := ojos + lado.normalized().rotated(Vector3.UP, 0.42) * 1.15 + Vector3.DOWN * 0.20
	_cine.plano(c, ojos + Vector3.DOWN * 0.10, 36.0, _sosa(), 11.0, c + (ojos - c) * 0.10)


## De atrás de Ramón: chiquito, con todo el valle adelante.
func _ramon_y_el_horizonte() -> void:
	var r := _gente["Ramón"]
	var c := r.global_position + r.global_basis * Vector3(0.55, 0.92, -1.75)
	_cine.plano(c, r.global_position + r.global_basis * Vector3(-0.35, 0.66, 3.0), 44.0, r, 12.0, c + r.global_basis * Vector3(-0.10, 0.02, 0.30))


# --- 3. Se recorre

func _recorrer() -> void:
	await _pantalla.cerrar_telon(0.6)
	_apurado = false
	tiempo = Tiempo.RECORRER
	_sosa().poner_en(SOSA_ESPERA, _horizonte.position)
	_sosa().mirar(null)
	_gente["Beto"].cuerpo.torso = Vector3(0.10, 0, 0)
	_gente["Beto"].cuerpo.mirar(_horizonte)
	var lugar: Vector2 = ESTAN["Martín"][0]
	_ser_martin(lugar + Vector2(0.10, -0.55), _piso(-2.0, -5.0, 0.8))
	_jugador.altura_ojos = 0.95
	await _pantalla.abrir_telon(0.9)
	create_tween().tween_property(_jugador, "altura_ojos", 1.55, 1.8).set_trans(Tween.TRANS_SINE)
	await _esperar(1.4)
	_jugador.libre = true
	_contar_charlas()
	_pantalla.mostrar_mensaje("También podés mirar lo que quedó en el lugar", 5.0)
	for quien: String in _con:
		var i := _gente[quien]
		var alto := 1.35 if quien == "Sosa" else 0.65
		_poner_gesto(_con[quien], "Hablar con %s" % quien, i.global_position + Vector3.UP * alto, Vector3(0.75, 1.0, 0.75))
		_charlar(quien)
	_observar(_mirar_radio, "radio_1", _radio.position + Vector3.UP * 0.12)
	_observar(_mirar_mochila, "mochila_1", _mochila.position)
	_observar(_mirar_borcegos, "borcegos_1", _piso(BORCEGOS.x, BORCEGOS.y, 0.12))
	_observar(_mirar_monte, "monte_1", _piso(-1.0, 20.0, 2.4))
	while _hablo < CHARLAS or not _jugador.libre:
		await get_tree().process_frame


func _contar_charlas() -> void:
	if _hablo < CHARLAS:
		_pantalla.mostrar_objetivo("Hablá con tus compañeros (%d de %d)" % [_hablo, CHARLAS])
	elif _llamo:
		_pantalla.mostrar_objetivo("Volvé con el grupo")


func _charlar(quien: String) -> void:
	await _hacer(_con[quien])
	var i := _gente[quien]
	var ojos := _jugador.camara()
	await _acercar(i.ojos(), 1.0 if quien != "Sosa" else 1.55)
	if quien == "Sosa":
		_sosa().dar_frente(_jugador.global_position)
		_sosa().mirar(ojos)
	elif quien == "Beto":
		i.cuerpo.mirar(ojos, 2.4)
	await _esperar(0.7)
	_dialogo.empezar({"Beto": "con_beto_1", "Ramón": "con_ramon_1", "Sosa": "con_sosa_1"}[quien])
	if quien == "Beto":
		i.cuerpo.mano("l", "oreja", 1.0)
	elif quien == "Ramón":
		await _esperar(0.8)
		i.cuerpo.mirar(ojos, 1.8)
	await _callarse(0.9)
	if quien == "Beto":
		i.cuerpo.mano("l", "abrazo", 1.2)
	if quien == "Sosa":
		_sosa().dar_frente(_horizonte.position)
		_sosa().mirar(null)
	else:
		i.cuerpo.mirar(_horizonte, 1.5)
	_hablo += 1
	await _alejar()
	_contar_charlas()


func _observar(g: Gesto, charla: String, que: Vector3) -> void:
	await _hacer(g)
	if tiempo != Tiempo.RECORRER:
		return
	_vistas.append(g)
	if g == _mirar_radio:
		Sonidos.bucle(&"radio_estatica", 0.6)
	await _acercar(que, 1.55 if g == _mirar_monte else 1.0)
	await _esperar(1.2)
	_dialogo.empezar(charla)
	await _callarse(1.0)
	if g == _mirar_radio:
		Sonidos.parar(&"radio_estatica", 2.0)
	await _alejar()
	_contar_charlas()


## Mira de verdad: se agacha si hace falta y la vista se cierra un poco.
func _acercar(que: Vector3, altura: float) -> void:
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_jugador.girar_hacia(que)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(_jugador, "altura_ojos", altura, 1.0)
	t.tween_property(_jugador.camara(), "fov", _campo * 0.76, 1.2)
	await t.finished
	# Al agacharse cambia el ángulo
	_jugador.girar_hacia(que)


func _alejar() -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(_jugador, "altura_ojos", 1.55, 0.8)
	t.tween_property(_jugador.camara(), "fov", _campo, 0.8)
	await t.finished
	_jugador.libre = true


# --- 4. Se juntan, y pasa un avión que no se ve

func _se_juntan() -> void:
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _sosa()
	await _esperar(0.8)
	_dialogo.empezar("juntarse_1")
	_llamo = true
	_contar_charlas()
	sosa.ir_por([SOSA_VIENE[2]] as Array[Vector2])
	# Todavía puede mirar lo que le falte antes de sentarse
	await _hacer(_juntarse)
	tiempo = Tiempo.AVION
	for g: Gesto in [_mirar_radio, _mirar_mochila, _mirar_borcegos, _mirar_monte]:
		g.habilitado = false
		g.collision_layer = 0
	await _pasar_a_la_escena()
	martin.show()
	_mudar(martin, ESTAN["Martín"][0], ESTAN["Martín"][1])
	sosa.poner_en(SOSA_VIENE[2], _horizonte.position)
	martin.cuerpo.manos("juntas", 0.0)
	martin.cuerpo.torso = Vector3(0.12, 0, 0)
	martin.cuerpo.mirar(_horizonte)
	beto.cuerpo.mirar(_horizonte)
	ramon.cuerpo.mirar(_horizonte)
	_asentar_a_todos()
	_los_cuatro_de_atras()
	await _pantalla.abrir_telon(1.2)
	await _pausa(3.4)
	Sonidos.parar(&"viento_suave", 6.0)
	Sonidos.tocar(&"avion_nubes")
	await _pausa(2.8)
	sosa.mirar(_cielo, 0.6)
	await _pausa(0.8)
	_a_sosa_de_costado()
	await _pausa(0.8)
	await _decir("avion_1")
	for i: Interprete in [beto, martin]:
		i.cuerpo.mirar(_cielo, 1.6)
	await _pausa(0.5)
	_de_frente_los_dos()
	await _pausa(1.5)
	await _decir("avion_2")
	await _pausa(0.5)
	await _decir("avion_3")
	ramon.cuerpo.mirar(_cielo, 1.2)
	_primer_plano("Ramón", _horizonte.position, 0.88, 0.48, -0.04, 32.0, 14.0, 0.12)
	await _pausa(2.0)
	await _decir("avion_4")
	await _pausa(0.8)
	# La cámara sube y los deja: la escena 2 empieza ahí arriba
	var c := _piso(-2.4, 2.9, 1.75)
	_cine.plano(c, _piso(-1.4, -12.0, 1.6), 46.0, _horizonte, 10.0, c + Vector3(0.0, 0.7, 0.2), c + Vector3(2.2, 7.6, -11.0))
	await _pausa(8.0)
	tiempo = Tiempo.FIN
	await _fin()


func _fin() -> void:
	await _pantalla.cerrar_telon(3.0 if not _apurado else 0.2)
	terminado = true
	await _esperar(1.4)
	_pantalla.mostrar_final("Seguir: el cielo en guerra", EL_CIELO)


func _los_cuatro_de_atras() -> void:
	var c := _piso(-3.3, 3.6, 1.55)
	_cine.plano(c, _piso(-1.9, -9.0, 0.7), 46.0, _gente["Beto"], 12.0, c + Vector3(0.05, 0.05, -0.55))


func _a_sosa_de_costado() -> void:
	var ojos := _sosa().ojos()
	var c := ojos + _sosa().global_basis * Vector3(0.75, -0.16, 0.95)
	_cine.plano(c, ojos + Vector3.DOWN * 0.06, 34.0, _sosa(), 9.0, c + (ojos - c) * 0.08)
