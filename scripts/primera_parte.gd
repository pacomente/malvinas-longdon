class_name PrimeraParte
extends Capitulo
## Cómo empieza todo: la arenga en formación, la noche del sargento y la orden de llevar los cajones a las primeras líneas.
## Sigue el guion y las voces de la película (datos/voces_pelicula.csv). De ahí se pasa a Longdon.

const SIGUE := "res://escenas/longdon.tscn"
const TITULO := "Islas Malvinas, mayo de 1982"
const VISTA := 2500.0

## Las posiciones son metros recorridos por la huella y cuánto al costado.
const FORMACION := 132.4
const FILAS: Array[Vector2] = [
	Vector2(134.0, -4.0), Vector2(134.0, -2.6), Vector2(134.0, -1.2), Vector2(134.0, 1.2), Vector2(134.0, 2.6), Vector2(134.0, 4.0),
	Vector2(132.4, -2.8), Vector2(132.4, 2.8),
	Vector2(130.8, -2.6), Vector2(130.8, -1.3), Vector2(130.8, 0.0), Vector2(130.8, 1.3), Vector2(130.8, 2.6),
]
const ADELANTE := 136.4
## De dónde sale el fuego contra el avión: un puesto que queda detrás de las carpas.
const LA_MAG := Vector2(152.0, 15.0)
## Una de cada tantas balas deja estela.
const TRAZAN := 3
## El que se burla por lo bajo del frío, a la derecha de Martín.
const EL_DE_CORRIENTES := 7
## Segundo del video en que el teniente se le acerca a Martín.
const A_LA_CARA := 93.0
## Si a esta altura del audio Martín sigue parado, se tira solo.
const SE_TIRA := 131.0
const CAEN: Array[Vector2] = [Vector2(153, 9), Vector2(164, -3), Vector2(150, -24)]

## El cajón que se lleva es más chico que los del campamento.
const CAJON := 0.6
## El farol está apoyado en un cajón de este alto.
const ALTO_CAJON := 0.29
const NOCHE := 49.2
const EL_POZO := Vector2(50.5, -5.2)
const ADENTRO := 1.5
const EL_FRENTE := 9.0

enum Parte { ARENGA, NOCHE, AL_FRENTE, FIN }

var parte := Parte.ARENGA
var grito := false
var junto := false
var cargo := false

var _pasea := false
var _charlas := {38.0: "frente_1", 22.0: "frente_2"}
var _bulto: Node3D

@onready var _recluta: Recluta = $Jugador
@onready var _pista: Pista = $Pista
@onready var _paisaje: PaisajeHuella = $Paisaje
@onready var _teniente: Caminante = $Teniente
@onready var _sargento: Caminante = $Sargento
@onready var _beto: Caminante = $Beto
@onready var _ramon: Caminante = $Ramon
@onready var _tropa: Array[Node] = $Tropa.get_children()
@onready var _efectos: EfectosTiro = $Efectos


func _ready() -> void:
	preparar([])
	Sonidos.temblo.connect(_sacudir)
	_pista.linea.connect(_mostrar_linea)
	_pista.marca.connect(_al_marcar)
	for c: Caminante in [_teniente, _sargento, _beto, _ramon]:
		_dialogo.lugares[c.nombre] = c
		_pista.hablantes[c.nombre] = c
	for c: Caminante in [_teniente, _sargento]:
		c.cara.gesto = ""
		c.cara.gesto_al_hablar = "Enojo"
	_recluta.camara().near = 0.05
	_recluta.camara().far = VISTA
	_recluta.libre = false
	_recluta.puede_saltar = false
	for i in 2:
		await get_tree().physics_frame
	($Campamento as Campamento).armar()
	var cajon := Campamento.pieza("CajonMilitar")
	cajon.scale = Vector3.ONE * CAJON
	cajon.position.y = -0.14
	$Cajon.add_child(cajon)
	var apoyo := Campamento.pieza("CajonMilitar")
	apoyo.scale = Vector3.ONE * 0.62
	apoyo.position.y = -ALTO_CAJON - 0.1
	apoyo.rotation.y = 0.4
	$Farol.add_child(apoyo)
	if not has_meta("quieto"):
		_empezar()


func _empezar() -> void:
	Sonidos.bucle(&"viento_suave", 3.0)
	await _arenga()
	await _noche()
	await _al_frente()


# --- Lo que usan las tres

func _poner(quien: Caminante, donde: Vector2, mira_a: Vector2) -> void:
	var p := Repliegue.en_la_huella(donde.x, donde.y)
	var d := Repliegue.en_la_huella(mira_a.x, mira_a.y) - p
	quien.poner_en(p, atan2(-d.x, -d.z))


func _poner_martin(donde: Vector2, mira_a: Vector2) -> void:
	var p := Repliegue.en_la_huella(donde.x, donde.y)
	p.y = _beto.suelo_en(p) + 0.05
	_recluta.global_position = p
	_recluta.velocity = Vector3.ZERO
	var d := Repliegue.en_la_huella(mira_a.x, mira_a.y) - p
	_recluta.orientar(Basis.looking_at(d * Vector3(1, 0, 1)))
	_recluta.reset_physics_interpolation()


func _mirar(a_quien: Node3D, alto := 1.55) -> void:
	_recluta.girar_hacia(a_quien.global_position + Vector3.UP * alto)


func recorrido() -> float:
	return -_recluta.global_position.z


func _mostrar_linea(quien: String, texto: String) -> void:
	_pantalla.mostrar_subtitulo(texto, quien)
	if quien == "Soldados":
		# Contestan a coro
		for c: Caminante in _tropa + [_beto, _ramon]:
			c.cara.gritar(texto, 0.5 + texto.length() * 0.07)


func _ofrecer(cartel: String, donde: Vector3, medida: Vector3) -> Gesto:
	var gesto := Gesto.new()
	gesto.cartel = cartel
	gesto.habilitado = true
	gesto.collision_layer = 2
	gesto.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	gesto.add_child(forma)
	add_child(gesto)
	gesto.global_position = donde
	return gesto


func _al_marcar(cual: String) -> void:
	if has_method("_en_" + cual):
		call("_en_" + cual)


func _sacudir(fuerza: float) -> void:
	var camara := _recluta.camara()
	var t := camara.create_tween()
	for i in 9:
		var cuanto := fuerza * (0.05 if Opciones.balanceo else 0.01) * (1.0 - i / 9.0)
		t.tween_property(camara, "h_offset", randf_range(-1, 1) * cuanto, 0.06)
		t.parallel().tween_property(camara, "v_offset", randf_range(-1, 1) * cuanto, 0.06)
	t.tween_property(camara, "h_offset", 0.0, 0.06)
	t.parallel().tween_property(camara, "v_offset", 0.0, 0.06)


# --- La arenga

func preparar_arenga() -> void:
	parte = Parte.ARENGA
	_paisaje.iluminar(1.0, 0.85, 1.1, Color(1, 0.93, 0.74), Color(0.6, 0.63, 0.56))
	_poner_martin(Vector2(FORMACION, 0.0), Vector2(ADELANTE, 0.0))
	for i in _tropa.size():
		_poner(_tropa[i], FILAS[i], FILAS[i] + Vector2(6, 0))
	_poner(_beto, Vector2(FORMACION, -1.4), Vector2(FORMACION + 6, -1.0))
	_poner(_ramon, Vector2(FORMACION, 1.4), Vector2(FORMACION + 6, 1.0))
	for c: Caminante in _tropa + [_beto, _ramon]:
		c.al_hombro = true
		c.hacer("Formado")
	_teniente.sin_fusil = true
	_teniente.show()
	_poner(_teniente, Vector2(ADELANTE, 0.0), Vector2(FORMACION, 0.0))
	_teniente.hacer("Arenga")
	_teniente.mirar_con_la_cabeza(_recluta.camara(), 0.6)
	_pista.hablantes["Soldado"] = _tropa[EL_DE_CORRIENTES]
	_sargento.sin_fusil = true
	_sargento.show()
	_poner(_sargento, Vector2(ADELANTE - 0.6, 5.4), Vector2(FORMACION, 0.0))
	_sargento.quieto()
	var camion := $Camion as Node3D
	camion.position = Repliegue.en_la_huella(143.5, -8.0)
	camion.position.y = _beto.suelo_en(camion.position)
	camion.rotation.y = 2.5


func _arenga() -> void:
	preparar_arenga()
	_pantalla.mostrar_titulo(TITULO)
	await _esperar(3.2)
	_pista.tocar("arenga")
	_pantalla.abrir_telon(2.6)
	_pasear()
	await _pista.termino
	_pasea = false
	await _pantalla.cerrar_telon(0.3)
	_pista.hablantes.erase("Soldado")
	for c: Caminante in _tropa:
		c.queue_free()
	_tropa.clear()
	_teniente.hide()


## El teniente va y viene delante de la formación, y se frena para decirles algo a la cara.
func _pasear() -> void:
	_pasea = true
	var lado := 1.0
	await _esperar(9.0)
	while _pasea and _pista.segundo() < A_LA_CARA - 9.0:
		_teniente.ir_a(Repliegue.en_la_huella(ADELANTE + randf_range(-0.6, 0.5), lado * randf_range(1.2, 2.6)), 0.75)
		await _teniente.llego
		if not _pasea:
			return
		_teniente.hacer("Grita" if randf() < 0.4 else "Arenga")
		_teniente.mirar_a(_recluta.global_position)
		await _esperar(randf_range(6.0, 9.0))
		lado = -lado
	while _pasea and _pista.segundo() < A_LA_CARA:
		await get_tree().process_frame
	if _pasea:
		await _a_la_cara()


## Se mete entre las filas y se lo dice a Martín a un metro: no existe el frío, no existe el hambre.
func _a_la_cara() -> void:
	_teniente.ir_a(Repliegue.en_la_huella(FORMACION + 1.15, 0.0), 1.1)
	await _teniente.llego
	_teniente.hacer("Arenga", 0.7)
	_teniente.mirar_a(_recluta.global_position)
	_teniente.mirar_con_la_cabeza(_recluta.camara(), 1.0)
	_mirar(_teniente, 1.6)


func _en_descanso() -> void:
	for c: Caminante in _tropa + [_beto, _ramon]:
		if randf() < 0.6:
			c.quieto()


func _en_viva() -> void:
	_pasea = false
	_teniente.hacer("Grita")
	_teniente.mirar_a(_recluta.global_position)
	_pantalla.mostrar_cartel("¡Viva la patria!")
	while _pista.sonando() and _pista.segundo() < 109.0:
		await get_tree().process_frame
		if not grito and Input.is_action_just_pressed("interactuar"):
			grito = true
			_pantalla.mostrar_cartel("")
			_recluta.create_tween().tween_property(_recluta, "altura_ojos", 1.56, 0.12).set_trans(Tween.TRANS_SINE)
			_recluta.create_tween().tween_property(_recluta, "altura_ojos", 1.5, 0.3).set_delay(0.2)
	_pantalla.mostrar_cartel("")


func _en_vivan() -> void:
	for c: Caminante in _tropa + [_beto, _ramon]:
		_vivar(c, randf_range(0.0, 0.35))
	await _esperar(4.3)
	_teniente.mirar_con_la_cabeza(_recluta.camara(), 0.6)
	# Vuelve adelante de todos
	_teniente.ir_a(Repliegue.en_la_huella(ADELANTE, 0.4), 1.2)
	await _teniente.llego
	_teniente.hacer("Grita")
	_teniente.mirar_a(_recluta.global_position)


func _vivar(quien: Caminante, espera: float) -> void:
	await _esperar(espera)
	quien.hacer("Viva", 0.2)
	await _esperar(3.1)
	if is_instance_valid(quien):
		quien.hacer("Formado", 0.6)


func _en_alerta() -> void:
	_teniente.mirar_a(Repliegue.en_la_huella(400.0))
	for c: Caminante in _tropa + [_beto, _ramon]:
		c.quieto()


## Todos al suelo, cada uno cuando reacciona.
func _en_corren() -> void:
	_pantalla.mostrar_objetivo("¡Cuerpo a tierra! (tecla Z)")
	_recluta.libre = true
	_recluta.puede_correr = false
	for c: Caminante in _tropa + [_beto, _ramon]:
		_al_suelo(c, randf_range(0.5, 4.0))
	_al_suelo(_teniente, 5.0)
	_al_suelo(_sargento, 4.0)
	while _pista.sonando() and _pista.segundo() < SE_TIRA:
		await get_tree().process_frame
	_recluta.ponerse(Recluta.Postura.TIERRA)
	_recluta.libre = false
	_pantalla.mostrar_objetivo("")


func _al_suelo(quien: Caminante, espera: float) -> void:
	await _esperar(espera)
	quien.hacer("CuerpoATierra", 0.5)


## La ráfaga de abajo hacia el avión que viene.
func _en_tiran() -> void:
	var boca := Repliegue.en_la_huella(LA_MAG.x, LA_MAG.y)
	boca.y = _beto.suelo_en(boca) + 1.3
	var tiros := 0
	while _pista.sonando() and _pista.segundo() < 137.5:
		var blanco := ($Avion as Node3D).global_position if $Avion.visible else Repliegue.en_la_huella(420.0, 20.0) + Vector3.UP * 60.0
		blanco += Vector3(randf_range(-9, 9), randf_range(-6, 9), randf_range(-9, 9))
		_efectos.fogonazo_ajeno(boca, boca.direction_to(blanco))
		if tiros % TRAZAN == 0:
			# Salida del caño ya encendida: si no, todas se ven quietas en el mismo lugar
			_efectos.trazadora(boca + boca.direction_to(blanco) * randf_range(3.0, 22.0), blanco, Color(1.0, 1.6, 0.8, 0.5))
		tiros += 1
		await _esperar(0.11)


## Viene del lado de la bahía, bajito, y pasa por encima de todos.
func _en_avion() -> void:
	var avion := $Avion as Node3D
	var desde := Repliegue.en_la_huella(700.0, 70.0) + Vector3.UP * 62.0
	var hasta := Repliegue.en_la_huella(-420.0, -46.0) + Vector3.UP * 52.0
	avion.look_at_from_position(desde, hasta)
	avion.rotate_object_local(Vector3.FORWARD, -0.3)
	avion.show()
	_recluta.girar_hacia(Repliegue.en_la_huella(190.0, 8.0) + Vector3.UP * 12.0)
	var t := avion.create_tween()
	t.tween_property(avion, "global_position", hasta, 6.0)
	t.tween_callback(avion.hide)


func _en_explota() -> void:
	for i in CAEN.size():
		var donde := Repliegue.en_la_huella(CAEN[i].x, CAEN[i].y)
		donde.y = _beto.suelo_en(donde)
		Explosion.bomba(self, donde)
		if i == 0:
			_recluta.girar_hacia(donde + Vector3.UP * 5.0)
			_sacudir(1.0)
		await _esperar(0.8)


# --- La noche del sargento

func preparar_noche() -> void:
	parte = Parte.NOCHE
	_paisaje.iluminar(0.035, 0.10, 0.16, Color(0.62, 0.74, 1.0), Color(0.03, 0.04, 0.05))
	($Camion as Node3D).position = Repliegue.en_la_huella(56.0, 5.6)
	$Camion.position.y = _beto.suelo_en($Camion.position)
	$Camion.rotation.y = 0.5
	_recluta.ponerse(Recluta.Postura.PARADO)
	_recluta.postura_fija = true
	_recluta.libre = false
	_poner_martin(Vector2(NOCHE, 0.0), Vector2(NOCHE + 2.0, 0.1))
	_sargento.sin_fusil = true
	_sargento.mirar_con_la_cabeza(_recluta.camara(), 0.6)
	_poner(_sargento, Vector2(NOCHE + 1.75, 0.15), Vector2(NOCHE, 0.0))
	_sargento.quieto()
	_poner(_beto, Vector2(NOCHE + 0.5, -1.7), Vector2(NOCHE + 2.0, 0.0))
	_poner(_ramon, Vector2(NOCHE + 0.9, 1.7), Vector2(NOCHE + 2.0, 0.0))
	for c: Caminante in [_beto, _ramon]:
		c.show()
		c.mostrar_parte("Mochila", false)
		c.mostrar_parte("Fal", false)
		c.sin_fusil = true
		c.quieto()
	var farol := $Farol as Node3D
	farol.position = Repliegue.en_la_huella(NOCHE + 0.55, -1.0)
	farol.position.y = _beto.suelo_en(farol.position) + 0.11 + ALTO_CAJON
	farol.show()


func _noche() -> void:
	preparar_noche()
	_pista.tocar("noche")
	await _esperar(5.0)
	_mirar(_sargento, 1.6)
	_pantalla.abrir_telon(3.0)
	await _pista.termino
	# El audio termina antes de que llegue: lo que falta lo gatea en silencio
	while not _en_el_pozo():
		await get_tree().physics_frame
	_pantalla.mostrar_objetivo("")
	_recluta.libre = false
	await _esperar(1.0)
	await _pantalla.cerrar_telon(2.0)
	$Farol.hide()


func _en_cuatro_patas() -> void:
	for c: Caminante in [_beto, _ramon]:
		c.gateando = true
		c.hacer("CuatroPatas", 0.8)
	_sargento.hacer("Grita")
	_bajar_la_vista(0.55, 1.2)
	_recluta.girar_hacia(_recluta.global_position - _recluta.global_basis.z * 1.2 + Vector3.UP * 0.1)


func _bajar_la_vista(alto: float, segundos: float) -> void:
	_recluta.create_tween().tween_property(_recluta, "altura_ojos", alto, segundos).set_trans(Tween.TRANS_SINE)


func _en_rodilla() -> void:
	_bajar_la_vista(0.95, 1.0)


func _en_mireme() -> void:
	_sargento.hacer("Pistola")
	_sargento.mirar_a(_recluta.global_position)
	_sargento.mirar_con_la_cabeza(_recluta.camara(), 1.0)
	_mirar(_sargento, 1.6)


func _en_al_otro() -> void:
	_sargento.hacer("Grita")
	_sargento.mirar_a(_ramon.global_position)


func _en_gatear() -> void:
	_recluta.ponerse(Recluta.Postura.TIERRA)
	_bajar_la_vista(0.62, 1.0)
	for c: Caminante in [_beto, _ramon]:
		c.ir_por(PackedVector3Array([Repliegue.en_la_huella(EL_POZO.x + (0.9 if c == _beto else -0.7), -3.2), Repliegue.en_la_huella(EL_POZO.x + (0.8 if c == _beto else -0.6), EL_POZO.y - 0.4)]), 0.42)
	_recluta.girar_hacia(Repliegue.en_la_huella(EL_POZO.x, EL_POZO.y) + Vector3.UP * _recluta.global_position.y)
	await _esperar(1.0)
	_recluta.libre = true
	_pantalla.mostrar_objetivo("Volvé al pozo, gateando")


func _en_el_pozo() -> bool:
	var p := Repliegue.en_la_huella(EL_POZO.x, EL_POZO.y)
	return Vector2(_recluta.global_position.x - p.x, _recluta.global_position.z - p.z).length() < ADENTRO


# --- De día: "van a llevar estas cosas al frente"

func preparar_al_frente() -> void:
	parte = Parte.AL_FRENTE
	_paisaje.iluminar(0.9, 0.85, 0.8, Color(0.95, 0.95, 0.9), Color(0.55, 0.58, 0.54))
	_recluta.ponerse(Recluta.Postura.PARADO)
	_recluta.altura_ojos = 1.5
	_recluta.libre = false
	_poner_martin(Vector2(EL_POZO.x - 0.4, -2.4), Vector2(EL_POZO.x, 0.0))
	_poner(_sargento, Vector2(EL_POZO.x, -0.7), Vector2(EL_POZO.x - 0.4, -2.4))
	_sargento.hacer("Grita")
	for c: Caminante in [_beto, _ramon]:
		c.gateando = false
		c.al_hombro = false
		_poner(c, Vector2(EL_POZO.x + (0.75 if c == _beto else -0.75), EL_POZO.y - 0.35), Vector2(EL_POZO.x, 0.0))
		c.sentarse()
	_bulto = _mochila_suelta()
	_bulto.position = Repliegue.en_la_huella(EL_POZO.x + 1.9, -3.1)
	_bulto.position.y = _beto.suelo_en(_bulto.position)
	var cajon := $Cajon as Node3D
	cajon.position = Repliegue.en_la_huella(EL_POZO.x - 2.6, -1.6)
	cajon.position.y = _beto.suelo_en(cajon.position) + 0.15
	cajon.rotation.y = 0.5
	cajon.show()


## La mochila de uno de los soldados, apoyada en el suelo.
func _mochila_suelta() -> Node3D:
	var suelta := Node3D.new()
	add_child(suelta)
	var original: MeshInstance3D = _beto.find_children("Mochila*", "MeshInstance3D", true, false)[0]
	var malla := MeshInstance3D.new()
	malla.mesh = original.mesh
	for i in original.get_surface_override_material_count():
		malla.set_surface_override_material(i, original.get_active_material(i))
	var caja := malla.mesh.get_aabb()
	malla.position = -caja.get_center() + Vector3.UP * caja.size.y * 0.46
	suelta.add_child(malla)
	return suelta


func _al_frente() -> void:
	preparar_al_frente()
	await _esperar(1.0)
	_pista.tocar("al_frente")
	_mirar(_sargento, 1.6)
	_pantalla.abrir_telon(1.6)
	await _pista.termino
	while not (junto and cargo):
		await get_tree().physics_frame
	await _marchar()


func _en_pertenencias() -> void:
	_sargento.hacer("Grita")
	_recluta.libre = true
	_recluta.puede_correr = false
	_pantalla.mostrar_objetivo("Agarrá tus cosas")
	var gesto := _ofrecer("Cargar tu mochila", _bulto.global_position + Vector3.UP * 0.25, Vector3(0.8, 0.8, 0.8))
	await gesto.hecho
	gesto.queue_free()
	_bulto.hide()
	junto = true
	if _pista.sonando() and _pista.segundo() < 269.0:
		_pantalla.mostrar_objetivo("")


func _en_afuera() -> void:
	_sargento.mirar_a(_beto.global_position)
	await _esperar(2.0)
	for c: Caminante in [_beto, _ramon]:
		c.mostrar_parte("Mochila", true)
		c.mostrar_parte("Fal", true)
		c.sin_fusil = false
		c.ir_por(PackedVector3Array([Repliegue.en_la_huella(EL_POZO.x + (1.3 if c == _beto else 0.4), -3.3), Repliegue.en_la_huella(EL_POZO.x + (2.0 if c == _beto else 1.2), -1.9)]), 1.2)
		await _esperar(1.4)


func _en_cosas() -> void:
	_sargento.mirar_a(($Cajon as Node3D).global_position)
	while not junto:
		await get_tree().physics_frame
	_pantalla.mostrar_objetivo("Levantá el cajón")
	var cajon := $Cajon as Node3D
	var gesto := _ofrecer("Levantar el cajón", cajon.global_position + Vector3.UP * 0.1, Vector3(1.0, 0.7, 0.8))
	await gesto.hecho
	gesto.queue_free()
	cajon.reparent(_recluta.camara())
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(cajon, "position", Vector3(0, -0.47, -0.64), 0.9)
	t.tween_property(cajon, "rotation", Vector3(0.18, 0, 0), 0.9)
	cargo = true
	_recluta.soltura = 0.72
	_pantalla.mostrar_objetivo("")


func _en_escuchen() -> void:
	for c: Caminante in [_beto, _ramon]:
		c.mirar_a(_sargento.global_position)
	while _pista.sonando():
		_sargento.mirar_a(_recluta.global_position)
		await _esperar(0.5)


func _en_salir() -> void:
	_sargento.hacer("Grita")


func _marchar() -> void:
	_pantalla.mostrar_objetivo("Llevá el cajón al frente")
	_sargento.quieto()
	Sonidos.antes_del_ataque()
	for c: Caminante in [_beto, _ramon]:
		var camino: Array[Vector3] = []
		for d in range(46, 2, -5):
			camino.append(Repliegue.en_la_huella(d, 1.0 if c == _beto else -1.1))
		c.ir_por(PackedVector3Array(camino), 1.05 if c == _beto else 0.98)
	var truena := 3.0
	while recorrido() > EL_FRENTE:
		await get_tree().physics_frame
		var d := recorrido()
		# Se va haciendo de noche a medida que se acercan
		var k := clampf((d - EL_FRENTE) / 38.0, 0.0, 1.0)
		_paisaje.iluminar(lerpf(0.26, 0.9, k), lerpf(0.26, 0.85, k), lerpf(0.2, 0.8, k), Color(0.95, 0.95, 0.9).lerp(Color(0.9, 0.6, 0.45), 1.0 - k), Color(0.12, 0.12, 0.12).lerp(Color(0.55, 0.58, 0.54), k))
		var en := _recluta.global_position
		en.x = clampf(en.x, Repliegue.medio(d) - 6.0, Repliegue.medio(d) + 6.0)
		en.z = maxf(en.z, -EL_POZO.x - 4.0)
		if en != _recluta.global_position:
			_recluta.global_position = en
		truena -= get_physics_process_delta_time()
		if truena <= 0.0:
			truena = randf_range(2.0, 4.5)
			Explosion.en(self, Vector3(randf_range(-70, 70), 4.0, randf_range(75, 120)))
		if not _dialogo.activo():
			for donde: float in _charlas:
				if d < donde:
					_dialogo.empezar(_charlas[donde])
					_charlas.erase(donde)
					break
	parte = Parte.FIN
	_recluta.libre = false
	_pantalla.mostrar_objetivo("")
	await _pantalla.cerrar_telon(2.5)
	Sonidos.parar(&"batalla_lejana", 1.5)
	await _esperar(1.5)
	_seguir_en(SIGUE)


func _exit_tree() -> void:
	Sonidos.callar()
