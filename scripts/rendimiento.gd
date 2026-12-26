extends Node
## Objetivo: 60 cuadros por segundo. Si la placa de video no llega, baja de a poco la resolución del 3D. Los textos no cambian.

const MINIMO_FPS := 57.0
const ESCALA_MINIMA := 0.5
const ESPERA := 2.0

var _tiempo := -4.0  # los primeros segundos de carga no cuentan
var _cuadros := 0


func _process(delta: float) -> void:
	_tiempo += delta
	if _tiempo <= 0.0:
		return
	_cuadros += 1
	if _tiempo < ESPERA:
		return
	var ventana := get_viewport()
	if _cuadros / _tiempo < MINIMO_FPS and ventana.scaling_3d_scale > ESCALA_MINIMA:
		ventana.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		ventana.scaling_3d_scale = maxf(ventana.scaling_3d_scale - 0.1, ESCALA_MINIMA)
	_tiempo = 0.0
	_cuadros = 0
