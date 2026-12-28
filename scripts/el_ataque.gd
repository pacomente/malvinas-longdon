class_name ElAtaque
extends Longdon
## "Los que quedan", escena 3: "El ataque enemigo". Los cuatro esperan a oscuras, y cuando la bengala prende los tienen en el alambre, subiendo.
## Cada vez suben más, y cada vez llegan más arriba.
## No es la misión Longdon otra vez: acá Martín corre de un compañero al otro. Le lleva cargadores a Beto y va a buscar a Ramón, que se quedó sin poder tirar.
## El monte, los británicos y la batalla de alrededor son los de esa misión. Los diálogos los escribió Claude.

enum Momento { SILENCIO, ENCIMA, BETO, RAMON, ADENTRO, FIN }

const DESPUES := "res://escenas/la_defensa.tscn"
## De dónde sale corriendo cada uno hacia su puesto.
const SALEN_DE := {"Beto": Vector3(-3.6, 0, 1.5), "Ramón": Vector3(2.2, 0, -0.3), "Sosa": Vector3(-5.1, 0, 3.4)}
## Los que vienen en silencio: por qué lado va cada pareja, y a cuántos metros por segundo caminan agachados.
const CALLADOS: Array[int] = [0, -1, 1, 0, -1, 1]
const PASO_CALLADO := 0.93
## A cuántos metros de la línea de los pozos se quedan.
const NO_PASAN_DE := 18.5
## En cada parte: hasta cuántos metros de los pozos llegan, y cuántos hay siempre subiendo por lo menos.
var llegan_a := {Momento.ENCIMA: 16.0, Momento.BETO: 13.5, Momento.RAMON: 11.5, Momento.ADENTRO: 8.0}
var siempre_hay := {Momento.BETO: 5, Momento.RAMON: 6, Momento.ADENTRO: 9}
## El alambre con latas está ladera abajo.
const ALAMBRE := Vector3(-1.2, 0, -23.9)
const LATAS: AudioStream = preload("res://assets/sonidos/latas_alambre.wav")
const PASTO: AudioStream = preload("res://assets/sonidos/pasos_pasto.tres")
const FUERZA_DE_BENGALA := Vector3(-14, -7, -112)
const ESPERAN_SIN_TIRAR := 9999.0
## Al que se queda sin municiones o sin poder tirar no lo dejan esperando para siempre: insisten cada tantos segundos.
const INSISTEN := 14.0
## Cuántos segundos hay que aguantar al final, y en cuál Ramón vuelve a tirar.
const AGUANTAR := 62.0
const RAMON_VUELVE := 30.0
const PUESTO_DE_BETO := Vector3(-12.0, 0, -2.75)
const PUESTO_DE_RAMON := Vector3(8.3, 0, -3.85)
## Dónde se sienta, respecto de su puesto. Y con qué coseno Martín ya no lo tiene a la vista.
const SE_SIENTA := Vector3(0, 0, -0.30)
const FUERA_DE_VISTA := 0.35
## Mientras hablan, a cuántos metros quedan los de enfrente.
const NO_SE_ACERCAN := 17.0
## La luz que rebota de noche. Más que en la misión: adentro de la trinchera hay cosas para ver.
const CLARIDAD := 0.33

## Por dónde va la escena.
var momento: int = Momento.SILENCIO
var terminado := false

var _beto: Companero
var _sosa: Companero
var _cine := Cine.new()
var _cuellos := {}
var _apurado := false
## Los que todavía caminan agachados, sin que nadie los haya visto.
var _callados: Array[Britanico] = []
var _descubiertos := false
## Alguno tiró antes de que Sosa dijera.
var _se_adelanto := false
## Cada vez que Martín cae, lo que estaba en marcha se corta.
var _intento := 0
var _lleva_cargadores := false
var _dar := Gesto.new()
var _hablarle := Gesto.new()
## Ramón cuando no puede más, y su fusil apoyado al lado.
var _quebrado := Interprete.new()
var _fusil_de_ramon: Node3D
## Los que no tiran: porque Sosa lo dijo, porque no tienen con qué, o porque no pueden.
var _callan: Array[Companero] = []
## Mientras Martín le habla a Ramón, los otros no se meten.
var _a_solas := false


func peleando() -> bool:
	return paso == Paso.OLEADA


# --- El lugar

## Acá no hay MAG: Martín va con su fusil.
func _poner_mag() -> void:
	_mag.free()
	_cintas.free()
	_beto = $Companeros/Beto
	_sosa = $Companeros/Sosa
	add_child(_cine)
	for c in _companeros:
		var cuello := Cuello.en(c._soldado._esqueleto)
		cuello.influence = 0.0
		_cuellos[c] = cuello
	_poner_gesto(_dar, "Darle los cargadores", PUESTO_DE_BETO)
	_poner_gesto(_hablarle, "Hablarle a Ramón", PUESTO_DE_RAMON)
	_poner_reparo()
	_armar_quebrado()
	for caja: CajaMunicion in find_children("*Municion", "CajaMunicion", false, false):
		caja.usada.connect(func() -> void: _lleva_cargadores = true)
	_martin.paso_un_tiro.connect(func(_desde: Vector3, _hasta: Vector3) -> void: _se_adelanto = true)
	_martin.lanzo.connect(func(_g: Granada) -> void: _se_adelanto = true)


func _poner_gesto(g: Gesto, cartel: String, donde: Vector3) -> void:
	g.cartel = cartel
	g.collision_layer = 2
	g.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.0, 1.5, 1.0)
	forma.shape = caja
	forma.position.y = 0.7
	g.add_child(forma)
	add_child(g)
	g.global_position = _en_el_suelo(donde)


## Acá las rocas son otras, más claras y menos lustrosas que en la misión.
func _anochecer() -> void:
	super()
	for roca: ShaderMaterial in ($Pedregal as Pedregal)._vestidas.values():
		roca.set_shader_parameter("tinte", Vector3(0.40, 0.42, 0.44))
		roca.set_shader_parameter("mojada", 0.75)


## El fuego chico que en la misión arde al lado del pozo, acá queda ladera abajo: tan cerca, su humo era una bola negra que tapaba a los que suben.
func _fuegos() -> Array[Vector3]:
	var hay := FUEGOS.duplicate()
	hay[-1] = Vector3(-17.0, -27.0, 0.7)
	return hay


## Las piedras del reparo donde estuvieron sentados siguen atrás del pozo.
func _poner_reparo() -> void:
	var rocas := (load("res://assets/escaneados/rocas.glb") as PackedScene).instantiate()
	for p in LosQueQuedan.PIEDRAS:
		var malla := (rocas.find_child(p[0]) as MeshInstance3D).mesh
		var piedra := MeshInstance3D.new()
		piedra.mesh = malla
		piedra.material_override = ($Pedregal as Pedregal)._mojar(malla.surface_get_material(0))
		add_child(piedra)
		piedra.scale = Vector3.ONE * p[4]
		piedra.rotation = Vector3(0.12 * sin(p[1] * 7.0), p[3], 0.10 * cos(p[2] * 5.0))
		piedra.position = _en_el_suelo(Vector3(p[1], 0, p[2])) + Vector3.UP * (malla.get_aabb().size.y * 0.5 * p[4] - p[5])
		if p[4] < 0.5:
			continue
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var tubo := CylinderShape3D.new()
		tubo.radius = 0.62 * p[4]
		tubo.height = 3.0
		forma.shape = tubo
		cuerpo.add_child(forma)
		cuerpo.collision_layer = 8
		add_child(cuerpo)
		cuerpo.position = piedra.position
	rocas.free()


# --- Los tiempos

func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("saltar") and momento in [Momento.SILENCIO, Momento.FIN] and not _martin.libre and not terminado:
		_apurado = true
		_dialogo.cortar()


func _pausa(segundos: float) -> void:
	var falta := segundos
	var arbol := get_tree()
	while falta > 0.0 and not _apurado:
		await arbol.process_frame
		falta -= get_process_delta_time()


func _decir(id: String) -> void:
	if _apurado:
		return
	_gritos.charlar(id, true)
	await _que_termine()


func _que_termine() -> void:
	while _dialogo.activo() and not _apurado:
		await get_tree().process_frame


## Espera a que se cumpla algo. Devuelve falso si en el medio cayó Martín.
func _hasta(que: Callable, intento: int, segundos := INF) -> bool:
	var falta := segundos
	while intento == _intento and falta > 0.0 and not que.call():
		await get_tree().physics_frame
		falta -= get_physics_process_delta_time()
	return intento == _intento


## Desde la escena anterior: la bengala, cada uno corre a su puesto y nadie tira.
func _despertar() -> void:
	_martin.libre = false
	_tablero.hide()
	Sonidos.bucle(&"viento_suave", 3.0)
	await _a_los_puestos()
	await _esperar_a_oscuras()
	await _pelear_desde(Momento.ENCIMA)


# --- 1. Cada uno a su puesto

func _ojos_de(c: Companero) -> Vector3:
	return c.boca() + Vector3.UP * 0.07


func _mirar_a(c: Companero, que: Variant) -> void:
	var cuello: LookAtModifier3D = _cuellos[c]
	var meta: Node3D = null
	if que is Node3D:
		meta = que
	elif que is Vector3:
		meta = c.get_node_or_null(^"Mira")
		if meta == null:
			meta = Node3D.new()
			meta.name = "Mira"
			meta.top_level = true
			c.add_child(meta)
		meta.global_position = que
	if meta:
		cuello.target_node = cuello.get_path_to(meta)
	create_tween().tween_property(cuello, "influence", 0.8 if meta else 0.0, 0.5)


## Espera a que haya llegado y se haya agachado del todo: recién ahí se sabe dónde tiene la cara.
func _llego(c: Companero) -> void:
	while c.corriendo() and not _apurado:
		await get_tree().process_frame
	await _pausa(0.45)


## Un plano de la cara. lado: cuánto se corre la cámara de donde mira, en radianes.
func _cara_de(c: Companero, lejos: float, lado: float, alto: float, campo: float, sube := 0.0) -> void:
	var ojos := _ojos_de(c) + Vector3.UP * sube
	var hacia := -c.global_basis.z.rotated(Vector3.UP, lado)
	var desde := ojos + hacia * lejos + Vector3.UP * alto
	_cine.plano(desde, ojos + Vector3.DOWN * 0.05, campo, ojos, 8.0, desde - hacia * 0.10, ojos + Vector3.DOWN * 0.05)


func _a_los_puestos() -> void:
	var atras := _en_el_suelo(Vector3(2.4, 0, 5.8))
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	_ver_a_martin(true)
	for c in _companeros:
		c.global_position = _en_el_suelo(SALEN_DE[c.nombre])
		c.reset_physics_interpolation()
		c.cara.tirita = true
		c._cartel.hide()
	_cine.plano(atras + Vector3(0, 3.0, 0), _en_el_suelo(Vector3(-2.8, 0, -6)) + Vector3.UP * 0.6, 56.0, _pozo + Vector3.UP, 9.0, atras + Vector3(-0.5, 2.75, -0.7))
	Bengala.lanzar(self, FUERZA_DE_BENGALA)
	_callan.assign(_companeros)
	await _pausa(Sonidos.BENGALA_PRENDE - 0.4)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	_pantalla.abrir_telon(0.7 if not _apurado else 0.1)
	Sonidos.bucle(&"respira_temblando", 1.0)
	for c: Companero in [_sosa, _beto, _ramon]:
		c.a_su_puesto()
		await _pausa(0.35)
	await _pausa(2.8)
	# Llegaron todos. Ahora se escuchan respirar
	await _llego(_beto)
	_beto.cara.gesto = "Miedo"
	_mirar_a(_beto, _en_el_suelo(ALAMBRE) + Vector3.UP)
	_cara_de(_beto, 0.95, 0.55, 0.02, 32.0)
	await _pausa(1.5)
	_mirar_a(_beto, _sosa)
	await _decir("at_ves_1")
	_sosa.cara.gesto = "Enojo"
	_sosa.cara.fuerza = 0.35
	_mirar_a(_sosa, _beto)
	await _llego(_sosa)
	_cara_de(_sosa, 1.0, -0.55, 0.0, 32.0, 0.12)
	await _pausa(0.9)
	_mirar_a(_sosa, _en_el_suelo(Vector3(2, 0, -20)) + Vector3.UP)
	await _decir("at_ves_2")
	await _pausa(0.5)
	# Ramón no contesta
	_ramon.cara.gesto = "Miedo"
	_ramon.cara.fuerza = 1.0
	_mirar_a(_ramon, _en_el_suelo(PUESTO_DE_RAMON) + Vector3(0, 0.1, -1.0))
	_cara_de(_ramon, 0.85, 0.5, -0.04, 30.0)
	await _pausa(3.4)


# --- 2. A oscuras

func _esperar_a_oscuras() -> void:
	await _pantalla.cerrar_telon(0.3 if not _apurado else 0.1)
	_apurado = false
	_ver_a_martin(false)
	_martin.global_position = _pozo
	_martin.reset_physics_interpolation()
	_martin.orientar(Basis.looking_at(Vector3(-0.1, -0.06, -1)))
	_martin.camara().make_current()
	_cine.cerrar_franjas(false, true)
	($Pantalla/Punto as Control).show()
	for c in _companeros:
		_mirar_a(c, null)
		c._cartel.show()
	_mandar_callados()
	# De la bengala queda lo último: enseguida no se ve más nada
	await _pantalla.abrir_telon(0.5)
	_martin.libre = true
	_tablero.show()
	_se_adelanto = false
	_pantalla.mostrar_objetivo("No tires. Esperá la orden de Sosa")
	var yo := _intento
	var pasos: Array[Array] = [[5.5, _suena_el_alambre], [1.6, _gritos.charlar.bind("at_alambre_1", true)], [2.9, _gritos.charlar.bind("at_alambre_2", true)], [3.2, _suena_el_alambre], [2.2, _otra_bengala], [Sonidos.BENGALA_PRENDE + 0.75, _descubrir]]
	for p in pasos:
		await _hasta(func() -> bool: return _se_adelanto, yo, p[0])
		if _se_adelanto:
			_descubrir()
			break
		(p[1] as Callable).call()


## Uno de ellos toca el alambre con latas.
func _suena_el_alambre() -> void:
	_sonar_en(LATAS, _en_el_suelo(ALAMBRE + Vector3(randf_range(-4, 4), 0, 0)) + Vector3.UP * 0.6, 2.0, 14.0)


func _sonar_en(que: AudioStream, donde: Vector3, volumen: float, alcance: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = que
	p.volume_db = volumen
	p.unit_size = alcance
	p.pitch_scale = randf_range(0.93, 1.06)
	add_child(p)
	p.global_position = donde
	p.finished.connect(p.queue_free)
	p.play()


func _otra_bengala() -> void:
	Bengala.lanzar(self, FUERZA_DE_BENGALA + Vector3(8, 0, 4))


## En los planos de afuera se ve a Martín, que en sus ojos es solo una sombra.
func _ver_a_martin(si: bool) -> void:
	_martin._soldado.solo_sombra(not si)
	_martin._manos.visible = not si


## Deja de tirar y se queda agachado, o vuelve a tirar enseguida.
func _callar(c: Companero, si: bool) -> void:
	_callan.erase(c)
	if si:
		_callan.append(c)
		c.agacharse(ESPERAN_SIN_TIRAR)
	else:
		c.cartuchos = Companero.CARGADOR
		c._espera = randf_range(0.0, 0.5)


func _mandar_callados() -> void:
	_descubiertos = false
	_ataque.set_physics_process(false)
	_ataque.mandar(CALLADOS)
	_callados.assign(_ataque.vivos)
	for b in _callados:
		b.set_physics_process(false)
		b._soldado.posar("l1a1_Correr")
		b.set_meta("pie", randf())
		b.set_meta("paso", randf_range(0.85, 1.14))
		b.set_meta("para", randf_range(1.0, 7.0))


func _physics_process(delta: float) -> void:
	for c in _callan:
		c._espera = ESPERAN_SIN_TIRAR
	for b in _callados:
		# Van a tientas: cada tanto uno se queda quieto, escucha y sigue
		var para: float = b.get_meta("para") - delta
		b.set_meta("para", para if para > -1.1 else randf_range(3.0, 8.0))
		var ritmo: float = b.get_meta("paso")
		var va := b.global_position - b.global_basis.z * PASO_CALLADO * ritmo * delta
		b._buscar(delta, 0.7)
		b._soldado.punteria().encogido = 0.12 if para > 0.0 else 0.3
		if va.z > -NO_PASAN_DE or para < 0.0:
			b._soldado.mover("Agachado", 0.6)
			continue
		b._soldado.mover("AgachadoCaminar", ritmo)
		b.global_position = Vector3(va.x, _ataque.suelo_en(va), va.z)
		# Se los escucha pisar la turba, muy bajito
		var pie: float = b.get_meta("pie") + delta * 1.35
		if pie >= 1.0:
			pie = randf_range(0.0, 0.2)
			_sonar_en(PASTO, b.global_position, -9.0, 3.0)
		b.set_meta("pie", pie)


## La luz los agarra cruzando el alambre. O tiró alguien antes de tiempo.
func _descubrir() -> void:
	if _descubiertos:
		return
	_descubiertos = true
	momento = Momento.ENCIMA
	paso = Paso.OLEADA
	_gritos.charlar("at_antes" if _se_adelanto else "at_ahora", true)
	if _se_adelanto:
		_otra_bengala()
	for b in _callados:
		b.set_physics_process(true)
		b._pasar_a(Britanico.Estado.CUBIERTO if randf() < 0.7 else Britanico.Estado.ASOMADO)
	_callados.clear()
	_ataque.set_physics_process(true)
	for c in _companeros:
		_callar(c, false)
	_martin.libre = true
	Sonidos.parar(&"respira_temblando", 0.3)
	Sonidos.bucle(&"viento_fuerte", 3.0)
	if not has_node(^"Lejanos"):
		_empezar_la_batalla()


## Todo lo que pasa alrededor, hasta el final de la escena.
func _empezar_la_batalla() -> void:
	create_tween().tween_property(($Ambiente as WorldEnvironment).environment, "ambient_light_energy", CLARIDAD, 1.0)
	_prender_la_batalla()
	_bengalas()
	_artilleria()
	_morteros()
	_barrer()


# --- 3. La pelea

func _partes() -> Dictionary:
	return {Momento.ENCIMA: _encima, Momento.BETO: _con_beto, Momento.RAMON: _con_ramon, Momento.ADENTRO: _adentro}


func _pelear_desde(cual: int) -> void:
	var yo := _intento
	var partes := _partes()
	for m: int in partes:
		if m < cual:
			continue
		momento = m
		_ataque.cerca = llegan_a[m]
		await partes[m].call(yo)
		if yo != _intento:
			return
	_cerrar_la_escena()


func _cerrar_la_escena() -> void:
	_quedarse_solo()


## Que nunca falten: si quedan pocos, suben más. Por qué lado, lo dice cada parte.
func _que_no_falten(flancos: Array, aflojan := 0) -> void:
	if _ataque.vivos.size() < siempre_hay[momento] - aflojan:
		var van: Array[int] = []
		van.assign(flancos)
		_ataque.mandar(van)


func _encima(yo: int) -> void:
	_pantalla.mostrar_objetivo("¡Tirá! Suben por la ladera")
	if not await _hasta(func() -> bool: return _ataque.vivos.size() <= 5, yo, 75.0):
		return
	_ataque.mandar([1, 0, -1] as Array[int])
	await _hasta(func() -> bool: return _ataque.vivos.size() <= 4, yo, 45.0)


# --- 4. Los cargadores de Beto

func _con_beto(yo: int) -> void:
	_callar(_beto, true)
	_lleva_cargadores = false
	_gritos.charlar("at_beto_1", true)
	_pantalla.mostrar_objetivo("Sacá cargadores del cajón del pozo")
	var otra := INSISTEN
	while yo == _intento and not _lleva_cargadores:
		await _esperar(0.25)
		otra -= 0.25
		_que_no_falten([0, 1])
		if otra <= 0.0:
			otra = INSISTEN
			_gritos.charlar("at_beto_1", true)
	if yo != _intento:
		return
	_dar.habilitado = true
	_pantalla.mostrar_objetivo("Llevaselos a Beto. Andá por la trinchera, a la izquierda")
	_ataque.mandar([-1, -1] as Array[int])
	var dados := {"ya": false}
	_dar.hecho.connect(func() -> void: dados.ya = true, CONNECT_ONE_SHOT)
	_mortero(randf_range(9.0, 12.0))
	while yo == _intento and not dados.ya:
		await _esperar(0.1)
		_que_no_falten([-1])
	_dar.habilitado = false
	if yo != _intento:
		return
	Sonidos.tocar_en(&"mag_cerrojo", _beto.global_position + Vector3.UP)
	_mirar_a(_beto, _martin.camara())
	_gritos.charlar("at_beto_3", true)
	_pantalla.mostrar_objetivo("")
	await _esperar(3.4)
	if yo != _intento:
		return
	_mirar_a(_beto, null)
	_callar(_beto, false)
	_gritos.charlar("at_izquierda", true)
	_pantalla.mostrar_objetivo("Se meten por la izquierda. Frenalos con Beto")
	_ataque.mandar([-1, -1, 0, -1] as Array[int])
	_otra_bengala()
	await _hasta(func() -> bool: return _ataque.vivos.size() <= 3, yo, 70.0)


# --- 5. Ramón no tira

## Sentado contra su piedra, con las manos sobre el casco. Es otro cuerpo, que actúa: el que pelea no sabe sentarse.
func _armar_quebrado() -> void:
	_sentar(_quebrado, "Ramón", PUESTO_DE_RAMON + SE_SIENTA, 0.25)
	_quebrado.cara.abre = 0.68
	_quebrado.cuerpo.manias = false
	_fusil_de_ramon = Caminante.FUSIL.instantiate() as Node3D
	add_child(_fusil_de_ramon)
	var arriba := Vector3(0.30, 1, -0.32).normalized()
	var costado := arriba.cross(Vector3.FORWARD).normalized()
	_fusil_de_ramon.global_transform = Transform3D(Basis(costado, arriba.cross(costado), arriba).orthonormalized(), _en_el_suelo(PUESTO_DE_RAMON + SE_SIENTA + Vector3(0.55, 0, 0.05)) + arriba * 0.42)
	_quebrarse(false)


## Pone a uno de los cuatro sentado en ese lugar, con la cara de las escenas de antes.
func _sentar(quien: Interprete, nombre: String, donde: Vector3, giro: float) -> void:
	var archivo := nombre.to_lower().replace("ó", "o")
	quien.nombre = nombre
	quien.formas = load("res://assets/modelos/%s_cuadra.glb" % archivo)
	quien.piel = load("res://assets/modelos/%s_pozo.glb" % archivo)
	add_child(quien)
	quien.global_position = _en_el_suelo(donde)
	quien.rotation.y = giro
	# En el combate los cascos llevan red
	var equipo := quien._modelo.find_child("Equipo", true, false) as MeshInstance3D
	for i in equipo.mesh.get_surface_count():
		var liso := equipo.mesh.surface_get_material(i) as BaseMaterial3D
		if liso and liso.resource_name == "casco":
			var red := ShaderMaterial.new()
			red.shader = preload("res://shaders/casco_red.gdshader")
			red.set_shader_parameter("color", liso.albedo_texture)
			equipo.set_surface_override_material(i, red)
	# Que Martín no lo atraviese
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var tubo := CylinderShape3D.new()
	tubo.radius = 0.32
	tubo.height = 1.6
	forma.shape = tubo
	forma.name = "Bulto"
	cuerpo.add_child(forma)
	cuerpo.name = "Cuerpo"
	quien.add_child(cuerpo)


## Cambia un Ramón por el otro.
func _quebrarse(si: bool) -> void:
	_quebrado.visible = si
	_quebrado.process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED
	_fusil_de_ramon.visible = si
	(_quebrado.get_node(^"Cuerpo/Bulto") as CollisionShape3D).disabled = not si
	_ramon.visible = not si
	_dialogo.lugares["Ramón"] = _quebrado if si else _ramon
	_callar(_ramon, si)
	if not si:
		return
	_quebrado.cara.gesto = "Miedo"
	_quebrado.cara.gesto_al_hablar = "Miedo"
	_quebrado.cara.fuerza = 1.0
	_quebrado.cuerpo.torso = Vector3(0.24, 0, 0)
	_quebrado.cuerpo.tirita = 1.0
	_quebrado.cuerpo.respira = 26.0
	_quebrado.cuerpo.mirar(_quebrado.global_position + Vector3(0.1, 0.05, 0.9))
	_quebrado.cuerpo.manos("casco", 0.0)
	_quebrado.cuerpo.asentar()


## El cambio no se tiene que ver: espera a que Martín mire para otro lado.
func _cuando_no_mire(yo: int, segundos: float) -> bool:
	return await _hasta(func() -> bool:
		var c := _martin.camara()
		return (_quebrado.global_position + Vector3.UP * 0.6 - c.global_position).normalized().dot(-c.global_basis.z) < FUERA_DE_VISTA, yo, segundos)


func _con_ramon(yo: int) -> void:
	if not await _cuando_no_mire(yo, 10.0):
		return
	_quebrarse(true)
	_gritos.charlar("at_ramon_1", true)
	_pantalla.mostrar_objetivo("Ramón dejó de tirar. Andá a verlo, al otro extremo de la trinchera")
	_ataque.mandar([1, 0, 1, -1] as Array[int])
	_hablarle.habilitado = true
	var fue := {"ya": false}
	_hablarle.hecho.connect(func() -> void: fue.ya = true, CONNECT_ONE_SHOT)
	var otra := INSISTEN
	while yo == _intento and not fue.ya:
		await _esperar(0.1)
		otra -= 0.1
		_que_no_falten([1])
		if otra <= 0.0:
			otra = INSISTEN
			_gritos.charlar("at_ramon_1", true)
	_hablarle.habilitado = false
	if yo != _intento:
		return
	await _quedate_conmigo(yo)


## Los de enfrente se tiran al suelo mientras dura, y los que estaban encima retroceden.
func _que_se_cubran(si: bool) -> void:
	_ataque.set_physics_process(not si)
	for b in _ataque.vivos:
		b.set_physics_process(not si)
		if not si:
			b._pasar_a(Britanico.Estado.CUBIERTO)
			continue
		var lejos := b.global_position - _quebrado.global_position
		lejos.y = 0.0
		if lejos.length() < NO_SE_ACERCAN:
			b.global_position = _en_el_suelo(_quebrado.global_position + Vector3(lejos.x, 0, minf(lejos.z, -2.0)).normalized() * NO_SE_ACERCAN)
			b.reset_physics_interpolation()
		b._pasar_a(Britanico.Estado.CUBIERTO)


## Por un rato, para Martín no hay otra cosa: se le agacha enfrente al que está sentado y los tiros se oyen de lejos.
## Devuelve la luz que le da en la cara.
func _agacharse_enfrente() -> OmniLight3D:
	_pantalla.mostrar_objetivo("")
	_a_solas = true
	_martin.libre = false
	_martin.invulnerable = true
	paso = Paso.RESPIRO
	_tablero.hide()
	($Pantalla/Punto as Control).hide()
	Sonidos.antes_del_ataque()
	_que_se_cubran(true)
	# La cámara queda donde están sus ojos
	var enfrente := _quebrado.global_basis.z
	var costado := _quebrado.global_basis.x
	var ojos := _quebrado.ojos()
	_martin.global_position = _en_el_suelo(_quebrado.global_position + enfrente * 1.15) + Vector3.UP * 0.03
	_martin.velocity = Vector3.ZERO
	_martin.reset_physics_interpolation()
	_martin.ponerse(Recluta.Postura.AGACHADO)
	_ver_a_martin(true)
	_martin._soldado.hide()
	_martin.orientar(Basis.looking_at(-enfrente + Vector3.DOWN * 0.1))
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.62, 0.74, 1.0)
	luz.light_energy = 0.7
	luz.omni_range = 3.0
	luz.light_specular = 0.0
	add_child(luz)
	luz.global_position = ojos + enfrente * 0.9 + costado * 0.8 + Vector3.UP * 0.7
	_cine.cerrar_franjas(true)
	return luz


## Y vuelve a la pelea.
func _dejarlo(yo: int, luz: OmniLight3D) -> void:
	luz.queue_free()
	_que_se_cubran(false)
	_martin._soldado.show()
	_ver_a_martin(false)
	_cine.cerrar_franjas(false, true)
	_martin.camara().make_current()
	($Pantalla/Punto as Control).show()
	_a_solas = false
	if yo != _intento:
		return
	_martin.invulnerable = false
	_martin.ponerse(Recluta.Postura.PARADO)
	_martin.libre = true
	_tablero.show()
	paso = Paso.OLEADA


func _quedate_conmigo(yo: int) -> void:
	var luz := _agacharse_enfrente()
	var enfrente := _quebrado.global_basis.z
	var costado := _quebrado.global_basis.x
	var ojos := _quebrado.ojos()
	var desde := ojos + enfrente * 1.45 + costado * 0.18 + Vector3.UP * 0.16
	_cine.plano(desde, ojos + Vector3.DOWN * 0.10, 42.0, _quebrado, 9.0, desde - enfrente * 0.35, ojos + Vector3.DOWN * 0.06)
	await _esperar(1.3)
	_quebrado.cuerpo.mirar(_cine, 1.6)
	# Cuando Martín le dice que no tire, afloja las manos
	var suelta := func(_quien: String, texto: String) -> void:
		if texto.begins_with("No tires"):
			_quebrado.cuerpo.manos("juntas", 1.6)
			_quebrado.cuerpo.torso = Vector3(0.12, 0, 0)
			_quebrado.cuerpo.respira = 19.0
			_quebrado.cara.gesto = "Triste"
			_quebrado.cara.fuerza = 0.4
			_quebrado.cara.gesto_al_hablar = "Triste"
		elif texto.begins_with("¿No te vas"):
			var de_cerca := _quebrado.ojos()
			_cine.plano(de_cerca + enfrente * 0.95 - costado * 0.22 + Vector3.UP * 0.05, de_cerca + Vector3.DOWN * 0.05, 28.0, _quebrado, 6.0)
			_cine.seguir(_quebrado)
	_dialogo.linea.connect(suelta)
	_gritos.charlar("at_hombro_1", true)
	while _dialogo.activo() and yo == _intento:
		await get_tree().process_frame
	_dialogo.linea.disconnect(suelta)
	await _esperar(1.4)
	_dejarlo(yo, luz)


# --- 6. Lo peor

func _adentro(yo: int) -> void:
	paso = Paso.OLEADA
	if not _quebrado.visible:
		_quebrarse(true)
	_quebrado.cuerpo.mirar(_martin.camara())
	_martin.reabastecer()
	Sonidos.bucle(&"batalla_lejana", 3.0)
	_gritos.charlar("at_todos_1", true)
	_pantalla.mostrar_objetivo("Aguantá al lado de Ramón")
	_ataque.mandar([0, 1, -1, 1, 0, -1, 1] as Array[int])
	_otra_bengala()
	var va := 0.0
	var ramon_tira := false
	var entraron := false
	while yo == _intento and va < AGUANTAR:
		await _esperar(0.5)
		va += 0.5
		_que_no_falten([1, 0] if fmod(va, 2.0) < 1.0 else [0, -1], 0 if va < AGUANTAR - 14.0 else 4)
		if not ramon_tira and va >= RAMON_VUELVE:
			# Nadie se lo pide: se levanta solo y tira al lado de Martín
			ramon_tira = true
			_ramon_vuelve(yo)
		if not entraron and va >= AGUANTAR - 16.0:
			entraron = true
			_gritos.charlar("at_adentro_1", true)
			for i in 2:
				_mortero(randf_range(8.0, 11.0))
				await _esperar(0.6)
				va += 0.6


func _ramon_vuelve(yo: int) -> void:
	if not await _cuando_no_mire(yo, 3.0) or momento != Momento.ADENTRO:
		return
	if _martin.camara().is_position_in_frustum(_quebrado.ojos()):
		# Una cae tan cerca que por un instante no se ve nada. Cuando abre los ojos, Ramón está tirando
		Explosion.en(self, _en_el_suelo(PUESTO_DE_RAMON + Vector3(1.2, 0, -6.5)), false, 30.0)
		await _pantalla.cerrar_telon(0.08)
		await _esperar(0.45)
		if yo != _intento:
			return
		_pantalla.abrir_telon(0.7)
	_quebrarse(false)
	_ramon.cara.gesto = "Enojo"
	_pantalla.mostrar_objetivo("Ramón volvió a tirar. Aguanten")


# --- 7. ¿Beto?

func _quedarse_solo() -> void:
	momento = Momento.FIN
	paso = Paso.FIN
	_apurado = false
	_pantalla.mostrar_objetivo("")
	_martin.invulnerable = true
	# Cae sobre el puesto de Beto
	Explosion.en(self, _en_el_suelo(PUESTO_DE_BETO + Vector3(-0.6, 0, -3.2)), false, 60.0)
	_martin.girar_hacia(_en_el_suelo(PUESTO_DE_BETO) + Vector3.UP)
	_martin.libre = false
	_tablero.hide()
	($Pantalla/Punto as Control).hide()
	_ataque.set_physics_process(false)
	for b in _ataque.vivos:
		b._pasar_a(Britanico.Estado.CUBIERTO)
		b.set_physics_process(false)
	for c in _companeros:
		_callar(c, true)
	_beto.hide()
	_martin.ponerse(Recluta.Postura.AGACHADO)
	await _pausa(4.2)
	await _decir("at_fin_1")
	await _pausa(1.6)
	await _decir("at_fin_2")
	await _pausa(1.4)
	await _decir("at_fin_3")
	await _pantalla.cerrar_telon(0.3)
	terminado = true
	for id: StringName in [&"batalla_lejana", &"viento_fuerte"]:
		Sonidos.parar(id, 2.5)
	await _esperar(1.6)
	_pantalla.mostrar_titulo("Siguen viniendo.")
	await _esperar(4.0)
	_pantalla.mostrar_final("Seguir: defensa en la posición", DESPUES)


# --- Lo que en Longdon cuenta oleadas

func _al_gritar(quien: Companero, que: String) -> void:
	if not _a_solas and momento != Momento.FIN:
		super(quien, que)


## Ramón, sentado con las manos en la cabeza, no avisa nada.
func _puede_hablar(quien: String) -> bool:
	return not (quien == "Ramón" and _quebrado.visible) and super(quien)


func _contar(_quedan: int) -> void:
	pass


func _al_vencer() -> void:
	pass


## Vuelve a empezar la parte en la que estaba.
func _al_caer_martin() -> void:
	_intento += 1
	paso = Paso.RESPIRO
	_dialogo.cortar()
	_dar.habilitado = false
	_hablarle.habilitado = false
	_martin.ponerse(Recluta.Postura.TIERRA)
	_pantalla.mostrar_titulo("Te dieron. No salgas de la trinchera, y agachate cuando te tiren.")
	await _pantalla.cerrar_telon(1.6)
	await _esperar(2.2)
	_ataque.limpiar()
	_callados.clear()
	_callan.clear()
	for c in _companeros:
		c.reponer()
		c.ubicar()
		_mirar_a(c, null)
	_martin.global_position = _donde_vuelve()
	_martin.velocity = Vector3.ZERO
	_martin.orientar(Basis.looking_at(Vector3(0, -0.08, -1)))
	_martin.reset_physics_interpolation()
	_martin.reponer()
	_martin.ponerse(Recluta.Postura.PARADO)
	_ataque.set_physics_process(true)
	_al_volver()
	_otra_bengala()
	await _pantalla.abrir_telon(1.2)
	_martin.libre = true
	paso = Paso.OLEADA
	_pelear_desde(maxi(momento, Momento.ENCIMA))


func _donde_vuelve() -> Vector3:
	match momento:
		Momento.RAMON: return _en_el_suelo(PUESTO_DE_BETO + Vector3(0.95, 0, 0.35)) + Vector3.UP * 0.05
		Momento.ADENTRO: return _en_el_suelo(PUESTO_DE_RAMON + Vector3(-0.95, 0, 0.55)) + Vector3.UP * 0.05
	return _pozo


## Los que ya están subiendo cuando abre los ojos.
func _al_volver() -> void:
	if momento <= Momento.ENCIMA:
		_descubiertos = true
		_ataque.mandar([0, -1, 1, 0] as Array[int])
	elif momento == Momento.BETO:
		_ataque.mandar([0, 1] as Array[int])
