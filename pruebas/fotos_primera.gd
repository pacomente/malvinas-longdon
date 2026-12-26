extends Node
## Capturas de la primera parte.  godot --path . res://pruebas/fotos_primera.tscn -- <carpeta> [nombres...]

## Parte, segundo del video y espera hasta la foto.
const VISTAS := {
	"formacion": ["arenga", 40.0, 1.5], "viva": ["arenga", 105.3, 0.9], "descanso": ["arenga", 40.0, 2.0], "echados": ["arenga", 126.0, 8.0], "cara": ["arenga", 97.0, 2.6], "suelo": ["arenga", 126.0, 6.2], "avion": ["arenga", 126.0, 12.2], "bomba": ["arenga", 126.0, 12.7], "humo": ["arenga", 126.0, 15.6],
	"pistola": ["noche", 165.2, 5.0], "mireme": ["noche", 165.2, 1.0], "patas": ["noche", 159.0, 2.2], "gatear": ["noche", 203.9, 4.0], "llora": ["al_frente", 226.0, 1.5], "salen": ["al_frente", 247.9, 14.0], "cajon": ["cajon", 0.0, 2.0], "camino": ["camino", 0.0, 3.0],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var p: PrimeraParte = (load("res://escenas/primera_parte.tscn") as PackedScene).instantiate()
	p.set_meta("quieto", true)
	add_child(p)
	p._pantalla.sin_telon()
	get_viewport().disable_3d = true
	for i in 10:
		await get_tree().physics_frame
	for nombre: String in VISTAS:
		if args.size() > 1 and nombre not in args.slice(1):
			continue
		var v: Array = VISTAS[nombre]
		match v[0]:
			"arenga": p.preparar_arenga()
			"noche": p.preparar_noche()
			_: p.preparar_al_frente()
		await get_tree().create_timer(0.2).timeout
		p.get_node("Farol").visible = v[0] == "noche"
		if v[0] in ["arenga", "noche", "al_frente"]:
			p._pista.tocar(v[0])
			p._pista.saltar_a(v[1])
			p._mirar(p._teniente if v[0] == "arenga" else p._sargento, 1.5)
			if nombre == "cara":
				p._a_la_cara()
			if v[1] > 162.0 and v[0] == "noche":
				p._recluta.altura_ojos = 0.95
				p._en_cuatro_patas()
				p._en_rodilla()
		else:
			p.junto = true
			p._en_afuera()
			p._en_cosas()
			await get_tree().create_timer(0.3).timeout
			(p.find_children("*", "StaticBody3D", false, false).filter(func(n: Node) -> bool: return n is Gesto)[0] as Gesto).usar()
			if v[0] == "camino":
				p._poner_martin(Vector2(24, 0), Vector2(18, 0))
				p._poner(p._beto, Vector2(21, 1.0), Vector2(10, 1))
				p._poner(p._ramon, Vector2(22.5, -1.2), Vector2(10, -1))
				p._marchar()
				p._recluta.libre = true
		await get_tree().create_timer(v[2]).timeout
		if nombre == "descanso":
			p._en_descanso()
			await get_tree().create_timer(1.5).timeout
		if nombre == "echados":
			p._recluta.camara().global_position += Vector3(-0.6, 1.5, 3.2)
			p._recluta.camara().look_at(p._ramon.global_position + Vector3(0.3, 0.1, 0.3))
		if nombre == "mireme":
			p._en_mireme()
			await get_tree().create_timer(2.0).timeout
		get_viewport().disable_3d = false
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args[0], nombre])
		get_viewport().disable_3d = true
		print("dibujos ", nombre)
	get_tree().quit()
