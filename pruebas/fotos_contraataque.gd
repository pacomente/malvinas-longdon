extends Node
## Capturas del contraataque.  godot --path . res://pruebas/fotos_contraataque.tscn -- <carpeta> [nombres...]

## Metros que faltan, costado, giro e inclinación en grados, cuánto amaneció, tramo de los británicos y si corre.
const VISTAS := {
	"salida": [117.5, 0.4, 0.0, 1.0, 0.0, 0, false], "corre": [108.0, -0.5, 4.0, 1.0, 0.0, 0, true], "camion": [100.5, 0.2, 0.0, 1.0, 0.1, 0, false], "piedras": [82.0, 0.0, 0.0, 3.0, 0.25, 1, false],
	"cruza": [62.0, 1.0, 0.0, 4.0, 0.4, 2, true], "cerca": [42.0, 0.0, 0.0, 4.0, 0.55, 2, false], "nido": [12.0, 0.0, 0.0, 6.0, 0.7, 2, false], "aguanta": [4.2, 0.0, -90.0, -5.0, 0.9, -1, false], "teniente": [117.5, 0.4, 100.0, 0.0, 0.0, 0, false],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _foto(args[0], nombre, VISTAS[nombre])
	get_tree().quit()


func _foto(carpeta: String, nombre: String, v: Array) -> void:
	seed(5)
	get_viewport().disable_3d = true
	var m: Contraataque = (load("res://escenas/contraataque.tscn") as PackedScene).instantiate()
	m.set_meta("quieto", true)
	add_child(m)
	(m.get_node("Pantalla") as Pantalla).sin_telon()
	while m._frentes.size() < 2 or m._companeros[0].puestos[0] == Vector3.ZERO:
		await get_tree().physics_frame
	var martin := m._martin
	m._poner_martin(v[0])
	martin.global_position += Vector3(v[1], 0, 0)
	martin.rotation.y += deg_to_rad(v[2])
	martin._ojos.rotation.x = deg_to_rad(v[3])
	martin.libre = true
	m.remove_meta("luz")
	m._amanecer(v[4])
	if v[5] >= 0:
		m.tramo = v[5]
		m._guarnecer(v[5])
		for b in m._ataque.vivos:
			if not b.fijo and randf() < 0.75:
				b._pasar_a(Infante.Estado.ASOMADO)
				b.set_physics_process(false)
				b.look_at(Vector3(martin.global_position.x, b.global_position.y, martin.global_position.z))
	if nombre == "aguanta":
		m._mirar_a("costado")
		m._dar_vuelta_la_mag()
		m._ataque.mandar_desde(Contraataque.VIENEN_DE + Vector3(10, 0, 0), 5, 12.0)
		for b in m._ataque.vivos:
			b._pasar_a(Infante.Estado.CORRE)
			b.set_physics_process(false)
		m._mag.usar()
	elif v[6]:
		for i in m._companeros.size():
			var c := m._companeros[i]
			c._pasar_a(Infante.Estado.CORRE)
			c.global_position = m._en_el_suelo(Contraataque.en(v[0] - 4.0 - i * 1.7, (1.0 if i % 2 else -1.0) * (1.8 + i * 0.7)))
			c.rotation.y = PI
			c.set_physics_process(false)
			c.reset_physics_interpolation()
		martin.set_physics_process(false)
		martin._corriendo = true
		martin.velocity = -martin.global_basis.z * 5.0
		martin._marcha = 0.4
		martin._ritmo = 1.0
		martin._reproducir("Correr")
	else:
		var puestos := m._puestos_en(v[0] - 2.0)
		for i in m._companeros.size():
			m._companeros[i].puestos = [puestos[i]]
			m._companeros[i].ubicar()
	var b := Bengala.lanzar(m, m._en_el_suelo(Contraataque.en(v[0] - 60.0, 14.0)))
	b._prender()
	b._tiempo = 4.0
	print("armado ", Time.get_ticks_msec())
	for i in 30:
		await get_tree().process_frame
	print("quieto ", Time.get_ticks_msec())
	m._tablero.show()
	get_viewport().disable_3d = false
	for i in 5:
		await get_tree().process_frame
		print("cuadro ", Time.get_ticks_msec())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	print("dibujos ", nombre)
	m.free()
