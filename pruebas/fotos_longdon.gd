extends Node
## Capturas de la misión.  godot --path . res://pruebas/fotos_longdon.tscn -- <carpeta> [nombres...]

## Dónde está parado (x, z), giro e inclinación en grados, postura, si apunta y con bengala prendida.
const VISTAS := {
	"pozo": [0.0, 0.1, 4.0, -8.0, 0, false, true], "mira": [0.0, 0.1, 0.0, -7.0, 0, true, true], "tiroteo": [0.0, 0.1, 0.0, -7.0, 0, false, false],
	"cerca": [0.0, -10.0, 0.0, -8.0, 0, false, true], "caidos": [0.0, -10.0, 0.0, -16.0, 0, false, true], "herido": [0.0, 0.1, 0.0, -7.0, 0, false, true],
	"beto": [0.0, 0.1, 43.0, -9.0, 0, false, true], "ramon": [0.0, 0.1, -45.0, -9.0, 0, false, true], "sosa": [-4.6, -0.4, 52.0, -8.0, 0, false, true], "juntos": [0.4, 3.6, 0.0, -10.0, 0, false, true], "caras": [-2.6, -4.9, 192.0, -4.0, 0, false, true],
	"explosion": [0.0, 0.1, 4.0, -3.0, 0, false, false], "relampago": [0.0, 0.1, -4.0, -5.0, 0, false, false], "noche": [0.0, 0.1, 10.0, -5.0, 0, false, false],
	"mag": [4.42, -4.56, 4.0, -7.0, 1, false, true], "mag_mira": [4.42, -4.56, 0.0, -7.0, 1, true, true], "mag_tira": [4.42, -4.56, 6.0, -7.0, 1, false, false], "mag_beto": [4.42, -4.56, 50.0, -20.0, 1, false, true], "mag_sola": [5.6, -3.6, 40.0, -16.0, 0, false, true], "cintas": [-7.4, -7.0, 20.0, -22.0, 0, false, true],
	"corro_1": [0.0, -14.0, 0.0, -3.0, 0, false, true], "corro_2": [0.0, -14.0, 0.0, -3.0, 0, false, true], "corro_3": [0.0, -14.0, 0.0, -3.0, 0, false, true],
	"tirado": [6.6, -16.6, -52.0, -30.0, 0, false, true], "hombro": [6.5, -14.5, 158.0, -2.0, 0, false, true], "alado": [6.5, -14.5, 205.0, -12.0, 0, false, true],
}
## Dónde poner a los británicos en cada vista (x, z) y qué hacen.
const PUESTOS := {
	"cerca": [[-1.6, -13.4, "tira"], [0.2, -14.0, "agachado"], [1.7, -13.6, "corre"]], "caidos": [[-1.6, -13.4, "CaerAtras"], [1.3, -13.8, "CaerAdelante"], [0.0, -17.0, "tira"]],
	"pozo": [[-3.0, -17.0, "corre"], [2.6, -15.0, "tira"], [6.0, -22.0, "tira"], [-7.0, -21.0, "corre"]], "mira": [[0.4, -16.5, "tira"], [-1.6, -22.0, "corre"]],
	"tiroteo": [[-3.0, -14.0, "tira"], [2.6, -13.0, "tira"], [6.0, -19.0, "tira"], [-7.0, -19.0, "corre"]], "herido": [[-3.0, -14.0, "tira"], [2.6, -13.0, "tira"]],
	"beto": [[-9.0, -16.0, "tira"], [-12.0, -19.0, "corre"]], "ramon": [[12.0, -17.0, "tira"]], "sosa": [], "juntos": [[-3.0, -17.0, "tira"], [2.6, -15.0, "tira"]], "caras": [],
	"explosion": [[-3.0, -16.0, "corre"], [2.6, -15.0, "corre"], [6.0, -20.0, "tira"]], "relampago": [[-3.0, -18.0, "corre"], [2.6, -15.0, "tira"], [-6.0, -21.0, "tira"]], "noche": [[-3.0, -18.0, "corre"]],
	"mag": [[-3.0, -17.0, "corre"], [3.6, -16.0, "tira"], [6.0, -22.0, "tira"]], "mag_mira": [[4.4, -19.0, "tira"], [2.6, -24.0, "corre"]], "mag_tira": [[2.0, -17.0, "corre"], [5.6, -18.0, "tira"], [0.0, -22.0, "corre"]], "mag_beto": [], "mag_sola": [], "cintas": [],
	"corro_1": [[-3.0, -21.0, "corre"], [2.5, -23.0, "corre"]], "corro_2": [[-3.0, -21.0, "corre"], [2.5, -23.0, "corre"]], "corro_3": [[-3.0, -21.0, "corre"], [2.5, -23.0, "corre"]],
	"tirado": [], "hombro": [], "alado": [],
}


func _ready() -> void:
	get_viewport().scaling_3d_scale = 1.0
	var args := OS.get_cmdline_user_args()
	if "comienzo" in args or "costados" in args:
		await _filmar_comienzo(args[0], "costados" in args)
	for nombre: String in VISTAS:
		if args.size() == 1 or nombre in args.slice(1):
			await _foto(args[0], nombre, VISTAS[nombre])
	get_tree().quit()


## El comienzo, de verdad: a esos segundos saca una foto.
func _filmar_comienzo(carpeta: String, saltear := false) -> void:
	seed(5)
	get_viewport().disable_3d = true
	add_child((load("res://escenas/longdon.tscn") as PackedScene).instantiate())
	var antes := 0.0
	if saltear:
		await get_tree().create_timer(2.0).timeout
		($Longdon as Longdon)._espera.cortar()
	for segundo: float in [14.0, 19.0, 24.0] if saltear else [12.0, 41.4, 49.0]:
		await get_tree().create_timer(segundo - antes - 0.1).timeout
		antes = segundo
		if saltear:
			($Longdon as Longdon)._martin.rotation.y = {14.0: 0.75, 19.0: -0.7, 24.0: 0.0}[segundo]
			($Longdon as Longdon)._martin.vida = 100.0
		get_viewport().disable_3d = false
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/comienzo_%d.png" % [carpeta, int(segundo * 10)])
		get_viewport().disable_3d = true


func _foto(carpeta: String, nombre: String, v: Array) -> void:
	seed(5)
	# Mientras espera no dibuja: sin placa de video, cada cuadro cuesta
	get_viewport().disable_3d = true
	var m: Longdon = (load("res://escenas/longdon.tscn") as PackedScene).instantiate()
	m.set_meta("quieto", true)
	add_child(m)
	var martin := m._martin
	(m.get_node("Pantalla") as Pantalla).sin_telon()
	m._tablero.show()
	for i in 6:
		await get_tree().physics_frame
	var suelo := m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v[0], 30, v[1]), Vector3(v[0], -40, v[1]), 1, [martin.get_rid()]))
	martin.libre = true
	martin.ponerse(v[4])
	martin.global_position = suelo.position + Vector3(0, 0.05, 0)
	martin.reset_physics_interpolation()
	martin.rotation.y = deg_to_rad(v[2])
	martin._ojos.rotation.x = deg_to_rad(v[3])
	var ellos: Array[Britanico] = []
	for p: Array in PUESTOS[nombre]:
		var b := m._ataque._aparecer(Vector3(p[0], 0, p[1]), 0)
		b.companero = b
		b.set_physics_process(false)
		b.global_position = Vector3(p[0], m._ataque.suelo_en(Vector3(p[0], 0, p[1])), p[1])
		b.look_at(Vector3(martin.global_position.x, b.global_position.y, martin.global_position.z))
		b.reset_physics_interpolation()
		b.vida = 1.0
		match p[2]:
			"tira":
				b._pasar_a(Britanico.Estado.ASOMADO)
				ellos.append(b)
			"corre": b._pasar_a(Britanico.Estado.CORRE)
			"CaerAtras", "CaerAdelante":
				b._soldado.caer(p[2])
				var normal := m._ataque.pendiente_en(b.global_position)
				b.global_basis = Basis.looking_at((-b.global_basis.z).slide(normal), normal)
	if nombre in ["tirado", "hombro", "alado"]:
		m._ramon.global_position = m._en_el_suelo(Longdon.DONDE_CAE)
		m._ramon.reset_physics_interpolation()
		m._ramon.desplomarse()
		if nombre != "tirado":
			martin.llevar(m._ramon)
	if nombre.begins_with("mag"):
		var beto := m._companeros[0]
		beto.puestos = [Longdon.PUESTO_BETO_MAG]
		beto.global_position = m._en_el_suelo(Longdon.PUESTO_BETO_MAG)
		beto.reset_physics_interpolation()
		m._ramon.global_position = m._en_el_suelo(Longdon.PUESTO_RAMON)
		m._ramon.reset_physics_interpolation()
		if nombre != "mag_sola":
			m._mag.usar()
			martin.rotation.y = deg_to_rad(v[2])
	if nombre == "cintas":
		Fuego.en(m, m._en_el_suelo(Vector3(-9.9, 0, -8.1)), 0.42)
	if v[5]:
		Input.action_press("apuntar")
	if nombre.begins_with("corro"):
		martin.set_physics_process(false)
		martin._corriendo = true
		martin.velocity = -martin.global_basis.z * 5.0
		martin._ritmo = 1.0
		martin._marcha = {"corro_1": 0.0, "corro_2": 0.5, "corro_3": 1.5}[nombre]
		martin._reproducir("Correr")
	if v[6]:
		var b := Bengala.lanzar(m, Vector3(-12, -6, -62))
		b._prender()
		b._tiempo = 3.0
	for c in m._companeros:
		if not c.vivo() or c == martin.lleva or c.alimentando():
			continue
		c._espera = 0.0
		c._blanco = ellos[0] if ellos else null
		c.set_physics_process(false)
		c._pasar_a(Infante.Estado.CUBIERTO if c.nombre == "Sosa" and nombre != "sosa" else Infante.Estado.ASOMADO)
		if ellos and nombre != "caras":
			c._girar(ellos[0].global_position - c.global_position, 1.0, 50.0)
	for i in 24:
		await get_tree().process_frame
	get_viewport().disable_3d = false
	for i in 6:
		await get_tree().process_frame
	if nombre == "explosion":
		Explosion.en(m, m._en_el_suelo(Vector3(-5.0, 0, -23.0)))
		for i in 7:
			await get_tree().process_frame
	if nombre == "relampago":
		(m.get_node("Relampago") as DirectionalLight3D).light_energy = 0.9
		for i in 6:
			await get_tree().process_frame
	if nombre == "mag_tira":
		for i in 7:
			martin._disparar()
			await get_tree().process_frame
	if nombre in ["tiroteo", "herido"]:
		for b in ellos:
			b._disparar()
		for i in 2:
			martin._disparar()
		if nombre == "herido":
			martin.herir(55.0, martin.global_position + Vector3(8, 0, -3))
			await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])
	print("dibujos ", nombre)
	Input.action_release("apuntar")
	m.free()
