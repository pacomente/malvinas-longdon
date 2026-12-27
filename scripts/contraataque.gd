class_name Contraataque
extends Combate
## La madrugada del 12 de junio: el pelotón sube otra vez a Longdon a recuperar las piedras perdidas.
## Se avanza de cubierta en cubierta bajo el fuego de una ametralladora, se la toma y se aguanta hasta la orden de volver.
## Hubo un contraataque así esa madrugada, que los hizo retroceder hasta que lo frenaron los morteros. Los personajes y lo que dicen son inventados; algunas voces son de la película.

enum Paso { ANTES, AVANZA, LIMPIA, AGUANTA, VUELVE, FIN }

const TITULO := "Monte Longdon, madrugada del 12 de junio de 1982"
const SIGUE := "res://escenas/repliegue.tscn"
const VISTA := 2500.0
const GIRO_DEL_CIELO := 0.75
## Todo se mide en metros de huella que faltan hasta la cima.
const SALIDA := 117.5
## Cada tramo: hasta dónde hay que llegar, de dónde a dónde esperan los británicos y cuántos son.
const TRAMOS: Array[Dictionary] = [
	{"linea": 98.0, "zona": Vector2(62, 83), "cuantos": 6, "cartel": "Corré hasta el camión (Mayúsculas)", "al_llegar": "camion_1", "al_limpiar": "camion_2"},
	{"linea": 80.0, "zona": Vector2(44, 62), "cuantos": 6, "cartel": "Avanzá hasta las piedras grandes", "al_llegar": "mag_1", "al_limpiar": "piedras_1"},
	{"linea": 40.0, "zona": Vector2(11, 28), "cuantos": 5, "cartel": "Cruzá cuando la ametralladora cambia la cinta", "al_llegar": "cerca_1", "al_limpiar": "granadas_1"},
]
## Beto y Sosa esperan la orden pegados a Martín.
const AL_LADO := {"Beto": Vector2(2.1, -1.3), "Sosa": Vector2(-0.6, -2.9)}
const EL_NIDO := 4.0
## Metros a los que ya llegó a la línea o al nido.
const LLEGO := 3.0
const TOMADO := 4.2
## Cuántos pueden quedar para seguir avanzando.
const QUEDAN := 2
## A los tantos segundos, los que siguen escondidos salen: así nadie se queda buscando al último.
const SALEN := 28.0
const ANCHO := 19.0
## La orden sale cuando pasaron estos segundos desde que empezó el ataque de ellos.
const AGUANTAN := 75.0
const PAREJAS: Array[int] = [4, 4, 4]
const CADA_OLA := 21.0
## De dónde vienen: el costado izquierdo.
const VIENEN_DE := Vector3(-36, 0, -30)
const HASTA_DONDE_VUELVE := 40.0
const MORTEROS := Vector2(3.0, 6.5)
const MORTEROS_AL_FINAL := Vector2(0.9, 1.9)
## Trazadoras que cruzan el campo todo el tiempo. No lastiman: las que lastiman las tiran los que se ven.
const CRUZAN := Vector2(0.10, 0.75)
const BENGALAS := Vector2(13, 20)
## Los fuegos: metros de huella, costado y tamaño.
const FUEGOS: Array[Vector3] = [Vector3(97.0, -6.2, 1.25), Vector3(58.0, 13.0, 0.8), Vector3(30.0, -15.0, 1.0), Vector3(10.0, 24.0, 1.2), Vector3(71.0, -24.0, 1.0)]
## Los cuatro sin nombre: con el cuerpo de unos y la cara de otros.
const PELOTON: Array = [["beto", "monte_2"], ["sosa", "monte_3"], ["ramon", "monte_4"], ["beto", "monte_5"]]

var paso := Paso.ANTES
var tramo := 0
var nido := NidoMag.new()

var _mag := Ametralladora.new()
var _peloton: Array[Companero] = []
var _frentes := {}
var _termino := false
var _vuelta := 0

@onready var _paisaje: PaisajeHuella = $Paisaje
@onready var _teniente: Caminante = $Teniente


static func en(falta: float, costado := 0.0) -> Vector3:
	return Repliegue.en_la_huella(falta, costado)


func _ready() -> void:
	preparar([[Vector3(-50, 0, -60), Vector3(1, 90, 170)], [Vector3(50, 0, -60), Vector3(1, 90, 170)], [Vector3(0, 0, 9), Vector3(120, 90, 1)], [Vector3(0, 0, -132), Vector3(120, 90, 1)]] as Array[Array])
	($Choques as StaticBody3D).collision_layer = 8
	_martin.collision_mask |= 8 | Companero.CAPA
	_martin.camara().far = VISTA
	_martin.libre = false
	_presentar_peloton()
	preparar_combate()
	_ataque.bajas.connect(_contar)
	_preparar_cielo()
	_amanecer(0.0)
	for f in FUEGOS:
		Fuego.en(self, Vector3.ZERO, f.z).name = "Fuego"
	for i in 3:
		await get_tree().physics_frame
	for c: StaticBody3D in _paisaje.get_node("Huella").find_children("*", "StaticBody3D", true, false):
		if (String(c.get_parent().name) + String(c.name)).to_lower().contains("roca"):
			c.add_to_group("roca")
	_dejar_restos()
	_armar_nido()
	await _ataque.reconocer()
	_reconocer_costado()
	_poner_martin(SALIDA)
	_formar()
	_teniente.poner_en(en(SALIDA - 1.9, -1.7), PI * 0.8)
	_teniente.sin_fusil = true
	_dialogo.lugares["Teniente"] = _teniente
	($Pantalla/Punto as Control).modulate.a = 0.0
	if not has_meta("quieto"):
		_mision()


func peleando() -> bool:
	return paso in [Paso.AVANZA, Paso.LIMPIA, Paso.AGUANTA]


## Cuántos metros de huella le faltan.
func falta() -> float:
	return -_martin.global_position.z


# --- Cómo se arma

func _presentar_peloton() -> void:
	for quien: Array in PELOTON:
		var c := Companero.new()
		c.modelo = load("res://assets/modelos/%s_longdon.glb" % quien[0])
		c.mortal = true
		c.puestos = [Vector3.ZERO]
		c.set_meta("cara", quien[1])
		$Companeros.add_child(c)
		_poner_cara(c, quien[1])
		_peloton.append(c)


static func _poner_cara(quien: Companero, de: String) -> void:
	var otro := (load("res://assets/modelos/%s.glb" % de) as PackedScene).instantiate()
	var pieles := {}
	for m: MeshInstance3D in otro.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var piel := m.mesh.surface_get_material(i)
			if piel and piel.resource_name in ["piel", "ojos"]:
				pieles[piel.resource_name] = piel
	for m: MeshInstance3D in quien.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var piel := m.mesh.surface_get_material(i)
			if piel and piel.resource_name in pieles:
				m.set_surface_override_material(i, pieles[piel.resource_name])
	otro.free()


## Amanece detrás de las piedras de la cima: los británicos quedan recortados contra el cielo.
func _preparar_cielo() -> void:
	var aire := _paisaje.aire.duplicate() as Environment
	var cielo := aire.sky.duplicate() as Sky
	var manto := (cielo.sky_material as PanoramaSkyMaterial).duplicate() as PanoramaSkyMaterial
	manto.panorama = load("res://assets/texturas/cielo_amanecer.jpg")
	cielo.sky_material = manto
	aire.sky = cielo
	aire.sky_rotation = Vector3(0, GIRO_DEL_CIELO, 0)
	aire.adjustment_saturation = 0.9
	aire.adjustment_contrast = 1.16
	aire.fog_density = 0.0045
	_paisaje.aire = aire
	(_paisaje.get_node("Ambiente") as WorldEnvironment).environment = aire
	_paisaje.luz.look_at_from_position(Vector3(-10, 8, 38), Vector3.ZERO)


## El camión quemado y los fuegos, apoyados en el suelo.
func _dejar_restos() -> void:
	var camion := $Camion as Node3D
	camion.position = _en_el_suelo(en(96.5, -5.6)) + Vector3.DOWN * 0.18
	camion.rotation = Vector3(0.05, 1.15, 0.06)
	var hollin := StandardMaterial3D.new()
	hollin.albedo_color = Color(0.028, 0.025, 0.023)
	hollin.roughness = 0.85
	for m: MeshInstance3D in camion.find_children("*", "MeshInstance3D", true, false):
		m.material_override = hollin
		# La lona, los vidrios y los focos se quemaron
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i).resource_name in ["faro", "vidrio_cabina", "lona", "ambar", "rojo"]:
				m.material_override = null
				_sin_lo_quemado(m, hollin)
				break
	_chocar(camion.position + Vector3.UP * 1.2, Vector3(2.4, 2.6, 6.2), camion.rotation.y, "chapa")
	var fuegos := get_children().filter(func(n: Node) -> bool: return n is Fuego)
	for i in fuegos.size():
		(fuegos[i] as Fuego).position = _en_el_suelo(en(FUEGOS[i].x, FUEGOS[i].y)) + (Vector3.UP * 0.9 if i == 0 else Vector3.ZERO)


static func _sin_lo_quemado(m: MeshInstance3D, hollin: Material) -> void:
	var nada := StandardMaterial3D.new()
	nada.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	nada.albedo_color = Color(0, 0, 0, 0)
	for i in m.mesh.get_surface_count():
		var de := m.mesh.surface_get_material(i).resource_name
		m.set_surface_override_material(i, nada if de in ["faro", "vidrio_cabina", "lona"] else hollin)


func _chocar(donde: Vector3, medida: Vector3, giro: float, grupo: String) -> void:
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	cuerpo.add_child(forma)
	cuerpo.add_to_group(grupo)
	add_child(cuerpo)
	cuerpo.global_position = donde
	cuerpo.rotation.y = giro


## Un parapeto de piedras en media luna, con la ametralladora en el medio.
func _armar_nido() -> void:
	var centro := _en_el_suelo(en(EL_NIDO))
	var modelos := (load("res://assets/escaneados/rocas.glb") as PackedScene).instantiate()
	var mallas := modelos.find_children("*", "MeshInstance3D")
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	for i in 11:
		# De la izquierda (-X) al frente de abajo (-Z), y un poco a la derecha
		var angulo := lerpf(-2.2, 1.0, i / 10.0)
		var hacia := Vector3(sin(angulo), 0, -cos(angulo))
		var tapa := 0.30 if absf(angulo) < 0.2 or absf(angulo + PI / 2) < 0.2 else 0.46
		var malla := (mallas[azar.randi() % mallas.size()] as MeshInstance3D).mesh
		var caja := malla.get_aabb()
		var medida := Vector3(1.0, tapa * 2.0, 0.72) * azar.randf_range(0.95, 1.15)
		var b := Basis(Vector3.UP, -angulo + azar.randf_range(-0.2, 0.2)) * Basis.from_scale(medida / caja.size)
		var donde := _en_el_suelo(centro + hacia * 1.45) + Vector3.UP * tapa * 0.7
		var piedra := MeshInstance3D.new()
		piedra.mesh = malla
		piedra.material_override = ($Paisaje/Pedregal as Pedregal)._mojar(malla.surface_get_material(0))
		var cuerpo := StaticBody3D.new()
		cuerpo.add_to_group("roca")
		add_child(cuerpo)
		cuerpo.global_position = donde
		var forma := CollisionShape3D.new()
		var choque := BoxShape3D.new()
		choque.size = medida * 0.9
		forma.shape = choque
		forma.basis = Basis(Vector3.UP, -angulo)
		cuerpo.add_child(forma)
		cuerpo.add_child(piedra)
		piedra.basis = b
		piedra.position = -(b * caja.get_center())
	modelos.free()
	add_child(nido)
	nido.global_position = centro
	nido.preparar(_ataque, en(40.0))
	nido.callado.connect(func() -> void: _gritos.charlar("callo_1"))
	add_child(_mag)
	_mag.hide()
	_mag.collision_layer = 0


## Al final vienen por la izquierda: las piedras que les sirven son otras.
func _reconocer_costado() -> void:
	_frentes["abajo"] = [_ataque.frente, _ataque._rocas]
	_frentes["costado"] = [Vector3(-1, 0, 0), _ataque.buscar_rocas(Rect2(-44, -56, 42, 56), Vector3(1, 0, 0))]


func _mirar_a(frente: String) -> void:
	_ataque.frente = _frentes[frente][0]
	_ataque._rocas = _frentes[frente][1]


func _poner_martin(donde: float) -> void:
	var p := en(donde, 0.4)
	p.y = _ataque.suelo_en(p) + 0.05
	_martin.global_position = p
	_martin.velocity = Vector3.ZERO
	_martin.orientar(Basis.looking_at((en(donde - 12.0) - en(donde)) * Vector3(1, 0, 1)))
	_martin.reset_physics_interpolation()


## Reparte al pelotón atrás de las piedras de esa línea, dejando libre el medio, que es por donde va Martín.
func _puestos_en(linea: float) -> Array[Vector3]:
	var centro := en(linea)
	var hay := Array(_ataque.buscar_rocas(Rect2(centro.x - 15, -linea - 5.0, 30, 9.0), _ataque.frente))
	hay.sort_custom(func(a: Vector3, b: Vector3) -> bool: return absf(a.x - centro.x) < absf(b.x - centro.x))
	var elegidos: Array[Vector3] = []
	for p: Vector3 in hay:
		if elegidos.size() < _companeros.size() and absf(p.x - centro.x) > 1.6 and elegidos.all(func(q: Vector3) -> bool: return q.distance_to(p) > 1.7):
			elegidos.append(p)
	var lado := 1.0
	while elegidos.size() < _companeros.size():
		elegidos.append(_en_el_suelo(centro + Vector3(lado * (2.4 + elegidos.size() * 1.3), 0, -1.5)))
		lado = -lado
	return elegidos


func _formar() -> void:
	var puestos := _puestos_en(SALIDA - 2.0)
	for i in _companeros.size():
		if _companeros[i].nombre in AL_LADO:
			puestos[i] = _en_el_suelo(en(SALIDA + AL_LADO[_companeros[i].nombre].y, AL_LADO[_companeros[i].nombre].x))
		_companeros[i].puestos = [puestos[i]]
		_companeros[i].ubicar()


func _que_avancen(linea: float, demora := 0.7) -> void:
	var puestos := _puestos_en(linea)
	for i in _companeros.size():
		_correr_en(_companeros[i], puestos[i], randf_range(0.0, demora))


func _correr_en(quien: Companero, puesto: Vector3, demora: float) -> void:
	await _esperar(demora)
	if quien.vivo() and paso != Paso.FIN:
		quien.puestos = [puesto]
		quien._cual = 0
		quien.a_su_puesto()


# --- La misión

func _mision() -> void:
	_tablero.hide()
	_pantalla.mostrar_titulo(TITULO)
	Sonidos.bucle(&"viento_fuerte", 3.0)
	Sonidos.antes_del_ataque()
	_teniente.hacer("Arenga")
	_teniente.mirar_a(_martin.global_position)
	# Mientras hablan se escucha: el fusil vuelve cuando hay que correr
	_martin._manos.hide()
	_dialogo.linea.connect(_mirar_al_que_habla)
	for c in _companeros:
		c.acurrucarse(c.puestos[0], _martin.global_position)
	await _esperar(3.0)
	_alumbrar_en(en(SALIDA - 26.0, 9.0))
	_pantalla.abrir_telon(2.4)
	_martin.girar_hacia(_teniente.global_position + Vector3.UP * 1.5)
	await _decir("antes_1")
	_dialogo.linea.disconnect(_mirar_al_que_habla)
	_martin._manos.show()
	_guarnecer(0)
	_teniente.hacer("Grita", 0.6)
	_bengalas()
	_alumbrar()
	_martin.girar_hacia(en(80.0) + Vector3.UP * 4.0)
	_tablero.show()
	_martin.libre = true
	Sonidos.parar(&"batalla_lejana", 4.0)
	_dialogo.empezar("viva_1")
	await _esperar(1.5)
	_morteros()
	_cruzar_tiros()
	for i in range(tramo, TRAMOS.size()):
		await _un_tramo(i)
	await _tomar_el_nido()
	await _aguantar()
	await _volver()
	_terminar()


func _mirar_al_que_habla(quien: String, _texto: String) -> void:
	var c: Node3D = _dialogo.lugares.get(quien)
	if c:
		_martin.girar_hacia(c.global_position + Vector3.UP * (1.55 if c == _teniente else 1.0))


func _decir(id: String) -> void:
	_dialogo.empezar(id)
	while _dialogo.activo():
		await get_tree().process_frame


func _guarnecer(cual: int) -> void:
	var zona: Vector2 = TRAMOS[cual].zona
	var medio := en((zona.x + zona.y) / 2.0)
	var desde: float = SALIDA if cual == 0 else TRAMOS[cual - 1].linea
	var hay := _ataque.guarnecer(Rect2(medio.x - ANCHO, -zona.y, ANCHO * 2.0, zona.y - zona.x), TRAMOS[cual].cuantos, _en_el_suelo(en(desde))).size()
	# Los que no entraron atrás de una piedra vienen bajando de a dos
	_ataque.mandar_desde(en(zona.x - 7.0), maxi(1, ceili((TRAMOS[cual].cuantos - hay) / 2.0)), 9.0)
	if cual > 0 and not nido.activo:
		nido.limpiar()
		nido.ocupar()


## Correr hasta la línea y limpiar lo que hay adelante.
func _un_tramo(i: int) -> void:
	tramo = i
	var datos := TRAMOS[i]
	if i > 0:
		_guarnecer(i)
	paso = Paso.AVANZA
	_que_avancen(datos.linea)
	_contar(0)
	while falta() > datos.linea + LLEGO:
		await get_tree().physics_frame
	paso = Paso.LIMPIA
	_gritos.charlar(datos.al_llegar)
	_contar(0)
	var reloj := 0.0
	while _quedan() > QUEDAN:
		await _esperar(0.3)
		reloj += 0.3
		if reloj > SALEN:
			_ataque.que_salgan()
	_martin.reabastecer()
	_gritos.charlar(datos.al_limpiar)
	_amanecer((i + 1.0) / 5.0)
	await _esperar(1.2)


## Los que faltan de este tramo, sin contar a los de la ametralladora.
func _quedan() -> int:
	return _ataque.vivos.filter(func(b: Britanico) -> bool: return not b.fijo).size()


func _contar(_cuantos: int) -> void:
	match paso:
		Paso.AVANZA: _pantalla.mostrar_objetivo(TRAMOS[tramo].cartel)
		Paso.LIMPIA:
			var quedan := _quedan()
			_pantalla.mostrar_objetivo("Sacalos de las piedras: quedan %d" % quedan if quedan > QUEDAN else "Seguí avanzando")
		Paso.AGUANTA: _pantalla.mostrar_objetivo("Aguantá: vienen por la izquierda. Con E agarrás la MAG" if not _martin.montada else "Que no lleguen al nido")


func _tomar_el_nido() -> void:
	tramo = TRAMOS.size()
	paso = Paso.LIMPIA
	_que_avancen(20.0)
	while not (nido.vacio() and falta() < EL_NIDO + TOMADO):
		_pantalla.mostrar_objetivo("Callá la ametralladora: tirale una granada (G) o rodeala" if not nido.vacio() else "Subí al nido")
		await _esperar(0.25)


func _aguantar() -> void:
	tramo = TRAMOS.size() + 1
	paso = Paso.AGUANTA
	_vuelta += 1
	var esta := _vuelta
	_mirar_a("costado")
	_gritos.charlar("tomado_1")
	_martin.reabastecer()
	_dar_vuelta_la_mag()
	_amanecer(0.85)
	var alrededor := en(EL_NIDO)
	var lugares: Array[Vector3] = [Vector3(1.0, 0, -2.6), Vector3(1.4, 0, 2.3), Vector3(3.2, 0, -3.6), Vector3(2.6, 0, 3.4), Vector3(4.2, 0, -5.4), Vector3(4.6, 0, 1.0)]
	for i in _companeros.size():
		_correr_en(_companeros[i], _en_el_suelo(alrededor + (lugares[i] if _companeros[i].nombre != "Beto" else Vector3(0.7, 0, 0.75))), 0.4 * i)
	_contar(0)
	await _esperar(6.0)
	_gritos.charlar("vienen_1")
	for i in PAREJAS.size():
		if esta != _vuelta:
			return
		_ataque.mandar_desde(VIENEN_DE, PAREJAS[i], 13.0)
		_alumbrar_en(VIENEN_DE + Vector3(-22, 0, 0))
		await _esperar(CADA_OLA)
	var espera := AGUANTAN - CADA_OLA * PAREJAS.size()
	while espera > 0.0 and _ataque.vivos.size() > 2:
		espera -= 0.5
		await _esperar(0.5)


## La misma ametralladora que los frenaba, ahora apuntando para el otro lado.
func _dar_vuelta_la_mag() -> void:
	nido.entregar()
	_mag.show()
	var suelo := _en_el_suelo(en(EL_NIDO))
	_mag.global_position = suelo + Vector3(-0.55, NidoMag.BOCA.y + 0.12, 0)
	_mag.rotation.y = PI / 2
	_mag.collision_layer = 2
	if _mag.martin == null:
		_mag.preparar(_martin, $Companeros/Beto, suelo.y)
		_mag.agarrada.connect(func() -> void: _contar(0))
		_mag.cinta_nueva.connect(func() -> void: _gritos.gritar("cinta", "", true))
	_martin.add_collision_exception_with($Companeros/Beto)
	_mag.reponer(4)


## Los morteros no paran y vienen de tres lados: hay que dejar lo que tomaron.
func _volver() -> void:
	paso = Paso.VUELVE
	_mag.bajarse()
	_mag.collision_layer = 0
	_gritos.charlar("vuelvan_1")
	_mirar_a("abajo")
	_que_avancen(HASTA_DONDE_VUELVE + 4.0, 0.8)
	_pantalla.mostrar_objetivo("Bajá corriendo hasta las piedras grandes")
	while falta() < HASTA_DONDE_VUELVE - 2.0:
		await get_tree().physics_frame


func _terminar() -> void:
	if _termino:
		return
	_termino = true
	paso = Paso.FIN
	_martin.invulnerable = true
	_pantalla.mostrar_objetivo("")
	await _decir("final_1")
	Explosion.en(self, _en_el_suelo(_martin.global_position - _martin.global_basis.z * 5.5))
	_martin.libre = false
	await _pantalla.cerrar_telon(0.35)
	_tablero.hide()
	await _esperar(3.0)
	_pantalla.mostrar_final("Seguir: el repliegue", SIGUE)


## Cae y vuelve a la última línea que habían tomado.
func _al_caer_martin() -> void:
	var estaba := paso
	_dialogo.cortar()
	_martin.ponerse(Recluta.Postura.TIERRA)
	_pantalla.mostrar_titulo("Te dieron. Corré solo cuando la ametralladora se calla." if tramo in [1, 2] else "Te dieron. No te quedes parado al descubierto.")
	await _pantalla.cerrar_telon(1.4)
	await _esperar(1.8)
	if _martin.montada:
		_mag.bajarse()
	_ataque.limpiar()
	nido.limpiar()
	for c in _companeros:
		c.reponer()
	if estaba in [Paso.AGUANTA, Paso.VUELVE]:
		_poner_martin(EL_NIDO + 1.6)
	else:
		_poner_martin(SALIDA if tramo == 0 else TRAMOS[mini(tramo, TRAMOS.size()) - 1].linea + 1.0)
	_martin.reponer()
	_martin.ponerse(Recluta.Postura.PARADO)
	var linea: float = -_martin.global_position.z - 2.0
	if estaba in [Paso.AGUANTA, Paso.VUELVE]:
		_mag.reponer(4)
		_ataque.mandar_desde(VIENEN_DE, PAREJAS[0], 13.0)
	else:
		var puestos := _puestos_en(linea)
		for i in _companeros.size():
			_companeros[i].puestos = [puestos[i]]
			_companeros[i]._cual = 0
			_companeros[i].ubicar()
		if tramo < TRAMOS.size():
			_guarnecer(tramo)
			_que_avancen(TRAMOS[tramo].linea, 5.0)
			paso = Paso.AVANZA
		else:
			nido.ocupar()
	_contar(0)
	await _pantalla.abrir_telon(1.0)
	_martin.libre = true


# --- La batalla alrededor

## De la noche al amanecer, de 0 a 1: el horizonte se prende y se empieza a ver quién es quién.
func _amanecer(cuanto: float) -> void:
	var antes: float = get_meta("luz", cuanto)
	set_meta("luz", cuanto)
	create_tween().tween_method(func(k: float) -> void:
		_paisaje.iluminar(lerpf(0.24, 0.58, k), lerpf(0.42, 0.55, k), lerpf(0.9, 1.3, k), Color(0.68, 0.79, 1.0).lerp(Color(1.0, 0.74, 0.52), k), Color(0.10, 0.115, 0.15).lerp(Color(0.40, 0.33, 0.32), k)), antes, cuanto, 0.01 if antes == cuanto else 14.0)


func _bengalas() -> void:
	while is_inside_tree() and not _termino:
		await _esperar(randf_range(BENGALAS.x, BENGALAS.y))
		_alumbrar()


func _alumbrar() -> void:
	_alumbrar_en(en(maxf(falta() - randf_range(42, 60), -14.0), randf_range(-16, 16)))


func _alumbrar_en(donde: Vector3) -> void:
	Bengala.lanzar(self, _en_el_suelo(donde))


## El resto del combate, que no se ve: ráfagas que bajan de la cima y las nuestras que suben. Algunas pegan cerca.
func _cruzar_tiros() -> void:
	while is_inside_tree() and not _termino:
		await _esperar(randf_range(CRUZAN.x, CRUZAN.y))
		var de_ellos := randf() < 0.65
		var desde := en(randf_range(-6.0, 6.0), randf_range(-34, 34)) + Vector3.UP * 2.0
		if paso == Paso.AGUANTA:
			desde = Vector3(randf_range(-46, -38), 1.5, randf_range(-60, 14))
		var hasta := _martin.global_position + Vector3([-1.0, 1.0].pick_random() * randf_range(2.5, 16.0), 0, randf_range(-6.0, 12.0))
		if not de_ellos:
			desde = _martin.global_position + Vector3([-1.0, 1.0].pick_random() * randf_range(8, 26), 1.3, randf_range(-26, -8))
			hasta = en(randf_range(-8.0, 10.0), randf_range(-30, 30))
		desde.y += _ataque.suelo_en(desde) if de_ellos else 0.0
		hasta = _en_el_suelo(hasta)
		for i in randi_range(1, 4):
			_un_tiro_de_fondo(desde, hasta + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.5, 1.5)), de_ellos)
			await _esperar(0.09)


func _un_tiro_de_fondo(desde: Vector3, hasta: Vector3, de_ellos: bool) -> void:
	var rumbo := (hasta - desde).normalized()
	var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta + rumbo * 4.0, Ataque.MUNDO, [_martin.get_rid()]))
	var fin: Vector3 = toque.position if toque else hasta + rumbo * 4.0
	_efectos.trazadora(desde, fin, Ataque.COLOR_TRAZADORA if de_ellos else Companero.COLOR_TRAZADORA)
	if de_ellos:
		Sonidos.pasa_bala(desde, fin)
		if toque:
			_efectos.impacto(fin, toque.normal, toque.collider, EfectosTiro.material_de(toque.collider))


## Buscan al pelotón: caen adelante y a los costados. Al volver, sin parar.
func _morteros() -> void:
	while is_inside_tree() and not _termino:
		var cada := MORTEROS_AL_FINAL if paso == Paso.VUELVE else MORTEROS
		await _esperar(randf_range(cada.x, cada.y))
		if _martin.en_pie() and paso != Paso.FIN:
			_mortero(randf_range(9.0, 20.0))


func _exit_tree() -> void:
	Sonidos.callar()
