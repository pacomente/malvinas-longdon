class_name Paisaje
extends Node3D
## Lo que hay arriba del suelo de las islas, a los dos lados de un camino: matas, piedras, ríos de piedra, peñascos, alambrados, ovejas y una estancia.
## Va colgado de las islas de Vuelo, así corre con ellas. Todo sale de una semilla: siempre es el mismo lugar.

const ROCAS := "res://assets/escaneados/rocas_longdon.glb"
## Metros de cada tramo: los que quedan lejos no se dibujan.
const TRAMO := 400.0

var vuelo: Vuelo
## Por dónde va el camino: de una z desde el centro de las islas a su x.
var ruta: Callable
var desde := 9200.0
var hasta := -9600.0

var _azar := RandomNumberGenerator.new()
var _ruido := FastNoiseLite.new()
## [malla, tramo] -> lugares.
var _van := {}
var _hasta_donde := {}
## Las mallas de pasto, que se pueden ralear sin que falte nada.
var _matas_sueltas: Array[Mesh] = []
var _con_sombra := {}


func _init(de: Vuelo, camino: Callable) -> void:
	vuelo = de
	ruta = camino


func _ready() -> void:
	var antes := Time.get_ticks_msec()
	_azar.seed = 1982
	_ruido.seed = 7
	_ruido.frequency = 0.006
	_matas()
	_piedras()
	_alambrados()
	_ovejas()
	for z: float in [6500.0, 3900.0, -4300.0]:
		_estancia(z)
	_poner()
	if OS.has_environment("MIDE"):
		print("paisaje: %d ms, %d grupos" % [Time.get_ticks_msec() - antes, get_child_count()])


func _suelo(p: Vector2) -> float:
	return vuelo.relieve(p)


## Cuánto baja o sube el terreno por metro.
func _cuesta(p: Vector2) -> Vector2:
	return Vector2(_suelo(p + Vector2(8, 0)) - _suelo(p - Vector2(8, 0)), _suelo(p + Vector2(0, 8)) - _suelo(p - Vector2(0, 8))) / 16.0


func _un_lugar(ancho: float) -> Vector2:
	var z := _azar.randf_range(hasta, desde)
	# Más tupido donde se pasa más cerca
	var u := _azar.randf_range(-1.0, 1.0)
	return Vector2(ruta.call(z) + u * absf(u) * ancho, z)


func _anotar(malla: Mesh, t: Transform3D, lejos: float, sombra := false) -> void:
	var clave := [malla, floori(t.origin.z / TRAMO)]
	(_van.get_or_add(clave, []) as Array).append(t)
	_hasta_donde[malla] = lejos
	_con_sombra[malla] = sombra


func _poner() -> void:
	for clave: Array in _van:
		var lugares: Array = _van[clave]
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = clave[0]
		m.instance_count = lugares.size()
		var medio := Vector3(0, 0, (clave[1] + 0.5) * TRAMO)
		medio.x = ruta.call(medio.z)
		medio.y = _suelo(Vector2(medio.x, medio.z))
		for i in lugares.size():
			var t: Transform3D = lugares[i]
			t.origin -= medio
			m.set_instance_transform(i, t)
		var nodo := MultiMeshInstance3D.new()
		nodo.multimesh = m
		nodo.position = medio
		nodo.visibility_range_end = _hasta_donde[clave[0]]
		if not _con_sombra[clave[0]]:
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if clave[0] in _matas_sueltas:
			nodo.add_to_group(Rendimiento.GRUPO_MATAS)
		add_child(nodo)
	_van.clear()


# --- Las matas

func _matas() -> void:
	var mallas: Array[Mesh] = [_manchon(26, 7.0), _manchon(20, 5.5), _manchon(34, 9.0)]
	_matas_sueltas = mallas
	for i in 52000:
		var p := _un_lugar(420.0)
		var y := _suelo(p)
		if y < 1.5 or _ruido.get_noise_2dv(p) + _azar.randf_range(-0.35, 0.35) < -0.05:
			continue
		var c := _cuesta(p)
		if c.length() > 0.55:
			continue
		var alto := _azar.randf_range(0.7, 1.7) * (1.5 if y < 30.0 else 1.0)
		# Acostado sobre la ladera
		var n := Vector3(-c.x, 1.0, -c.y).normalized()
		var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _azar.randf() * TAU)
		_anotar(mallas[i % 3], Transform3D(b.scaled_local(Vector3(1.0, alto, 1.0)), Vector3(p.x, y - 0.12, p.y)), 1100.0)


## Unas cuantas matas juntas.
func _manchon(cuantas: int, ancho: float) -> Mesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in cuantas:
		_mata(s, Vector3(_azar.randfn(0, ancho * 0.5), 0, _azar.randfn(0, ancho * 0.5)), 14, _azar.randf_range(0.6, 1.25), _azar.randf_range(0.35, 0.7))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.backlight_enabled = true
	m.backlight = Color(0.20, 0.18, 0.10)
	s.set_material(m)
	return s.commit()


## Un penacho de hojas finas que se abre: oscuro abajo y pajizo en las puntas.
func _mata(s: SurfaceTool, donde: Vector3, hojas: int, alto: float, abre: float) -> void:
	var paja := Color(0.60, 0.53, 0.34).lerp(Color(0.40, 0.42, 0.24), _azar.randf())
	for i in hojas:
		var a := TAU * i / hojas + _azar.randf_range(-0.2, 0.2)
		var sale := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-sale.z, 0, sale.x) * _azar.randf_range(0.045, 0.085)
		var va := _azar.randf_range(0.25, 1.0) * abre
		var punta := sale * va + Vector3.UP * alto * (1.15 - va * 0.55) * _azar.randf_range(0.8, 1.1)
		var n := (sale * 0.15 + Vector3.UP).normalized()
		for v: Array in [[-lado * 1.5, 0.62], [lado * 1.5, 0.62], [punta, 1.45]]:
			s.set_normal(n)
			s.set_color(Color(paja.r * v[1], paja.g * v[1], paja.b * v[1]))
			s.add_vertex(donde + v[0])


# --- Las piedras

func _piedras() -> void:
	var escaneos := (load(ROCAS) as PackedScene).instantiate()
	var tomar := func(nombre: String) -> Mesh:
		for m: MeshInstance3D in escaneos.find_children("*", "MeshInstance3D", true, false):
			if m.mesh.surface_get_material(0).resource_name == nombre:
				var gris := m.mesh.duplicate() as Mesh
				var suyo := m.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
				# Los escaneos son de otra tierra, más colorada: la cuarcita de las islas es gris
				suyo.albedo_color = Color(0.62, 0.72, 0.84)
				gris.surface_set_material(0, suyo)
				return gris
		return null
	var chicas: Array[Mesh] = [tomar.call("namaqualand_boulder_06.001"), tomar.call("namaqualand_boulder_05.001")]
	var grandes: Array[Mesh] = [tomar.call("boulder_01"), tomar.call("boulder_04"), tomar.call("boulder_02")]
	var penas: Array[Mesh] = [tomar.call("rock_face_01"), tomar.call("drone_rock_01"), tomar.call("rock_face_02")]
	escaneos.free()
	# Sueltas
	for i in 5200:
		var p := _un_lugar(520.0)
		var y := _suelo(p)
		if y < 0.6:
			continue
		var c := _cuesta(p).length()
		if _azar.randf() > 0.12 + c * 2.2:
			continue
		_piedra(chicas[i % 2], p, y, _azar.randf_range(1.6, 5.0), 1500.0)
	# Ríos de piedra: bajan por la ladera, un reguero de bloques
	for i in 46:
		var p := _un_lugar(560.0)
		if _suelo(p) < 25.0:
			continue
		for paso in 26:
			var c := _cuesta(p)
			if c.length() < 0.03:
				break
			p -= c.normalized() * _azar.randf_range(9.0, 15.0) + Vector2(_azar.randf_range(-3, 3), _azar.randf_range(-3, 3))
			for k in 7:
				var q := p + Vector2(_azar.randfn(0, 7.0), _azar.randfn(0, 7.0))
				_piedra(chicas[k % 2], q, _suelo(q), _azar.randf_range(1.8, 4.6), 1700.0)
	# Bloques del tamaño de un camión
	for i in 1500:
		var p := _un_lugar(560.0)
		var y := _suelo(p)
		if y > 12.0 and _azar.randf() < 0.08 + _cuesta(p).length() * 1.5:
			_piedra(grandes[i % 3], p, y, _azar.randf_range(2.2, 5.5), 2400.0, true)
	# Las crestas de cuarcita, donde el cerro se empina
	for i in 2600:
		var p := _un_lugar(900.0)
		var y := _suelo(p)
		var c := _cuesta(p)
		if y < 40.0 or c.length() < 0.40 or absf(p.x - float(ruta.call(p.y))) < 110.0:
			continue
		_piedra(penas[i % 3], p, y, _azar.randf_range(2.4, 5.5), 4200.0, true, atan2(c.x, c.y) + PI)


func _piedra(malla: Mesh, p: Vector2, y: float, mide: float, lejos: float, sombra := false, gira := INF) -> void:
	var b := Basis(Vector3.UP, _azar.randf() * TAU if is_inf(gira) else gira + _azar.randf_range(-0.5, 0.5))
	b = Basis(Vector3(_azar.randf_range(-1, 1), 0, _azar.randf_range(-1, 1)).normalized(), _azar.randf_range(0.0, 0.30)) * b
	var t := Vector3(_azar.randf_range(0.8, 1.3), _azar.randf_range(0.7, 1.15), _azar.randf_range(0.8, 1.3)) * mide
	_anotar(malla, Transform3D(b.scaled_local(t), Vector3(p.x, y - 0.22 * mide * malla.get_aabb().size.y, p.y)), lejos, sombra)


# --- Lo que puso la gente

static func _color(c: Color, aspero := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = aspero
	return m


static func _caja(mide: Vector3, m: Material) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = mide
	b.material = m
	return b


## Postes y alambres que cruzan el valle.
func _alambrados() -> void:
	var poste := _caja(Vector3(0.16, 1.5, 0.16), _color(Color(0.36, 0.33, 0.29)))
	var alambre := _caja(Vector3(0.035, 0.035, 1.0), _color(Color(0.42, 0.42, 0.42), 0.5))
	for z: float in [6900.0, 5200.0, 4100.0, 3560.0, 2100.0, 700.0, -900.0, -2300.0, -4100.0, -4560.0, -6100.0, -7600.0]:
		var p := Vector2(ruta.call(z) - 430.0, z)
		var hacia := Vector2(1.0, _azar.randf_range(-0.35, 0.35)).normalized()
		var antes := Vector3.INF
		for i in 86:
			p += hacia * 10.0
			var y := _suelo(p)
			var aca := Vector3(p.x, y + 0.6, p.y)
			if y < 1.0:
				antes = Vector3.INF
				continue
			_anotar(poste, Transform3D(Basis(Vector3.UP, 0.3).rotated(Vector3.RIGHT, _azar.randf_range(-0.08, 0.08)), aca), 700.0)
			if antes.is_finite():
				for alto: float in [-0.15, 0.2, 0.55]:
					var va := aca - antes
					_anotar(alambre, Transform3D(Basis.looking_at(va).scaled_local(Vector3(1, 1, va.length())), (aca + antes) * 0.5 + Vector3.UP * alto), 350.0)
			antes = aca


func _ovejas() -> void:
	var lana := _color(Color(0.80, 0.77, 0.69))
	var cara := _color(Color(0.16, 0.14, 0.12))
	var s := SurfaceTool.new()
	var bola := SphereMesh.new()
	bola.radius = 0.5
	bola.height = 1.0
	bola.radial_segments = 10
	bola.rings = 6
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.append_from(bola, 0, Transform3D(Basis.from_scale(Vector3(0.72, 0.70, 1.25)), Vector3(0, 0.72, 0)))
	s.set_material(lana)
	var malla := s.commit()
	s.clear()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.append_from(bola, 0, Transform3D(Basis.from_scale(Vector3(0.24, 0.28, 0.46)), Vector3(0, 0.86, -0.78)))
	var pata := BoxMesh.new()
	pata.size = Vector3(0.09, 0.5, 0.09)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.4, 0.4]:
			s.append_from(pata, 0, Transform3D(Basis(), Vector3(x, 0.22, z)))
	s.set_material(cara)
	s.commit(malla)
	for i in 34:
		var medio := _un_lugar(150.0)
		if _suelo(medio) < 4.0 or _cuesta(medio).length() > 0.25:
			continue
		# Disparan todas para el mismo lado
		var corren := _azar.randf() * TAU
		for k in _azar.randi_range(12, 34):
			var p := medio + Vector2(_azar.randfn(0, 13.0), _azar.randfn(0, 13.0))
			_anotar(malla, Transform3D(Basis(Vector3.UP, corren + _azar.randfn(0, 0.5)).scaled(Vector3.ONE * _azar.randf_range(0.95, 1.25)), Vector3(p.x, _suelo(p), p.y)), 900.0)


## Una casa blanca de techo colorado, el galpón de esquila y los corrales.
func _estancia(z: float) -> void:
	# En el lugar más llano que haya cerca del camino
	var medio := Vector2.ZERO
	var mejor := INF
	for i in 160:
		var p := Vector2(0, z + _azar.randf_range(-1000.0, 1000.0))
		p.x = float(ruta.call(p.y)) + _azar.randf_range(55.0, 130.0) * (1.0 if i % 2 else -1.0)
		var peor := maxf(_cuesta(p).length(), maxf(_cuesta(p + Vector2(34, 26)).length(), _cuesta(p + Vector2(10, 60)).length()))
		if _suelo(p) > 3.0 and peor < mejor:
			mejor = peor
			medio = p
	if OS.has_environment("MIDE"):
		print("estancia en ", medio, " cuesta ", mejor)
	var blanca := _color(Color(0.80, 0.80, 0.76))
	var oscura := _color(Color(0.05, 0.06, 0.07), 0.2)
	for d: Array in [
			[Vector2(0, 0), Vector3(9, 3.2, 14), blanca, Color(0.52, 0.10, 0.07), 0.2],
			[Vector2(34, 26), Vector3(12, 4.6, 30), _color(Color(0.42, 0.45, 0.42)), Color(0.38, 0.40, 0.40), 0.35],
			[Vector2(-26, 20), Vector3(6, 2.8, 8), blanca, Color(0.10, 0.27, 0.18), -0.3],
			[Vector2(14, -30), Vector3(5, 2.6, 6), _color(Color(0.50, 0.44, 0.36)), Color(0.45, 0.20, 0.12), 0.9]]:
		var p: Vector2 = medio + (d[0] as Vector2)
		var mide: Vector3 = d[1]
		var casa := Node3D.new()
		casa.position = Vector3(p.x, _suelo(p) - 0.3, p.y)
		casa.rotation.y = d[4]
		add_child(casa)
		_pieza(casa, _caja(mide, d[2]), Vector3(0, mide.y * 0.5, 0))
		var techo := PrismMesh.new()
		techo.size = Vector3(mide.x + 0.9, mide.x * 0.32, mide.z + 0.8)
		techo.material = _chapa(d[3])
		_pieza(casa, techo, Vector3(0, mide.y + mide.x * 0.16, 0))
		for i in int(mide.z / 4.0):
			for lado: float in [-1.0, 1.0]:
				_pieza(casa, _caja(Vector3(0.12, 1.1, 1.0), oscura), Vector3(lado * mide.x * 0.5, mide.y * 0.55, -mide.z * 0.5 + 2.2 + i * 4.0))
		if mide.y < 3.5:
			_pieza(casa, _caja(Vector3(0.8, 2.0, 0.8), _color(Color(0.42, 0.24, 0.18))), Vector3(0.6, mide.y + mide.x * 0.32, mide.z * 0.28))
	var poste := _caja(Vector3(0.18, 1.4, 0.18), _color(Color(0.36, 0.33, 0.29)))
	var tabla := _caja(Vector3(0.05, 0.16, 1.0), _color(Color(0.44, 0.40, 0.34)))
	for c: Rect2 in [Rect2(-4, 52, 34, 26), Rect2(34, 50, 26, 30)]:
		var esquinas: Array[Vector2] = [c.position, Vector2(c.end.x, c.position.y), c.end, Vector2(c.position.x, c.end.y), c.position]
		for l in 4:
			var antes := Vector3.INF
			for i in 9:
				var p := medio + esquinas[l].lerp(esquinas[l + 1], i / 8.0)
				var aca := Vector3(p.x, _suelo(p) + 0.6, p.y)
				_anotar(poste, Transform3D(Basis(), aca), 900.0)
				if antes.is_finite():
					for alto: float in [-0.1, 0.25, 0.55]:
						_anotar(tabla, Transform3D(Basis.looking_at(aca - antes).scaled_local(Vector3(1, 1, (aca - antes).length())), (aca + antes) * 0.5 + Vector3.UP * alto), 700.0)
				antes = aca


func _pieza(en: Node3D, malla: Mesh, donde: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = donde
	m.visibility_range_end = 3500.0
	en.add_child(m)


static func _chapa(c: Color) -> StandardMaterial3D:
	var m := _color(c, 0.55)
	m.metallic = 0.3
	return m
