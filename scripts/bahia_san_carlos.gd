class_name BahiaSanCarlos
extends Vuelo
## La bahía de la escena 4 del capítulo IV: un estrecho, una boca entre dos islas y adentro los buques del desembarco. Al fondo, una salida angosta al norte.
## El lugar es inventado, parecido al de verdad. El Hermes y la Antelope son del autor. El mundo se cuenta desde el medio de la boca: X hacia adentro, -Z al norte.
## Igual que en Vuelo, el origen es el avión o la cámara, y "lugar()" dice en qué punto de la bahía está.

const HERMES: PackedScene = preload("res://assets/modelos/hermes.glb")
const ANTELOPE: PackedScene = preload("res://assets/modelos/antelope.glb")
## La Antelope, de costado al que entra, con estribor hacia la boca.
const LA_ANTELOPE := Vector3(2350, 0, 60)
const RUMBO_ANTELOPE := PI + 0.18
const PLAYA := Vector3(2200, 0, 1516)
## Por dónde se sale: la punta de la isla del norte y el canal.
const CANAL_X := 9250.0
## Cada uno: qué es, dónde y hacia dónde apunta la proa.
const ANCLADOS := [["transatlantico", Vector3(3250, 0, -330), 1.15], ["asalto", Vector3(3020, 0, 560), -1.9], ["logistico", Vector3(2640, 0, 900), -0.9], ["fragata", Vector3(2760, 0, -700), 1.9], ["logistico", Vector3(3620, 0, 330), 0.5],
	["logistico", Vector3(4150, 0, -380), 2.5], ["asalto", Vector3(4420, 0, 240), 1.9], ["transatlantico", Vector3(5050, 0, -180), -1.3], ["logistico", Vector3(4980, 0, 690), 0.9], ["fragata", Vector3(5650, 0, 330), 0.3],
	["logistico", Vector3(6050, 0, -420), 1.5], ["asalto", Vector3(6650, 0, 180), 2.2], ["fragata", Vector3(7500, 0, -260), 2.9]]
## Lanchas: desde dónde y hasta dónde van y vuelven a empezar.
const LANCHAS := [[Vector3(2990, 0, 680), Vector3(2290, 0, 1470)], [Vector3(2940, 0, 600), Vector3(2160, 0, 1455)], [Vector3(3180, 0, -200), Vector3(2380, 0, 1390)], [Vector3(2300, 0, 1350), Vector3(3130, 0, -180)],
	[Vector3(3600, 0, 430), Vector3(3500, 0, 1060)], [Vector3(4300, 0, 350), Vector3(4000, 0, 1040)], [Vector3(3950, 0, 1000), Vector3(4350, 0, 310)], [Vector3(3330, 0, -420), Vector3(4120, 0, -300)],
	[Vector3(2600, 0, 980), Vector3(2450, 0, 1400)], [Vector3(4980, 0, -60), Vector3(5300, 0, 1000)], [Vector3(3560, 0, 280), Vector3(3080, 0, 500)], [Vector3(2420, 0, 1380), Vector3(2960, 0, 720)], [Vector3(5600, 0, 200), Vector3(4600, 0, 180)], [Vector3(2250, 0, 900), Vector3(3100, 0, -260)]]
## Helicópteros: desde, hasta, alto y si llevan carga colgada.
const HELIS := [[Vector3(3000, 0, 520), Vector3(2240, 0, 1700), 46.0, true], [Vector3(2350, 0, 1800), Vector3(3250, 0, -250), 62.0, false], [Vector3(4400, 0, 200), Vector3(3500, 0, 1300), 55.0, true], [Vector3(3500, 0, 1400), Vector3(3650, 0, 250), 40.0, false], [Vector3(5650, 0, 300), Vector3(3250, 0, -350), 80.0, false], [Vector3(2640, 0, 850), Vector3(5000, 0, -100), 70.0, true]]

## 0: de día. 1: noche cerrada.
var noche := 0.0:
	set(cuanto):
		noche = cuanto
		atardecer(_atardece)
## Cómo está el cielo de la madrugada del final.
var alba := 0.0:
	set(cuanto):
		alba = cuanto
		_iluminado = Vector3.INF
var antelope: Node3D
var averia: Averia
var hermes: Node3D
## Los buques a los que les tiran, sin la Antelope.
var naves: Array[Node3D] = []
var fragatas: Array[Node3D] = []

var _van: Array[Dictionary] = []
var _cosas: Array[Node3D] = []
var _reloj := 0.0


func _ready() -> void:
	super()
	cierran = true


# --- El lugar

func armar_bahia() -> void:
	poner_islas(Vector3(4600, 0, 10950))
	# De a una cosa por cuadro, acá y en la flota: muchas nuevas juntas traban el dibujo
	for d: Array in [[Vector3(5100, 0, -10850), 0.0], [Vector3(13500, 0, 1500), 0.0], [Vector3(-6500, 0, 0), PI]]:
		if _costas.size() < 3:
			agregar_costa(d[0], d[1])
			await get_tree().process_frame
	_mar.set_shader_parameter("alto", 0.42)
	_tierra.set_shader_parameter("a_pie", 1.0)
	navegan = 0.0


## Todo lo que está adentro de la bahía.
func poner_flota(con_gente_de_cerca := false) -> void:
	quitar_flota()
	navegan = 0.0
	antelope = agregar_buque(ANTELOPE, "A_Antelope_Navegar", LA_ANTELOPE, RUMBO_ANTELOPE)
	averia = Averia.en(antelope.find_children("*", "Skeleton3D", true, false)[0], "Impacto_Estribor")
	for d: Array in ANCLADOS:
		var b: Node3D
		match d[0]:
			"fragata":
				b = agregar_buque(ANTELOPE, "A_Antelope_Navegar", d[1], d[2])
				Flota.sin_numero(b)
				fragatas.append(b)
			"transatlantico": b = _anclar(Flota.TRANSATLANTICO, d[1], d[2], 1.0)
			"asalto": b = _anclar(Flota.ASALTO, d[1], d[2], 0.8)
			_: b = _anclar(Flota.LOGISTICO, d[1], d[2], 0.7)
		naves.append(b)
		await get_tree().process_frame
	for i in LANCHAS.size():
		_mandar(Flota.lancha(self if con_gente_de_cerca and i < 3 else null), LANCHAS[i][0], LANCHAS[i][1], 5.2, 0.0, fposmod(i * 0.37, 1.0))
		if i % 2 == 1:
			await get_tree().process_frame
	for i in HELIS.size():
		var h := Flota.helicoptero(HELIS[i][3])
		_mandar(h, HELIS[i][0], HELIS[i][1], 31.0, HELIS[i][2], fposmod(0.15 + i * 0.29, 1.0))
		await get_tree().process_frame


func _anclar(modelo: PackedScene, donde: Vector3, hacia: float, linea: float) -> Node3D:
	var b := agregar_buque(modelo, "", donde, hacia)
	Flota.pintar(b, linea)
	return b


func quitar_flota() -> void:
	for d in _van:
		d.n.queue_free()
	_van.clear()
	for c in _cosas:
		c.queue_free()
	_cosas.clear()
	naves.clear()
	fragatas.clear()
	antelope = null
	averia = null
	hermes = null
	quitar_buques()


## Algo que va de un lado al otro y vuelve a salir. va: en qué parte del camino está, de 0 a 1.
func _mandar(n: Node3D, desde: Vector3, hasta: Vector3, rapido: float, alto: float, va := 0.0) -> Dictionary:
	add_child(n)
	var d := {"n": n, "a": desde, "b": hasta, "v": rapido, "alto": alto, "u": va, "vuelve": true}
	_van.append(d)
	return d


## El Hermes solo, en el mar abierto.
func poner_hermes(hacia := 0.0) -> void:
	quitar_flota()
	hermes = agregar_buque(HERMES, "A_Hermes_Navegar", lugar(), hacia)
	hermes.set_meta("donde", Vector3(lugar().x, 0, lugar().z))
	navegan = 1.0
	_mar.set_shader_parameter("buque_mide", Vector2(111, 13))
	_mar.set_shader_parameter("alto", 1.0)


## Gente, cajones, carpas y dos vehículos en la orilla.
func poblar_playa() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 21
	for d: Array in [["Cajones", Vector3(-26, 0, 26), 0.5], ["Carpa", Vector3(-44, 0, 44), 0.8], ["Carpa", Vector3(-55, 0, 36), 0.5], ["Coche", Vector3(-14, 0, 38), 2.2], ["Coche", Vector3(30, 0, 52), 0.6], ["Cajones", Vector3(33, 0, 24), -0.7], ["Cajones", Vector3(8, 0, 56), 1.6], ["Carpa", Vector3(52, 0, 60), -0.4]]:
		var n := Node3D.new()
		var m := Flota.pintar(Flota.PLAYA.instantiate() as Node3D)
		for p: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			p.visible = p.name.begins_with(d[0])
		n.add_child(m)
		n.rotation.y = d[2]
		_apoyar(n, PLAYA + (d[1] as Vector3))
		await get_tree().process_frame
	_vestir_playa(azar)
	# Los que están parados, de a grupos
	for g: Array in [["Agachado", 9, Vector3(-30, 0, 20), 9.0], ["Quieto", 12, Vector3(-10, 0, 30), 16.0], ["Quieto", 12, Vector3(28, 0, 36), 18.0], ["Agachado", 8, Vector3(40, 0, 48), 12.0], ["Caminar", 9, Vector3(10, 0, 78), 30.0]]:
		var lugares: Array[Transform3D] = []
		for i in int(g[1]):
			var p := PLAYA + (g[2] as Vector3) + Vector3(azar.randfn(0, g[3] * 0.5), 0, azar.randfn(0, g[3] * 0.35))
			p.y = tierra(p)
			lugares.append(Transform3D(Basis(Vector3.UP, azar.randf() * TAU), p - PLAYA))
		var n := Flota.parados(lugares, g[0], 0.3, self)
		n.set_meta("donde", PLAYA)
		add_child(n)
		_cosas.append(n)
		await get_tree().process_frame


## Pasto, piedras y cajones escaneados: en la playa la cámara está parada en el suelo.
func _vestir_playa(azar: RandomNumberGenerator) -> void:
	var paisaje := (load("res://escenas/paisaje_huella.tscn") as PackedScene).instantiate()
	var pasto := (paisaje.get_node("Matorral") as Matorral).pasto
	paisaje.free()
	var tomar := func(de: String, empieza: String) -> Array:
		var n := (load(de) as PackedScene).instantiate()
		var hay := n.find_children(empieza + "*", "MeshInstance3D", true, false).map(func(m: MeshInstance3D) -> Mesh: return m.mesh)
		n.free()
		return hay
	var matas: Array = tomar.call(Matorral.MODELOS, "Pasto_")
	var piedras: Array = tomar.call(Paisaje.ROCAS, "") .filter(func(m: Mesh) -> bool: return "boulder_0" in m.surface_get_material(0).resource_name).map(func(m: Mesh) -> Mesh:
			# Los escaneos son de otra tierra, más colorada
			var gris := m.duplicate() as Mesh
			var suyo := m.surface_get_material(0).duplicate() as BaseMaterial3D
			suyo.albedo_color = Color(0.50, 0.60, 0.74)
			gris.surface_set_material(0, suyo)
			return gris)
	# Las tupidas, pocas: cada una tiene miles de hojas
	var livianas := matas.filter(func(m: Mesh) -> bool: return m.get_faces().size() < 3000)
	var manchon := Paisaje.new(self, Callable())
	var lejanas: Array = [manchon._manchon(26, 5.0), manchon._manchon(20, 4.0)]
	manchon.free()
	for d: Array in [[matas, 400, 38.0, Vector2(1.8, 3.4), pasto, 1.0], [livianas, 8500, 52.0, Vector2(2.6, 5.4), pasto, 0.9], [lejanas, 2600, 240.0, Vector2(0.4, 0.8), null, 1.4], [piedras, 1300, 80.0, Vector2(0.03, 0.17), null, -0.4], [piedras, 60, 90.0, Vector2(0.25, 0.6), null, -0.4]]:
		var mallas: Array = d[0]
		var van: Array[Array] = []
		for m in mallas:
			van.append([])
		for i in int(d[1]):
			var u := azar.randf_range(-1.0, 1.0)
			var p := PLAYA + Vector3(u * absf(u) * float(d[2]), 0, -8.0 + absf(azar.randfn(0, 0.5)) * float(d[2]) * (1.0 if d[0] != piedras else 0.16))
			p.y = tierra(p)
			# Por donde baja la gente, el pasto está pisado
			if d[5] > 0.0 and p.x - PLAYA.x > -3.0 and p.x - PLAYA.x < 8.0 and p.z - PLAYA.z < 15.0:
				continue
			if p.y < float(d[5]) + (azar.randf() * 0.8 if d[5] > 0.0 else 0.0) or (d[0] == lejanas and p.distance_to(PLAYA) < 52.0):
				continue
			var t := azar.randf_range(d[3].x, d[3].y)
			var b := Basis(Vector3.UP, azar.randf() * TAU).scaled(Vector3(t, t * azar.randf_range(0.7, 1.1), t))
			van[i % mallas.size()].append(Transform3D(b, p - PLAYA - Vector3(0, 0.04 if d[5] > 0.0 else 0.2 * t, 0)))
		for k in mallas.size():
			_repetir(mallas[k], van[k], d[4])


func _repetir(malla: Mesh, lugares: Array, pinta: Material) -> void:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = malla
	m.instance_count = lugares.size()
	for i in lugares.size():
		m.set_instance_transform(i, lugares[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.material_override = pinta
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 900.0
	n.set_meta("donde", PLAYA)
	add_child(n)
	_cosas.append(n)


func _apoyar(n: Node3D, p: Vector3) -> void:
	p.y = tierra(p)
	# Acompaña la pendiente
	var n_ := Vector3(tierra(p - Vector3(2, 0, 0)) - tierra(p + Vector3(2, 0, 0)), 4.0, tierra(p - Vector3(0, 0, 2)) - tierra(p + Vector3(0, 0, 2))).normalized()
	n.basis = Basis(Quaternion(Vector3.UP, n_)) * n.basis
	n.set_meta("donde", p)
	add_child(n)
	_cosas.append(n)


## Columnas de humo sobre el mar y atrás de los cerros.
func humear(p: Vector3, alto: float, ancho: float, color: Color) -> Humareda:
	var h := Humareda.new()
	h.alto = alto
	h.ancho = ancho
	h.color = color
	h.viento = Vector3(22, 0, 7) * alto / 260.0
	h.set_meta("donde", p)
	add_child(h)
	h.local_coords = true
	((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2
	_cosas.append(h)
	return h


func mostrar_aviones(si: bool) -> void:
	for a in _aviones:
		a.visible = si


func _process(delta: float) -> void:
	super(delta)
	_reloj += delta
	var yo := lugar()
	if hermes:
		# Navega en el lugar: lo que corre es el agua
		hermes.position = Vector3(0, -altura, 0)
	for c in _cosas:
		c.position = (c.get_meta("donde") as Vector3) - yo
	for d in _van:
		var n: Node3D = d.n
		var a: Vector3 = d.a
		var b: Vector3 = d.b
		var largo := a.distance_to(b)
		d.u += d.v * delta / largo
		if d.u > 1.0 and d.vuelve:
			d.u = fposmod(d.u, 1.0)
		var p := a.lerp(b, minf(d.u, 1.0))
		var hacia := atan2(-(b.x - a.x), -(b.z - a.z))
		if noche > 0.0 and not n.has_node("Farol"):
			_poner_farol(n)
		if n.has_meta("rotor"):
			p.y = maxf(tierra(p), 0.0) + d.alto + 2.5 * sin(_reloj * 0.5 + a.x)
			n.rotation = Vector3(-0.09, hacia, 0.05 * sin(_reloj * 0.7 + a.z))
			Flota.girar_palas(n, delta)
			var carga := n.get_node_or_null("Carga") as Node3D
			if carga:
				carga.rotation = Vector3(0.16 + 0.05 * sin(_reloj * 0.9), _reloj * 0.2, 0.06 * sin(_reloj * 1.1))
		else:
			p.y = 0.18 * sin(_reloj * 1.3 + a.x)
			n.rotation = Vector3(0.025 * sin(_reloj * 1.7 + a.z) + (0.035 if d.u < 1.0 else 0.0), hacia, 0.03 * sin(_reloj * 1.1 + a.x))
		n.position = p - yo


## De noche cada lancha lleva su luz en la timonera y cada helicóptero la suya abajo.
func _poner_farol(n: Node3D) -> void:
	var f := Node3D.new()
	f.name = "Farol"
	n.add_child(f)
	f.position = Vector3(0, -1.6, -2.5) if n.has_meta("rotor") else Vector3(0.0, 5.6, 4.6)
	var foco := MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.16
	bola.height = 0.32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(4.0, 3.2, 2.1)
	bola.material = m
	foco.mesh = bola
	foco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(foco)
	# Solo las que están cerca alumbran de verdad
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.80, 0.55)
	l.light_energy = 13.0
	l.omni_range = 26.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 260.0
	l.distance_fade_length = 80.0
	f.add_child(l)


# --- La luz

## La mañana de mayo, con el sol bajo entrando por la boca del norte. De noche, apenas la luna.
func atardecer(cuanto: float) -> void:
	super(cuanto)
	if noche <= 0.0:
		return
	var luna := Color(0.55, 0.68, 1.0)
	_sol.light_color = _sol.light_color.lerp(luna, noche)
	_mar.set_shader_parameter("sol_color", _sol.light_color * lerpf(1.0, 0.34, noche))
	_nubes.set_shader_parameter("luz", Color(0.115, 0.155, 0.240))
	_nubes.set_shader_parameter("sombra", Color(0.022, 0.032, 0.058))


func _iluminar(ojo: float) -> bool:
	if not super(ojo):
		return false
	aire.adjustment_saturation = 1.22
	if noche > 0.0:
		_cielo.sky_top_color = _cielo.sky_top_color.lerp(Color(0.020, 0.036, 0.085), noche)
		_cielo.sky_horizon_color = _cielo.sky_horizon_color.lerp(Color(0.085, 0.125, 0.200), noche)
		_cielo.ground_horizon_color = _cielo.sky_horizon_color
		_cielo.ground_bottom_color = Color(0.016, 0.024, 0.042)
		_sol.light_energy = lerpf(_sol.light_energy, 0.85, noche)
		_relleno.light_energy = lerpf(0.55, 0.12, noche)
		aire.ambient_light_energy = lerpf(0.82, 1.35, noche)
		aire.fog_light_color = _cielo.sky_horizon_color
		aire.fog_sun_scatter = 0.0
		_nubes.set_shader_parameter("lejos", _cielo.sky_horizon_color)
	elif alba > 0.0:
		# Antes de que salga el sol: cielo celeste y rosa, todo sin sombra
		_cielo.sky_top_color = Color(0.10, 0.22, 0.46)
		_cielo.sky_horizon_color = Color(0.98, 0.60, 0.34)
		_cielo.ground_horizon_color = _cielo.sky_horizon_color
		_sol.light_energy = 1.7
		_sol.light_color = Color(1.0, 0.64, 0.38)
		aire.fog_light_color = Color(0.66, 0.50, 0.42)
		aire.fog_density = 0.00010
		aire.ambient_light_energy = 0.85
		_nubes.set_shader_parameter("luz", Color(1.12, 0.70, 0.44))
		_nubes.set_shader_parameter("sombra", Color(0.20, 0.27, 0.46))
		_nubes.set_shader_parameter("lejos", Color(0.86, 0.58, 0.42))
	return true
