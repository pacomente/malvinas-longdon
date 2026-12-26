extends Node
## Ajuste adaptativo de resolución 3D con recuperación gradual.
## La interfaz 2D conserva su resolución y nitidez.

const FPS_BAJO := 54.0
const FPS_ALTO := 59.0
const ESCALA_MINIMA := 0.70
const ESCALA_MAXIMA := 1.0
const PASO_BAJADA := 0.05
const PASO_RECUPERACION := 0.025
const ESPERA_INICIAL := 5.0
const VENTANA_MEDICION := 3.0

var _inicio := 0.0
var _tiempo_medicion := 0.0
var _cuadros := 0


func _ready() -> void:
	_inicio = 0.0
	_tiempo_medicion = 0.0
	_cuadros = 0


func _process(delta: float) -> void:
	_inicio += delta
	if _inicio < ESPERA_INICIAL:
		return

	_tiempo_medicion += delta
	_cuadros += 1
	if _tiempo_medicion < VENTANA_MEDICION:
		return

	var fps := float(_cuadros) / _tiempo_medicion
	_ajustar_escala(fps)
	_tiempo_medicion = 0.0
	_cuadros = 0


func _ajustar_escala(fps: float) -> void:
	var ventana := get_viewport()
	var escala := ventana.scaling_3d_scale

	if fps < FPS_BAJO and escala > ESCALA_MINIMA:
		escala = maxf(ESCALA_MINIMA, escala - PASO_BAJADA)
	elif fps > FPS_ALTO and escala < ESCALA_MAXIMA:
		escala = minf(ESCALA_MAXIMA, escala + PASO_RECUPERACION)
	else:
		return

	ventana.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	ventana.scaling_3d_scale = escala
