class_name Britanico
extends Infante
## Un soldado británico: corre de roca en roca, se agacha atrás, se asoma, tira y vuelve a esconderse.
## Decide solo cuándo tirar y cuándo cubrirse. A dónde va, a quién le tira y cuándo le toca avanzar lo decide Ataque.

signal cayo(quien: Britanico)
## Una bala le pasó cerca.
signal susto

const MODELO: PackedScene = preload("res://assets/modelos/britanico.glb")
const SILUETA: Shader = preload("res://shaders/silueta.gdshader")
## Capa de choque de los británicos: las balas de Martín la ven, y ellos entre sí no.
const CAPA := 16
const TIRO_AL_CUERPO := 60.0
const TIRO_A_LA_CABEZA := 200.0
const CULATAZO := 100.0
const CADENCIA := Vector2(0.24, 0.55)
const TIRA_PARADO := 0.6
const TIROS := Vector2i(3, 7)
const ESCONDIDO := Vector2(0.5, 1.6)
## Los primeros tiros de cada uno siempre pasan de largo: dan tiempo a reaccionar.
const ERRADOS := 2
## Metros que puede errar a 30 m: al empezar a tirar y cuando ya afinó.
const ERROR := Vector2(1.5, 0.62)
const TIROS_PARA_AFINAR := 6.0
const DANO := Vector2(11, 18)
## Uno de cada tantos tiros es trazador.
const TRAZADOR := 2

## Con quién avanza: mientras uno corre, el otro tira.
var companero: Britanico
## Hacia qué lado rodea: -1, 0 o 1.
var flanco := 0
## Atiende la ametralladora: no se mueve de ahí ni tira con el fusil.
var fijo := false
## A quién le tira: Martín o uno de sus compañeros.
var objetivo: CharacterBody3D

static var _contorno: ShaderMaterial

var _tirados := 0
var _parado_para_tirar := true


func _init() -> void:
	super()
	collision_layer = CAPA


func _ready() -> void:
	if not objetivo:
		objetivo = ataque.martin
	_vestir(MODELO)
	if not _contorno:
		_contorno = ShaderMaterial.new()
		_contorno.shader = SILUETA
	for malla: MeshInstance3D in _soldado.find_children("*", "MeshInstance3D", true, false):
		malla.material_overlay = _contorno
	_espera = randf_range(ESCONDIDO.x, ESCONDIDO.y)


# --- Cada paso

func _physics_process(delta: float) -> void:
	if not vivo():
		return
	if fijo:
		_girar(_blanco() - global_position, delta, 5.0)
		return
	_espera -= delta
	match estado:
		Estado.CORRE: _correr(delta)
		Estado.CUBIERTO: _esconderse(delta)
		Estado.ASOMADO: _tirar(delta)
	_pisar_el_suelo(delta)


func _esconderse(delta: float) -> void:
	_girar(_blanco() - global_position, delta, 5.0)
	if _espera <= 0.0:
		if ataque.pedir_turno(self):
			_pasar_a(Estado.ASOMADO)
		else:
			_espera = randf_range(0.3, 0.9)


func _tirar(delta: float) -> void:
	_girar(_blanco() - global_position, delta, 8.0)
	var ojos := global_position + Vector3.UP * _altura_ojos()
	_apuntar(ojos, _blanco())
	if _espera > 0.0:
		return
	if _quedan == 0 or not ataque.se_ve(ojos, _blanco()):
		_pasar_a(Estado.CUBIERTO)
		return
	_disparar()
	_quedan -= 1
	_espera = randf_range(CADENCIA.x, CADENCIA.y)


func _blanco() -> Vector3:
	return objetivo.call("pecho")


func _altura_ojos() -> float:
	return OJOS_PARADO if _parado_para_tirar else OJOS_AGACHADO


func _pasar_a(nuevo: Estado) -> void:
	if estado == Estado.ASOMADO:
		ataque.soltar_turno(self)
	super(nuevo)
	_soldado.apuntar_a(0.0)
	match estado:
		Estado.CORRE:
			_soldado.mover("Esprintar", RAPIDEZ / PASO["Esprintar"])
			_soldado.posar("l1a1_Correr")
		Estado.CUBIERTO:
			_espera = randf_range(ESCONDIDO.x, ESCONDIDO.y)
			_soldado.mover("Agachado", 1.0)
			_soldado.posar("l1a1_Bajo")
		Estado.ASOMADO:
			# Si agachado ya lo ve, a veces igual se para: de pie se lo distingue contra la bengala
			_parado_para_tirar = randf() < TIRA_PARADO or not ataque.se_ve(global_position + Vector3.UP * OJOS_AGACHADO, _blanco())
			_soldado.mover("Quieto" if _parado_para_tirar else "Agachado", 1.0)
			_soldado.posar("l1a1_Apuntar")
			_quedan = randi_range(TIROS.x, TIROS.y)
			_espera = randf_range(0.55, 0.9)
	_poner_alto(1.05 if estado == Estado.ASOMADO and not _parado_para_tirar else ALTO[estado])


# --- Tirar

func _disparar() -> void:
	_soldado.sacudir()
	var boca := _soldado.punto_del_arma("l1a1", _boca)
	var meta := _blanco()
	var lejos := boca.distance_to(meta)
	var error := lerpf(ERROR.x, ERROR.y, minf(_tirados / TIROS_PARA_AFINAR, 1.0)) * clampf(lejos / 30.0, 0.35, 1.6) * ataque.dificultad_de(objetivo)
	var corre := Vector2.from_angle(randf() * TAU) * error * sqrt(randf())
	if _tirados < ERRADOS:
		corre = Vector2([-1, 1].pick_random() * randf_range(0.7, 1.5), randf_range(0.1, 0.8))
	_tirados += 1
	ataque.tiro_de(self, boca, _desviar(boca, meta, corre), _tirados % TRAZADOR == 0)


# --- Que le peguen

## Un tiro de Martín o de un compañero.
func recibir(punto: Vector3, desde := ataque.blanco()) -> void:
	var arriba := punto.y - global_position.y > (_forma.shape as CapsuleShape3D).height - 0.27
	lastimar(TIRO_A_LA_CABEZA if arriba else TIRO_AL_CUERPO, desde)


func lastimar(cuanto: float, desde: Vector3) -> void:
	if not vivo():
		return
	vida -= cuanto
	_soldado.sacudir()
	if vida <= 0.0:
		_caer(desde)
	elif estado == Estado.ASOMADO and not fijo:
		_pasar_a(Estado.CUBIERTO)


## Una bala le pasó cerca: se agacha.
func asustar() -> void:
	if fijo:
		susto.emit()
		return
	if estado == Estado.ASOMADO:
		_pasar_a(Estado.CUBIERTO)


## Agachado atrás de la ametralladora, con la cara en la mira.
func al_arma() -> void:
	estado = Estado.ASOMADO
	_soldado.mover("Agachado", 1.0)
	_soldado.posar("l1a1_Apuntar")
	_soldado.poner_arma("nada")
	_poner_alto(1.1)


func cubrirse() -> void:
	estado = Estado.CUBIERTO
	_soldado.posar("l1a1_Bajo")
	_poner_alto(0.8)


## Ya cayó del todo: queda quieto y no gasta más.
func aquietarse() -> void:
	_soldado.process_mode = Node.PROCESS_MODE_DISABLED
	set_physics_process(false)


func _caer(desde: Vector3) -> void:
	var corria := corriendo()
	if estado == Estado.ASOMADO:
		ataque.soltar_turno(self)
	estado = Estado.CAIDO
	collision_layer = 0
	for malla: MeshInstance3D in _soldado.find_children("*", "MeshInstance3D", true, false):
		malla.material_overlay = null
	_soldado.caer("CaerAdelante" if corria or randf() < 0.35 else "CaerAtras")
	# Queda acostado siguiendo la pendiente
	var normal := ataque.pendiente_en(global_position)
	var hacia := desde - global_position if not corria else -global_basis.z
	hacia = hacia - normal * hacia.dot(normal)
	if hacia.length() < 0.05:  # La explosión fue justo encima: cae para donde miraba
		hacia = -global_basis.z - normal * -global_basis.z.dot(normal)
	hacia = hacia.normalized()
	var tirado := Basis.looking_at(hacia, normal)
	var t := create_tween().set_parallel()
	t.tween_property(self, "quaternion", tirado.get_rotation_quaternion(), 0.8).set_ease(Tween.EASE_IN)
	t.tween_property(self, "global_position:y", ataque.suelo_en(global_position), 0.3)
	cayo.emit(self)
