class_name Companero
extends Infante
## Beto, Ramón o Sosa en Longdon: pelean al lado de Martín. Se asoman, les tiran a los que ven, recargan y avisan.
## Los pueden herir: quedan un rato agachados y vuelven a tirar. No se mueren, porque la historia los necesita.

## Le pasó algo que se grita: "recargo" o "herido".
## Llegó al final de una corrida.
signal llego
signal grita(quien: Companero, que: String)

## Capa de choque propia: las balas de Martín pasan de largo y las británicas no.
const CAPA := 32
const CAMBIA_DE_PUNTERIA := Vector2(0.7, 1.9)
const CADENCIA := Vector2(0.4, 1.1)
const TIROS := Vector2i(3, 6)
const CARGADOR := 20
const SEGUNDOS_RECARGA := 2.7
## Metros que puede errar a 30 m. Ayudan, pero la pelea la gana Martín.
const ERROR := 3.0
const ALCANCE := 48.0
const TRAZADOR := 3
const COLOR_TRAZADORA := Color(1.0, 2.2, 0.9, 0.7)
const REPONE := 6.0
const SEGUNDOS_HERIDO := 9.0
## Lo que tarda en volver a ponerse de pie.
const SE_LEVANTA := 2.0
## Cuánto de cada tiro les hace daño: si cayeran seguido, Martín se quedaría solo.
const AGUANTE := 0.2
## Con qué probabilidad se tira al suelo cuando le pegan cerca: si fuera siempre, no contestaría nunca.
const SE_CUBRE := 0.4
## Dónde va el herido respecto de Martín: a su izquierda y apenas adelante, para que se lo vea de reojo.
const AL_HOMBRO := Vector3(-0.5, 0, -0.26)
## El nombre aparece si Martín lo mira: a qué distancia y cuán derecho (coseno).
const NOMBRE_HASTA := 16.0
const NOMBRE_MIRADA := 0.985

@export var nombre := ""
@export var modelo: PackedScene
## Los que no tienen nombre pueden caer.
@export var mortal := false
## Dónde pelea, atrás de un parapeto. Si tiene dos lugares, cambia en cada respiro.
@export var puestos: Array[Vector3] = []

var cartuchos := CARGADOR
var bajas := 0

var _cual := 0
var _blanco: Britanico
var _herido := 0.0
var _recargando := 0.0
var _tirados := 0
## Quién lo lleva del hombro, si no puede caminar solo.
var _apoyado_en: Combatiente
var _cartel := Label3D.new()
## La MAG que alimenta, o null.
var _mag: Ametralladora
var _manos := ManosA.new()


func _init() -> void:
	super()
	collision_layer = CAPA


func _ready() -> void:
	_vestir(modelo)
	_poner_red()
	if cara:
		cara.gesto = "Miedo"
		cara.tirita = true
	_cartel.text = nombre
	_cartel.font = preload("res://assets/fuentes/barlow_500.woff2")
	_cartel.font_size = 40
	_cartel.pixel_size = 0.0024
	_cartel.outline_size = 10
	_cartel.modulate = Color(0.96, 0.94, 0.89, 0.0)
	_cartel.outline_modulate = Color(0, 0, 0, 0)
	_cartel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cartel.no_depth_test = true
	add_child(_cartel)
	_soldado._esqueleto.add_child(_manos)
	_soldado._esqueleto.add_child(Agarre.new())
	set_physics_process(false)


## Se pone en su primer puesto. Hay que llamarla cuando el monte ya tiene sus choques.
func ubicar() -> void:
	global_position = Vector3(puestos[0].x, ataque.suelo_en(puestos[0]), puestos[0].z)
	reset_physics_interpolation()
	_espera = randf_range(1.0, 3.0)
	set_physics_process(true)


func pecho() -> Vector3:
	return global_position + Vector3.UP * (1.2 if estado != Estado.CUBIERTO else 0.7)


func herido() -> bool:
	return _herido > 0.0 or not vivo()


func recargando() -> bool:
	return _recargando > 0.0


## Corre al otro puesto, si tiene más de uno.
func cambiar_de_puesto() -> void:
	if puestos.size() < 2 or herido() or corriendo():
		return
	_cual = (_cual + 1) % puestos.size()
	a_su_puesto()


## Corre a donde le toca pelear.
func a_su_puesto() -> void:
	set_process(true)
	set_physics_process(true)
	_soldado.position = Vector3.ZERO
	var hasta := ataque.camino(global_position, puestos[_cual])
	# Los caminos no llegan hasta bien pegado al parapeto
	hasta.append(puestos[_cual])
	correr_por(hasta)


## Quieto y agachado en ese lugar, mirando hacia ahí, hasta que lo manden a su puesto.
func acurrucarse(donde: Vector3, mira_a: Vector3) -> void:
	set_process(false)
	set_physics_process(false)
	global_position = donde
	rotation.y = atan2(donde.x - mira_a.x, donde.z - mira_a.z)
	reset_physics_interpolation()
	_soldado.mover("Agachado", 0.6)
	_soldado.posar("l1a1_Bajo")


func _poner_red() -> void:
	for malla: MeshInstance3D in _soldado.find_children("Casco*", "MeshInstance3D", true, false):
		var liso := malla.mesh.surface_get_material(0) as BaseMaterial3D
		var red := ShaderMaterial.new()
		red.shader = preload("res://shaders/casco_red.gdshader")
		red.set_shader_parameter("color", liso.albedo_texture)
		malla.set_surface_override_material(0, red)


## Corre el cuerpo apenas, desde su lugar: así tiembla de frío.
func temblar(cuanto: Vector3) -> void:
	_soldado.position = cuanto


## Deja de apuntarle al que tenía. Hay que llamarla antes de sacar a los británicos.
func olvidar() -> void:
	_blanco = null
	agacharse(0.0)


## Corre hasta ahí, aunque no sea un puesto.
func correr_a(punto: Vector3) -> void:
	correr_por(ataque.camino(global_position, punto))


## Deja el fusil y le da la cinta a Martín, hasta que lo llamen con null.
func alimentar(cual: Ametralladora) -> void:
	_mag = cual
	if cual and corriendo():
		return
	_soldado.poner_arma("nada" if cual else "l1a1")
	if not cual:
		_pasar_a(Estado.CUBIERTO)


func alimentando() -> bool:
	return _mag != null and estado == Estado.CUBIERTO


func _dar_cinta(delta: float) -> void:
	_soldado.poner_arma("nada")
	_soldado.mover("Agachado", 0.7)
	_soldado.posar("l1a1_Bajo")
	_girar(_mag.global_position + _mag.global_basis * Vector3(0, 0, -0.35) - global_position, delta, 6.0)
	var van := _mag.manos_de_beto()
	_manos.derecha = van[0]
	_manos.izquierda = van[1]


# --- Cuando no puede seguir solo

## Queda tirado en el suelo hasta que alguien lo levante.
func desplomarse() -> void:
	_apoyado_en = null
	var estaba_de_pie := corriendo()
	_pasar_a(Estado.CAIDO)
	_soldado.quejarse([["HeridoCae"], ["HeridoSentado", 0.0]] if estaba_de_pie else [["HeridoSentado", 0.0]])


## Tirado, levanta el brazo para que lo vean, y vuelve a agarrarse la pierna.
func pedir_ayuda() -> void:
	if estado == Estado.CAIDO and not _apoyado_en and _soldado.quieto():
		_soldado.quejarse([["HeridoPideAyuda"], ["HeridoSentado", 0.0]])


func apoyarse_en(quien: Combatiente) -> void:
	_apoyado_en = quien
	collision_layer = 0
	_soldado.rotation = Vector3(0, PI, 0)
	_soldado.levantarse()
	_soldado.posar("l1a1_DelHombro")


func _acompanar(delta: float) -> void:
	var base := _apoyado_en.global_basis
	global_position = _apoyado_en.global_position + base * AL_HOMBRO
	rotation = Vector3(0.0, _apoyado_en.rotation.y, -0.16)
	var rapidez := Vector2(_apoyado_en.velocity.x, _apoyado_en.velocity.z).length()
	_soldado.mover("HeridoDelHombro" if rapidez > 0.15 else "Quieto", clampf(rapidez / 0.44, 0.6, 2.0))
	_soldado.apuntar_a(move_toward(0.0, -0.35, delta * 60.0))


## Le pegaron en su puesto: está sentado, agarrándose la pierna, hasta que se le pasa.
func _se_queja() -> bool:
	return estado == Estado.CUBIERTO and _soldado.pena() != ""


## Como nuevo, para volver a empezar la oleada.
func reponer() -> void:
	_apoyado_en = null
	rotation = Vector3.ZERO
	_soldado.rotation = Vector3(0, PI, 0)
	_soldado.levantarse()
	vida = VIDA
	_herido = 0.0
	_recargando = 0.0
	cartuchos = CARGADOR
	_pasar_a(Estado.CUBIERTO)


## Baja la cabeza: hay una granada en el aire.
func agacharse(segundos: float) -> void:
	if vivo() and not corriendo():
		_pasar_a(Estado.CUBIERTO)
		_espera = maxf(_espera, segundos)


# --- Cada paso

func _process(delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	var hacia := global_position + Vector3.UP * 1.1 - camara.global_position
	var se_lee := hacia.length() < NOMBRE_HASTA and hacia.normalized().dot(-camara.global_basis.z) > lerpf(0.93, NOMBRE_MIRADA, clampf(hacia.length() / 10.0, 0, 1))
	_cartel.modulate.a = move_toward(_cartel.modulate.a, 0.9 if se_lee else 0.0, delta * 4.0)
	_cartel.outline_modulate.a = _cartel.modulate.a * 0.7
	_cartel.position.y = (1.4 if estado == Estado.CUBIERTO else 1.92)


func _physics_process(delta: float) -> void:
	if _apoyado_en:
		_acompanar(delta)
		return
	_manos.fuerza = move_toward(_manos.fuerza, 1.0 if alimentando() else 0.0, delta * 3.0)
	_espera -= delta
	_herido = maxf(0.0, _herido - delta)
	if not herido():
		vida = minf(VIDA, vida + REPONE * delta)
	if _se_queja():
		# Se deja caer contra la tierra, de espaldas a los tiros
		if _herido > 0.0:
			_soldado.rotation.y = lerp_angle(_soldado.rotation.y, 0.0, 1.0 - exp(-6.0 * delta))
			_pisar_el_suelo(delta)
			if _herido < SE_LEVANTA and _soldado.pena() == "HeridoSentado":
				_soldado.quejarse([["HeridoSeLevanta"]])
			return
		_soldado.levantarse()
		_soldado.rotation.y = PI
	elif estado == Estado.CAIDO:
		_apoyar_en_la_ladera(delta)
	match estado:
		Estado.CORRE:
			_correr(delta)
			if not corriendo():
				llego.emit()
		Estado.CUBIERTO: _esconderse(delta)
		Estado.ASOMADO: _tirar(delta)
	_pisar_el_suelo(delta)


func _esconderse(delta: float) -> void:
	if _mag:
		_dar_cinta(delta)
		return
	_girar(ataque.frente, delta, 4.0)
	if recargando():
		_recargando -= delta
		if not recargando():
			cartuchos = CARGADOR
			_soldado.posar("l1a1_Bajo")
		return
	if cartuchos == 0:
		_recargando = SEGUNDOS_RECARGA
		_soldado.posar("l1a1_Recargar")
		grita.emit(self, "recargo")
		return
	if _espera > 0.0 or herido():
		return
	_blanco = _elegir_blanco()
	if _blanco:
		_pasar_a(Estado.ASOMADO)
	else:
		_espera = randf_range(0.4, 0.9)


func _tirar(delta: float) -> void:
	if not is_instance_valid(_blanco) or not _blanco.vivo():
		_blanco = _elegir_blanco()
	if not _blanco or _quedan == 0 or cartuchos == 0:
		_pasar_a(Estado.CUBIERTO)
		return
	var meta := _blanco.global_position + Vector3.UP * 0.85
	_girar(meta - global_position, delta, 7.0)
	_apuntar(global_position + Vector3.UP * OJOS_PARADO, meta)
	if _espera > 0.0:
		return
	_disparar(meta)
	_espera = randf_range(CADENCIA.x, CADENCIA.y)


## Uno de los más cercanos que se ven desde donde se asoma.
func _elegir_blanco() -> Britanico:
	var ojos := global_position + Vector3.UP * OJOS_PARADO
	var a_la_vista: Array[Britanico] = ataque.vivos.filter(func(b: Britanico) -> bool:
		return b.global_position.distance_to(ojos) < ALCANCE and ataque.se_ve(ojos, b.global_position + Vector3.UP * 0.9))
	a_la_vista.sort_custom(func(a: Britanico, b: Britanico) -> bool: return a.global_position.distance_squared_to(ojos) < b.global_position.distance_squared_to(ojos))
	return a_la_vista[randi() % mini(3, a_la_vista.size())] if a_la_vista else null


func _pasar_a(nuevo: Estado) -> void:
	super(nuevo)
	if not _mag:
		_soldado.poner_arma("l1a1")
	_soldado.apuntar_a(0.0)
	_poner_alto(ALTO.get(estado, 0.5))
	collision_layer = CAPA if vivo() else 0
	match estado:
		Estado.CAIDO:
			pass
		Estado.CORRE:
			_recargando = 0.0
			_soldado.mover("Esprintar", RAPIDEZ / PASO["Esprintar"])
			_soldado.posar("l1a1_Correr")
		Estado.CUBIERTO:
			_espera = randf_range(CAMBIA_DE_PUNTERIA.x, CAMBIA_DE_PUNTERIA.y)
			_soldado.mover("Agachado", 1.0)
			_soldado.posar("l1a1_Bajo")
		Estado.ASOMADO:
			_soldado.mover("Quieto", 1.0)
			_soldado.posar("l1a1_Apuntar")
			_quedan = randi_range(TIROS.x, TIROS.y)
			_espera = randf_range(0.7, 1.1)


func _disparar(meta: Vector3) -> void:
	_soldado.sacudir()
	cartuchos -= 1
	_quedan -= 1
	_tirados += 1
	var boca := _soldado.punto_del_arma("l1a1", _boca)
	var corre := Vector2.from_angle(randf() * TAU) * ERROR * clampf(boca.distance_to(meta) / 30.0, 0.75, 1.5) * sqrt(randf())
	ataque.tiro_nuestro(self, boca, _desviar(boca, meta, corre), _tirados % TRAZADOR == 0)


# --- Que le peguen

func herir(cuanto: float) -> void:
	if herido():
		return
	vida -= cuanto
	_soldado.sacudir()
	if estado == Estado.ASOMADO and (vida <= 0.0 or randf() < SE_CUBRE):
		_pasar_a(Estado.CUBIERTO)
	if vida <= 0.0 and mortal:
		_caer()
	elif vida <= 0.0:
		vida = VIDA * 0.5
		_herido = SEGUNDOS_HERIDO
		if estado == Estado.CUBIERTO and not _mag:
			_soldado.quejarse([["HeridoSeSienta"], ["HeridoSentado", 0.0]])
		grita.emit(self, "herido")


## No se levanta más.
func _caer() -> void:
	_desplomar(Vector3(randf_range(-0.6, 0.6), 0, randf_range(0.8, 1.6)))
	_pasar_a(Estado.CAIDO)
