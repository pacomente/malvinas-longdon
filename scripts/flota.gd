class_name Flota
## Arma y pinta lo que se mueve en las bahías: transportes, lanchas de desembarco con su estela y su gente, helicópteros y lo que se junta en la playa.
## Los modelos los hace herramientas/generar_desembarco.py; son tipos de buque, no retratos.

const TRANSATLANTICO: PackedScene = preload("res://assets/modelos/transatlantico.glb")
const ASALTO: PackedScene = preload("res://assets/modelos/asalto.glb")
const LOGISTICO: PackedScene = preload("res://assets/modelos/logistico.glb")
const LANCHA: PackedScene = preload("res://assets/modelos/lancha.glb")
const HELICOPTERO: PackedScene = preload("res://assets/modelos/helicoptero.glb")
const PLAYA: PackedScene = preload("res://assets/modelos/playa.glb")
const BRITANICO: PackedScene = preload("res://assets/modelos/britanico.glb")
const SIN_NUMERO: Texture2D = preload("res://assets/texturas/casco_sin_numero.jpg")
## Color de cada material del modelo, cuánto óxido lleva y cuán áspero es.
const PINTURAS := {"B_Casco_Blanco": [Color(0.80, 0.80, 0.75), 1.0, 0.5], "B_Blanco": [Color(0.80, 0.80, 0.76), 0.55, 0.5], "B_Casco_Gris": [Color(0.40, 0.44, 0.47), 0.9, 0.6], "B_Gris": [Color(0.46, 0.50, 0.52), 0.5, 0.6],
	"B_Casco_Verde": [Color(0.20, 0.25, 0.22), 0.14, 0.65], "B_Cubierta": [Color(0.24, 0.27, 0.26), 0.6, 0.85], "B_Madera": [Color(0.50, 0.40, 0.28), 0.0, 0.85], "B_Amarillo": [Color(0.86, 0.66, 0.24), 0.6, 0.5],
	"B_Bote": [Color(0.80, 0.34, 0.10), 0.2, 0.5], "B_Azul": [Color(0.085, 0.13, 0.20), 0.0, 0.42], "B_Oliva": [Color(0.24, 0.26, 0.15), 0.0, 0.75], "B_Barro": [Color(0.27, 0.23, 0.17), 0.3, 0.9], "B_Lona": [Color(0.33, 0.34, 0.23), 0.0, 0.95]}

static var _hechas: Dictionary[String, Material] = {}
static var _gente: Dictionary[String, Array] = {}


## Cambia los materiales lisos del modelo por la pintura gastada. linea: hasta dónde llega el negro de la línea de flotación.
static func pintar(n: Node3D, linea := -100.0) -> Node3D:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var suyo := m.mesh.surface_get_material(i).resource_name
			if PINTURAS.has(suyo):
				m.set_surface_override_material(i, _pintura(suyo, linea if "Casco" in suyo else -100.0))
	return n


static func _pintura(cual: String, linea: float) -> Material:
	var clave := "%s %.1f" % [cual, linea]
	if not _hechas.has(clave):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/pintura_buque.gdshader")
		m.set_shader_parameter("ruido", Vuelo._textura(0.014, 5, false))
		m.set_shader_parameter("tono", PINTURAS[cual][0])
		m.set_shader_parameter("oxido", PINTURAS[cual][1])
		m.set_shader_parameter("aspero", PINTURAS[cual][2])
		m.set_shader_parameter("flota", linea)
		if cual in ["B_Azul", "B_Oliva", "B_Lona", "B_Madera", "B_Bote", "B_Casco_Verde", "B_Barro"]:
			m.set_shader_parameter("chapa", Vector2(1.9, 1.1))
			m.set_shader_parameter("mugre", 0.35)
		_hechas[clave] = m
	return _hechas[clave]


## La fragata del autor, sin el número pintado: para las que no son la Antelope.
static func sin_numero(buque: Node3D) -> void:
	for m: MeshInstance3D in buque.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var suyo := m.mesh.surface_get_material(i) as BaseMaterial3D
			if suyo and suyo.albedo_texture and "Casco" in suyo.albedo_texture.resource_path + suyo.resource_name:
				var otro := suyo.duplicate() as BaseMaterial3D
				otro.albedo_texture = SIN_NUMERO
				m.set_surface_override_material(i, otro)


## Con la proa hacia -Z. Si se le da un nodo de la escena (en), la gente es la del juego; si no, bultos que de lejos alcanzan.
static func lancha(en: Node = null, llena := true) -> Node3D:
	var l := Node3D.new()
	var m := pintar(LANCHA.instantiate() as Node3D, 0.35)
	m.name = "Modelo"
	m.rotation.y = PI * 0.5
	l.add_child(m)
	if llena:
		_embarcar(l, en)
	_estela(l)
	for v: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
		v.visibility_range_end = 4500.0
	return l


## Mallas quietas de un soldado parado, sacadas del modelo con su animación: se repiten sin costar un esqueleto cada una.
static func gente(pose: String, segundo: float, en: Node) -> Array:
	var clave := "%s %.1f" % [pose, segundo]
	if not _gente.has(clave):
		var hechas := []
		var s := BRITANICO.instantiate() as Node3D
		en.add_child(s)
		var a: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
		a.play(pose)
		a.seek(segundo, true)
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if m.name.begins_with("Cuerpo") or m.name.begins_with("Casco") or m.name.begins_with("Cara") or m.name.begins_with("Equipo") or m.name.begins_with("Arma_l1a1_Fija"):
				(m.get_node(m.skeleton) as Skeleton3D).force_update_all_bone_transforms()
				var quieta := m.bake_mesh_from_current_skeleton_pose()
				if quieta:
					for i in quieta.get_surface_count():
						quieta.surface_set_material(i, m.get_active_material(i))
					hechas.append([quieta, s.global_transform.affine_inverse() * m.global_transform])
		s.free()
		_gente[clave] = hechas
	return _gente[clave]


## Un montón de gente quieta en esos lugares, mirando hacia ahí (radianes, 0 = -Z).
static func parados(lugares: Array[Transform3D], pose: String, segundo: float, en: Node) -> Node3D:
	var n := Node3D.new()
	for parte: Array in gente(pose, segundo, en):
		var varios := MultiMesh.new()
		varios.transform_format = MultiMesh.TRANSFORM_3D
		varios.mesh = parte[0]
		varios.instance_count = lugares.size()
		for i in lugares.size():
			varios.set_instance_transform(i, lugares[i] * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * (parte[1] as Transform3D))
		var v := MultiMeshInstance3D.new()
		v.multimesh = varios
		n.add_child(v)
	return n


static func _embarcar(l: Node3D, en: Node) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	if en:
		for cual in 2:
			var van: Array[Transform3D] = []
			for i in 10:
				var k := i * 2 + cual
				van.append(Transform3D(Basis(Vector3.UP, azar.randf_range(-0.35, 0.35)).scaled(Vector3.ONE * azar.randf_range(0.95, 1.03)), Vector3(-1.05 + (k % 4) * 0.70 + azar.randf_range(-0.08, 0.08), 0.02, -5.2 + (k / 4) * 1.55 + azar.randf_range(-0.2, 0.2))))
			l.add_child(parados(van, "Quieto" if cual == 0 else "Agachado", 0.4, en))
		return
	for i in 18:
		var p := Vector3(-1.05 + (i % 3) * 1.05 + azar.randf_range(-0.1, 0.1), 0.0, -5.0 + (i / 3) * 1.45 + azar.randf_range(-0.2, 0.2))
		for d: Array in [[0.24, 1.5, 0.80, Color(0.17, 0.18, 0.11)], [0.16, 0.34, 1.68, Color(0.12, 0.13, 0.08)]]:
			var b := MeshInstance3D.new()
			var c := CapsuleMesh.new()
			c.radius = d[0]
			c.height = d[1]
			c.radial_segments = 8
			c.rings = 2
			c.material = Cabina._mate(d[3], 0.9)
			b.mesh = c
			b.position = p + Vector3.UP * float(d[2])
			l.add_child(b)
	PuestoAntiaereo.juntar(l, [l.get_node("Modelo") as Node3D])


## Dos bigotes de espuma y el camino que queda atrás.
static func _estela(l: Node3D) -> void:
	var espuma := ShaderMaterial.new()
	espuma.shader = preload("res://shaders/espuma_lancha.gdshader")
	espuma.set_shader_parameter("ruido", Vuelo._textura(0.014, 5, false))
	espuma.render_priority = 1
	for datos: Array in [[Vector2(7, 60), Vector3(0, 0.40, 36), 0.0], [Vector2(3.4, 26), Vector3(-4.3, 0.42, 5), 0.17], [Vector2(3.4, 26), Vector3(4.3, 0.42, 5), -0.17]]:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var m: Vector2 = datos[0]
		for i in 10:
			for k: int in [-2, -1, 0, 1]:
				for v: Vector2 in [Vector2(k, i), Vector2(k + 1, i), Vector2(k, i + 1), Vector2(k + 1, i), Vector2(k + 1, i + 1), Vector2(k, i + 1)]:
					var u := v.y / 10.0
					var x := v.x * 0.5
					s.set_uv(Vector2(u * 3.0, x * 0.5 + 0.5))
					s.set_normal(Vector3.UP)
					# Se deshace hacia los bordes y hacia atrás
					s.set_color(Color(1, 1, 1, (1.0 - u) * smoothstep(0.0, 0.16, u) * (1.0 - x * x)))
					s.add_vertex(Vector3(x * m.x * (0.35 + 0.65 * u), 0, (u - 0.5) * m.y))
		var n := MeshInstance3D.new()
		n.mesh = s.commit()
		n.material_override = espuma
		n.position = datos[1]
		n.rotation.y = datos[2]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_to_group(&"estela_de_lancha")
		l.add_child(n)


## Con la trompa hacia -Z. Las palas las hace girar girar_palas.
static func helicoptero(con_carga := false) -> Node3D:
	var h := Node3D.new()
	var m := pintar(HELICOPTERO.instantiate() as Node3D)
	m.name = "Modelo"
	m.rotation.y = PI * 0.5
	h.add_child(m)
	h.set_meta("rotor", m.find_child("Rotor", true, false))
	h.set_meta("cola", m.find_child("Cola", true, false))
	if con_carga:
		var c := Node3D.new()
		c.name = "Carga"
		h.add_child(c)
		for d: Array in [[Cabina._tubo(0.03, 9.0), Color(0.1, 0.1, 0.1), Vector3(0, -5.9, 0)], [Cabina._caja(Vector3(1.8, 1.3, 2.2)), Color(0.26, 0.27, 0.16), Vector3(0, -11.0, 0)], [Cabina._caja(Vector3(1.4, 0.7, 1.5)), Color(0.36, 0.28, 0.17), Vector3(0.1, -10.0, 0)]]:
			var v := MeshInstance3D.new()
			(d[0] as PrimitiveMesh).material = Cabina._mate(d[1], 0.9)
			v.mesh = d[0]
			v.position = d[2]
			c.add_child(v)
		PuestoAntiaereo.juntar(c)
	return h


static func girar_palas(h: Node3D, delta: float) -> void:
	(h.get_meta("rotor") as Node3D).rotate_object_local(Vector3.UP, 21.0 * delta)
	(h.get_meta("cola") as Node3D).rotate_object_local(Vector3.BACK, 80.0 * delta)
