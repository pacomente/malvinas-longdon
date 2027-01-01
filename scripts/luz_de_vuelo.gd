class_name LuzDeVuelo
extends Node
## La luz que pasa por el lente: los rayos del sol entre las nubes y el resplandor de lo que explota.
## El Vuelo dice dónde brilla algo (Vuelo.brillar) y esto lo pone en la pantalla, con shaders/pelicula.gdshader.

const GOLPES := 4

var vuelo: Vuelo
var material: ShaderMaterial
## Cuánto se ven los rayos. 0: nada.
var rayos := 0.75

var _van := 0.0


func _init(de: Vuelo, cual: ShaderMaterial) -> void:
	vuelo = de
	material = cual
	# Después de que la cámara se acomoda
	process_priority = 50


func _exit_tree() -> void:
	material.set_shader_parameter("rayos", 0.0)
	material.set_shader_parameter("calido", 0.0)
	material.set_shader_parameter("golpes", PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]))


func _process(delta: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null or not vuelo.is_visible_in_tree():
		return
	var mide := get_viewport().get_visible_rect().size
	var hacia := vuelo.hacia_el_sol()
	var de_frente := hacia.dot(-c.global_basis.z)
	var quiere := 0.0
	if de_frente > 0.15:
		var uv := c.unproject_position(c.global_position + hacia * 1000.0) / mide
		material.set_shader_parameter("sol", uv)
		# Con el sol muy afuera del cuadro los rayos se apagan de a poco
		var afuera := (uv - uv.clamp(Vector2.ZERO, Vector2.ONE)).length()
		quiere = rayos * (1.0 - smoothstep(0.05, 0.75, afuera))
	_van = lerpf(_van, quiere, 1.0 - exp(-6.0 * delta))
	material.set_shader_parameter("rayos", _van)
	material.set_shader_parameter("calido", 1.0)
	material.set_shader_parameter("sol_color", vuelo.color_del_sol())
	var golpes := PackedVector3Array()
	for b in vuelo.brillos:
		b.queda -= delta
		var p: Vector3 = b.p - vuelo.lugar() + vuelo.global_position
		if golpes.size() < GOLPES and not c.is_position_behind(p):
			var lejos := maxf(p.distance_to(c.global_position), 40.0)
			var s := c.unproject_position(p) / mide
			golpes.append(Vector3(s.x, s.y, minf(1.0, b.fuerza * 260.0 / lejos) * lerpf(0.45, 1.0, smoothstep(60.0, 260.0, lejos)) * clampf(b.queda / b.dura, 0.0, 1.0)))
	vuelo.brillos = vuelo.brillos.filter(func(b: Dictionary) -> bool: return b.queda > 0.0)
	while golpes.size() < GOLPES:
		golpes.append(Vector3.ZERO)
	material.set_shader_parameter("golpes", golpes)
