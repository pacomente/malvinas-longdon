class_name Televisor
extends Interactuable
## Tele en blanco y negro con antena de dos varillas. Se agarra con E y se gira hasta encontrar la señal.
## La imagen no se ve: lo que cuenta el partido es la luz en las caras y el sonido.

signal agarrada
signal sintonizada

## Hacia dónde apunta la antena cuando se ve bien, y cuánto se puede errar (radianes).
const MEJOR_ANGULO := 0.72
const MARGEN := 0.34
const TOPE := 1.35
const SENAL_BUENA := 0.9
## Segundos que hay que dejarla quieta en el punto justo.
const SOSTENER := 1.1
const SENSIBILIDAD_MOUSE := 0.0024
const GIRO_POR_SEGUNDO := 0.9

@export var antena: Node3D
@export var vidrio: MeshInstance3D

var habilitada := false
var acomodando := false
## Calidad de la imagen: 0 lluvia, 1 perfecta.
var senal := 0.0
var _angulo := -0.75
var _sostenida := 0.0
var _toma := 1.0
var _cambio := 0.0
var _euforia := 0.0
var _volumen := 1.0
var _material := ShaderMaterial.new()

@onready var _luz: SpotLight3D = $Luz
@onready var _estadio: AudioStreamPlayer3D = $Estadio
@onready var _estatica: AudioStreamPlayer3D = $Estatica
@onready var _gol: AudioStreamPlayer3D = $Gol


func _ready() -> void:
	_material.shader = preload("res://shaders/tele.gdshader")
	vidrio.material_override = _material
	antena.rotation.y = _angulo


func texto() -> String:
	return "Acomodar la antena" if habilitada else ""


func usar() -> void:
	if habilitada:
		habilitada = false
		agarrada.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if acomodando and evento is InputEventMouseMotion:
		girar((evento as InputEventMouseMotion).relative.x * SENSIBILIDAD_MOUSE)


func girar(cuanto: float) -> void:
	_angulo = clampf(_angulo + cuanto, -TOPE, TOPE)


func _process(delta: float) -> void:
	if acomodando:
		girar((Input.get_axis("izquierda", "derecha") + Input.get_axis("mirar_izquierda", "mirar_derecha")) * GIRO_POR_SEGUNDO * delta)
	antena.rotation.y = lerp_angle(antena.rotation.y, _angulo, 1.0 - exp(-14.0 * delta))
	var error := (_angulo - MEJOR_ANGULO) / MARGEN
	senal = move_toward(senal, exp(-error * error), 2.5 * delta)
	_sostener(delta)
	_iluminar(delta)
	_estadio.volume_linear = (0.05 + 0.75 * senal) * _volumen
	_estatica.volume_linear = 0.32 * (1.0 - senal) * _volumen


func _sostener(delta: float) -> void:
	if not acomodando:
		return
	_sostenida = _sostenida + delta if senal > SENAL_BUENA else 0.0
	if _sostenida > SOSTENER:
		acomodando = false
		sintonizada.emit()


## La luz cambia de golpe con cada toma, como en una transmisión. Sin señal, tiembla.
func _iluminar(delta: float) -> void:
	_cambio -= delta
	if _cambio <= 0.0:
		_toma = randf_range(0.65, 1.15)
		_cambio = randf_range(1.4, 4.0) if _euforia == 0.0 else randf_range(0.25, 0.9)
	var brillo := _toma + 0.06 * sin(Time.get_ticks_msec() * 0.004) + 0.35 * _euforia
	_material.set_shader_parameter("senal", senal)
	_material.set_shader_parameter("brillo", brillo)
	_luz.light_energy = 3.4 * lerpf(0.55 + 0.25 * randf(), brillo, senal)


## Baja el volumen mientras se habla.
func bajar(si: bool) -> void:
	create_tween().tween_property(self, "_volumen", 0.4 if si else 1.0, 0.6)


## Se apaga de a poco, al terminar la escena.
func callar() -> void:
	create_tween().tween_property(self, "_volumen", 0.0, 1.5)
	create_tween().tween_property(_gol, "volume_db", -60.0, 1.5)


## Estalla el estadio y las tomas cambian rápido.
func gritar_gol() -> void:
	_euforia = 1.0
	_cambio = 0.0
	_gol.play()
	create_tween().tween_property(self, "_euforia", 0.0, 9.0)
