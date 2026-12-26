class_name NidoMag
extends Node3D
## Una ametralladora británica en su nido: barre a ráfagas y se calla para cambiar la cinta. Ese es el momento de correr.
## La atienden dos: si cae el tirador, lo reemplaza el otro. Si las balas le pasan cerca, agacha la cabeza un rato.

signal callado

const RAFAGAS := Vector2i(2, 4)
const ENTRE_RAFAGAS := 0.35
const DESCANSO := Vector2(2.8, 4.6)
const SEGUNDOS_RAFAGA := 1.35
## Metros que erra a 30 m, al empezar la ráfaga y al terminarla: va corrigiendo.
const ERROR := Vector2(4.2, 2.3)
## Cada tanto barre a los compañeros aunque vea a Martín.
const TIRA_A_LOS_OTROS := 0.45
const SE_AGACHA := 1.8
const RELEVO := 4.0
const BOCA := Vector3(0, 0.62, -0.75)
const TRAZADOR := 2

var ataque: Ataque
var sirvientes: Array[Britanico] = []
var activo := false

var _tirador: Britanico
var _agachado := 0.0
var _tiros := 0
var _arma: Node3D


## Deja la ametralladora en ese lugar, mirando hacia allá.
func preparar(con: Ataque, mira_a: Vector3) -> void:
	ataque = con
	look_at(Vector3(mira_a.x, global_position.y, mira_a.z))
	_arma = Ametralladora.pieza()
	_arma.rotation.y = PI
	_arma.position.y = BOCA.y - 0.09
	add_child(_arma)


## Pone a los dos y empieza a tirar.
func ocupar() -> void:
	for lado: float in [0.0, 0.75]:
		var b := ataque._aparecer(global_position + global_basis * Vector3(lado, 0, 0.5 + lado * 0.3), 0)
		b.global_position = global_position + global_basis * Vector3(lado, 0, 0.5 + lado * 0.3)
		b.reset_physics_interpolation()
		b.companero = b
		b.fijo = true
		b.susto.connect(_agacharse.bind(b))
		b.cayo.connect(_al_caer)
		sirvientes.append(b)
	ataque.bajas.emit(ataque.vivos.size())
	_tirador = sirvientes[0]
	_tirador.al_arma()
	activo = true
	_atender()


func vacio() -> bool:
	return sirvientes.all(func(b: Britanico) -> bool: return not is_instance_valid(b) or not b.vivo())


## Para volver a empezar.
func limpiar() -> void:
	activo = false
	sirvientes.clear()
	_tirador = null


## Saca el arma: la va a usar Martín.
func entregar() -> void:
	_arma.hide()


func _agacharse(quien: Britanico) -> void:
	if quien == _tirador:
		_agachado = SE_AGACHA
		_tirador.cubrirse()


func _al_caer(quien: Britanico) -> void:
	if quien != _tirador:
		return
	_tirador = null
	if vacio():
		activo = false
		callado.emit()
		return
	_agachado = RELEVO
	for b in sirvientes:
		if b.vivo():
			_tirador = b
			var t := b.create_tween()
			t.tween_property(b, "global_position", global_position + global_basis * Vector3(0, 0, 0.5), 1.2).set_delay(RELEVO - 1.4)


func _process(delta: float) -> void:
	if _agachado > 0.0:
		_agachado -= delta
		if _agachado <= 0.0 and _tirador and _tirador.vivo():
			_tirador.al_arma()


func _atender() -> void:
	while activo and is_inside_tree():
		for i in randi_range(RAFAGAS.x, RAFAGAS.y):
			while activo and (_agachado > 0.0 or not _hay_a_quien()):
				await _esperar(0.25)
			if not activo:
				return
			_rafaga()
			await _esperar(SEGUNDOS_RAFAGA + ENTRE_RAFAGAS)
		await _esperar(randf_range(DESCANSO.x, DESCANSO.y))


func _hay_a_quien() -> bool:
	return ataque.martin.en_pie()


func boca() -> Vector3:
	return global_transform * BOCA


func _rafaga() -> void:
	var blanco: CharacterBody3D = ataque.martin
	# Si a Martín lo tapa una piedra, le tira a los que sí ve
	if randf() < TIRA_A_LOS_OTROS or not ataque.se_ve(boca(), ataque.blanco()):
		var otros := ataque.companeros.filter(func(c: Companero) -> bool: return not c.herido() and ataque.se_ve(boca(), c.pecho()))
		if not otros.is_empty():
			blanco = otros.pick_random()
	var cual := {"tiro": 0}
	var lado: float = [-1.0, 1.0].pick_random()
	Sonidos.rafaga_mag(boca(), func() -> void:
		if not activo or _agachado > 0.0 or not is_instance_valid(blanco):
			return
		cual.tiro += 1
		_tiros += 1
		var meta: Vector3 = blanco.call("pecho")
		var lejos := clampf(boca().distance_to(meta) / 30.0, 0.5, 2.0)
		var error := lerpf(ERROR.x, ERROR.y, minf(cual.tiro / 9.0, 1.0)) * lejos * ataque.dificultad_de(blanco)
		var corre := Vector2(lado * error * randf_range(0.0, 1.0), randf_range(-0.35, 0.6) * error)
		look_at(Vector3(meta.x, global_position.y, meta.z))
		ataque.tiro_de(_tirador, boca(), Infante._desviar(boca(), meta, corre), _tiros % TRAZADOR == 0, false))


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
