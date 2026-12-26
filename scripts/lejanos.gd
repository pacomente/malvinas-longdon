class_name Lejanos
extends Node3D
## La pelea de las posiciones de al lado: británicos que suben corriendo por los costados del monte, se tiran a tierra, contestan el fuego y caen.
## Están afuera de donde llega Martín. No le tiran ni cuentan para la oleada.

const CUANTOS := 9
const CORREN := 4.4
## A cuántos metros a cada costado y entre qué profundidades suben.
const COSTADO := Vector2(33, 52)
const DESDE := Vector2(-88, -66)
const HASTA := Vector2(-40, -24)
const DESCANSAN := Vector2(1.5, 4.5)
const TRAMO := Vector2(6, 15)
## De cada cuántos tramos, uno cae.
const CAE := 0.22

var ataque: Ataque
var efectos: EfectosTiro


func _ready() -> void:
	for i in CUANTOS:
		_mandar(randf_range(0.0, 9.0), randf_range(0.0, 0.6))


## Uno que sube, se cubre, tira y sigue, hasta que cae o llega. Después sale otro de abajo.
func _mandar(demora: float, avanzado: float) -> void:
	await _esperar(demora)
	var cuerpo := Britanico.MODELO.instantiate()
	cuerpo.set_script(preload("res://scripts/soldado.gd"))
	cuerpo.set("arma_inicial", "l1a1")
	var soldado := cuerpo as Soldado
	add_child(soldado)
	var lado: float = [-1, 1].pick_random()
	var meta := Vector3(lado * randf_range(COSTADO.x, COSTADO.y), 0, randf_range(HASTA.x, HASTA.y))
	var aqui := Vector3(meta.x + randf_range(-9, 9), 0, randf_range(DESDE.x, DESDE.y)).lerp(meta, avanzado)
	soldado.global_position = _apoyar(aqui)
	while aqui.z < meta.z - 1.0:
		var paso := (meta - aqui).limit_length(randf_range(TRAMO.x, TRAMO.y)).rotated(Vector3.UP, randf_range(-0.35, 0.35))
		var va := _apoyar(aqui + paso)
		soldado.rotation.y = atan2(paso.x, paso.z)
		soldado.mover("Esprintar", CORREN / Infante.PASO["Esprintar"])
		soldado.posar("l1a1_Correr")
		var t := create_tween()
		t.tween_method(func(k: float) -> void: soldado.global_position = _apoyar(aqui.lerp(aqui + paso, k)), 0.0, 1.0, paso.length() / CORREN)
		await t.finished
		aqui = Vector3(va.x, 0, va.z)
		if randf() < CAE:
			break
		soldado.mover("Agachado", 1.0)
		soldado.posar("l1a1_Apuntar")
		for i in randi_range(1, 4):
			await _esperar(randf_range(DESCANSAN.x, DESCANSAN.y) / 3.0)
			_tirar(soldado, lado)
	soldado.caer(["CaerAtras", "CaerAdelante"].pick_random())
	await _esperar(14.0)
	soldado.queue_free()
	_mandar(randf_range(0.5, 5.0), 0.0)


func _tirar(soldado: Soldado, lado: float) -> void:
	soldado.sacudir()
	var boca := soldado.global_position + Vector3.UP * 1.0
	var arriba := Vector3(lado * randf_range(38, 60), randf_range(1.0, 5.0), randf_range(-4, 6))
	Sonidos.disparo_fal(boca)
	efectos.trazadora(boca, arriba, Ataque.COLOR_TRAZADORA)


func _apoyar(donde: Vector3) -> Vector3:
	return Vector3(donde.x, ataque.suelo_en(donde), donde.z)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
