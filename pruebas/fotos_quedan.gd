extends Node
## Capturas de "Los que quedan".  godot --path . --fixed-fps 30 res://pruebas/fotos_quedan.tscn -- <carpeta> [planos...]
## Con el render apagado mientras se acomodan; las partículas necesitan algunos cuadros dibujados.

const PLANOS: Array[String] = ["valle", "monte", "lata", "ramon", "radio", "dos", "martin", "beto", "hombro", "cocina_1", "cocina_2", "ojos", "sosa_ramon", "hombro_sosa", "cuatro"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var q: LosQueQuedan = (load("res://escenas/los_que_quedan.tscn") as PackedScene).instantiate()
	q.set_meta("quieto", true)
	add_child(q)
	get_viewport().scaling_3d_scale = 0.75
	(q.get_node("Pantalla") as Pantalla).sin_telon()
	(q.get_node("Pantalla/Punto") as Control).hide()
	RenderingServer.render_loop_enabled = false
	for i in 24:
		await get_tree().process_frame
	q._cine.cerrar_franjas(true, true)
	var pide: Array = args.slice(1) if args.size() > 1 else PLANOS
	for cual: String in pide:
		await _armar(q, cual)
		for i in 24:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args[0], cual], 0.92)
		RenderingServer.render_loop_enabled = false
		print("plano ", cual, " ", Time.get_ticks_msec())
	RenderingServer.render_loop_enabled = true
	# Cerrar bien tarda minutos con el dibujo por software
	OS.kill(OS.get_process_id())


func _armar(q: LosQueQuedan, cual: String) -> void:
	var g := q._gente
	match cual:
		"valle":
			q._ponerse_a_mirar(true)
			q._plano_del_valle()
		"monte":
			q._ponerse_a_mirar(false)
			q._plano_del_monte()
		"lata": q._plano_de_la_lata()
		"ramon": q._primer_plano("Ramón", "Sosa", 0.80, 0.62, 0.02, 30.0)
		"radio": q._plano_de_la_radio()
		"dos":
			g["Beto"].cuerpo.mirar(g["Martín"])
			g["Martín"].cuerpo.manos("brasas", 0.5)
			q._de_a_dos()
		"martin":
			g["Martín"].cuerpo.mirar(g["Beto"])
			for i in 40:
				await get_tree().process_frame
			q._primer_plano("Martín", "Beto", 0.78, -0.62, 0.02, 28.0)
		"beto":
			g["Beto"].cuerpo.mirar(g["Martín"])
			g["Beto"].cara.gesto = "Sonrisa"
			for i in 40:
				await get_tree().process_frame
			q._primer_plano("Beto", "Martín", 0.80, 0.62, 0.02, 30.0)
		"hombro":
			g["Beto"].cuerpo.mirar(g["Martín"])
			g["Martín"].cuerpo.mirar(g["Beto"])
			for i in 40:
				await get_tree().process_frame
			q._sobre_el_hombro()
		"cocina_1", "cocina_2":
			var r := Recuerdo.new()
			r.position = LosQueQuedan.RECUERDO
			q.add_child(r)
			q._afuera(false)
			r.pasar(q._cine, func(s: float) -> void: await get_tree().create_timer(s if cual == "cocina_2" else 99.0).timeout)
			if cual == "cocina_2":
				for i in 290:
					await get_tree().process_frame
			get_tree().create_timer(2.6).timeout.connect(func() -> void:
				r.queue_free()
				q._cine.environment = null
				q._afuera(true))
		"ojos":
			g["Martín"].hide()
			q._jugador.altura_ojos = 1.5
			q._jugador.global_position = q._piso(0.70, 4.62, 0.05)
			q._jugador.orientar(Basis.looking_at(g["Sosa"].ojos() - q._jugador.global_position - Vector3.UP * 1.5))
			q._cine.cerrar_franjas(false, true)
			q._jugador.camara().make_current()
		"sosa_ramon":
			g["Martín"].show()
			q._cine.cerrar_franjas(true, true)
			g["Ramón"].cara.cerrados = false
			g["Ramón"].cuerpo.recostado = 0.1
			g["Ramón"].cuerpo.manos("rodillas", 0.5)
			g["Ramón"].cuerpo.mirar(g["Sosa"])
			q._los_dos_de_la_radio()
		"hombro_sosa":
			g["Sosa"].cuerpo.mano("r", "falda", 0.6)
			g["Sosa"].cuerpo.mirar(g["Ramón"])
			var m := q._mochila.global_position
			g["Ramón"].cuerpo.tocar("r" if q._del_lado(g["Ramón"], m) < 0.0 else "l", m + Vector3(-0.10, 0.17, -0.10), Vector3(0.6, -0.35, 0.75), Vector3(0.2, -1.0, 0.1), 0.6)
			q._hombro_de_sosa()
		"cuatro": q._los_cuatro()
