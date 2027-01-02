class_name SanCarlos
extends ElCieloEnGuerra
## Capítulo IV, escena 4, "San Carlos": el desembarco británico del 21 de mayo de 1982 y el ataque a la fragata Antelope del 23.
## Es una reconstrucción de algo que pasó antes de Longdon: lleva su fecha en pantalla y Martín no participa.
## El jugador vuela uno de los cuatro A-4B: entra por el estrecho, suelta las bombas y se va entre los buques. Las bombas no explotan hasta después.
## Lo que se muestra lo pidió el autor. Los carteles, el recorrido y el orden de las tomas los hizo Claude.

enum Pasaje { HERMES, DESEMBARCO, VUELO, SIN_EXPLOTAR, NOCHE, RESCATE, ALBA, FIN }

const LA_RADIO := "res://escenas/la_radio.tscn"
const EL_21 := "21 de mayo de 1982. Veintidós días antes."
const EL_HERMES := "El portaaviones británico HMS Hermes, al este de las islas."
const DESEMBARCAN := "Ese día los británicos desembarcaron en la bahía San Carlos."
const A_TIERRA := "Lanchas y helicópteros llevaron a tierra a la gente y la carga."
const EL_23 := "23 de mayo de 1982. Cuatro A-4B del Grupo 5 de Caza."
const ENTRARON := "Las bombas entraron en la fragata HMS Antelope y no explotaron."
const EXPLOTO := "Una explotó más tarde, mientras la desarmaban."
const RESCATAN := "Las lanchas sacaron a la tripulación."
const SE_HUNDIO := "La Antelope se hundió el 24 de mayo."
const MURIERON := "Murieron un piloto argentino y dos británicos."
## Largo, ancho y alto de lo que se puede chocar en cada buque.
const MIDEN := {"transatlantico": Vector3(122, 17, 31), "asalto": Vector3(79, 14, 23), "logistico": Vector3(63, 11, 18), "fragata": Vector3(58, 8, 14)}

var pasaje := Pasaje.HERMES

var _bahia: BahiaSanCarlos
var _falta_pique := 0.5
var _falta_lejos := 0.5
var _rompe := 0.0


func _contar() -> void:
	await _el_hermes()
	await _el_desembarco()
	await _el_ataque()
	await _sin_explotar()
	await _la_noche()
	await _el_rescate()
	await _el_alba()
	await _fin()


func _nuevo_vuelo() -> Vuelo:
	_bahia = BahiaSanCarlos.new()
	return _bahia


func _suena(id: StringName, si: bool, segundos := 0.6) -> void:
	if si and not _apurado:
		Sonidos.bucle(id, segundos)
	else:
		Sonidos.parar(id, segundos)


func _exit_tree() -> void:
	RuidosVuelo.empareja = 0.0


func _callar_todo() -> void:
	for id: StringName in [&"mar_abierto", &"buque_navega", &"avion_adentro", &"viento_fuerte", &"viento_suave", &"guerra_fondo", &"helicoptero_pasa", &"lancha_motor"]:
		Sonidos.parar(id, 0.6)


## La cámara se para en ese punto de la bahía: los planos se piensan desde ahí.
func _pararse_en(p: Vector3) -> void:
	if _baja:
		_baja.kill()
	_bahia.rapidez = 0.0
	_bahia.rumbo = 0.0
	_bahia.llevar(p)
	_bahia.mostrar_aviones(false)


## Un plano con lugares de la bahía.
func _toma(ojo: Vector3, mira: Vector3, campo: float, segundos := 9.0, hasta: Variant = null, mira_fin: Variant = null, campo_fin := 0.0) -> void:
	_pararse_en(Vector3(ojo.x, 0, ojo.z))
	var o := _bahia.lugar()
	_cine.plano(ojo - o, mira - o, campo, _vuelo, segundos, (hasta as Vector3) - o if hasta != null else null, (mira_fin as Vector3) - o if mira_fin != null else null, campo_fin)


# --- El Hermes, mar adentro

func _el_hermes() -> void:
	pasaje = Pasaje.HERMES
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	Decisiones.viene_del_amanecer = false
	_subir()
	_pararse_en(Vector3.ZERO)
	_bahia.poner_hermes(0.0)
	_bahia.rapidez = 9.0
	_suena(&"mar_abierto", true, 3.0)
	await _pausa(1.2)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	_subtitular(EL_21)
	await _pausa(5.0)
	_subtitular("")
	await _pausa(0.8)
	# De proa, con un helicóptero que lo pasa
	var h := Flota.helicoptero()
	_bahia._mandar(h, Vector3(170, 0, 250), Vector3(-190, 0, -560), 30.0, 50.0, 0.0)
	_suena(&"helicoptero_pasa", true, 3.0)
	_cine.pulso = 0.8
	_cine.plano(Vector3(-150, 7, -270), Vector3(2, 27, -10), 34.0, _vuelo, 11.0, Vector3(-122, 8, -232), Vector3(0, 27, -6))
	await _pantalla.abrir_telon(1.6 if not _apurado else 0.1)
	_subtitular(EL_HERMES)
	await _pausa(6.4)
	_subtitular("")
	await _pausa(1.2)
	# La cubierta, a la altura de un hombre
	_suena(&"buque_navega", true, 0.6)
	_cine.plano(Vector3(-5.0, 20.6, 74), Vector3(1.0, 20.2, -60), 44.0, _vuelo, 9.0, Vector3(-4.0, 20.9, 60), Vector3(1.5, 21.0, -60))
	await _pausa(6.6)
	await _pantalla.cerrar_telon(0.7 if not _apurado else 0.05)


# --- El desembarco

func _el_desembarco() -> void:
	pasaje = Pasaje.DESEMBARCO
	await _bahia.armar_bahia()
	await _bahia.poner_flota(true)
	await _bahia.poblar_playa()
	_bahia.mostrar_aviones(false)
	# Lo que pasaba en el estrecho
	_bahia.humear(Vector3(-900, 6, -2500), 620.0, 46.0, Color(0.055, 0.050, 0.048, 0.60))
	_bahia.humear(Vector3(7600, 10, -900), 420.0, 30.0, Color(0.10, 0.095, 0.09, 0.45))
	_suena(&"buque_navega", false)
	_suena(&"mar_abierto", false)
	_suena(&"viento_suave", true, 1.0)
	_suena(&"helicoptero_pasa", true, 0.4)
	var cruza := Flota.helicoptero(true)
	_bahia._mandar(cruza, Vector3(1690, 0, 590), Vector3(2700, 0, 60), 22.0, 92.0, 0.0)
	_cine.pulso = 0.8
	_toma(Vector3(1640, 104, 640), Vector3(3000, 42, 20), 33.0, 13.0, Vector3(1740, 92, 590), Vector3(3050, 40, 10))
	await _pantalla.abrir_telon(1.2 if not _apurado else 0.1)
	_subtitular(DESEMBARCAN)
	await _pausa(6.0)
	_subtitular("")
	await _pausa(2.6)
	# Con una lancha, de frente: atrás queda el barco de donde salió
	_suena(&"lancha_motor", true, 0.3)
	_suena(&"helicoptero_pasa", false, 1.5)
	var l: Dictionary = _bahia._van[2]
	l.u = 0.16
	_pararse_en((l.a as Vector3).lerp(l.b, 0.16))
	_bahia._process(0.0)
	var n: Node3D = l.n
	var va := ((l.b as Vector3) - (l.a as Vector3)).normalized()
	var costado := va.cross(Vector3.UP)
	var ojo := n.position + va * 21.0 + costado * 9.0 + Vector3.UP * 3.6
	_cine.pulso = 1.5
	_cine.plano(ojo, n.position + Vector3.UP * 3.4 - costado * 2.0, 42.0, _vuelo, 9.0, ojo - costado * 5.0 + Vector3.UP * 0.5, n.position + Vector3.UP * 4.0)
	_cine.ir_con(n, n.position)
	await _pausa(1.0)
	_subtitular(A_TIERRA)
	await _pausa(5.8)
	_subtitular("")
	await _pausa(0.6)
	# En la orilla: el motor se apaga y se oyen el agua y los pasos
	_suena(&"lancha_motor", false, 1.2)
	_suena(&"mar_abierto", true, 1.0)
	var abajo := _bajar_de_la_lancha()
	_cine.pulso = 1.1
	var p := BahiaSanCarlos.PLAYA
	_toma(p + Vector3(-13, 3.9, -12), p + Vector3(3, 2.4, 5), 42.0, 11.0, p + Vector3(-11, 4.0, -9), p + Vector3(5, 3.4, 12))
	_soltar_gente(abajo)
	Sonidos.tocar(&"pasos_piedra")
	await _pausa(8.4)
	# La playa entera, y los buques atrás
	_suena(&"mar_abierto", false, 2.0)
	_suena(&"helicoptero_pasa", true, 1.0)
	var carga := Flota.helicoptero(true)
	_bahia._mandar(carga, p + Vector3(420, 0, -430), p + Vector3(-60, 0, 90), 30.0, 27.0, 0.0)
	_toma(p + Vector3(-30, 8.0, 74), p + Vector3(160, 0, -620), 42.0, 12.0, p + Vector3(-24, 9.0, 70), p + Vector3(170, 4, -620))
	await _pausa(8.6)
	_suena(&"helicoptero_pasa", false, 1.5)
	_suena(&"viento_suave", false, 1.5)
	await _pantalla.cerrar_telon(1.0 if not _apurado else 0.05)
	for d: Desembarcado in abajo:
		d.queue_free()


## La lancha que llegó, con la rampa en la orilla.
func _bajar_de_la_lancha() -> Array[Desembarcado]:
	var p := BahiaSanCarlos.PLAYA + Vector3(0, 0, -7.5)
	var l := Flota.lancha(null, false)
	for e: Node in l.get_children():
		if e.is_in_group(&"estela_de_lancha"):
			(e as Node3D).hide()
	(l.find_child("Rampa", true, false) as Node3D).rotation.z = -1.62
	l.rotation = Vector3(-0.03, PI, 0)
	l.set_meta("donde", p + Vector3.UP * 0.25)
	_bahia.add_child(l)
	_bahia._cosas.append(l)
	var van: Array[Desembarcado] = []
	for i in 10:
		var d := Desembarcado.new()
		d.vuelo = _bahia
		d.borda = INF
		d.set_meta("desde", p + Vector3([-0.9, 0.7, -0.3, 1.1, -1.0, 0.5, -0.6, 0.9, 0.1, -0.9][i], 0, 5.4 - i * 0.95))
		d.set_meta("hasta", BahiaSanCarlos.PLAYA + Vector3(-15.0 + (i * 7) % 31, 0, 30.0 + (i * 7) % 17))
		_bahia.add_child(d)
		van.append(d)
	return van


func _soltar_gente(van: Array[Desembarcado]) -> void:
	var o := _bahia.lugar()
	for i in van.size():
		var d := van[i]
		d.borda = BahiaSanCarlos.PLAYA.z - 0.5 - o.z
		d.poner_en((d.get_meta("desde") as Vector3) - o, PI)
		var h: Vector3 = d.get_meta("hasta")
		d.ir_por(PackedVector3Array([Vector3((d.get_meta("desde") as Vector3).x, 0, BahiaSanCarlos.PLAYA.z + 2.0 + (i * 3) % 5) - o, h - o]), 1.2 + 0.07 * ((i * 3) % 6))


# --- Vuela el jugador: el estrecho, la fragata, los buques y el canal

func _el_ataque() -> void:
	pasaje = Pasaje.VUELO
	_apurado = false
	_callar_todo()
	_subtitular(EL_23)
	await _bahia.armar_bahia()
	await _bahia.poner_flota()
	_bahia.mostrar_aviones(true)
	_bahia.animar()
	_bahia.humear(Vector3(3900, 8, 1500), 360.0, 26.0, Color(0.07, 0.065, 0.06, 0.55))
	_suena(&"viento_fuerte", true, 0.6)
	_suena(&"avion_adentro", true, 0.6)
	_suena(&"guerra_fondo", true, 3.0)
	_cine.cerrar_franjas(false)
	RuidosVuelo.empareja = -7.0
	_armar_piloto()
	_piloto.crucero = Vector2(190.0, 232.0)
	_piloto.suelo = _vuelo.tierra
	_vuelo.sacudida = 1.0
	_fuego = Antiaerea.new(_vuelo)
	_fuego.suelo = _vuelo.tierra
	_vuelo.add_child(_fuego)
	_fuego.le_dieron.connect(_al_que_le_dan)
	_fuego.sale_misil.connect(func() -> void: _pantalla.mostrar_mensaje("¡Misil! Doblá fuerte o pegate al agua", 2.6))
	for b: Node3D in [_bahia.antelope] + _bahia.fragatas:
		var a := ArtilleriaNaval.new(_vuelo, b, _fuego)
		a.misiles = 11.0 if b == _bahia.antelope else 24.0
		a._falta_misil = 0.6
		b.add_child(a)
	await _pausa(3.4)
	_subtitular("")
	await _jugar_vuelo("Mouse o W A S D: manejar     Shift: más motor     V: cambiar la vista")
	_pantalla.mostrar_objetivo("")
	await _pantalla.cerrar_telon(1.2)
	_fuego.queue_free()
	RuidosVuelo.empareja = 0.0
	_dejar_el_avion()
	_bahia.despoblar()
	_vuelo.lugares = Vuelo.LUGARES
	_callar_todo()


func _poner_en_vuelo() -> void:
	_fuego.limpiar()
	_vuelo.lugares = JUEGAN.duplicate()
	_vuelo.estelas.tocado = -1
	_vuelo.avion(2).show()
	_piloto.tablero.limite = LO_VEN_BAJO
	var desde: Array = [[Vector3(-800, 70, 5600), 0.0], [Vector3(-700, 45, 900), -1.15], [Vector3(2650, 40, 60), -PI * 0.5], [Vector3(7900, 45, -60), -PI * 0.5]][_paso]
	_vuelo.llevar(desde[0])
	_vuelo.rumbo = desde[1]
	if _paso >= 2:
		_vuelo.avion(2).hide()
	_piloto.empezar(0)


## Hacia dónde hay que ir ahora.
func _meta() -> Vector3:
	var p := _vuelo.lugar()
	match _paso:
		0: return Vector3(-700, 0, minf(p.z - 1500.0, 0.0))
		1: return BahiaSanCarlos.LA_ANTELOPE
		2: return Vector3(minf(p.x + 1500.0, BahiaSanCarlos.CANAL_X), 0, 0)
	return Vector3(BahiaSanCarlos.CANAL_X, 0, minf(p.z - 1500.0, -1400.0))


func _vigilar(delta: float) -> void:
	var t := _piloto.tablero
	var p := _vuelo.lugar()
	t.misil = _fuego.lo_sigue()
	_lo_ven(_piloto.sobre_el_suelo(), LO_VEN_BAJO, 0.10, delta)
	var va := _meta() - p
	var falta := wrapf(atan2(va.x, -va.z) + _vuelo.rumbo, -PI, PI)
	t.volver = falta if absf(falta) > 0.24 and va.length() > 400.0 else null
	if p.x < -3600.0 or p.z > 7500.0 or p.z < -5200.0 or p.x > 12500.0 or (_paso > 0 and p.z > 3800.0):
		_perdio = "Te alejaste de la escuadrilla."
	_contra_un_buque(p)
	if _fuego.tira:
		_la_batalla(p, delta)


func _contra_un_buque(p: Vector3) -> void:
	for i in _bahia.naves.size():
		var mide: Vector3 = MIDEN[BahiaSanCarlos.ANCLADOS[i][0]]
		var q := (p - (BahiaSanCarlos.ANCLADOS[i][1] as Vector3)).rotated(Vector3.UP, -float(BahiaSanCarlos.ANCLADOS[i][2]))
		if absf(q.z) < mide.x and absf(q.x) < mide.y and p.y < mide.z:
			_perdio = "Chocaste contra un buque."


## Todos tiran: piques en el agua, trazadoras desde las cubiertas y granadas que revientan arriba. Nada de esto le apunta al jugador.
func _la_batalla(p: Vector3, delta: float) -> void:
	_falta_pique -= delta
	_falta_lejos -= delta
	if _falta_pique <= 0.0:
		_falta_pique = randf_range(0.9, 2.2)
		var lado := _vuelo.adelante().cross(Vector3.UP)
		var q := p + _vuelo.adelante() * randf_range(330.0, 760.0) + lado * randf_range(45.0, 190.0) * (1.0 if randf() < 0.5 else -1.0)
		if _vuelo.tierra(q) <= 0.0:
			for k in 3:
				_fuego._salpica(q + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
				_fuego._chorros[posmod(_fuego._chorro - 1, Antiaerea.CHORROS)].scale = Vector3.ONE * randf_range(1.4, 2.8)
			RuidosVuelo.de_lejos(&"agua_salta", q - p)
		else:
			_fuego.levantar_tierra(q, 1.3)
	if _falta_lejos <= 0.0:
		_falta_lejos = randf_range(0.12, 0.45)
		var b: Node3D = _bahia.naves.pick_random()
		var de: Vector3 = (b.get_meta("donde") as Vector3) + Vector3(0, 16, 0)
		if randf() < 0.45:
			_fuego._granadas.append({"p": de + Vector3(randfn(0, 260), randf_range(120, 420), randfn(0, 260)), "falta": 0.1})
		else:
			var va := Vector3(randfn(0, 0.6), randf_range(0.35, 1.0), randfn(0, 0.6)).normalized()
			for k in 7:
				if _fuego._tiros.size() < Antiaerea.TRAZADORAS:
					_fuego._tiros.append({"p": de + va * k * 38.0, "v": va * 560.0, "queda": 2.4})


func _volar() -> bool:
	if _paso == 0:
		_pantalla.mostrar_objetivo("Seguí el estrecho, pegado al agua")
		_fuego.tira = false
		if not await _mientras(func() -> bool: return _vuelo.lugar().z < 2300.0):
			return false
		_paso = 1
	_perdonar()
	if _paso == 1:
		if not await _la_corrida():
			return false
		_paso = 2
		_perdonar()
	if _paso == 2:
		_pantalla.mostrar_objetivo("Salí de la bahía, entre los buques")
		_apuntan_desde(1, 0.85)
		var manda := [3200.0, 5300.0]
		if not await _mientras(func() -> bool:
				var x := _vuelo.lugar().x
				if not manda.is_empty() and x > manda[0]:
					manda.pop_front()
					_fuego.lanzar_misil(Vector3(x + 1500.0, 14.0, randf_range(-500.0, 500.0)))
				return x > 7700.0):
			return false
		_paso = 3
		_perdonar()
	_pantalla.mostrar_objetivo("Doblá a la izquierda, por el canal")
	_apuntan_desde(8, 1.0)
	return await _mientras(func() -> bool: return _vuelo.lugar().z < -2100.0)


## Al que llega con lo justo a la parte que sigue se le perdona la mitad.
func _perdonar() -> void:
	_golpes = _golpes / 2
	_piloto.tablero.dano = _golpes / float(AGUANTA)
	_vuelo.estelas.dano = _piloto.tablero.dano


## Quiénes le tiran: de ese buque en adelante.
func _apuntan_desde(cual: int, cada: float) -> void:
	_fuego.bocas.clear()
	for i in range(cual, _bahia.naves.size()):
		_fuego.bocas.append((_bahia.naves[i].get_meta("donde") as Vector3) + Vector3(0, 15, 0))
	_fuego.error = 58.0
	_fuego.cada = cada
	_fuego.tira = true


## Derecho a la fragata.
func _la_corrida() -> bool:
	_pantalla.mostrar_objetivo("Doblá a la derecha: la bahía está atrás del cabo")
	var b := BahiaSanCarlos.LA_ANTELOPE
	_apuntan_desde(0, 0.62)
	_fuego.bocas.append(b + Vector3(0, 13, 34))
	_fuego.bocas.append(b + Vector3(0, 13, -34))
	var dijo := [false, false, false]
	var solto := await _mientras(func() -> bool:
		var va := b - _vuelo.lugar()
		var lejos := Vector2(va.x, va.z).length()
		var falta := wrapf(atan2(va.x, -va.z) + _vuelo.rumbo, -PI, PI)
		if lejos < 2600.0 and not dijo[0]:
			dijo[0] = true
			_pantalla.mostrar_objetivo("Pasale por arriba a la fragata y soltá las bombas")
			_se_oye("ataque", -5.0)
		if lejos < 1250.0 and not dijo[1]:
			dijo[1] = true
			_le_dan_a_uno()
		if lejos < 1000.0 and not dijo[2]:
			dijo[2] = true
			_pantalla.mostrar_mensaje("Clic o E: soltar las bombas", 3.0)
		if absf(va.x) < 12.0 and absf(va.z) < 60.0 and _vuelo.altura < 19.0:
			_perdio = "Chocaste contra el buque."
		elif va.x < -160.0:
			_perdio = "Te pasaste."
		if _quiere_tirar():
			if lejos < 520.0 and lejos * absf(sin(falta)) < 75.0:
				_piloto.sacudir(0.7)
				return true
			_pantalla.mostrar_mensaje("Todavía estás lejos" if lejos >= 520.0 else "Apuntale al buque", 1.2)
		return false)
	if solto:
		await _las_bombas(b)
	return solto


## A uno de los cuatro le pegan en la corrida. Se va quedando atrás y cae al agua.
func _le_dan_a_uno() -> void:
	_fuego.explotar(_vuelo.lugar() + _vuelo.avion(2).position + Vector3(2, -1, 3), 0.16)
	_vuelo.estelas.tocado = 2
	create_tween().tween_property(_vuelo.estelas, "dano_tocado", 1.0, 0.8).from(0.3)


func _se_queda_atras() -> void:
	var t := 0.0
	while t < 4.0 and is_instance_valid(_piloto) and _perdio == "":
		t += get_process_delta_time()
		var suyos := _vuelo.lugares.duplicate()
		suyos[2] = JUEGAN[2] + Vector3(6.0 * t, 0, 26.0 * t * t)
		_vuelo.lugares = suyos
		await get_tree().process_frame
	if is_instance_valid(_piloto) and _vuelo.avion(2).visible:
		_vuelo.avion(2).hide()
		_vuelo.estelas.tocado = -1


## Caen, entran en el casco y no pasa nada más. Se ve desde el agua y se vuelve al avión.
func _las_bombas(buque: Vector3) -> void:
	_pantalla.mostrar_objetivo("")
	_piloto.tablero.volver = null
	_piloto.sostiene = PASA_A
	Sonidos.tocar(&"suelta_bombas")
	_se_queda_atras()
	var cuerpo := CapsuleMesh.new()
	cuerpo.radius = 0.26
	cuerpo.height = 2.9
	cuerpo.material = Cabina._mate(Color(0.17, 0.18, 0.12), 0.7)
	var bomba := MeshInstance3D.new()
	bomba.mesh = cuerpo
	_vuelo.add_child(bomba)
	var ojo := Camera3D.new()
	ojo.near = 0.3
	ojo.far = 30000.0
	ojo.fov = 40.0
	_vuelo.add_child(ojo)
	var a := _vuelo.adelante()
	var van := a * _vuelo.rapidez
	var desde := _vuelo.lugar() + Vector3.DOWN * 1.6
	var lado := a.cross(Vector3.UP)
	# El casco, del lado de la boca
	var entra := buque - a * 6.5 + Vector3.UP * 4.0
	var hace_falta := maxf((entra - desde).dot(a) / van.length(), 0.35)
	var t := 0.0
	var entro := false
	var afuera := false
	while t < hace_falta + 1.9:
		await get_tree().process_frame
		t += get_process_delta_time()
		var u := minf(t / hace_falta, 1.0)
		var p := desde.lerp(entra, u)
		p.y = lerpf(desde.y, entra.y, u * u)
		bomba.visible = u < 1.0
		bomba.position = p - _vuelo.lugar()
		bomba.basis = Basis.looking_at(van + Vector3.DOWN * 60.0 * u) * Basis(Vector3.RIGHT, PI * 0.5)
		if not afuera and t > hace_falta - 0.75:
			afuera = true
			_piloto.mirar_desde(false)
			_piloto.ver_tablero(false)
			ojo.make_current()
			Sonidos.tocar(&"avion_pasa")
		if afuera:
			var aca := entra - a * 62.0 - lado * 34.0
			aca.y = 7.0
			ojo.position = aca - _vuelo.lugar()
			ojo.look_at(_vuelo.global_position + entra + Vector3.UP * 7.0 - _vuelo.lugar())
			ojo.rotate_object_local(Vector3.BACK, sin(t * 3.0) * 0.02)
		if u >= 1.0 and not entro:
			entro = true
			Sonidos.tocar(&"bomba_entra")
			Sonidos.temblo.emit(0.5)
			_bahia.averia.romper()
	bomba.queue_free()
	_piloto.mirar_desde(Pilotaje.adentro)
	_piloto.ver_tablero(true)
	_piloto._camara.make_current()
	ojo.queue_free()
	_piloto.sostiene = 0.0


# --- La bomba que quedó adentro

func _sin_explotar() -> void:
	pasaje = Pasaje.SIN_EXPLOTAR
	await _bahia.poner_flota(true)
	_bahia.averia.romper()
	_bahia.averia.humo_fino()
	_bahia.atardecer(1.0)
	_suena(&"mar_abierto", true, 1.5)
	_cine.pulso = 0.7
	var b := BahiaSanCarlos.LA_ANTELOPE
	_toma(b + Vector3(-64, 7, 62), b + Vector3(0, 8, 2), 34.0, 11.0, b + Vector3(-50, 7, 46), b + Vector3(0, 6.5, 0))
	await _pantalla.abrir_telon(1.6 if not _apurado else 0.1)
	_subtitular(ENTRARON)
	await _pausa(6.4)
	_subtitular("")
	await _pausa(1.4)
	await _pantalla.cerrar_telon(1.8 if not _apurado else 0.05)


# --- De noche

func _la_noche() -> void:
	pasaje = Pasaje.NOCHE
	_bahia.noche = 1.0
	_suena(&"viento_suave", true, 1.0)
	var b := BahiaSanCarlos.LA_ANTELOPE
	var p := BahiaSanCarlos.PLAYA + Vector3(4, 0, 9)
	# Los que miran desde la playa
	var lugares: Array[Transform3D] = []
	for i in 5:
		var q: Vector3 = p + (b - p).normalized() * (7.0 + [0.4, 1.9, 2.6, 0.9, 1.6][i]) + Vector3([-1.75, -1.2, 0.85, 1.35, 2.1][i], 0, 0)
		q.y = _bahia.tierra(q)
		lugares.append(Transform3D(Basis(Vector3.UP, 0.16 * (i - 2)), q - p))
	var miran := Flota.parados(lugares, "Caminar", 0.05, _bahia)
	miran.set_meta("donde", p)
	_bahia.add_child(miran)
	_bahia._cosas.append(miran)
	_cine.pulso = 0.7
	var alto := _bahia.tierra(p + Vector3(0, 0, -7)) + 1.35
	_toma(p + Vector3.UP * alto, b + Vector3(0, 34, 0), 15.0, 16.0, null, b + Vector3(0, 52, 0), 17.0)
	await _pantalla.abrir_telon(1.6 if not _apurado else 0.1)
	await _pausa(2.6)
	_explota(b)
	if not _apurado:
		# El ruido cruza la bahía
		get_tree().create_timer(p.distance_to(b) / 340.0 * 0.5, false).timeout.connect(func() -> void:
			if pasaje == Pasaje.NOCHE and not _apurado:
				Sonidos.tocar(&"explosion_buque")
				Sonidos.tocar(&"golpe_buque")
				Sonidos.temblo.emit(0.7))
	await _pausa(4.2)
	_subtitular(EXPLOTO)
	await _pausa(6.2)
	_subtitular("")
	await _pausa(1.6)
	await _pantalla.cerrar_telon(1.2 if not _apurado else 0.05)


func _explota(b: Vector3) -> void:
	_bahia.averia.arder(1.0)
	for d: Array in [[Vector3(0, 16, 6), 3.6, true], [Vector3(-3, 20, -18), 2.2, false], [Vector3(0, 12, 30), 1.8, false]]:
		var e := Estallido.new(_vuelo, b + (d[0] as Vector3), d[1], d[2])
		e.tono = Color(0.045, 0.038, 0.034, 0.8)
		_vuelo.add_child(e)
	_incendio(b, 1700.0, 60.0)


## El resplandor del incendio en el agua y en lo que hay alrededor.
func _incendio(b: Vector3, alcanza: float, fuerza: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.15)
	l.omni_range = alcanza
	l.light_energy = fuerza
	l.set_meta("donde", b + Vector3(-26, 42, 0))
	_bahia.add_child(l)
	_bahia._cosas.append(l)
	var t := l.create_tween().set_loops()
	for k: float in [1.25, 0.8, 1.1, 0.7, 1.0]:
		t.tween_property(l, "light_energy", fuerza * k, 0.17)


func _el_rescate() -> void:
	pasaje = Pasaje.RESCATE
	await _bahia.poner_flota(true)
	_bahia.noche = 1.0
	var b := BahiaSanCarlos.LA_ANTELOPE
	_bahia.averia.arder(1.0)
	_bahia.averia.humo_hecho()
	_incendio(b, 420.0, 30.0)
	_bahia.humear(b + Vector3(0, 12, 4), 330.0, 24.0, Color(0.10, 0.060, 0.040, 0.62))
	# Dos lanchas al costado, una que se va cargada y un helicóptero que alumbra
	for d: Array in [[Vector3(-15, 0, -34), 0.18, 0.0], [Vector3(-16, 0, 40), PI + 0.18, 0.0]]:
		var l := Flota.lancha(_bahia)
		l.rotation.y = d[1]
		l.set_meta("donde", b + (d[0] as Vector3))
		for e: Node in l.get_children():
			if e.is_in_group(&"estela_de_lancha"):
				(e as Node3D).hide()
		_bahia.add_child(l)
		_bahia._cosas.append(l)
		_bahia._poner_farol(l)
	_bahia._mandar(Flota.lancha(_bahia), b + Vector3(-26, 0, -6), b + Vector3(-150, 0, 78), 5.5, 0.0, 0.05)
	var h := Flota.helicoptero()
	_bahia._mandar(h, b + Vector3(-50, 0, 120), b + Vector3(-42, 0, -60), 6.0, 46.0, 0.25)
	var foco := SpotLight3D.new()
	foco.light_color = Color(0.86, 0.93, 1.0)
	foco.light_energy = 60.0
	foco.spot_range = 150.0
	foco.spot_angle = 13.0
	foco.rotation = Vector3(-1.15, -0.5, 0)
	foco.position = Vector3(0, -1.5, -3)
	h.add_child(foco)
	_suena(&"helicoptero_pasa", true, 1.0)
	_suena(&"fuego_grande", true, 1.0)
	_suena(&"viento_suave", false)
	_cine.pulso = 1.2
	_toma(b + Vector3(-92, 4.5, 66), b + Vector3(-8, 14, 2), 44.0, 15.0, b + Vector3(-80, 5.0, 50), b + Vector3(-8, 15, 0))
	await _pantalla.abrir_telon(1.2 if not _apurado else 0.1)
	await _pausa(1.6)
	_subtitular(RESCATAN)
	await _pausa(6.0)
	_subtitular("")
	await _pausa(3.0)
	await _pantalla.cerrar_telon(1.6 if not _apurado else 0.05)
	_suena(&"fuego_grande", false, 1.0)


# --- A la mañana

func _el_alba() -> void:
	pasaje = Pasaje.ALBA
	_bahia.noche = 0.0
	_bahia.alba = 1.0
	await _bahia.poner_flota()
	_bahia.atardecer(0.0)
	var b := BahiaSanCarlos.LA_ANTELOPE
	var animador: AnimationPlayer = _bahia.antelope.find_children("*", "AnimationPlayer", true, false)[0]
	animador.play("A_Antelope_Hundirse")
	animador.seek(8.5, true)
	animador.speed_scale = 0.4
	_bahia.averia.arder(0.25)
	_bahia.averia.humo_hecho()
	_bahia.humear(b + Vector3(0, 8, -6), 300.0, 20.0, Color(0.12, 0.11, 0.11, 0.50))
	_suena(&"helicoptero_pasa", false, 2.0)
	_suena(&"mar_abierto", true, 1.5)
	_suena(&"viento_suave", true, 2.0)
	_cine.pulso = 0.6
	_toma(b + Vector3(-150, 7, 92), b + Vector3(4, 22, 0), 36.0, 24.0, b + Vector3(-136, 8, 78), b + Vector3(4, 26, 0))
	await _pantalla.abrir_telon(2.2 if not _apurado else 0.1)
	await _pausa(1.6)
	_subtitular(SE_HUNDIO)
	await _pausa(5.6)
	_subtitular("")
	await _pausa(1.2)
	_subtitular(MURIERON)
	await _pausa(6.4)
	_subtitular("")
	await _pausa(2.4)
	await _pantalla.cerrar_telon(3.0 if not _apurado else 0.1)
	_callar_todo()


func _fin() -> void:
	pasaje = Pasaje.FIN
	trecho = Trecho.FIN
	tiempo = Tiempo.FIN
	_bajar_a_tierra()
	_callar_todo()
	terminado = true
	await _esperar(1.0)
	Decisiones.viene_del_amanecer = true
	_pantalla.mostrar_final("Seguir: la radio", LA_RADIO)
