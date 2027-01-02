extends Node
## Juega sola los vuelos dibujando todos los cuadros, para ver si aguantan: memoria, objetos, sombreadores nuevos y el cuadro más lento.
## Sin dibujar no sirve: los cuelgues del renderizador no aparecen con --headless.
## godot --path . --resolution 480x270 --fixed-fps 20 res://pruebas/aguante.tscn -- <cielo | atlantico | san_carlos> <segundos de juego> [paso] [cada cuánto pierde]

const CADA := 5.0
const MIRA := {
	"MB": Performance.MEMORY_STATIC, "video": Performance.RENDER_VIDEO_MEM_USED, "texturas": Performance.RENDER_TEXTURE_MEM_USED, "buffers": Performance.RENDER_BUFFER_MEM_USED,
	"objetos": Performance.OBJECT_COUNT, "nodos": Performance.OBJECT_NODE_COUNT, "sueltos": Performance.OBJECT_ORPHAN_NODE_COUNT, "recursos": Performance.OBJECT_RESOURCE_COUNT,
	"llamadas": Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME, "triangulos": Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME,
	"pso_malla": Performance.PIPELINE_COMPILATIONS_MESH, "pso_superficie": Performance.PIPELINE_COMPILATIONS_SURFACE, "pso_dibujo": Performance.PIPELINE_COMPILATIONS_DRAW,
}

var _bot := JugarCielo.new()
var _peor := 0.0
var _cuando := 0.0
var t_ := 0.0


func _ready() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var hasta := float(args[1])
	var pierde := float(args[3]) if args.size() > 3 else 0.0
	if OS.has_environment("ESCALA"):
		get_viewport().scaling_3d_scale = float(OS.get_environment("ESCALA"))
	var c := (load("res://escenas/%s.tscn" % {"cielo": "el_cielo_en_guerra", "atlantico": "el_atlantico_sur", "san_carlos": "san_carlos"}[args[0]]) as PackedScene).instantiate() as ElCieloEnGuerra
	c.set_meta("quieto", true)
	c.set_meta("paso", int(args[2]) if args.size() > 2 else 0)
	add_child(c)
	_bot.c = c
	add_child(_bot)
	for i in 8:
		await get_tree().process_frame
	_jugar(c)
	if OS.has_environment("CUADRO"):
		get_tree().node_added.connect(func(n: Node) -> void:
			if t_ > 0.5 and (n is GPUParticles3D or n.get_script() != null):
				print("  entra %s %s" % [n.get_class(), (n.get_script() as Script).get_global_name() if n.get_script() else &""]))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var t := 0.0
	var dije := -CADA
	var antes := Time.get_ticks_usec()
	var falta := pierde
	while t < hasta and c.trecho <= ElCieloEnGuerra.Trecho.VUELO:
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		var ms := (Time.get_ticks_usec() - antes) / 1000.0
		antes = Time.get_ticks_usec()
		t += get_process_delta_time()
		t_ = t
		# DIBUJA=6.5: lo de antes de ese segundo pasa sin dibujarse, salvo el arranque
		if OS.has_environment("DIBUJA"):
			get_viewport().disable_3d = t > 0.3 and t < float(OS.get_environment("DIBUJA"))
		if OS.has_environment("CUADRO"):
			print("cuadro %.2f %.0f ms, vista %.0f ms de placa" % [t, ms, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
		if OS.has_environment("PASADAS") and ms > float(OS.get_environment("PASADAS")):
			_pasadas()
		if t > 1.0 and ms > _peor:
			_peor = ms
			_cuando = t
		for e: String in OS.get_environment("EVENTOS").split(",", false):
			var cuando := float(e.get_slice(":", 1))
			if t >= cuando and t - get_process_delta_time() < cuando:
				print("EVENTO ", e)
				_evento(c, e.get_slice(":", 0))
		if pierde > 0.0:
			falta -= get_process_delta_time()
			if falta <= 0.0:
				falta = pierde
				c._perdio = "Prueba."
		if t >= dije + CADA:
			dije = t
			_decir(t, c)
	print("AGUANTO hasta %.1f s, paso %d, trecho %s" % [t, c._paso, ElCieloEnGuerra.Trecho.keys()[c.trecho]])
	OS.kill(OS.get_process_id())


func _jugar(c: ElCieloEnGuerra) -> void:
	c._cine.cerrar_franjas(true, true)
	c._subir()
	if c is ElAtlanticoSur:
		await (c as ElAtlanticoSur)._el_vuelo()
		c.trecho = ElCieloEnGuerra.Trecho.FIN
	elif c is SanCarlos:
		await (c as SanCarlos)._el_ataque()
		c.trecho = ElCieloEnGuerra.Trecho.FIN
	else:
		await c._el_vuelo_bajo()
		c.trecho = ElCieloEnGuerra.Trecho.FIN


func _decir(t: float, c: ElCieloEnGuerra) -> void:
	var dice := "%6.1f paso %d alto %4.0f" % [t, c._paso, c._vuelo.altura if is_instance_valid(c._vuelo) else 0.0]
	for k: String in MIRA:
		var v := Performance.get_monitor(MIRA[k])
		dice += " %s %d" % [k, v / 1048576.0 if v > 2000000.0 and k in ["MB", "video", "texturas", "buffers"] else v]
	print(dice, " peor %.0f ms en %.1f" % [_peor, _cuando])
	_peor = 0.0


## PASADAS=<ms>: en los cuadros que tardan más que eso, lo que costó cada parte del dibujo.
func _pasadas() -> void:
	var d := RenderingServer.get_rendering_device()
	var va: Array[Array] = []
	for i in d.get_captured_timestamps_count() - 1:
		va.append([(d.get_captured_timestamp_gpu_time(i + 1) - d.get_captured_timestamp_gpu_time(i)) / 1e6, d.get_captured_timestamp_name(i)])
	va.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("   ", va.slice(0, 9).map(func(x: Array) -> String: return "%s %.0f" % [x[1], x[0]]))


## EVENTOS=explota:2,arde:4 hace pasar eso en esos segundos, adelante del avión.
func _evento(c: ElCieloEnGuerra, cual: String) -> void:
	var v := c._vuelo
	var p := v.lugar() + v.adelante() * 500.0
	match cual:
		"explota": c._fuego.explotar(p, 0.3)
		"arde": c._fuego.explotar(p, 0.8, true)
		"impacto": c._frente.impacto(Vector3(p.x, maxf(v.tierra(p), 0.0), p.z), 4.0)
		"misil": c._fuego.lanzar_misil(p)
		"buque": v.agregar_buque(ElCieloEnGuerra.FRAGATA, "A_Antelope_Navegar", p, 0.0)
		"bahia": v.add_child(Bahia.new(v, p))
		"golpe":
			c._fuego._revienta(v.lugar(), v.lugar(), false)
			c._al_que_le_dan()
		"granada": c._fuego._revienta(p, v.lugar())
