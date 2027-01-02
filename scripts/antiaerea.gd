class_name Antiaerea
extends Node3D
## El fuego que le tiran a los aviones: trazadoras que suben desde varios lugares y granadas que revientan cerca.
## Apuntan adonde va a estar el avión si sigue derecho: el que dobla, zafa. Los lugares son del mundo que corre (ver Vuelo).

signal le_dieron
signal sale_misil

const TRAZADORAS := 220
const BOLAS := 14
const CHORROS := 10
const RAPIDAS := 620.0
const ALCANCE := 3600.0
## Más cerca que esto, la granada lastima.
const LASTIMA := 26.0

var vuelo: Vuelo
## Desde dónde tiran, en el mundo.
var bocas: Array[Vector3] = []
var tira := false
## Cuánto le erran, en metros.
var error := 34.0
## Cada cuántos segundos revienta una granada.
var cada := 0.55
## El suelo en un punto del mundo.
var suelo := Callable()

var _tiros: Array[Dictionary] = []
var _granadas: Array[Dictionary] = []
var _malla := MultiMeshInstance3D.new()
var _bolas: Array[GPUParticles3D] = []
var _luces: Array[OmniLight3D] = []
var _donde_bola: Array[Vector3] = []
var _chorros: Array[GPUParticles3D] = []
var _donde_chorro: Array[Vector3] = []
var _bola := 0
var _chorro := 0
var _falta_tiro := 0.0
var _falta_granada := 0.8
var _falta_sonido := 0.0
var _turno := 0
var _callan := 0.0
var _callan_granadas := 0.0


var _misiles: Array = []
var _estallidos: Array = []
var _fogonazos: Array[MeshInstance3D] = []
## Los cañones que se ven en tierra, por lugar.
var _puestos: Dictionary[Vector3, PuestoAntiaereo] = {}
var _tierras: Array[GPUParticles3D] = []
var _donde_tierra: Array[Vector3] = []
var _tierra := 0


func _init(de: Vuelo) -> void:
	vuelo = de


func _ready() -> void:
	var caja := BoxMesh.new()
	caja.size = Vector3(0.10, 0.10, 7.0)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color(5.5, 3.2, 1.4)
	luz.disable_fog = true
	caja.material = luz
	var varios := MultiMesh.new()
	varios.transform_format = MultiMesh.TRANSFORM_3D
	varios.mesh = caja
	varios.instance_count = TRAZADORAS
	varios.visible_instance_count = 0
	varios.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	_malla.multimesh = varios
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malla)
	for i in BOLAS:
		_bolas.append(_nube())
		_donde_bola.append(Vector3.ZERO)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.65, 0.3)
		l.omni_range = 260.0
		l.light_energy = 0.0
		_bolas[i].add_child(l)
		_luces.append(l)
	for i in 8:
		_tierras.append(_de_una(Mancha.HUMO, true, 18, 2.6, 7.0, Vector3.UP, 26.0, Vector2(6, 19), Vector3(1.5, -9, 0.5), Color(0.23, 0.17, 0.11, 0.92)))
		_donde_tierra.append(Vector3.ZERO)
	for i in CHORROS:
		_chorros.append(_columna())
		_donde_chorro.append(Vector3.ZERO)


## Pone un cañón con su gente en cada boca que esté en tierra.
func armar_puestos() -> void:
	for b in bocas:
		if _piso(b) > 0.0 and not _puestos.has(b):
			var p := PuestoAntiaereo.new(vuelo, Vector3(b.x, _piso(b) - 0.1, b.z))
			add_child(p)
			p.armar_polvo(self)
			_puestos[b] = p


## Hay uno en el aire que todavía lo sigue.
func lo_sigue() -> float:
	var cerca := INF
	for m in _misiles:
		if is_instance_valid(m) and m.sigue and not m._listo:
			cerca = minf(cerca, m.position.length())
	return cerca


func lanzar_misil(desde: Vector3) -> void:
	var va := vuelo.lugar() - desde
	var m := MisilAntiaereo.new(vuelo, desde, Vector3(va.x, 0, va.z).normalized() + Vector3.UP * 0.45)
	m.suelo = suelo
	add_child(m)
	_misiles = _misiles.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	_misiles.append(m)
	m.pego.connect(func() -> void:
		_revienta(m.donde, vuelo.lugar(), false)
		le_dieron.emit())
	m.erro.connect(func() -> void: _revienta(m.donde, vuelo.lugar(), false))
	sale_misil.emit()


func limpiar() -> void:
	tira = false
	for m in _misiles:
		if is_instance_valid(m):
			if is_instance_valid(m._rastro):
				m._rastro.queue_free()
			m.queue_free()
	_misiles.clear()
	for e in _estallidos:
		if is_instance_valid(e):
			e.queue_free()
	_estallidos.clear()
	bocas.clear()
	for p: PuestoAntiaereo in _puestos.values():
		p.queue_free()
	_puestos.clear()
	_tiros.clear()
	_granadas.clear()
	_malla.multimesh.visible_instance_count = 0


## La llamarada de la boca que acaba de tirar.
func _fogonazo(cual: int, b: Vector3) -> void:
	while _fogonazos.size() <= cual:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 7.0
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.render_priority = 2
		m.albedo_color = Color(7.0, 5.2, 3.4)
		m.albedo_texture = Mancha.resplandor()
		q.material = m
		f.mesh = q
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_meta("donde", b)
		add_child(f)
		_fogonazos.append(f)
	_fogonazos[cual].set_meta("donde", b)
	_fogonazos[cual].scale = Vector3.ONE * randf_range(0.7, 1.5) * clampf(b.distance_to(vuelo.lugar()) / 500.0, 0.6, 2.5)


func _process(delta: float) -> void:
	for f in _fogonazos:
		f.position = (f.get_meta("donde") as Vector3) - vuelo.lugar()
		f.scale = (f.scale * exp(-22.0 * delta)).max(Vector3.ONE * 0.001)
	_callan -= delta
	_callan_granadas -= delta
	var yo := vuelo.lugar()
	if tira and not bocas.is_empty():
		_tirar(yo, delta)
	var va := 0
	for t: Dictionary in _tiros:
		t.p += t.v * delta
		t.v.y -= 9.8 * delta
		t.queda -= delta
		if t.queda > 0.0 and t.p.y < _piso(t.p):
			t.queda = 0.0
			if _piso(t.p) <= 0.0 and t.p.distance_to(yo) < 700.0:
				_salpica(t.p)
			elif _piso(t.p) > 0.0 and t.p.distance_to(yo) < 900.0:
				levantar_tierra(t.p, 0.45)
		# La que pasa pegada, zumba
		if not t.has("paso") and t.p.distance_squared_to(yo) < 45.0 * 45.0:
			t.paso = true
			if _callan <= 0.0:
				_callan = 0.14
				RuidosVuelo.en(&"zumba", t.p - yo)
		if t.queda > 0.0 and va < TRAZADORAS:
			var v: Vector3 = t.v.normalized()
			_malla.multimesh.set_instance_transform(va, Transform3D(Basis.looking_at(v, Vector3.UP if absf(v.y) < 0.95 else Vector3.RIGHT).scaled_local(_grosor((t.p - yo).length())), t.p - yo))
			va += 1
	_malla.multimesh.visible_instance_count = va
	_tiros = _tiros.filter(func(t: Dictionary) -> bool: return t.queda > 0.0)
	for g: Dictionary in _granadas:
		g.falta -= delta
		if g.falta <= 0.0:
			_revienta(g.p, yo)
	_granadas = _granadas.filter(func(g: Dictionary) -> bool: return g.falta > 0.0)
	for i in BOLAS:
		_bolas[i].position = _donde_bola[i] - yo
		_luces[i].light_energy = move_toward(_luces[i].light_energy, 0.0, 320.0 * delta)
	for i in _tierras.size():
		_tierras[i].position = _donde_tierra[i] - yo
	for i in CHORROS:
		_chorros[i].position = _donde_chorro[i] - yo


## De lejos se ven porque brillan; de cerca son finitas.
static func _grosor(lejos: float) -> Vector3:
	var g := clampf(lejos / 130.0, 0.6, 5.0)
	return Vector3(g, g, clampf(lejos / 160.0, 0.35, 1.7))


func _piso(p: Vector3) -> float:
	return float(suelo.call(p)) if suelo.is_valid() else 0.0


func _tirar(yo: Vector3, delta: float) -> void:
	var cerca := bocas.filter(func(b: Vector3) -> bool: return b.distance_to(yo) < ALCANCE)
	if cerca.is_empty():
		return
	var corre := vuelo.adelante() * vuelo.rapidez
	_falta_tiro -= delta
	while _falta_tiro <= 0.0:
		_falta_tiro += 0.034
		_turno += 1
		# Cada boca tira ráfagas cortas y descansa
		var cual := int(_turno / 9.0) % cerca.size()
		if _turno % 9 > 6 or _tiros.size() >= TRAZADORAS:
			continue
		var b: Vector3 = cerca[cual]
		var tarda := b.distance_to(yo) / RAPIDAS
		var hacia := yo + corre * tarda + Vector3(randfn(0, 22), randfn(6, 14) + 4.9 * tarda * tarda, randfn(0, 22))
		_fogonazo(cual, b)
		if _puestos.has(b):
			_puestos[b].tiro()
		_tiros.append({"p": b, "v": (hacia - b).normalized() * RAPIDAS, "queda": tarda * 1.7 + 0.5})
	_falta_sonido -= delta
	if _falta_sonido <= 0.0:
		_falta_sonido = randf_range(0.35, 0.9)
		var b: Vector3 = cerca.pick_random()
		RuidosVuelo.de_lejos(&"canon_aa", b - yo, 1.6)
	_falta_granada -= delta
	if _falta_granada <= 0.0:
		_falta_granada = cada * randf_range(0.6, 1.4)
		var tarda := randf_range(0.8, 1.3)
		var p := yo + corre * tarda + Vector3(randfn(0, error), absf(randfn(0, error * 0.5)) - 4.0, randfn(0, error))
		p.y = maxf(p.y, _piso(p) + 6.0)
		_granadas.append({"p": p, "falta": tarda})


func _revienta(p: Vector3, yo: Vector3, lastima := true) -> void:
	if lastima:
		_donde_bola[_bola] = p
		_bolas[_bola].position = p - yo
		_bolas[_bola].restart()
		_luces[_bola].light_energy = 75.0
		vuelo.brillar(p, 0.30, 0.22)
		_bola = (_bola + 1) % BOLAS
	else:
		# El misil revienta con fuego, pedazos y chispas
		explotar(p, 0.2, false, p.y < 12.0)
	var lejos := p.distance_to(yo)
	# El misil se guarda el estampido grande; las granadas son muchas y taparían todo
	if not lastima:
		RuidosVuelo.en(&"misil_revienta", p - yo)
	elif _callan_granadas <= 0.0:
		_callan_granadas = 0.3
		RuidosVuelo.en(&"explosion_media", p - yo).volume_db -= 11.0
	Sonidos.temblo.emit(0.5 * (1.0 - smoothstep(20.0, 160.0, lejos)))
	if p.y < 26.0 and _piso(p) <= 0.0:
		_salpica(p)
	if lastima and lejos < LASTIMA:
		le_dieron.emit()


## Las bombas del jugador: agua, fuego y humo negro pegados al casco, y lo que tenía adentro que sigue explotando.
func estallar(p: Vector3, hacia: Vector3) -> void:
	var lado := hacia.cross(Vector3.UP)
	for d: Vector2 in [Vector2(-34, 16), Vector2(4, 26), Vector2(37, 15), Vector2(12, 46)]:
		_salpica(p + lado * d.x + hacia * d.y)
		_chorros[posmod(_chorro - 1, CHORROS)].scale = Vector3.ONE * 3.0
	explotar(p, 1.0, true)


func explotar(p: Vector3, mide := 1.0, arde := false, moja := true) -> Estallido:
	var e := Estallido.new(vuelo, p, mide, arde)
	e.en_agua = moja and _piso(p) <= 0.0
	add_child(e)
	_estallidos.append(e)
	return e


## La tierra y las piedras que vuelan donde pega algo.
func levantar_tierra(p: Vector3, mide := 1.0) -> void:
	_donde_tierra[_tierra] = Vector3(p.x, _piso(p), p.z)
	_tierras[_tierra].position = _donde_tierra[_tierra] - vuelo.lugar()
	_tierras[_tierra].scale = Vector3.ONE * mide
	_tierras[_tierra].restart()
	_tierra = (_tierra + 1) % _tierras.size()


## Un proyectil grande que se quedó corto: pega en la ladera, adelante.
func pique_en_tierra() -> void:
	var lado := vuelo.adelante().cross(Vector3.UP)
	var p := vuelo.lugar() + vuelo.adelante() * randf_range(260.0, 480.0) + lado * randf_range(50.0, 150.0) * (1.0 if randf() < 0.5 else -1.0)
	if _piso(p) <= 0.0:
		return
	p.y = _piso(p) + 3.0
	levantar_tierra(p, 2.4)
	explotar(p, 0.22)
	RuidosVuelo.de_lejos(&"explosion_media", p - vuelo.lugar())


## Lo que tira el cañón del buque: cae cerca del avión y levanta una columna de agua.
func pique_en_el_agua(desde: Vector3) -> void:
	var tarda := clampf(desde.distance_to(vuelo.lugar()) / 800.0, 0.4, 3.0)
	await get_tree().create_timer(tarda, false).timeout
	if not tira:
		return
	var lado := vuelo.adelante().cross(Vector3.UP)
	var p := vuelo.lugar() + vuelo.adelante() * randf_range(230.0, 420.0) + lado * randf_range(45.0, 130.0) * (1.0 if randf() < 0.5 else -1.0)
	if _piso(p) > 0.0:
		return
	for k in 3:
		_salpica(p + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))
		_chorros[posmod(_chorro - 1, CHORROS)].scale = Vector3.ONE * randf_range(1.6, 2.6)
	RuidosVuelo.de_lejos(&"agua_salta", p - vuelo.lugar())


func _salpica(p: Vector3) -> void:
	_donde_chorro[_chorro] = Vector3(p.x, 0.0, p.z)
	_chorros[_chorro].position = _donde_chorro[_chorro] - vuelo.lugar()
	_chorros[_chorro].scale = Vector3.ONE
	_chorros[_chorro].restart()
	_chorro = (_chorro + 1) % CHORROS


## La nube negra que queda en el aire después del fogonazo.
func _nube() -> GPUParticles3D:
	return _de_una(null, true, 16, 4.2, 9.5, Vector3.UP, 180.0, Vector2(1.5, 9), Vector3(1.5, 0.3, 0.5), Color(0.10, 0.097, 0.094, 0.95))


## El agua que levanta lo que cae.
func _columna() -> GPUParticles3D:
	return _de_una(null, true, 16, 2.2, 7.0, Vector3.UP, 7.0, Vector2(8, 21), Vector3(0, -13, 0), Color(0.88, 0.92, 0.94, 0.75))


func _de_una(hoja: Texture2D, sombra: bool, cuantas: int, dura: float, tamano: float, hacia: Vector3, abre: float, sale: Vector2, cae: Vector3, color: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.local_coords = true
	p.amount = cuantas
	p.lifetime = dura
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 1.5
	m.direction = hacia
	m.spread = abre
	m.initial_velocity_min = sale.x
	m.initial_velocity_max = sale.y
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.gravity = cae
	m.angle_max = 360.0
	m.scale_curve = Humareda._curva([Vector2(0, 0.25), Vector2(0.15, 0.8), Vector2(1, 1.3)] as Array[Vector2])
	m.alpha_curve = Humareda._curva([Vector2(0, 1.0), Vector2(0.4, 0.8), Vector2(1, 0.0)] as Array[Vector2])
	m.color = color
	m.anim_speed_min = 1.0
	m.anim_speed_max = 1.0
	p.process_material = m
	var mat := Mancha.animado(hoja if hoja else Mancha.BOCANADAS, sombra, Mancha.HOJA if hoja else 2)
	mat.render_priority = 2
	mat.proximity_fade_enabled = false
	var papel := QuadMesh.new()
	papel.size = Vector2.ONE * tamano
	papel.material = mat
	p.draw_pass_1 = papel
	p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	add_child(p)
	return p
