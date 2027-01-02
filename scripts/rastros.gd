class_name Rastros
extends MeshInstance3D
## Cintas de humo que quedan en el aire detrás de lo que vuela: misiles y pedazos de una explosión.
## Los puntos son del mundo que corre (ver Vuelo); cada uno se ensancha y se deshace con el tiempo.

var vuelo: Vuelo
var color := Color(0.86, 0.86, 0.85, 0.8)
## Lo que dura cada punto, el ancho con que sale y el que tiene al deshacerse.
var dura := 5.0
var ancho := Vector2(0.4, 5.0)
## En cuántos metros se afina la punta. 0: no se afina.
var punta := 0.0

## Por hilo: lugar y edad (w).
var _hilos: Dictionary[int, PackedVector4Array] = {}
var _dibujo := ImmediateMesh.new()

static var _material: StandardMaterial3D


func _init(de: Vuelo) -> void:
	vuelo = de


func _ready() -> void:
	mesh = _dibujo
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 8000.0
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.vertex_color_use_as_albedo = true
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.render_priority = 2
		_material.albedo_texture = Estelas._hebra()
		_material.texture_repeat = true
	material_override = _material


func anotar(hilo: int, p: Vector3) -> void:
	var f: PackedVector4Array = _hilos.get(hilo, PackedVector4Array())
	# Apretados de más no agregan nada
	if f.size() > 1 and Vector3(f[1].x, f[1].y, f[1].z).distance_to(p) < 5.0:
		f[0] = Vector4(p.x, p.y, p.z, 0.0)
	else:
		f.insert(0, Vector4(p.x, p.y, p.z, 0.0))
	_hilos[hilo] = f


## Lo que siga de ese hilo no se une con lo anterior.
func cortar(hilo: int) -> void:
	_hilos.erase(hilo)


func vacio() -> bool:
	return _hilos.is_empty()


func _process(delta: float) -> void:
	_dibujo.clear_surfaces()
	var ojo := get_viewport().get_camera_3d()
	if ojo == null or _hilos.is_empty():
		return
	position = Vector3.ZERO
	var mira := to_local(ojo.global_position)
	var yo := vuelo.lugar()
	var lugares := PackedVector3Array()
	var colores := PackedColorArray()
	var hojas := PackedVector2Array()
	for h: int in _hilos.keys():
		var f := _hilos[h]
		for i in f.size():
			f[i].w += delta
		while f.size() > 0 and f[f.size() - 1].w > dura:
			f.remove_at(f.size() - 1)
		if f.is_empty():
			_hilos.erase(h)
			continue
		_hilos[h] = f
		var antes := Vector3.ZERO
		var lado_antes := Vector3.ZERO
		var c_antes := color
		var largo := 0.0
		for i in f.size():
			var p := Vector3(f[i].x, f[i].y, f[i].z) - yo
			var va := (Vector3(f[i + 1].x, f[i + 1].y, f[i + 1].z) - yo - p) if i + 1 < f.size() else (p - antes)
			var u := f[i].w / dura
			var lado := va.cross(mira - p).normalized() * lerpf(ancho.x, ancho.y, sqrt(u))
			# Se retuerce al deshacerse
			p += Vector3(sin(f[i].x * 0.05 + f[i].w), sin(f[i].z * 0.07 + f[i].w * 1.3) + 0.6, cos(f[i].y * 0.06 + f[i].w)) * u * ancho.y * 0.35
			var c := Color(color, color.a * pow(1.0 - u, 1.4))
			# En la punta sale fino: si no, de cerca se ve cortado a cuchillo
			if punta > 0.0:
				var desde_la_punta := smoothstep(0.0, 1.0, (largo + p.distance_to(antes) if i > 0 else 0.0) / punta)
				lado *= 0.12 + 0.88 * desde_la_punta
				c.a *= 0.35 + 0.65 * desde_la_punta
			if i > 0:
				var l0 := largo * 0.02
				largo += p.distance_to(antes)
				var l1 := largo * 0.02
				lugares.append_array([antes - lado_antes, antes + lado_antes, p + lado, antes - lado_antes, p + lado, p - lado])
				hojas.append_array([Vector2(l0, 0), Vector2(l0, 1), Vector2(l1, 1), Vector2(l0, 0), Vector2(l1, 1), Vector2(l1, 0)])
				colores.append_array([c_antes, c_antes, c, c_antes, c, c])
			antes = p
			lado_antes = lado
			c_antes = c
	if lugares.is_empty():
		return
	_dibujo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in lugares.size():
		_dibujo.surface_set_color(colores[i])
		_dibujo.surface_set_uv(hojas[i])
		_dibujo.surface_add_vertex(lugares[i])
	_dibujo.surface_end()
