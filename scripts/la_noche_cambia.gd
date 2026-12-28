class_name LaNocheCambia
extends LosQueQuedan
## "Los que quedan", escena 2: "La noche cambia". Se corta la calma: explosiones a lo lejos, una radio que nadie entiende y la música que desaparece.
## Usa el mismo reparo, la misma gente y los mismos planos de la escena 1. Se juegan tres cosas: tapar la lata, mirar el valle y agarrar el fusil.
## Los diálogos son de Claude: el texto del autor cuenta la situación pero no trae líneas para esta escena.

enum Momento { CALMA, PRIMERA, RADIO, BENGALA, VALLE, VUELTA, FIN }

const DESPUES := "res://escenas/el_ataque.tscn"
const MUSICA: AudioStream = preload("res://assets/sonidos/musica_calma.ogg")
## La primera, la de la mina: a casi 800 metros, el estampido tarda más de dos segundos.
const LA_PRIMERA := Vector3(-190, 6, -760)
const BENGALA_DESDE := Vector3(-26, -6, -92)
const PASO_ABAJO := 0.93
const CORRE_ABAJO := 4.6
const MIRA_ABAJO := Vector3(-4.5, -1.6, -34)
## Del reparo al pozo, rodeando las piedras: por acá van las pruebas.
const CAMINO: Array[Vector2] = [Vector2(-0.10, 4.45), Vector2(-1.20, 4.10), Vector2(-1.20, 2.60), Vector2(-0.28, 2.30), Vector2(0.0, 1.20), Vector2(0.0, 0.0)]
## Los que se ven abajo cuando la bengala los agarra en el campo abierto: x, z y para dónde miran.
const ABAJO: Array[Vector3] = [Vector3(-10.5, -33, 0.2), Vector3(-8.2, -37, -0.1), Vector3(-6.3, -31, 0.3), Vector3(-4.0, -36, 0.0), Vector3(-1.9, -33, -0.2), Vector3(0.6, -38, 0.1), Vector3(-12.8, -39, 0.3), Vector3(2.8, -34, -0.3)]

var momento := Momento.CALMA

var _musica := AudioStreamPlayer.new()
var _tapar := Gesto.new()
var _mirar := Gesto.new()
var _agarrar := Gesto.new()
var _abajo: Array[Soldado] = []
## A cuánto avanza cada uno, en metros por segundo. 0 está quieto.
var _avanzan: Array[float] = []
var _contorno := ShaderMaterial.new()
## Cuánto ocupa cada piedra del reparo, respecto de su medida.
var _bulto_de_piedra := 0.62
## Mientras está prendido, a lo lejos no para.
var _hay_fuego := false


func _choques() -> Array[Array]:
	# Se abre el paso hasta el pozo, que está adelante de las piedras
	return [[Vector3(-2.2, 0, 3), Vector3(1, 40, 24)], [Vector3(4.1, 0, 3), Vector3(1, 40, 24)], [Vector3(0, 0, 7.6), Vector3(24, 40, 1)], [Vector3(0, 0, -1.75), Vector3(24, 40, 1)], [Vector3(2.4, 0, -0.2), Vector3(1, 40, 4.4)]] as Array[Array]


func _contar() -> void:
	_preparar_noche()
	await _vuelve_la_calma()
	await _la_primera()
	await _nadie_se_entiende()
	await _tapar_la_lata()
	await _mirar_el_valle()
	await _volver()
	await _subieron()


# --- El lugar

func _preparar_noche() -> void:
	_musica.stream = MUSICA
	_musica.bus = &"Musica"
	add_child(_musica)
	_poner_gesto(_tapar, "Tapar las brasas con tierra", _brasas.position + Vector3.UP * 0.15, Vector3(0.7, 0.6, 0.7))
	_poner_gesto(_mirar, "Mirar el valle", Vector3(0, 0.35, -1.25), Vector3(2.6, 1.5, 0.5))
	_poner_gesto(_agarrar, "Agarrar el fusil", _fusiles[1].global_position + Vector3.UP * 0.1, Vector3(0.6, 1.3, 0.6))
	_chocar_piedras()
	# Siguen como los dejó la escena 1: Ramón ya no intenta dormir
	var ramon := _gente["Ramón"]
	ramon.cuerpo.recostado = 0.10
	ramon.cuerpo.torso = Vector3(0.10, -0.10, 0)
	ramon.cuerpo.ladeo = 0.0
	ramon.cuerpo.pie_l = Vector3(0.16, 0.09, 0.46)
	ramon.cuerpo.manos("rodillas", 0.0)
	ramon.cuerpo.vida = 1.0
	ramon.cuerpo.respira = 17.0
	ramon.cara.cerrados = false
	for i: Interprete in _gente.values():
		i.cuerpo.mirar(Vector3(-2.5, 1.0, -20.0))
		i.cuerpo.asentar()


func _poner_gesto(g: Gesto, cartel: String, donde: Vector3, medida: Vector3) -> void:
	g.cartel = cartel
	g.collision_layer = 2
	g.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	g.add_child(forma)
	add_child(g)
	g.global_position = donde


## Las piedras del reparo, para que Martín las rodee al salir.
func _chocar_piedras() -> void:
	for p in PIEDRAS:
		if p[4] < 0.5:
			continue
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var tubo := CylinderShape3D.new()
		tubo.radius = _bulto_de_piedra * p[4]
		tubo.height = 3.0
		forma.shape = tubo
		cuerpo.add_child(forma)
		add_child(cuerpo)
		cuerpo.position = _piso(p[1], p[2], 1.0)


func _al_valle() -> Vector3:
	return Vector3(-3.0, 1.0, -20.0)


## El resplandor de una explosión a lo lejos, que les da en la cara.
func _lejos(donde: Vector3, fuerza := 1.0) -> void:
	FuegoLejano.en(self, donde, _brasas.global_position if not _jugador.camara().current else _jugador.camara().global_position, fuerza)


## A lo lejos no para: resplandores a un costado y al otro, nunca con el mismo ritmo.
func _que_no_pare() -> void:
	_hay_fuego = true
	while _hay_fuego and is_inside_tree():
		await _esperar(randf_range(2.2, 6.5))
		if not _hay_fuego or not is_inside_tree():
			return
		_lejos(Vector3(randf_range(-420, 180), randf_range(0, 12), randf_range(-640, -420)), randf_range(0.45, 0.9))
		if randf() < 0.4:
			await _esperar(randf_range(0.2, 0.6))
			_lejos(Vector3(randf_range(-420, 180), randf_range(0, 12), randf_range(-640, -420)), randf_range(0.4, 0.7))


# --- 1. La calma vuelve, un rato

func _vuelve_la_calma() -> void:
	momento = Momento.CALMA
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	for quien: String in ["Martín", "Beto", "Ramón", "Sosa"]:
		_gente[quien].cara.gesto = "Miedo"
		_gente[quien].cara.fuerza = 0.30
	beto.cuerpo.manos("juntas", 0.0)
	_los_cuatro()
	await _esperar(0.8)
	Sonidos.bucle(&"viento_suave", 7.0)
	Sonidos.bucle(&"respira_temblando", 2.0)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	await _pantalla.abrir_telon(2.2)
	await _pausa(3.4)
	# Beto es el primero que afloja
	_primer_plano("Beto", "Martín", 0.80, 0.62, 0.02, 30.0, 10.0)
	await _pausa(1.2)
	beto.cuerpo.mirar(martin, 2.0)
	beto.cuerpo.manos("frotar", 1.2)
	beto.cara.gesto = "Frio"
	await _pausa(1.2)
	await _decir("noche_1")
	await _pausa(0.7)
	_primer_plano("Sosa", "Ramón", 0.84, -0.62, 0.02, 30.0)
	sosa.cuerpo.mirar(beto, 2.0)
	sosa.cara.gesto = "Enojo"
	sosa.cara.fuerza = 0.18
	await _pausa(1.0)
	await _decir("noche_2")
	_musica.volume_db = -34.0
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", -9.0, 6.0)
	await _pausa(0.9)
	_de_a_dos()
	beto.cara.gesto = "Sonrisa"
	beto.cara.gesto_al_hablar = "Sonrisa"
	beto.cara.fuerza = 0.5
	beto.cuerpo.mano("r", "abierta", 1.0)
	beto.cuerpo.torso = Vector3(0.05, 0.08, 0.04)
	await _pausa(0.6)
	await _decir("noche_3")
	beto.cuerpo.manos("abrazo", 1.4)
	martin.cuerpo.mirar(beto, 2.2)
	martin.cara.gesto = "Sonrisa"
	martin.cara.fuerza = 0.4
	martin.cuerpo.manos("brasas", 1.6)
	await _pausa(2.2)
	_primer_plano("Martín", "Beto", 0.78, -0.62, 0.02, 29.0, 9.0, 0.10)
	await _pausa(2.6)
	_primer_plano("Ramón", "Sosa", 0.80, 0.62, 0.02, 30.0, 12.0)
	ramon.cuerpo.mirar(_brasas, 1.6)
	ramon.cara.gesto = "Triste"
	ramon.cara.gesto_al_hablar = "Triste"
	ramon.cara.fuerza = 0.35
	await _pausa(1.8)
	await _decir("noche_4")
	await _pausa(1.4)
	# Nadie contesta. La música sigue sola
	_los_cuatro()
	sosa.cuerpo.mano("r", "falda", 1.8)
	sosa.cuerpo.mirar(_brasas, 1.4)
	beto.cuerpo.mirar(_brasas, 1.4)
	martin.cuerpo.mirar(_brasas, 1.4)
	await _pausa(7.5)


# --- 2. La primera

func _la_primera() -> void:
	momento = Momento.PRIMERA
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	# De atrás, con el valle entero adelante
	_cine.plano(_piso(0, 4) + Vector3(1.9, 1.75, 6.9), _piso(-1.4, -14, 2.2), 42.0, beto, 12.0, _piso(0, 4) + Vector3(1.75, 1.70, 6.5))
	await _pausa(3.4)
	# Primero la luz, y con ella se corta la música. El estampido llega después
	_lejos(LA_PRIMERA, 1.3)
	_musica.stop()
	Sonidos.parar(&"viento_suave", 0.4)
	Sonidos.parar(&"respira_temblando", 0.2)
	await _pausa(0.45)
	for i: Interprete in _gente.values():
		i.cuerpo.mirar(_al_valle(), randf_range(4.0, 6.0))
		i.cara.gesto = "Miedo"
		i.cara.gesto_al_hablar = "Miedo"
		i.cara.fuerza = 0.55
	martin.cuerpo.manos("juntas", 0.6)
	await _pausa(0.75)
	_primer_plano("Martín", _al_valle(), 0.86, 0.40, 0.0, 31.0, 6.0)
	await _pausa(2.6)
	_los_cuatro()
	await _pausa(2.2)
	# El silencio no puede durar tanto que parezca una falla: vuelven el aire y el temblor
	Sonidos.bucle(&"respira_temblando", 1.0)
	Sonidos.bucle(&"viento_suave", 6.0)
	_primer_plano("Martín", _al_valle(), 0.78, 0.55, 0.02, 30.0)
	await _pausa(0.8)
	await _decir("mina_1")
	martin.cuerpo.mirar(sosa, 3.0)
	await _pausa(0.5)
	_primer_plano("Beto", "Martín", 0.80, 0.62, 0.02, 30.0)
	beto.cuerpo.mirar(martin, 3.0)
	await _pausa(0.8)
	await _decir("mina_2")
	# Se escucha a sí mismo y no le causa gracia
	beto.cuerpo.mirar(_al_valle(), 1.6)
	await _pausa(1.1)
	_primer_plano("Sosa", "Ramón", 0.80, -0.62, 0.0, 29.0)
	sosa.cuerpo.mano("l", "abierta", 0.5)
	sosa.cara.gesto = "Enojo"
	sosa.cara.gesto_al_hablar = "Enojo"
	sosa.cara.fuerza = 0.4
	await _decir("mina_3")
	sosa.cuerpo.mano("l", "rodillas", 1.0)
	ramon.cuerpo.mirar(sosa, 2.4)
	await _pausa(2.8)


# --- 3. La radio

func _nadie_se_entiende() -> void:
	momento = Momento.RADIO
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	_prender_radio(true)
	Sonidos.bucle(&"radio_voces", 0.2)
	sosa.cuerpo.mano("r", "oreja", 0.9)
	sosa.cuerpo.mirar(_radio, 4.0)
	_plano_de_la_radio()
	await _pausa(1.6)
	_que_no_pare()
	await _decir("aire_1")
	await _pausa(0.6)
	_los_dos_de_la_radio()
	ramon.cuerpo.manos("juntas", 1.0)
	sosa.cuerpo.torso = Vector3(0.22, 0.05, 0)
	await _pausa(0.6)
	await _decir("aire_3")
	await _pausa(0.4)
	_primer_plano("Sosa", _radio.position + Vector3.UP * 0.6, 0.80, 0.75, 0.0, 30.0)
	await _decir("aire_4")
	# Del otro lado se cae todo: queda el soplido
	Sonidos.parar(&"radio_voces", 0.15)
	sosa.cara.gesto = "Miedo"
	sosa.cara.fuerza = 0.35
	await _pausa(3.2)
	_primer_plano("Ramón", "Sosa", 0.72, 0.62, 0.01, 28.0, 9.0)
	ramon.cara.fuerza = 0.75
	ramon.cuerpo.tirita = 0.95
	ramon.cuerpo.respira = 26.0
	await _pausa(0.9)
	await _decir("aire_5")
	beto.cuerpo.mirar(ramon, 2.4)
	martin.cuerpo.mirar(sosa, 2.4)
	await _pausa(1.6)
	_prender_radio(false)


# --- 4. La bengala, y tapar la lata

func _tapar_la_lata() -> void:
	momento = Momento.BENGALA
	var martin := _gente["Martín"]
	var sosa := _gente["Sosa"]
	_los_cuatro()
	_tirar_bengala(BENGALA_DESDE)
	await _pausa(Sonidos.BENGALA_PRENDE)
	for i: Interprete in _gente.values():
		i.cuerpo.mirar(Vector3(-14, 26, -50), 5.0)
	await _pausa(2.4)
	_primer_plano("Martín", _al_valle(), 0.86, 0.45, -0.06, 32.0, 6.0)
	await _pausa(1.8)
	sosa.cuerpo.mano("r", "falda", 0.5)
	sosa.cuerpo.mirar(martin, 5.0)
	_primer_plano("Sosa", "Martín", 0.84, -0.5, 0.0, 30.0)
	await _pausa(0.4)
	await _decir("luz_1")
	await _pantalla.cerrar_telon(0.25)
	_apurado = false
	_ser_martin(Vector2(0.70, 4.62), _brasas.position)
	for quien: String in ["Beto", "Ramón"]:
		_gente[quien].cuerpo.mirar(_brasas, 4.0)
	await _pantalla.abrir_telon(0.3)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Tapá la lata: se ve de lejos")
	await _hacer(_tapar)
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	Sonidos.tocar_en(&"tierra_cayendo", _brasas.position)
	create_tween().tween_property(_brasas, "vivas", 0.03, 0.9)
	for i in 4:
		Aliento.soplar(self, _brasas.position + Vector3.UP * 0.18, Vector3(0.25, 1.0, 0.1).normalized(), 0.10)
		await _esperar(0.3)
	await _decir("luz_2")
	_jugador.libre = true


func _tirar_bengala(desde: Vector3) -> void:
	Bengala.lanzar(self, desde)


## La cámara pasa a ser los ojos de Martín.
func _ser_martin(donde: Vector2, mira: Vector3) -> void:
	_gente["Martín"].hide()
	_jugador.global_position = _piso(donde.x, donde.y, 0.05)
	_jugador.velocity = Vector3.ZERO
	_jugador.altura_ojos = 1.0
	_jugador.reset_physics_interpolation()
	_jugador.orientar(Basis.looking_at(mira - _jugador.global_position - Vector3.UP * 1.0))
	_jugador.camara().make_current()
	_cine.cerrar_franjas(false, true)
	($Pantalla/Punto as Control).show()


func _hacer(g: Gesto) -> void:
	g.habilitado = true
	await g.hecho
	g.habilitado = false


# --- 5. Mirar el valle

func _mirar_el_valle() -> void:
	momento = Momento.VALLE
	_pantalla.mostrar_objetivo("Andá agachado hasta el pozo y mirá el valle")
	Sonidos.bucle(&"batalla_lejana", 8.0)
	Sonidos.bucle(&"respira_temblando", 2.0)
	_poner_abajo()
	var reloj := get_tree().create_timer(9.0, false)
	reloj.timeout.connect(func() -> void:
		if momento == Momento.VALLE and not _mirar.has_meta("hecho"):
			_tirar_bengala(BENGALA_DESDE + Vector3(-40, 0, -30)))
	await _hacer(_mirar)
	_mirar.set_meta("hecho", true)
	for i in _abajo.size():
		_abajo[i].mover("AgachadoCaminar", 1.0)
		_avanzan[i] = PASO_ABAJO
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	($Pantalla/Punto as Control).hide()
	_jugador.girar_hacia(MIRA_ABAJO)
	var ojos := _jugador.camara()
	var campo := ojos.fov
	# Aguza la vista
	create_tween().tween_property(ojos, "fov", 35.0, 2.4).set_trans(Tween.TRANS_SINE).set_delay(0.8)
	create_tween().tween_property(_jugador, "altura_ojos", 1.42, 0.8).set_trans(Tween.TRANS_SINE)
	await _pausa(1.4)
	# La luz los agarra caminando en el campo abierto, y se tiran al piso
	_tirar_bengala(Vector3(-12, -8, -112))
	await _pausa(Sonidos.BENGALA_PRENDE + 1.6)
	for i in _abajo.size():
		_tirarse(i)
	await _pausa(1.1)
	await _decir("valle_1")
	await _pausa(1.0)
	_hay_fuego = false
	# La bengala se apaga: dura 20 segundos
	await _pausa(12.0)
	for s in _abajo:
		s.hide()
	await _pausa(2.0)
	_tirar_bengala(Vector3(-8, -8, -104))
	await _pausa(Sonidos.BENGALA_PRENDE + 2.0)
	await _decir("valle_4")
	await _pausa(0.8)
	# Los primeros caen lejos. Vienen subiendo
	for donde: Vector3 in [Vector3(-34, 0, -78), Vector3(14, 0, -58)]:
		_explota(donde)
		await _pausa(1.5)
	await _pausa(0.5)
	create_tween().tween_property(ojos, "fov", campo, 0.4)
	create_tween().tween_property(_jugador, "altura_ojos", 0.80, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_jugador.girar_hacia(Vector3(-0.5, -0.45, -1.6))
	_explota(Vector3(-9, 0, -24))
	await _pausa(3.4)


func _explota(donde: Vector3) -> void:
	Explosion.en(self, _piso(donde.x, donde.z))


## Contra la luz de la bengala son manchas oscuras; el aire del valle se aclara atrás de ellos.
func _poner_abajo() -> void:
	_contorno.shader = Britanico.SILUETA
	var aire := Contraluz.new()
	aire.aire = _aire
	add_child(aire)
	for a in ABAJO:
		var cuerpo := Britanico.MODELO.instantiate()
		cuerpo.set_script(preload("res://scripts/soldado.gd"))
		cuerpo.set("arma_inicial", "l1a1")
		var s := cuerpo as Soldado
		add_child(s)
		s.global_position = _piso(a.x, a.y - 4.0, -0.10)
		s.rotation.y = a.z
		s.mover("Agachado", 1.0)
		s.posar("l1a1_Correr")
		for malla: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			malla.material_overlay = _contorno
		_abajo.append(s)
		_avanzan.append(0.0)


func _process(delta: float) -> void:
	for i in _abajo.size():
		if _avanzan[i] > 0.0:
			var va := _abajo[i].global_position + _abajo[i].global_basis.z * _avanzan[i] * delta
			_abajo[i].global_position = _piso(va.x, va.z, -0.10)


## Cada uno a su manera: unos se tiran donde están, otros se agachan duros y uno corre hasta las piedras.
func _tirarse(i: int) -> void:
	var s := _abajo[i]
	await _esperar(randf_range(0.05, 1.1))
	if i == 4:
		s.rotation.y += 1.3
		s.mover("Esprintar", 1.0)
		_avanzan[i] = CORRE_ABAJO
		await _esperar(1.3)
	_avanzan[i] = 0.0
	if i % 3 == 1:
		s.mover("Agachado", 0.4)
		return
	s.mover("Tierra", 0.5)
	s.posar("l1a1_Tierra")


# --- 6. Volver con los otros

func _volver() -> void:
	momento = Momento.VUELTA
	_apurado = false
	for quien: String in ["Beto", "Ramón", "Sosa"]:
		var i := _gente[quien]
		i.cuerpo.torso = Vector3(0.34, 0, 0)
		i.cuerpo.manos("casco", 0.3)
		i.cuerpo.mirar(_brasas)
		i.cara.fuerza = 0.8
	_que_no_pare()
	_tirar_bengala(BENGALA_DESDE + Vector3(50, 0, 0))
	await _decir("valle_5")
	create_tween().tween_property(_jugador, "altura_ojos", 1.15, 0.9).set_trans(Tween.TRANS_SINE)
	($Pantalla/Punto as Control).show()
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Volvé con los otros y agarrá tu fusil")
	_gente["Sosa"].cuerpo.manos("rodillas", 1.0)
	_gente["Sosa"].cuerpo.mirar(_jugador.camara(), 3.0)
	await _hacer(_agarrar)
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_fusiles[1].hide()
	Sonidos.tocar_en(&"mag_cerrojo", _agarrar.global_position)
	await _esperar(0.5)


# --- 7. Esa noche subieron

func _subieron() -> void:
	momento = Momento.FIN
	await _pantalla.cerrar_telon(0.4)
	_apurado = false
	var martin := _gente["Martín"]
	var beto := _gente["Beto"]
	var ramon := _gente["Ramón"]
	var sosa := _gente["Sosa"]
	martin.show()
	martin.cuerpo.manos("juntas", 0.0)
	martin.cuerpo.torso = Vector3(0.16, 0, 0)
	martin.cuerpo.mirar(ramon)
	martin.cara.gesto = "Miedo"
	martin.cara.fuerza = 0.5
	beto.cuerpo.manos("rodillas", 0.0)
	beto.cuerpo.torso = Vector3(0.20, 0, 0)
	beto.cuerpo.mirar(ramon)
	sosa.cuerpo.torso = Vector3(0.18, 0.05, 0)
	for i: Interprete in _gente.values():
		i.cuerpo.asentar()
	($Pantalla/Punto as Control).hide()
	_cine.cerrar_franjas(true, true)
	_los_dos_de_la_radio()
	_tirar_bengala(BENGALA_DESDE)
	await _pantalla.abrir_telon(0.4)
	await _pausa(2.6)
	# A Ramón no le llega nada de lo que le dicen
	_primer_plano("Ramón", _brasas.position, 0.84, 0.35, -0.08, 32.0, 12.0)
	ramon.cuerpo.vida = 0.3
	ramon.cuerpo.respira = 30.0
	await _pausa(1.4)
	await _decir("fin_1")
	await _pausa(2.4)
	_prender_radio(true)
	Sonidos.bucle(&"radio_voces", 0.1)
	_plano_de_la_radio()
	sosa.cuerpo.mano("r", "oreja", 0.8)
	sosa.cuerpo.mirar(_radio, 4.0)
	await _pausa(1.0)
	await _decir("fin_2")
	Sonidos.parar(&"radio_voces", 0.1)
	_prender_radio(false)
	await _pausa(1.4)
	_primer_plano("Sosa", "Martín", 0.80, -0.5, 0.0, 29.0)
	sosa.cuerpo.mano("r", "falda", 1.0)
	sosa.cuerpo.mirar(martin, 3.0)
	sosa.cara.gesto = "Enojo"
	sosa.cara.gesto_al_hablar = "Enojo"
	sosa.cara.fuerza = 0.35
	await _pausa(0.8)
	await _decir("fin_3")
	await _pausa(0.6)
	_sobre_el_hombro()
	beto.cuerpo.mirar(martin, 2.4)
	martin.cuerpo.mirar(beto, 2.0)
	beto.cara.gesto = "Triste"
	beto.cara.gesto_al_hablar = ""
	beto.cara.fuerza = 0.45
	await _pausa(1.5)
	await _decir("fin_4")
	await _pausa(0.8)
	_primer_plano("Martín", "Beto", 0.72, -0.62, 0.01, 27.0, 12.0, 0.14)
	await _pausa(1.4)
	await _decir("fin_5")
	_hay_fuego = false
	Sonidos.parar(&"batalla_lejana", 3.0)
	martin.cuerpo.mirar(_al_valle(), 2.0)
	# La bengala se apaga y no se ve más nada. Se los oye subir
	await _pausa(4.6)
	await _pantalla.cerrar_telon(0.3)
	terminado = true
	Sonidos.parar(&"respira_temblando", 1.0)
	await _esperar(1.4)
	_pantalla.mostrar_titulo("Esa noche subieron.")
	await _esperar(4.0)
	_pantalla.mostrar_final("Seguir: el ataque", DESPUES)
