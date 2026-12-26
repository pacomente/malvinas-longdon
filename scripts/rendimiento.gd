extends Node
## Objetivo: 60 cuadros por segundo. Si la placa de video no llega, primero saca los efectos que menos se notan y después baja un poco la resolución del 3D.
## Por debajo de cierto punto la imagen queda borrosa, y eso se ve peor que unos cuadros menos: de ahí no pasa.

const MINIMO_FPS := 57.0
const ESCALA_MINIMA := 0.72
const EFECTOS: Array[String] = ["ssil_enabled", "ssao_enabled"]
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
	if _cuadros / _tiempo < MINIMO_FPS and not _sacar_un_efecto():
		var ventana := get_viewport()
		if ventana.scaling_3d_scale > ESCALA_MINIMA:
			ventana.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			ventana.scaling_3d_scale = maxf(ventana.scaling_3d_scale - 0.07, ESCALA_MINIMA)
	_tiempo = 0.0
	_cuadros = 0


func _sacar_un_efecto() -> bool:
	var aire := get_viewport().find_world_3d().environment
	for efecto in EFECTOS:
		if aire and aire.get(efecto):
			aire.set(efecto, false)
			return true
	return false
