class_name Pozo
extends Capitulo
## Los días antes del ataque: tres momentos en el pozo de Longdon, entre mayo y el 11 de junio.
## La promesa del oficial, el hambre y el agua, y la última tarde.

const SIGUE := "res://escenas/contraataque.tscn"
const VISTA := 900.0
const DIAS: Array[String] = ["Monte Longdon, mayo de 1982", "Veinte días después", "11 de junio de 1982, a la tarde"]
const EL_POZO := Vector3(0, -0.5, 0.1)
const GUARDIA := 14.0
const JARROS := 4
## Cuánto tapa el agua, en metros sobre el fondo del pozo.
const AGUA := 0.15

@export var suelo: Material
@export var roca: Material
@export var pisadas: AudioStream

## 1, 2 o 3.
var dia := 0
var jarros := 0
var terminado := false

var _gesto: Gesto

@onready var _beto: Caminante = $Beto
@onready var _ramon: Caminante = $Ramon
@onready var _sosa: Caminante = $Sosa
@onready var _oficial: Caminante = $Oficial
@onready var _agua: MeshInstance3D = $Agua
@onready var _luz: DirectionalLight3D = $Claridad
@onready var _aire: Environment = ($Ambiente as WorldEnvironment).environment


func _ready() -> void:
	preparar([[Vector3(-7, 0, 0), Vector3(1, 40, 24)], [Vector3(7, 0, 0), Vector3(1, 40, 24)], [Vector3(0, 0, 7), Vector3(24, 40, 1)], [Vector3(0, 0, -6), Vector3(24, 40, 1)]] as Array[Array])
	Terreno.vestir($Monte, suelo, roca, pisadas)
	for c: Caminante in [_beto, _ramon, _sosa, _oficial]:
		_dialogo.lugares[c.nombre] = c
	_agua.hide()
	$Lata.hide()
	for i in 2:
		await get_tree().physics_frame
	_jugador.libre = false
	_jugador.camara().near = 0.05
	_jugador.camara().far = VISTA
	if has_meta("quieto"):
		return
	await _primer_dia()
	await _segundo_dia()
	await _ultima_tarde()


# --- Lo que usan los tres

func _preparar_dia(cual: int) -> void:
	dia = cual
	_jugador.global_position = EL_POZO
	_jugador.velocity = Vector3.ZERO
	_jugador.reset_physics_interpolation()
	_jugador.orientar(Basis.looking_at(Vector3(0, -0.05, 1)))
	_beto.poner_en(Vector3(-1.15, 0, 2.35), deg_to_rad(-60.0))
	_beto.sentarse()
	_ramon.poner_en(Vector3(1.15, 0, 2.5), deg_to_rad(55.0))
	_ramon.sentarse()
	for c: Caminante in [_sosa, _oficial]:
		c.visible = c == (_oficial if cual == 1 else _sosa) and cual != 2
	_agua.visible = cual == 2
	$Lata.visible = cual == 2
	match cual:
		1:
			_oficial.poner_en(Vector3(0.1, 0, 4.3), 0.0)
			_oficial.sin_fusil = true
			_oficial.quieto()
		2:
			_agua.position.y = _fondo() + AGUA
			($Lata as Node3D).position = Vector3(0.05, _beto.suelo_en(Vector3(0.05, 0, 2.6)) + 0.06, 2.6)
			_aire.background_energy_multiplier = 0.85
			_aire.ambient_light_energy = 0.62
			_aire.fog_density = 0.01
			_luz.light_energy = 0.25
			($Lluvia as Nieve).seguir(_jugador.camara())
			Sonidos.bucle(&"llovizna", 3.0)
		3:
			Sonidos.parar(&"llovizna", 2.0)
			$Lluvia.hide()
			_sosa.poner_en(Vector3(0.1, 0, 4.2), 0.0)
			_sosa.quieto()
			_aire.background_energy_multiplier = 0.55
			_aire.ambient_light_energy = 0.34
			_aire.fog_density = 0.006
			_aire.fog_light_color = Color(0.33, 0.32, 0.29)
			_luz.light_energy = 1.1
			_luz.light_color = Color(1.0, 0.62, 0.42)
			_luz.rotation_degrees = Vector3(-9, 118, 0)


func _abrir(cual: int) -> void:
	_preparar_dia(cual)
	_pantalla.mostrar_titulo(DIAS[cual - 1])
	await _esperar(3.0)
	await _pantalla.abrir_telon(2.5)


func _cerrar() -> void:
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	await _esperar(1.2)
	await _pantalla.cerrar_telon(3.0)
	await _esperar(1.0)


func _fondo() -> float:
	return _beto.suelo_en(Vector3.ZERO)


func _decir(id: String) -> void:
	_dialogo.empezar(id)
	while _dialogo.activo():
		await get_tree().process_frame


## Un cartel de E en ese lugar. Se puede esperar con await _gesto.hecho.
func _ofrecer(cartel: String, donde: Vector3, medida: Vector3) -> void:
	_gesto = Gesto.new()
	_gesto.cartel = cartel
	_gesto.habilitado = true
	_gesto.collision_layer = 2
	_gesto.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	_gesto.add_child(forma)
	add_child(_gesto)
	_gesto.global_position = donde


func _mirar(a_quien: Node3D, alto: float) -> void:
	_jugador.girar_hacia(a_quien.global_position + Vector3.UP * alto)


# --- Mayo: "esto ya está ganado"

func _primer_dia() -> void:
	Sonidos.bucle(&"viento_fuerte", 3.0)
	await _abrir(1)
	_mirar(_oficial, 1.5)
	await _decir("ganado_1")
	_oficial.ir_por(PackedVector3Array([Vector3(1.5, 0, 5.6), Vector3(6.5, 0, 9.0), Vector3(14, 0, 11.0)]), 1.2)
	await _esperar(1.0)
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Hacé tu guardia: mirá para el valle")
	# La guardia corre solo si mira hacia abajo, por donde podrían venir
	var falta := GUARDIA
	while falta > 0.0:
		await get_tree().physics_frame
		if -_jugador.global_basis.z.z < -0.5:
			falta -= get_physics_process_delta_time()
	_pantalla.mostrar_objetivo("")
	await _decir("guardia_1")
	await _cerrar()


# --- Veinte días después: el agua, la lata y la carta

func _segundo_dia() -> void:
	await _abrir(2)
	_mirar(_ramon, 0.7)
	await _decir("agua_1")
	_jugador.libre = true
	_pantalla.mostrar_objetivo("Sacá el agua del pozo")
	_ofrecer("Sacar agua con el jarro", Vector3(0, _fondo() + 0.1, 0), Vector3(2.4, 0.3, 2.4))
	while jarros < JARROS:
		await _gesto.hecho
		jarros += 1
		_gesto.habilitado = false
		var t := create_tween()
		t.tween_property(_agua, "position:y", _fondo() + AGUA * (1.0 - jarros / float(JARROS)) - 0.01, 0.9)
		await t.finished
		_gesto.habilitado = jarros < JARROS
	_gesto.queue_free()
	_agua.hide()
	_jugador.libre = false
	_pantalla.mostrar_objetivo("")
	_mirar(_beto, 0.7)
	await _decir("lata_1")
	_dialogo.elegida.connect(func(cual: int) -> void: Decisiones.guardar(Decisiones.LA_LATA, ["Iguales", "Ramon", "Manana"][cual]), CONNECT_ONE_SHOT)
	await _decir("reparte_1")
	$Lata.hide()
	await _esperar(1.5)
	_jugador.girar_hacia(_jugador.global_position + Vector3(0, 0.75, 0.7))
	await _decir("carta_1")
	await _esperar(1.0)
	_mirar(_ramon, 0.7)
	await _decir("carta_6")
	await _cerrar()


# --- La última tarde

func _ultima_tarde() -> void:
	await _abrir(3)
	_mirar(_sosa, 1.5)
	await _decir("once_1")
	_sosa.ir_por(PackedVector3Array([Vector3(-1.8, 0, 5.4), Vector3(-6.5, 0, 6.0), Vector3(-14, 0, 5.0)]), 1.2)
	await _esperar(2.0)
	_mirar(_ramon, 0.7)
	await _decir("once_4")
	_jugador.girar_hacia(Vector3(0, -3, -60))
	create_tween().tween_property(_aire, "background_energy_multiplier", 0.03, 7.0)
	create_tween().tween_property(_aire, "ambient_light_energy", 0.05, 7.0)
	create_tween().tween_property(_luz, "light_energy", 0.0, 6.0)
	await _esperar(6.0)
	await _pantalla.cerrar_telon(3.0)
	terminado = true
	_jugador.libre = false
	Sonidos.parar(&"viento_fuerte", 2.0)
	await _esperar(1.5)
	Sonidos.tocar(&"explosion_lejos")
	_pantalla.mostrar_titulo("Esa noche subieron.")
	await _esperar(3.5)
	_pantalla.mostrar_final("Seguir: el contraataque", SIGUE)


func _exit_tree() -> void:
	Sonidos.callar()
