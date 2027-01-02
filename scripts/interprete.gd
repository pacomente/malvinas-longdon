class_name Interprete
extends Node3D
## Uno de los cuatro, sentado y actuando: el cuerpo de soldado, su cara, la actuación y el vapor de la boca.
## El nodo mira hacia +Z y su origen es el suelo donde está sentado.

## Dónde tiene los ojos, respecto del hueso de la cabeza, la cara para la que se hizo el casco.
## Unos milímetros menos que los suyos, para que al bajar la cabeza el borde no le tape las cejas.
const OJOS_DEL_CASCO := Vector3(0, 0.0837, 0.0894)
const CUERPO: PackedScene = preload("res://assets/modelos/beto_pozo.glb")
const VAPOR_HASTA := 9.0

@export var nombre := ""
## De qué modelo salen las formas de la cara (con sonrisa), y de cuál la piel sucia de Malvinas.
@export var formas: PackedScene
@export var piel: PackedScene

var cara: Cara
var cuerpo := Actuacion.new()
## Con qué densidad se le ve el vapor. 0 no echa.
var vapor := 0.022

## Multiplica el color de la piel: el sol, el frío y la mugre de dos meses.
var tono := Color(0.90, 0.86, 0.82)

## El equipo sin la cinta del casco, y la cinta aparte: se calcula una vez para los cuatro.
static var _sin_barbijo: ArrayMesh
static var _barbijo: Array

var _esqueleto: Skeleton3D
var _modelo: Node3D
var _sopla := randf_range(0.5, 2.5)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_modelo = CUERPO.instantiate()
	for parte: String in ["Fal", "Mochila"]:
		(_modelo.find_child(parte, true, false) as Node3D).hide()
	_poner_cara()
	_calzar_casco()
	add_child(_modelo)
	_esqueleto = _modelo.find_children("*", "Skeleton3D", true, false)[0]
	var animador: AnimationPlayer = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	animador.get_animation("Sentado").loop_mode = Animation.LOOP_LINEAR
	animador.play("Sentado")
	cara = Cara.en(_modelo)
	cara.tirita = true
	cuerpo.actor = animador
	cuerpo.cara = cara
	_esqueleto.add_child(cuerpo)
	Sonidos.sono.connect(_oir)


## Cambia la cara del modelo por la suya. Las mallas de todos comparten los nombres de los huesos.
func _poner_cara() -> void:
	var nueva := formas.instantiate()
	var de := nueva.find_child("Cara", true, false) as MeshInstance3D
	var a := _modelo.find_child("Cara", true, false) as MeshInstance3D
	a.mesh = de.mesh.duplicate() as Mesh
	a.skin = de.skin
	var sucia := piel.instantiate()
	var con := sucia.find_child("Cara", true, false) as MeshInstance3D
	for i in mini(a.mesh.get_surface_count(), con.mesh.get_surface_count()):
		a.mesh.surface_set_material(i, con.mesh.surface_get_material(i))
	_ensuciar(a.mesh)
	nueva.free()
	sucia.free()


## A plena luz el brillo de los ojos tapa el iris y el blanco encandila.
func apagar_ojos() -> void:
	for m: MeshInstance3D in find_children("Cara", "MeshInstance3D", true, false):
		for cual in m.mesh.get_surface_count():
			var de := m.get_active_material(cual)
			if de is BaseMaterial3D and "ojos" in (de.resource_name + m.mesh.surface_get_material(cual).resource_name):
				var mio := de.duplicate() as BaseMaterial3D
				mio.albedo_color = Color(0.46, 0.44, 0.42)
				mio.roughness = 0.55
				mio.metallic_specular = 0.12
				m.set_surface_override_material(cual, mio)


## Tierra y hollín, distintos en cada uno.
func _ensuciar(malla: Mesh) -> void:
	var piel_ := malla.surface_get_material(0).duplicate() as StandardMaterial3D
	var azar := RandomNumberGenerator.new()
	azar.seed = nombre.hash()
	var ruido := FastNoiseLite.new()
	ruido.seed = azar.randi()
	ruido.frequency = 0.011
	ruido.fractal_octaves = 5
	ruido.fractal_gain = 0.62
	var donde := Gradient.new()
	donde.offsets = PackedFloat32Array([0.44, 0.60, 0.80])
	donde.colors = PackedColorArray([Color(0.10, 0.10, 0.10), Color(0.45, 0.45, 0.45), Color(0.85, 0.85, 0.85)])
	var manchas := NoiseTexture2D.new()
	manchas.width = 512
	manchas.height = 512
	manchas.noise = ruido
	manchas.color_ramp = donde
	manchas.generate_mipmaps = true
	piel_.detail_enabled = true
	piel_.detail_mask = manchas
	piel_.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	piel_.detail_albedo = Mancha.redonda([Color(0.40, 0.31, 0.23), Color(0.40, 0.31, 0.23)], [0.0, 1.0])
	piel_.albedo_color *= tono
	malla.surface_set_material(0, piel_)


## El casco viene hecho para otra cara: baja hasta los ojos de este, el pelo entra y la cinta se apoya sobre la piel.
func _calzar_casco() -> void:
	var equipo := _modelo.find_child("Equipo", true, false) as MeshInstance3D
	if _sin_barbijo == null:
		_separar_barbijo(equipo.mesh, equipo.skin)
	var rostro := _modelo.find_child("Cara", true, false) as MeshInstance3D
	var ojos_ := AABB()
	var globos: PackedVector3Array = rostro.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	ojos_.position = globos[0]
	for g in globos:
		ojos_ = ojos_.expand(g)
	var baja := _en_la_malla(rostro.skin) * ojos_.get_center() - OJOS_DEL_CASCO
	baja.x = 0.0
	equipo.mesh = _con_el_casco_corrido(baja)
	# Cada malla viene en su propia medida: las dos se llevan a la del equipo
	var pasa := _en_la_malla(equipo.skin).affine_inverse() * _en_la_malla(rostro.skin)
	rostro.mesh = _pelo_adentro(rostro.mesh, equipo.mesh, pasa, baja)
	var arreglo := rostro.mesh.surface_get_arrays(0)
	var piel_: PackedVector3Array = pasa * (arreglo[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var caras: PackedInt32Array = arreglo[Mesh.ARRAY_INDEX]
	var centro := Vector3(0, 1.50, 0.055) + baja
	var cinta := _barbijo.duplicate()
	var puntos: PackedVector3Array = (cinta[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var hacia: PackedVector3Array = cinta[Mesh.ARRAY_NORMAL]
	for i in puntos.size():
		puntos[i] += baja
		var d := (puntos[i] - centro).normalized()
		var lejos := 0.0
		for k in range(0, caras.size(), 3):
			var toca: Variant = Geometry3D.ray_intersects_triangle(centro, d, piel_[caras[k]], piel_[caras[k + 1]], piel_[caras[k + 2]])
			if toca != null:
				lejos = maxf(lejos, centro.distance_to(toca))
		if lejos > 0.0:
			puntos[i] = centro + d * maxf(centro.distance_to(puntos[i]), lejos + (0.0045 if hacia[i].dot(d) > 0.0 else 0.0025) + 0.005 * smoothstep(0.45, 0.85, -d.y))
	cinta[Mesh.ARRAY_VERTEX] = puntos
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cinta, [], {}, _formato(cinta))
	malla.surface_set_material(0, _sin_barbijo.surface_get_material(0))
	var m := MeshInstance3D.new()
	m.name = "Barbijo"
	m.mesh = malla
	m.skin = equipo.skin
	equipo.add_sibling(m)
	m.skeleton = equipo.skeleton


## Las versiones con menos caras que trae esa malla para verse de lejos. Al rehacer una malla hay que pasárselas: si no, se dibuja siempre entera.
static func lejanas(de: Mesh, s: int) -> Dictionary:
	var superficie := RenderingServer.mesh_get_surface(de.get_rid(), s)
	var chica: bool = superficie.vertex_count <= 65536
	var todas := {}
	for l: Dictionary in superficie.get("lods", []):
		var bytes: PackedByteArray = l.index_data
		var caras := PackedInt32Array()
		if chica:
			caras.resize(bytes.size() / 2)
			for i in caras.size():
				caras[i] = bytes.decode_u16(i * 2)
		else:
			caras = bytes.to_int32_array()
		todas[l.edge_length] = caras
	return todas


static func _con_el_casco_corrido(cuanto: Vector3) -> ArrayMesh:
	var malla := ArrayMesh.new()
	for s in _sin_barbijo.get_surface_count():
		var a := _sin_barbijo.surface_get_arrays(s)
		var material := _sin_barbijo.surface_get_material(s)
		if material.resource_name == "casco":
			a[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY, cuanto) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lejanas(_sin_barbijo, s), _formato(a))
		malla.surface_set_material(s, material)
	return malla


## Aplasta el pelo que atravesaría el casco. pasa: de la medida de la cara a la del equipo.
static func _pelo_adentro(rostro: Mesh, equipo: Mesh, pasa: Transform3D, baja: Vector3) -> ArrayMesh:
	var casco := ArrayMesh.new()
	for s in equipo.get_surface_count():
		if equipo.surface_get_material(s).resource_name == "casco":
			casco.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, equipo.surface_get_arrays(s))
	var choque := casco.generate_triangle_mesh()
	var centro := Vector3(0, 1.58, 0.010) + baja
	var de := rostro as ArrayMesh
	var malla := ArrayMesh.new()
	malla.blend_shape_mode = de.blend_shape_mode
	for f in de.get_blend_shape_count():
		malla.add_blend_shape(de.get_blend_shape_name(f))
	for s in de.get_surface_count():
		var a := de.surface_get_arrays(s)
		var puntos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var formas_ := de.surface_get_blend_shape_arrays(s)
		if s == 0:
			var corre := PackedVector3Array()
			corre.resize(puntos.size())
			for i in puntos.size():
				var p := pasa * puntos[i]
				var d := (p - centro).normalized()
				var toca := choque.intersect_ray(centro, d)
				if not toca.is_empty() and centro.distance_to(p) > centro.distance_to(toca["position"]) - 0.004:
					corre[i] = pasa.basis.inverse() * ((toca["position"] as Vector3) - d * 0.004 - p)
					puntos[i] += corre[i]
			a[Mesh.ARRAY_VERTEX] = puntos
			# Con las formas normalizadas cada una guarda posiciones, no diferencias
			if de.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				for forma: Array in formas_:
					var suyos: PackedVector3Array = forma[Mesh.ARRAY_VERTEX]
					for i in suyos.size():
						suyos[i] += corre[i]
					forma[Mesh.ARRAY_VERTEX] = suyos
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, formas_, lejanas(de, s), _formato(a))
		malla.surface_set_material(s, de.surface_get_material(s))
	return malla


static func _en_la_malla(atado: Skin) -> Transform3D:
	for i in atado.get_bind_count():
		if atado.get_bind_name(i) == "head":
			return atado.get_bind_pose(i)
	return Transform3D.IDENTITY


static func _formato(arreglo: Array) -> int:
	return Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if (arreglo[Mesh.ARRAY_BONES] as PackedInt32Array).size() == (arreglo[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 8 else 0


## La cinta es lo único de lona que va atado del todo al hueso de la cabeza.
static func _separar_barbijo(de: Mesh, atado: Skin) -> void:
	var cabeza := -1
	for i in atado.get_bind_count():
		if atado.get_bind_name(i) == "head":
			cabeza = i
	_sin_barbijo = ArrayMesh.new()
	for s in de.get_surface_count():
		var a := de.surface_get_arrays(s)
		var lejos := lejanas(de, s)
		if s == 0:
			var huesos: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var cada := huesos.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var suyo := func(v: int) -> bool:
				for q in cada:
					if huesos[v * cada + q] == cabeza and pesos[v * cada + q] > 0.9:
						return true
				return false
			var queda := PackedInt32Array()
			var cinta := PackedInt32Array()
			var todos: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for k in range(0, todos.size(), 3):
				if suyo.call(todos[k]):
					cinta.append_array(todos.slice(k, k + 3))
				else:
					queda.append_array(todos.slice(k, k + 3))
			_barbijo = _solo(a, cinta)
			a[Mesh.ARRAY_INDEX] = queda
			for cuanto: float in lejos:
				var suyas := PackedInt32Array()
				var antes: PackedInt32Array = lejos[cuanto]
				for k in range(0, antes.size(), 3):
					if not suyo.call(antes[k]):
						suyas.append_array(antes.slice(k, k + 3))
				lejos[cuanto] = suyas
		_sin_barbijo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lejos, _formato(a))
		_sin_barbijo.surface_set_material(s, de.surface_get_material(s))


## Los mismos arreglos, pero solo con los vértices de esos triángulos.
static func _solo(a: Array, indices: PackedInt32Array) -> Array:
	var nuevo := {}
	var viejos: Array[int] = []
	var sale := PackedInt32Array()
	for v in indices:
		if not nuevo.has(v):
			nuevo[v] = viejos.size()
			viejos.append(v)
		sale.append(nuevo[v])
	var b := a.duplicate()
	var total := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for t in a.size():
		if a[t] == null or t == Mesh.ARRAY_INDEX:
			continue
		var cada: int = a[t].size() / total
		var corto: Variant = a[t].duplicate()
		corto.resize(viejos.size() * cada)
		for i in viejos.size():
			for q in cada:
				corto[i * cada + q] = a[t][viejos[i] * cada + q]
		b[t] = corto
	b[Mesh.ARRAY_INDEX] = sale
	return b


func _process(delta: float) -> void:
	if vapor <= 0.0 or not is_visible_in_tree():
		return
	_sopla -= delta
	if _sopla > 0.0:
		return
	var habla := cara.hablando()
	_sopla = randf_range(0.7, 1.3) if habla else 60.0 / cuerpo.respira * randf_range(0.9, 1.1)
	var camara := get_viewport().get_camera_3d()
	if camara and camara.global_position.distance_to(boca().origin) < VAPOR_HASTA:
		Aliento.soplar(get_parent(), boca().origin, boca().basis.z.normalized(), vapor * (1.3 if habla else 1.0))


## Una explosión lo encoge: mucho si fue cerca, apenas si fue del otro lado del valle.
func _oir(archivo: String, lejos: float, _tono: float) -> void:
	if not archivo.begins_with("explosion") or not is_visible_in_tree():
		return
	var fuerza := clampf(remap(lejos, 40.0, 700.0, 1.0, 0.28), 0.28, 1.0)
	get_tree().create_timer(randf_range(0.06, 0.20), false).timeout.connect(cuerpo.sobresaltar.bind(fuerza))


func boca() -> Transform3D:
	return _en_la_cabeza(Vector3(0, 0.05, 0.14))


## Entre los dos ojos: adonde lo miran y adonde enfoca la cámara.
func ojos() -> Vector3:
	return _en_la_cabeza(Vector3(0, 0.115, 0.11)).origin


## Un lugar de la cabeza, como si estuviera derecha.
func _en_la_cabeza(corrido: Vector3) -> Transform3D:
	var reposo := _esqueleto.get_bone_global_rest(_esqueleto.find_bone("head"))
	return cuerpo.hueso("head") * reposo.affine_inverse() * Transform3D(Basis.IDENTITY, reposo.origin + corrido)


func mostrar_parte(cual: String, si: bool) -> void:
	(_modelo.find_child(cual, true, false) as Node3D).visible = si


## En el combate los cascos llevan red.
func poner_red() -> void:
	var equipo := _modelo.find_child("Equipo", true, false) as MeshInstance3D
	for i in equipo.mesh.get_surface_count():
		var liso := equipo.mesh.surface_get_material(i) as BaseMaterial3D
		if liso and liso.resource_name == "casco":
			var red := ShaderMaterial.new()
			red.shader = preload("res://shaders/casco_red.gdshader")
			red.set_shader_parameter("color", liso.albedo_texture)
			equipo.set_surface_override_material(i, red)
