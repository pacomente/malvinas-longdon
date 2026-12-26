class_name Contraluz
extends Node
## El aire de la ladera, cargado de humo y garúa: la bengala lo aclara desde atrás.
## Lo que está cerca queda oscuro y nítido y lo de atrás se vuelve claro, así los británicos se recortan sin pintarles un borde.

## Desde qué distancia aclara, hasta dónde, y cuánto tapa al final.
const DESDE := 7.0
const HASTA := 48.0
const TAPA := 0.6
const CURVA := 0.7
const CON_BENGALA := Color(0.16, 0.19, 0.235)
const PRENDE := 3.0

var aire: Environment

var _oscuro: Color
var _luz := 0.0


func _ready() -> void:
	_oscuro = aire.fog_light_color
	aire.fog_mode = Environment.FOG_MODE_DEPTH
	aire.fog_depth_begin = DESDE
	aire.fog_depth_end = HASTA
	aire.fog_depth_curve = CURVA
	aire.fog_density = TAPA


func _process(delta: float) -> void:
	_luz = move_toward(_luz, Bengala.alumbrando(), delta * PRENDE)
	aire.fog_light_color = _oscuro.lerp(CON_BENGALA, _luz)
