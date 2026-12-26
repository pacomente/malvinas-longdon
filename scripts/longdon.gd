class_name Longdon
extends Capitulo
## La misión que abre el juego: Martín en el pozo, de noche, con Beto, Ramón y Sosa en las piedras de al lado, y los británicos que suben por la ladera.
## El monte domina el acceso a Puerto Argentino, que queda atrás: por eso hay que aguantar. Atacaron en silencio, hasta que uno pisó una mina.

enum Paso { DESPERTAR, OLEADA, RESPIRO, RESCATE, FIN }

const TITULO := "Monte Longdon, noche del 11 de junio de 1982"
## Por qué lado va cada pareja: -1 izquierda, 0 de frente, 1 derecha. Una lista por oleada.
const OLEADAS: Array = [[0, 0, 1, -1], [0, -1, 0, 1, 0], [-1, 0, 1, 0, -1, 1]]
const DESCANSO := 13.0
const LA_MINA := Vector3(5.5, 0, -30.0)
## Hasta dónde lastima una granada.
const ALCANCE_GRANADA := 7.0
## Las bengalas salen cada tantos segundos: más seguido mientras atacan.
const BENGALAS := Vector2(16, 24)
const BENGALAS_ATACANDO := Vector2(9, 14)
## Se pelea en todo el monte: cada cuánto se cruzan ráfagas en las posiciones de al lado.
const VECINOS := Vector2(1.6, 4.5)
const ARTILLERIA := Vector2(5, 13)
## Lo que queda ardiendo: x, z y tamaño.
const FUEGOS: Array[Vector3] = [Vector3(-12.5, -39.0, 0.8), Vector3(16.0, -47.0, 1.1), Vector3(-31.0, -33.0, 1.3), Vector3(3.0, -66.0, 1.6), Vector3(37.0, -30.0, 1.2)]
const NOCHE_PELEANDO := 0.13
const LUNA_PELEANDO := 0.5
const RELAMPAGOS := Vector2(1.2, 5.5)
## Los compañeros avisan si uno se les va por el costado: a qué distancia y cuántos radianes afuera de donde mira Martín.
const AVISAN_A := 27.0
const AFUERA_DE_LA_VISTA := 0.45
const GRANADA_CERCA := 14.0
## Hasta dónde baja Ramón a buscar munición, atrás de una roca, y los que suben mientras Martín lo trae.
const DONDE_CAE := Vector3(8.3, 0, -18.0)
const SUBEN_EN_EL_RESCATE: Array[int] = [0, 1]
const CADA_LLAMADO := 11.0
## A cuántos metros del pozo ya está a salvo.
const A_SALVO := 3.2

@export var suelo: Material
@export var pisadas: AudioStream

var paso := Paso.DESPERTAR
var oleada := 0

var _pozo := Vector3.ZERO
var _gritos := Gritos.new()
var _companeros: Array[Companero] = []
var _ramon: Companero
var _herido: Herido
var _espera: Espera

@onready var _martin: Combatiente = $Jugador
@onready var _tablero: TableroCombate = $Tablero
@onready var _ataque: Ataque = $Ataque
@onready var _efectos: EfectosTiro = $Efectos


func _ready() -> void:
	preparar([[Vector3(-36, 0, -30), Vector3(1, 60, 130)], [Vector3(36, 0, -30), Vector3(1, 60, 130)], [Vector3(0, 0, 13), Vector3(90, 60, 1)], [Vector3(0, 0, -72), Vector3(90, 60, 1)]] as Array[Array])
	# Los límites frenan a Martín pero no a las balas
	($Choques as StaticBody3D).collision_layer = 8
	_martin.collision_mask |= 8 | Companero.CAPA
	_pozo = _martin.global_position
	_preparar_monte()
	_humear()
	call_deferred("_ciclo_aliento_martin")
	_martin.impacto.connect(_al_pegar)
	_martin.lanzo.connect(func(g: Granada) -> void: g.exploto.connect(_al_explotar))
	_martin.paso_un_tiro.connect(_ataque.paso_un_tiro)
	_martin.cayo.connect(_al_caer_martin)
	_ataque.bajas.connect(_contar)
	_ataque.oleada_vencida.connect(_al_vencer)
	_presentar_companeros()
	# Al empezar de nuevo, los choques de la partida anterior duran un paso más y lo corren de lugar
	for i in 2:
		await get_tree().physics_frame
	_martin.global_position = _pozo
	_martin.velocity = Vector3.ZERO
	_martin.reset_physics_interpolation()
	await _ataque.reconocer()
	for c in _companeros:
		c.ubicar()
	($Pantalla/Punto as Control).modulate.a = 0.0
	if not has_meta("quieto"):
		_despertar()


## El vapor de la respiración de Martín se ve apenas en el aire helado.
func _ciclo_aliento_martin() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(4.0, 6.0)).timeout
		if not is_inside_tree() or not is_instance_valid(_martin):
			return
		if _martin.vida <= 0.0:
			continue
		var boca := _martin.global_position + Vector3.UP * 1.55 - _martin.global_basis.z * 0.18
		Aliento.soplar(self, boca, -_martin.global_basis.z, 0.055)


# --- Los compañeros

func _presentar_companeros() -> void:
	_gritos.dialogo = _dialogo
	_gritos.puede_hablar = func(quien: String) -> bool: return _companeros.all(func(c: Companero) -> bool: return c.nombre != quien or not c.herido())
	add_child(_gritos)
	for c: Companero in $Companeros.get_children():
		c.ataque = _ataque
		c.grita.connect(_al_gritar)
		_companeros.append(c)
		_dialogo.lugares[c.nombre] = c
	_ramon = $Companeros/Ramon
	_ataque.companeros = _companeros
	_martin.herido.connect(func(_desde: Vector3) -> void:
		if _martin.vida < 50.0:
			_gritos.gritar("golpeado", "", true))
	_martin.recarga.connect(func() -> void:
		if paso in [Paso.OLEADA, Paso.RESCATE]:
			_gritos.gritar("recargo", "Martín"))
	_martin.lanzo.connect(func(_g: Granada) -> void:
		_gritos.gritar("granada", "", true)
		for c in _companeros:
			if c.global_position.distance_to(_martin.global_position) < GRANADA_CERCA:
				c.agacharse(1.8))
	_martin.avisar.connect(func(_texto: String) -> void:
		if _martin.reserva == 0 and _martin.arma.cartuchos == 0:
			_gritos.gritar("sin_balas"))
	_vigilar()


func _al_gritar(quien: Companero, que: String) -> void:
	# Al herido no lo tapa nadie: su grito es lo que avisa que dejó de tirar
	_gritos.puede_hablar = func(_q: String) -> bool: return true
	_gritos.gritar(que, quien.nombre, que == "herido")
	_gritos.puede_hablar = func(q: String) -> bool: return _companeros.all(func(c: Companero) -> bool: return c.nombre != q or not c.herido())


## Una vez por segundo se fijan si alguno rodea por donde Martín no está mirando.
func _vigilar() -> void:
	while is_inside_tree():
		await _esperar(1.0)
		if not paso in [Paso.OLEADA, Paso.RESCATE] or not _martin.libre:
			continue
		for b in _ataque.vivos:
			if b.has_meta("avisado") or b.global_position.distance_to(_martin.global_position) > AVISAN_A:
				continue
			var hacia := _martin.to_local(b.global_position)
			var costado := atan2(hacia.x, -hacia.z)
			if absf(costado) > AFUERA_DE_LA_VISTA and absf(costado) < 2.4 and _gritos.gritar("derecha" if costado > 0 else "izquierda"):
				b.set_meta("avisado", true)
				break


# --- El monte

func _preparar_monte() -> void:
	var hoyos := PackedVector3Array()
	for c: Array in Pedregal.leer(($Pedregal as Pedregal).lugares).crateres:
		hoyos.append(Vector3(c[0], c[1], c[2]))
	hoyos.resize(16)
	(suelo as ShaderMaterial).set_shader_parameter("crateres", hoyos)
	for malla: MeshInstance3D in $Monte.find_children("*", "MeshInstance3D", true, false):
		var nombre := String(malla.name)
		if nombre.begins_with("Suelo"):
			malla.material_override = suelo
			_pisar_sobre(malla)
		elif nombre.begins_with("Lata"):
			_soltar(malla, 0.12, "chapa").freeze = true
		elif nombre.begins_with("Tambor"):
			_soltar(malla, 14.0, "chapa")
		elif nombre == "CajonPozo":
			_municion(malla)
		elif nombre == "Cajon":
			_municion(malla)
		elif nombre.begins_with("Cajon"):
			_soltar(malla, 9.0, "madera")
	for cuerpo: StaticBody3D in $Monte.find_children("*", "StaticBody3D", true, false):
		var de := String(cuerpo.get_parent().name) + String(cuerpo.name)
		for grupo: String in ["roca", "madera"]:
			if de.to_lower().contains(grupo):
				cuerpo.add_to_group(grupo)


func _pisar_sobre(malla: MeshInstance3D) -> void:
	var piso := Piso.new()
	piso.pasos = pisadas
	piso.collision_layer = 4
	piso.collision_mask = 0
	var forma := CollisionShape3D.new()
	forma.shape = malla.mesh.create_trimesh_shape()
	piso.add_child(forma)
	malla.add_child(piso)


## Saca la malla del modelo y la deja suelta, con su peso.
func _soltar(malla: MeshInstance3D, kilos: float, grupo: String) -> RigidBody3D:
	var cuerpo := RigidBody3D.new()
	cuerpo.name = malla.name + "Suelta"
	cuerpo.mass = kilos
	cuerpo.sleeping = true
	cuerpo.add_to_group(grupo)
	$Sueltos.add_child(cuerpo)
	cuerpo.global_transform = malla.global_transform
	cuerpo.add_child(_forma_de(malla))
	malla.reparent(cuerpo)
	cuerpo.reset_physics_interpolation()
	return cuerpo


func _forma_de(malla: MeshInstance3D) -> CollisionShape3D:
	var forma := CollisionShape3D.new()
	forma.shape = malla.mesh.create_convex_shape()
	return forma


func _municion(malla: MeshInstance3D) -> void:
	var caja := CajaMunicion.new()
	caja.name = malla.name + "Municion"
	caja.martin = _martin
	caja.collision_layer = 1 | 2
	caja.add_to_group("madera")
	add_child(caja)
	caja.global_transform = malla.global_transform
	caja.add_child(_forma_de(malla))
	malla.reparent(caja)


# --- La misión

## Un rato en el pozo, con frío y a oscuras. Después empieza todo de golpe.
func _despertar() -> void:
	_martin.libre = false
	_tablero.hide()
	_pantalla.mostrar_titulo(TITULO)
	Sonidos.bucle(&"viento_fuerte", 3.0)
	_espera = Espera.new()
	_espera.martin = _martin
	_espera.companeros = _companeros
	_espera.position = Vector3(_pozo.x, _ataque.suelo_en(_pozo), _pozo.z)
	add_child(_espera)
	var manos: Node3D = $Jugador/Ojos/Camara/Manos
	manos.hide()
	await _espera.pasar(3.4)
	_pantalla.mostrar_mensaje("Espacio: saltear", 3.0)
	_pantalla.abrir_telon(3.0)
	await _espera.pasar(2.6)
	await _espera.vivir(_dialogo)
	_dialogo.cortar()
	_estallar()
	await _esperar(0.9)
	_dialogo.empezar("espera_5")
	Sonidos.tocar_en(&"gritos_lejos", Vector3(LA_MINA.x, 0, LA_MINA.z))
	_espera.soltar()
	manos.show()
	_martin.ponerse(Recluta.Postura.PARADO)
	_alumbrar()
	_martin.girar_hacia(_en_el_suelo(LA_MINA) + Vector3.UP)
	var vuelve := create_tween().set_parallel()
	vuelve.tween_property(_martin, "global_position:x", _pozo.x, 0.8)
	vuelve.tween_property(_martin, "global_position:z", _pozo.z, 0.8)
	_mandar_oleada()
	await _esperar(0.8)
	_relampagos()
	_pelea_al_lado()
	# Los fuegos y el humo encendido aclaran la noche: se tiene que ver algo también entre bengala y bengala
	var aire := ($Ambiente as WorldEnvironment).environment
	create_tween().tween_property(aire, "ambient_light_energy", NOCHE_PELEANDO, 4.0)
	create_tween().tween_property($Luna, "light_energy", LUNA_PELEANDO, 4.0)
	var lejanos := Lejanos.new()
	lejanos.name = "Lejanos"
	lejanos.ataque = _ataque
	lejanos.efectos = _efectos
	add_child(lejanos)
	for f in FUEGOS:
		Fuego.en(self, _en_el_suelo(Vector3(f.x, 0, f.y)), f.z)
	await _esperar(1.0)
	# La primera que les tiran a ellos cae al lado del pozo
	Explosion.en(self, _en_el_suelo(Vector3(-4.5, 0, -14.0)))
	_gritos.charlar("despierta_1")
	await _esperar(1.0)
	_martin.libre = true
	_tablero.show()
	_bengalas()
	_artilleria()


## Venían en silencio. Uno pisa una mina ladera abajo y empieza todo.
func _estallar() -> void:
	Explosion.en(self, _en_el_suelo(LA_MINA))
	Sonidos.temblo.emit(0.8)


func _mandar_oleada() -> void:
	paso = Paso.OLEADA
	var flancos: Array[int] = []
	flancos.assign(OLEADAS[oleada])
	_ataque.mandar(flancos)
	if oleada > 0:
		_alumbrar()
		_pantalla.mostrar_mensaje("Suben de nuevo", 3.0)
		_gritos.charlar("oleada_%d" % oleada)


func _contar(quedan: int) -> void:
	if paso == Paso.OLEADA and quedan > 0:
		_pantalla.mostrar_objetivo("Aguantá en el pozo: que no lleguen a la cresta. Oleada %d de %d, quedan %d" % [oleada + 1, OLEADAS.size(), quedan])


func _al_vencer() -> void:
	if not _martin.en_pie():
		return
	oleada += 1
	if paso == Paso.RESCATE or oleada > OLEADAS.size():
		oleada = OLEADAS.size()
		return
	if oleada == OLEADAS.size():
		_baja_ramon()
		return
	paso = Paso.RESPIRO
	_pantalla.mostrar_objetivo("Recargá y juntá munición del cajón del pozo: van a volver")
	Sonidos.antes_del_ataque()
	await _esperar(1.5)
	_gritos.charlar("respiro_%d" % oleada)
	for c in _companeros:
		c.cambiar_de_puesto()
	await _esperar(DESCANSO)
	if paso == Paso.RESPIRO:
		Sonidos.parar(&"batalla_lejana", 4.0)
		_mandar_oleada()


# --- Ramón

## No queda munición: Ramón baja a buscar y una explosión lo deja tirado en la ladera.
func _baja_ramon() -> void:
	paso = Paso.RESPIRO
	_pantalla.mostrar_objetivo("Recargá con el cajón del pozo")
	Sonidos.antes_del_ataque()
	await _esperar(1.5)
	_gritos.charlar("municion_1")
	await _esperar(5.0)
	_ramon.reponer()
	_ramon.correr_a(_en_el_suelo(DONDE_CAE))
	await _ramon.llego
	Explosion.en(self, _en_el_suelo(DONDE_CAE + Vector3(2.5, 0, -5.5)))
	_rescatar()


func _en_el_suelo(punto: Vector3) -> Vector3:
	return Vector3(punto.x, _ataque.suelo_en(punto), punto.z)


## Martín tiene que bajar a buscarlo.
func _rescatar() -> void:
	paso = Paso.RESCATE
	_ramon.desplomarse()
	Sonidos.parar(&"batalla_lejana", 4.0)
	_gritos.charlar("cae_1")
	_pantalla.mostrar_objetivo("Bajá a buscar a Ramón. Del pozo se sale por atrás")
	_ataque.mandar(SUBEN_EN_EL_RESCATE)
	_alumbrar()
	if _herido:
		_herido.queue_free()
	_herido = Herido.new()
	_herido.quien = _ramon.nombre
	_herido.levantado.connect(_levantar_a_ramon)
	add_child(_herido)
	_herido.global_position = _ramon.global_position
	var este := _herido
	while is_instance_valid(este) and paso == Paso.RESCATE:
		await _esperar(CADA_LLAMADO)
		if is_instance_valid(este) and paso == Paso.RESCATE and not _martin.lleva and not _dialogo.activo():
			_gritos.charlar("llama_1")


func _levantar_a_ramon() -> void:
	_herido.queue_free()
	_martin.llevar(_ramon)
	_gritos.charlar("levanta_1")
	_pantalla.mostrar_objetivo("Llevá a Ramón al pozo. Con él del hombro tirás con una sola mano")
	while _martin.lleva and Vector2(_martin.global_position.x - _pozo.x, _martin.global_position.z - _pozo.z).length() > A_SALVO:
		await get_tree().physics_frame
	if _martin.lleva and _martin.en_pie():
		_terminar()


## Cuando ya están los cuatro, una explosión cae al lado y la historia vuelve atrás.
func _terminar() -> void:
	paso = Paso.FIN
	_pantalla.mostrar_objetivo("")
	_martin.soltar()
	_ramon.desplomarse()
	_martin.invulnerable = true
	_gritos.charlar("final_1")
	while _dialogo.activo():
		await get_tree().process_frame
	await _esperar(1.2)
	Explosion.en(self, _en_el_suelo(_martin.global_position - _martin.global_basis.z * 6.0))
	_martin.libre = false
	await _pantalla.cerrar_telon(0.35)
	_tablero.hide()
	await _esperar(3.0)
	_pantalla.mostrar_titulo("Seis años antes")
	Sonidos.parar(&"viento_fuerte", 3.0)
	await _esperar(3.0)
	_pantalla.mostrar_final("La Plata, 1976", "res://escenas/capitulo_1.tscn")


## Cae, se hace de noche y vuelve al principio de esa oleada.
func _al_caer_martin() -> void:
	paso = Paso.RESPIRO
	_dialogo.cortar()
	_martin.ponerse(Recluta.Postura.TIERRA)
	_pantalla.mostrar_titulo("Te dieron. Agachate atrás del parapeto cuando te tiren." if oleada < OLEADAS.size() else "Te dieron. Ramón sigue ahí abajo: andá de piedra en piedra.")
	await _pantalla.cerrar_telon(1.6)
	await _esperar(2.2)
	_martin.soltar()
	_ataque.limpiar()
	for c in _companeros:
		c.reponer()
	_martin.global_position = _pozo
	_martin.velocity = Vector3.ZERO
	_martin.rotation.y = 0.0
	_martin._ojos.rotation.x = -0.12
	_martin.reset_physics_interpolation()
	_martin.reponer()
	_martin.ponerse(Recluta.Postura.PARADO)
	await _pantalla.abrir_telon(1.2)
	_martin.libre = true
	if oleada < OLEADAS.size():
		_mandar_oleada()
	else:
		_ramon.global_position = _en_el_suelo(DONDE_CAE)
		_ramon.reset_physics_interpolation()
		_rescatar()


func _al_pegar(contra: Node3D) -> void:
	if contra is RigidBody3D or contra is Britanico:
		_tablero.acertar("")


func _al_explotar(donde: Vector3) -> void:
	_ataque.explotar(donde, ALCANCE_GRANADA)
	var lejos := _martin.pecho().distance_to(donde)
	if lejos < ALCANCE_GRANADA * 0.7 and _ataque.se_ve(donde + Vector3.UP * 0.3, _martin.pecho()):
		_martin.herir(lerpf(110.0, 15.0, lejos / (ALCANCE_GRANADA * 0.7)), donde)


# --- La batalla alrededor

## Humo que cruza la ladera: las bengalas y las explosiones lo prenden desde atrás, y ahí se recortan los que suben.
func _humear() -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(36, 0.8, 26)
	m.direction = Vector3(1, 0.05, 0.2)
	m.spread = 12.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.6
	m.gravity = Vector3.ZERO
	m.angle_min = -25.0
	m.angle_max = 25.0
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.color = Color(0.62, 0.68, 0.72, 0.34)
	m.anim_offset_min = 0.35
	m.anim_offset_max = 0.75
	m.anim_speed_min = 0.2
	m.anim_speed_max = 0.25
	var curva := Curve.new()
	for punto: Vector2 in [Vector2(0, 0), Vector2(0.25, 1), Vector2(0.7, 1), Vector2(1, 0)]:
		curva.add_point(punto)
	var alfa := CurveTexture.new()
	alfa.curve = curva
	m.alpha_curve = alfa
	var mat := Mancha.animado(Mancha.HUMO)
	mat.proximity_fade_distance = 3.0
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 4.0
	mat.distance_fade_max_distance = 16.0
	mat.backlight_enabled = true
	mat.backlight = Color(0.6, 0.65, 0.7)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(15, 11)
	cuadro.material = mat
	var humo := GPUParticles3D.new()
	humo.name = "Humo"
	humo.amount = 20
	humo.lifetime = 24.0
	humo.preprocess = 24.0
	humo.visibility_aabb = AABB(Vector3(-60, -15, -60), Vector3(120, 40, 120))
	humo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	humo.process_material = m
	humo.draw_pass_1 = cuadro
	humo.position = Vector3(0, -3.0, -46)
	add_child(humo)


## La artillería del otro lado del monte: el cielo se prende de golpe y todo queda a contraluz.
func _relampagos() -> void:
	var luz: DirectionalLight3D = $Relampago
	while is_inside_tree():
		await _esperar(randf_range(RELAMPAGOS.x, RELAMPAGOS.y))
		luz.rotation.y = randf_range(-0.6, 0.6) + PI
		luz.light_color = Color(0.72, 0.88, 1.0) if randf() < 0.65 else Color(1.0, 0.62, 0.32)
		var t := create_tween()
		for i in randi_range(1, 3):
			t.tween_property(luz, "light_energy", randf_range(0.3, 0.65), 0.03)
			t.tween_property(luz, "light_energy", 0.12, randf_range(0.06, 0.16))
		t.tween_property(luz, "light_energy", 0.0, 0.5)
		if randf() < 0.4:
			Sonidos.explosion(Vector3(randf_range(-120, 120), 0, -340))


func _bengalas() -> void:
	while is_inside_tree():
		var cada := BENGALAS_ATACANDO if paso == Paso.OLEADA else BENGALAS
		await _esperar(randf_range(cada.x, cada.y))
		_alumbrar()


## Una bengala sobre la ladera, detrás de los que suben: los deja a contraluz.
func _alumbrar() -> void:
	Bengala.lanzar(self, Vector3(randf_range(-22, 22), -6.0, randf_range(-85, -60)))


## Las ametralladoras de los costados y lo que les contestan, siempre lejos de Martín.
func _pelea_al_lado() -> void:
	while is_inside_tree():
		await _esperar(randf_range(VECINOS.x, VECINOS.y))
		var lado: float = [-1, 1].pick_random()
		var arriba := Vector3(lado * randf_range(36, 50), randf_range(3.0, 5.0), randf_range(-6, 4))
		var abajo := Vector3(lado * randf_range(28, 55), randf_range(-9.0, -5.0), randf_range(-100, -70))
		var nuestra := randf() < 0.5
		var desde := arriba if nuestra else abajo
		var hasta := abajo if nuestra else arriba
		var color := Companero.COLOR_TRAZADORA if nuestra else Ataque.COLOR_TRAZADORA
		Sonidos.rafaga_mag(desde, func() -> void:
			if randf() < 0.45:
				_efectos.trazadora(desde, hasta + Vector3(randf_range(-4, 4), randf_range(-1.5, 3), 0), color))


## Impactos sueltos, siempre lejos de donde puede estar Martín.
func _artilleria() -> void:
	while is_inside_tree():
		await _esperar(randf_range(ARTILLERIA.x, ARTILLERIA.y))
		var donde := Vector3([-1, 1].pick_random() * randf_range(24, 80), 0, randf_range(-110, -34))
		var toque := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(donde + Vector3.UP * 60, donde + Vector3.DOWN * 60, 1))
		Explosion.en(self, toque.position if toque else donde + Vector3.DOWN * 6)


func _exit_tree() -> void:
	Sonidos.callar()
