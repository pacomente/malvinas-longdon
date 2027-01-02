extends Node
## Objetivo: 60 cuadros por segundo. Si la placa de video no llega, primero saca los efectos que menos se notan y después baja un poco la resolución del 3D. Los textos no cambian.
## Por debajo de cierto punto la imagen queda borrosa, y eso se ve peor que unos cuadros menos: de ahí no pasa. Cuando sobra, la resolución vuelve de a poco.

const FPS_META := 60.0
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

## Lo que vale cada nivel de los ajustes. El 2 es como está hecho el juego.
const SOMBRA_SOL: Array[int] = [2048, 2048, 4096, 8192]
const SOMBRA_SOL_BORDE: Array[RenderingServer.ShadowQuality] = [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH]
const SOMBRA_LUCES: Array[int] = [1024, 2048, 4096, 8192]
const SOMBRA_LUCES_BORDE: Array[RenderingServer.ShadowQuality] = [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH]
const NIEBLA: Array[int] = [32, 48, 64, 96]
## Cuántos píxeles de error se permiten al simplificar un modelo lejano, y qué parte de las matas se dibuja.
const SIMPLIFICA: Array[float] = [4.0, 2.0, 1.0]
const MATAS: Array[float] = [0.4, 0.7, 1.0]
## El grupo de los MultiMesh de pasto: están en orden al azar, así que dibujar menos los ralea parejo.
const GRUPO_MATAS := &"matas"

## Cuántas muestras por punto usa el vuelo para suavizar los bordes. Se elige antes de despegar y no se toca en el aire: cambiarlo obliga a la placa a
## preparar todos los materiales otra vez, y el juego se queda congelado. Si una vez no llegó, los vuelos que siguen ya arrancan con menos.
var suavizado_volando := Viewport.MSAA_4X

## Mientras se pilotea la resolución no sube: cada cambio es un tirón.
var volando := false: set = _al_volar

## Lo último que se le pidió a la placa, para no pedirle de nuevo lo mismo: varias de estas cosas traban un cuadro.
var _puesto := {}
var _integrada := false
var _aire: Environment
var _cartel: Label
var _espera_cartel := 0.0

var _tiempo := -ESPERA_INICIAL
var _cuadros := 0
var _techo := 1.0
## Cada vez que probó y no alcanzó, espera el doble: cambiar la resolución obliga a la placa a armar todo de nuevo.
var _paciencia := PACIENCIA
var _techo_probado := false
var _desde_que_bajo := PACIENCIA


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_integrada = RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	if _integrada:
		suavizado_volando = Viewport.MSAA_2X
	get_tree().node_added.connect(_al_entrar)
	# Como está hecho el juego: con los ajustes de fábrica no se le pide nada a la placa
	_puesto = {"resolucion": 0, "sombras": 2, "efectos": 2, "bordes": 2, "vegetacion": 2, "pantalla_completa": 1, "vsync": 1, "tope": 0, "ver_cuadros": 0}
	if _integrada:
		_resolucion_automatica()
	Opciones.graficos_cambiados.connect(aplicar)
	aplicar()


func _process(delta: float) -> void:
	_tiempo += delta
	_desde_que_bajo += delta
	_mirar_el_aire()
	_mostrar_cuadros(delta)
	if get_tree().paused:
		# En la pausa no se está jugando: no cuenta
		_tiempo = minf(_tiempo, 0.0)
		_cuadros = 0
		return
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
	if Opciones.grafico("resolucion") != 0:
		return
	# Con un tope de 30, o en una pantalla de 50, llegar a eso ya es llegar
	fps *= FPS_META / _meta()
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
	_poner_resolucion(escala)


func _meta() -> float:
	var meta := FPS_META
	if Opciones.grafico("tope") > 0:
		meta = minf(meta, Opciones.grafico("tope"))
	if Opciones.grafico("vsync"):
		var pantalla := DisplayServer.screen_get_refresh_rate()
		if pantalla > 20.0:
			meta = minf(meta, pantalla)
	return meta


func _poner_resolucion(escala: float) -> void:
	var ventana := get_viewport()
	ventana.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if escala < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	ventana.scaling_3d_scale = escala


## Una placa integrada iba a terminar en estos ajustes igual, pero a los tirones y en pleno vuelo: mejor arrancar ahí y subir si sobra.
func _resolucion_automatica() -> void:
	_techo = 1.0
	_desde_que_bajo = PACIENCIA
	_poner_resolucion(ESCALA_MINIMA if _integrada else 1.0)


func _sacar_un_efecto() -> bool:
	# Si los eligió el jugador, se respetan
	if Opciones.grafico("calidad") != Opciones.Calidad.AUTOMATICA:
		return false
	var aire := get_viewport().find_world_3d().environment
	for efecto in EFECTOS:
		if aire and aire.get(efecto):
			aire.set(efecto, false)
			return true
	return false


# --- Los ajustes del jugador

## Pone en la placa lo que cambió en los ajustes. Volando, las sombras y los bordes esperan: cambiarlos en el aire congela el juego.
func aplicar() -> void:
	_si_cambio("resolucion", Opciones.grafico("resolucion"), func() -> void:
		if Opciones.grafico("resolucion") == 0:
			_resolucion_automatica()
		else:
			_poner_resolucion(Opciones.grafico("resolucion") / 100.0))
	_si_cambio("vegetacion", Opciones.grafico("vegetacion"), func() -> void:
		get_viewport().mesh_lod_threshold = SIMPLIFICA[Opciones.grafico("vegetacion")]
		for matas: MultiMeshInstance3D in get_tree().get_nodes_in_group(GRUPO_MATAS):
			ralear(matas))
	_si_cambio("pantalla_completa", Opciones.grafico("pantalla_completa"), _poner_ventana)
	_si_cambio("vsync", Opciones.grafico("vsync"), func() -> void:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Opciones.grafico("vsync") else DisplayServer.VSYNC_DISABLED))
	_si_cambio("tope", Opciones.grafico("tope"), func() -> void: Engine.max_fps = Opciones.grafico("tope"))
	_si_cambio("ver_cuadros", Opciones.grafico("ver_cuadros"), _poner_cartel)
	if volando:
		return
	_si_cambio("sombras", Opciones.grafico("sombras"), func() -> void:
		var n := Opciones.grafico("sombras")
		RenderingServer.directional_shadow_atlas_set_size(SOMBRA_SOL[n], true)
		RenderingServer.directional_soft_shadow_filter_set_quality(SOMBRA_SOL_BORDE[n])
		get_viewport().positional_shadow_atlas_size = SOMBRA_LUCES[n]
		RenderingServer.positional_soft_shadow_filter_set_quality(SOMBRA_LUCES_BORDE[n]))
	_si_cambio("bordes", Opciones.grafico("bordes"), func() -> void:
		get_viewport().use_taa = Opciones.grafico("bordes") == 2
		get_viewport().screen_space_aa = suavizado_rapido(false))
	_si_cambio("efectos", Opciones.grafico("efectos"), func() -> void:
		var n := Opciones.grafico("efectos")
		RenderingServer.environment_set_volumetric_fog_volume_size(NIEBLA[n], NIEBLA[n])
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH if n == 3 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, n < 3, 0.5, 2, 50.0, 300.0)
		if _aire:
			_poner_efectos(_aire))


func _si_cambio(cual: String, valor: Variant, poner: Callable) -> void:
	if _puesto.get(cual) != valor:
		_puesto[cual] = valor
		poner.call()


## Cuántas muestras por punto lleva el vuelo, según lo que eligió el jugador.
func muestras_volando() -> Viewport.MSAA:
	return suavizado_volando if Opciones.grafico("bordes") == 2 else Viewport.MSAA_DISABLED


## El suavizado liviano: volando acompaña siempre, y en tierra reemplaza al promedio entre cuadros.
func suavizado_rapido(en_vuelo: bool) -> Viewport.ScreenSpaceAA:
	var n := Opciones.grafico("bordes")
	return Viewport.SCREEN_SPACE_AA_SMAA if n == 1 or (n == 2 and en_vuelo) else Viewport.SCREEN_SPACE_AA_DISABLED


func _al_volar(si: bool) -> void:
	volando = si
	if not si and is_node_ready():
		aplicar()


## El ambiente que se está viendo cambia con la escena y con la cámara.
func _mirar_el_aire() -> void:
	if volando:
		return
	var camara := get_viewport().get_camera_3d()
	var aire: Environment = camara.environment if camara and camara.environment else get_viewport().find_world_3d().environment
	if aire != _aire:
		_aire = aire
		# Si ya tiene puesto este nivel no se toca: la automática puede haberle sacado alguno por lenta
		if aire and aire.get_meta("nivel", 2) != Opciones.grafico("efectos"):
			_poner_efectos(aire)


## Saca los efectos que no van, o devuelve los que tenía la escena.
func _poner_efectos(aire: Environment) -> void:
	aire.set_meta("nivel", Opciones.grafico("efectos"))
	for efecto in EFECTOS:
		if not aire.has_meta(efecto):
			aire.set_meta(efecto, aire.get(efecto))
		aire.set(efecto, aire.get_meta(efecto) and Opciones.grafico("efectos") >= (2 if efecto == "ssil_enabled" else 1))


func _al_entrar(nodo: Node) -> void:
	if nodo is MultiMeshInstance3D and nodo.is_in_group(GRUPO_MATAS):
		ralear(nodo as MultiMeshInstance3D)


func ralear(matas: MultiMeshInstance3D) -> void:
	var m := matas.multimesh
	if m:
		m.visible_instance_count = -1 if Opciones.grafico("vegetacion") == 2 else ceili(m.instance_count * MATAS[Opciones.grafico("vegetacion")])


func _poner_ventana() -> void:
	if Opciones.grafico("pantalla_completa"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var libre := DisplayServer.screen_get_usable_rect()
	var alto := int(libre.size.y * 0.8)
	var medida := Vector2i(mini(alto * 16 / 9, int(libre.size.x * 0.9)), alto)
	DisplayServer.window_set_size(medida)
	DisplayServer.window_set_position(libre.position + (libre.size - medida) / 2)


func _poner_cartel() -> void:
	if _cartel == null:
		var capa := CanvasLayer.new()
		capa.layer = 120
		add_child(capa)
		_cartel = Label.new()
		_cartel.position = Vector2(24, 12)
		_cartel.add_theme_font_override("font", preload("res://assets/fuentes/barlow_500.woff2"))
		_cartel.add_theme_font_size_override("font_size", 28)
		_cartel.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))
		_cartel.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		_cartel.add_theme_constant_override("outline_size", 6)
		capa.add_child(_cartel)
	_cartel.visible = Opciones.grafico("ver_cuadros") == 1
	_espera_cartel = 0.0


func _mostrar_cuadros(delta: float) -> void:
	_espera_cartel -= delta
	if _cartel and _cartel.visible and _espera_cartel <= 0.0:
		_espera_cartel = 0.5
		_cartel.text = "%d FPS" % Engine.get_frames_per_second()
