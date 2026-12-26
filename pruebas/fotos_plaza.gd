extends Node
## Capturas de la plaza.  godot --path . res://pruebas/fotos_plaza.tscn -- <carpeta> [vista_version...]   Por ejemplo: entrada_0 rosada_1

const VISTAS := {
	"entrada": [Vector3(0, 1.66, -3), Vector3(0, 6.0, -60)],
	"piramide": [Vector3(-9, 1.66, -33), Vector3(0.5, 7.0, -46)],
	"rosada": [Vector3(2.0, 1.66, -76), Vector3(-3, 9.0, -114)],
	"rosada_cerca": [Vector3(-13, 1.66, -99), Vector3(-2, 9.0, -114)],
	"izquierda": [Vector3(-34.5, 1.66, -17), Vector3(-70, 4.0, -23.5)],
	"derecha": [Vector3(46, 1.66, -71.6), Vector3(90, 3.0, -71)],
	"zaguan": [Vector3(-56.5, 1.66, -24.0), Vector3(-55.8, 1.6, -30)],
	"vuelta": [Vector3(3, 1.66, -88), Vector3(-3, 6.0, -10)],
	"alto": [Vector3(-40, 38, 6), Vector3(4, 0, -62)],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var plaza: Plaza = (load("res://escenas/plaza.tscn") as PackedScene).instantiate()
	add_child(plaza)
	var camara := Camera3D.new()
	camara.fov = 62.0
	camara.far = 400.0
	add_child(camara)
	for pedido in args.slice(1):
		var corte := pedido.rsplit("_", true, 1)
		plaza.poner_version(int(corte[1]) as Plaza.Version)
		camara.look_at_from_position(VISTAS[corte[0]][0], VISTAS[corte[0]][1])
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print(pedido, ": ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triángulos, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " dibujos")
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], pedido])
	get_tree().quit()
