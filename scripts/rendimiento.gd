extends Node
## Objetivo: 60 cuadros por segundo. Si la placa de video no llega, primero saca los efectos que menos se notan y después baja un poco la resolución del 3D. Los textos no cambian.
## Por debajo de cierto punto la imagen queda borrosa, y eso se ve peor que unos cuadros menos: de ahí no pasa. Cuando sobra, la resolución vuelve de a poco.

const FPS_BAJO := 54.0
const FPS_ALTO := 59.0
const ESCALA_MINIMA := 0.72
const PASO_BAJADA := 0.07
const PASO_RECUPERACION := 0.025
## Los primeros segundos de carga no cuentan.
const ESPERA_INICIAL := 5.0
const VENTANA_MEDICION := 3.0
## Al bajar, no vuelve a probar esa resolución hasta que pase este rato: si no, la imagen iría y vendría sin parar.
const PACIENCIA := 45.0
const EFECTOS: Array[String] = ["ssil_enabled", "ssao_enabled"]

## Cuántas muestras por punto usa el vuelo para suavizar los bordes. Se elige antes de despegar y no se toca en el aire: cambiarlo obliga a la placa a
## preparar todos los materiales otra vez, y el juego se queda congelado. Si una vez no llegó, los vuelos que siguen ya arrancan con menos.
var suavizado_volando := Viewport.MSAA_4X

## Mientras se pilotea la resolución no sube: cada cambio es un tirón.
var volando := false

var _tiempo := -ESPERA_INICIAL
var _cuadros := 0
var _techo := 1.0
## Cada vez que probó y no alcanzó, espera el doble: cambiar la resolución obliga a la placa a armar todo de nuevo.
var _paciencia := PACIENCIA
var _techo_probado := false
var _desde_que_bajo := PACIENCIA


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		# Una placa integrada iba a terminar en estos ajustes igual, pero a los tirones y en pleno vuelo: mejor arrancar ahí y subir si sobra
		suavizado_volando = Viewport.MSAA_2X
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		get_viewport().scaling_3d_scale = ESCALA_MINIMA


func _process(delta: float) -> void:
	_tiempo += delta
	_desde_que_bajo += delta
	if _tiempo <= 0.0:
		return
	_cuadros += 1
	if _tiempo < VENTANA_MEDICION:
		return
	_anotar(_cuadros / _tiempo)
	ajustar(_cuadros / _tiempo)
	_tiempo = 0.0
	_cuadros = 0


## Por dónde iba el juego, para saberlo si se cierra de golpe.
func _anotar(fps: float) -> void:
	var escena := get_tree().current_scene
	Registro.anotar("%s  paso %s  %.0f cuadros/s  placa %.1f ms  procesador %.1f ms  pedidos %d  video %.0f MB  resolución %.2f" % [
		escena.name if escena else &"-", escena.get("_paso") if escena else null, fps,
		RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, get_viewport().scaling_3d_scale])


func ajustar(fps: float) -> void:
	var ventana := get_viewport()
	var escala := ventana.scaling_3d_scale
	if fps < FPS_BAJO:
		suavizado_volando = Viewport.MSAA_2X
		if _sacar_un_efecto() or escala < ESCALA_MINIMA + 0.01:
			return
		_techo = escala - PASO_RECUPERACION
		if _techo_probado:
			_paciencia *= 2.0
			_techo_probado = false
		_desde_que_bajo = 0.0
		escala = maxf(ESCALA_MINIMA, escala - PASO_BAJADA)
	else:
		if _desde_que_bajo > _paciencia and _techo < 1.0:
			_techo = 1.0
			_techo_probado = true
		if volando or fps < FPS_ALTO or escala >= _techo:
			return
		escala = minf(_techo, escala + PASO_RECUPERACION)
	ventana.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if escala < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	ventana.scaling_3d_scale = escala


func _sacar_un_efecto() -> bool:
	var aire := get_viewport().find_world_3d().environment
	for efecto in EFECTOS:
		if aire and aire.get(efecto):
			aire.set(efecto, false)
			return true
	return false
