class_name Britanico
extends Infante
## Un soldado británico: corre de roca en roca, se agacha atrás, se asoma, tira y vuelve a esconderse.
## Decide solo cuándo tirar y cuándo cubrirse. A dónde va, a quién le tira y cuándo le toca avanzar lo decide Ataque.

signal cayo(quien: Britanico)
## Una bala le pasó cerca.
signal susto
## Le dieron y sigue vivo.
signal herido(quien: Britanico)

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
## Cuántos tiros antes de cambiar el cargador, y cuánto tarda.
const CARGADOR := 20
const SEGUNDOS_RECARGA := 3.3
## Los que se tiran cuerpo a tierra, si desde el pasto igual ven a quién tirarle.
const CUERPO_A_TIERRA := 0.4
const OJOS_EN_TIERRA := 0.36
## Con qué probabilidad, por segundo, tropieza subiendo.
const TROPIEZA := 0.10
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
var _en_tierra := false
var _cartuchos := randi_range(8, CARGADOR)
var _recargando := 0.0
## Cuánto se agacha para correr, y para qué lado se asoma: cada uno lo suyo.
var _agachado_al_correr := randf_range(0.05, 0.42)
var _asoma := randf_range(0.08, 0.2) * (1.0 if randf() < 0.5 else -1.0)
var _asustado := 0.0


func _init() -> void:
	super()
	collision_layer = CAPA
	brio = randf_range(0.8, 1.02)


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
	_asustado = move_toward(_asustado, 0.0, delta * 0.7)
	_soldado.punteria().encogido = _encogido()
	match estado:
		Estado.CORRE:
			_correr(delta)
			if corriendo() and _va > 3.0 and randf() < TROPIEZA * delta:
				_va = 1.4
				_soldado.golpear(Vector3(randf_range(5.0, 7.0), randf_range(-2.5, 2.5), randf_range(-2.5, 2.5)))
		Estado.CUBIERTO: _esconderse(delta)
		Estado.ASOMADO: _tirar(delta)
	_pisar_el_suelo(delta)


func _encogido() -> float:
	match estado:
		Estado.CORRE: return _agachado_al_correr + _asustado * 0.3
		Estado.CUBIERTO: return 0.0 if _en_tierra else 0.32 + _asustado * 0.4
	return 0.0


func _esconderse(delta: float) -> void:
	_acomodar_pies(_blanco() - global_position, delta)
	_buscar(delta)
	if _recargando > 0.0:
		_recargando -= delta
		if _recargando <= 0.0:
			_cartuchos = CARGADOR
			_soldado.posar("l1a1_Tierra" if _en_tierra else "l1a1_Bajo")
		return
	if _cartuchos <= 0:
		_recargando = SEGUNDOS_RECARGA
		_soldado.posar("l1a1_TierraRecargar" if _en_tierra else "l1a1_Recargar")
		return
	if _espera <= 0.0:
		if ataque.pedir_turno(self):
			_pasar_a(Estado.ASOMADO)
		else:
			_espera = randf_range(0.3, 0.9)


## Para girar en el lugar mueve los pies: no da vueltas como una estatua.
func _acomodar_pies(hacia: Vector3, delta: float) -> void:
	if _en_tierra:
		_girar(hacia, delta, 2.0)
		return
	var falta := absf(angle_difference(rotation.y, atan2(-hacia.x, -hacia.z)))
	_girar(hacia, delta, 3.5)
	_soldado.mover("AgachadoCaminar" if falta > 0.2 else "Agachado", 0.9)


func _tirar(delta: float) -> void:
	_girar(_blanco() - global_position, delta, 5.0)
	_soldado.punteria().mirada = Vector2.ZERO
	var ojos := global_position + Vector3.UP * _altura_ojos()
	_apuntar(ojos, _blanco())
	if _espera > 0.0:
		return
	if _quedan == 0 or not ataque.se_ve(ojos, _blanco()):
		_pasar_a(Estado.CUBIERTO)
		return
	_disparar()
	_quedan -= 1
	_cartuchos -= 1
	if _cartuchos <= 0:
		_quedan = 0
	_espera = randf_range(CADENCIA.x, CADENCIA.y)


func _blanco() -> Vector3:
	return objetivo.call("pecho")


func _altura_ojos() -> float:
	return OJOS_EN_TIERRA if _en_tierra else OJOS_PARADO if _parado_para_tirar else OJOS_AGACHADO


func _pasar_a(nuevo: Estado) -> void:
	if estado == Estado.ASOMADO:
		ataque.soltar_turno(self)
	super(nuevo)
	_soldado.apuntar_a(0.0)
	_soldado.punteria().ladeo = 0.0
	match estado:
		Estado.CORRE:
			_en_tierra = false
			_recargando = 0.0
			_soldado.punteria().mirada = Vector2.ZERO
			_soldado.mover("Esprintar", 0.4)
			_soldado.posar("l1a1_Correr")
		Estado.CUBIERTO:
			_espera = randf_range(ESCONDIDO.x, ESCONDIDO.y)
			# Cuando frena, el cuerpo se le va para adelante
			if _va > 2.0:
				_soldado.golpear(Vector3(3.5, randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)))
			_va = 0.0
			_soldado.mover("Tierra" if _en_tierra else "Agachado", 1.0)
			_soldado.posar("l1a1_Tierra" if _en_tierra else "l1a1_Bajo")
		Estado.ASOMADO:
			_en_tierra = (_en_tierra or randf() < CUERPO_A_TIERRA) and ataque.se_ve(global_position + Vector3.UP * OJOS_EN_TIERRA, _blanco())
			# Si agachado ya lo ve, a veces igual se para: de pie se lo distingue contra la bengala
			_parado_para_tirar = randf() < TIRA_PARADO or not ataque.se_ve(global_position + Vector3.UP * OJOS_AGACHADO, _blanco())
			_soldado.mover("Tierra" if _en_tierra else "Quieto" if _parado_para_tirar else "Agachado", 1.0)
			_soldado.posar("l1a1_Tierra" if _en_tierra else "l1a1_Apuntar")
			if not _en_tierra:
				_soldado.punteria().ladeo = _asoma
			_quedan = randi_range(TIROS.x, TIROS.y)
			_espera = randf_range(0.55, 0.9)
	_poner_alto(0.55 if _en_tierra else 1.05 if estado == Estado.ASOMADO and not _parado_para_tirar else ALTO[estado])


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
	var hacia := (global_position - desde) * Vector3(1, 0, 1)
	if vida <= 0.0:
		_caer(hacia.normalized() * clampf(cuanto / 60.0, 1.0, 2.6))
		return
	_sacudon(hacia, 11.0)
	_asustado = 1.0
	herido.emit(self)
	if estado == Estado.ASOMADO and not fijo:
		_pasar_a(Estado.CUBIERTO)


## Una bala le pasó cerca: se agacha.
func asustar() -> void:
	if fijo:
		susto.emit()
		return
	_asustado = 1.0
	_soldado.golpear(Vector3(randf_range(1.5, 3.5), randf_range(-1.5, 1.5), 0))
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


## empuje: hacia dónde lo tira el golpe.
func _caer(empuje: Vector3) -> void:
	if estado == Estado.ASOMADO:
		ataque.soltar_turno(self)
	_desplomar(empuje)
	estado = Estado.CAIDO
	collision_layer = 0
	for malla: MeshInstance3D in _soldado.find_children("*", "MeshInstance3D", true, false):
		malla.material_overlay = null
	cayo.emit(self)
