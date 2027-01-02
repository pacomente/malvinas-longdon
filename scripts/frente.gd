class_name FrenteDeGuerra
extends Node3D
## La batalla que sigue alrededor mientras el jugador vuela: columnas de humo y fuego, artillería que cae en las laderas, trazadoras que
## suben de otros lados, granadas que revientan lejos y otra pareja de aviones que pasa y ataca. Nada de esto lastima al jugador.
## Va colgado de Vuelo y corre con el mundo. Es inventado: no representa un día ni un lugar.

const TRAZADORAS := 150
const BRILLOS := 18
const LUCES := 5
const NUBES := 12
const TIERRAS := 8
## Dónde arde algo en el valle: z, cuánto al costado del camino y cuánto mide el humo.
const ARDE := [[7300.0, -640.0, 300.0], [5600.0, 250.0, 150.0], [4200.0, -980.0, 380.0], [2700.0, 300.0, 170.0], [1500.0, -720.0, 330.0],
	[-300.0, -230.0, 160.0], [-1900.0, 820.0, 380.0], [-3700.0, -260.0, 170.0], [-5000.0, 900.0, 340.0], [-6700.0, -300.0, 180.0], [-8300.0, 700.0, 360.0]]

var vuelo: Vuelo
var fuego: Antiaerea
var ruta: Callable
## A qué distancia de las islas empieza a oírse.
var se_oye_a := 13000.0
var tablero: TableroVuelo
## Si está, la pareja ataca eso: un lugar del mundo.
var blanco: Variant = null

var _tiros: Array[Dictionary] = []
var _malla := MultiMeshInstance3D.new()
var _brillos: Array[MeshInstance3D] = []
var _brillo := 0
var _luces: Array[OmniLight3D] = []
var _luz := 0
var _nubes: Array[GPUParticles3D] = []
var _nube := 0
var _tierras: Array[GPUParticles3D] = []
var _tierra := 0
var _quietos: Array[Node3D] = []
var _pareja: Array[Node3D] = []
var _estela: Rastros
var _van: Array[Vector3] = []
var _pasa := -1.0
var _falta_pareja := 5.0
var _solto := false
var _falta := 0.5
var _falta_bola := 0.0
var _callan := 0.0
var _callan_rafagas := 0.0
var _hay := 0.0
var _tiempo := 0.0
var _azar := RandomNumberGenerator.new()


func _init(de: Vuelo, con: Antiaerea, camino: Callable) -> void:
	vuelo = de
	fuego = con
	ruta = camino


func _ready() -> void:
	_azar.seed = 82
	_armar_trazadoras()
	var brillo := QuadMesh.new()
	brillo.size = Vector2.ONE
	brillo.material = Estallido._suma(Mancha.resplandor(), Color(6.0, 4.2, 2.4), true)
	for i in BRILLOS:
		var b := MeshInstance3D.new()
		b.mesh = brillo
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.set_meta("donde", Vector3.ZERO)
		b.hide()
		add_child(b)
		_brillos.append(b)
	for i in LUCES:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.60, 0.28)
		l.omni_range = 520.0
		l.light_energy = 0.0
		l.set_meta("donde", Vector3.ZERO)
		add_child(l)
		_luces.append(l)
	for i in NUBES:
		var n := fuego._de_una(null, true, 14, 7.0, 13.0, Vector3.UP, 180.0, Vector2(1.5, 9), Vector3(1.5, 0.3, 0.5), Color(0.09, 0.088, 0.086, 0.95))
		n.reparent(self)
		n.set_meta("donde", Vector3.ZERO)
		_nubes.append(n)
	for i in TIERRAS:
		var t := fuego._de_una(Mancha.HUMO, true, 20, 5.0, 7.5, Vector3.UP, 24.0, Vector2(6, 17), Vector3(1.5, -5, 0.5), Color(0.20, 0.155, 0.11, 0.92))
		t.reparent(self)
		t.set_meta("donde", Vector3.ZERO)
		_tierras.append(t)
	for d: Array in ARDE:
		_que_arda(vuelo.en_las_islas(ruta.call(d[0]) + d[1], d[0]), d[2])
	for i in 2:
		var a := vuelo._poner_avion(5 + i)
		a.reparent(self)
		vuelo._encender_motor(a)
		a.hide()
		_pareja.append(a)
		_van.append(Vector3.ZERO)
	_estela = Rastros.new(vuelo)
	_estela.color = Color(0.20, 0.20, 0.21, 0.42)
	_estela.dura = 2.6
	_estela.ancho = Vector2(0.7, 6.0)
	add_child(_estela)
	Sonidos.bucle(&"guerra_fondo", 0.2)


func _exit_tree() -> void:
	Sonidos.parar(&"guerra_fondo", 0.8)


func _armar_trazadoras() -> void:
	var caja := BoxMesh.new()
	caja.size = Vector3(0.10, 0.10, 7.0)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color(5.0, 2.7, 1.1)
	luz.disable_fog = true
	luz.render_priority = 2
	caja.material = luz
	var varios := MultiMesh.new()
	varios.transform_format = MultiMesh.TRANSFORM_3D
	varios.mesh = caja
	varios.instance_count = TRAZADORAS
	varios.visible_instance_count = 0
	varios.custom_aabb = AABB(Vector3.ONE * -6000.0, Vector3.ONE * 12000.0)
	_malla.multimesh = varios
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malla)


## Un camión quemándose, o un depósito: el fuego abajo, el humo negro que se dobla con el viento y el resplandor en el pasto.
func _que_arda(p: Vector3, alto: float) -> void:
	p.y = vuelo.tierra(p)
	if p.y < 1.0:
		return
	var n := Node3D.new()
	n.set_meta("donde", p)
	add_child(n)
	_quietos.append(n)
	var h := Humareda.new()
	h.alto = alto * 1.5
	h.ancho = alto * 0.14
	h.color = Color(0.040, 0.037, 0.036, 0.85)
	h.viento = Vector3(24, 0, 8) * alto / 300.0
	n.add_child(h)
	h.local_coords = true
	h.visibility_range_end = 9000.0
	((h.draw_pass_1 as QuadMesh).material as StandardMaterial3D).render_priority = 2
	var f := fuego._de_una(Mancha.FUEGO, false, 22, 1.3, alto * 0.055, Vector3.UP, 16.0, Vector2(4, 11), Vector3(3, 3, 1), Color(2.6, 1.7, 1.1, 0.95))
	f.reparent(n)
	f.position = Vector3(0, 2, 0)
	f.one_shot = false
	f.explosiveness = 0.0
	var m := f.process_material as ParticleProcessMaterial
	m.emission_sphere_radius = alto * 0.022
	m.damping_min = 0.0
	m.damping_max = 0.0
	m.alpha_curve = Humareda._curva([Vector2(0, 0.0), Vector2(0.15, 1.0), Vector2(0.6, 0.8), Vector2(1, 0.0)] as Array[Vector2])
	f.emitting = true
	f.visibility_range_end = 5000.0
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.50, 0.18)
	l.omni_range = alto * 0.42
	l.light_energy = 14.0
	l.position.y = alto * 0.05
	l.distance_fade_enabled = true
	l.distance_fade_begin = 2500.0
	n.add_child(l)
	n.set_meta("luz", l)
	if alto < 200.0:
		var c := preload("res://assets/modelos/camion.glb").instantiate() as Node3D
		c.rotation.y = p.x
		n.add_child(c)
		var quemado := Cabina._mate(Color(0.030, 0.026, 0.024), 0.95)
		for parte: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			parte.material_override = quemado
			parte.visibility_range_end = 1100.0


## El suelo de las islas o el agua.
func _piso(p: Vector3) -> float:
	return maxf(vuelo.tierra(p), 0.0)


func _process(delta: float) -> void:
	_tiempo += delta
	var yo := vuelo.lugar()
	var faltan := yo.z - vuelo.en_las_islas(0, 0).z - 9000.0
	_hay = (1.0 - smoothstep(1500.0, se_oye_a, faltan)) * (1.0 - smoothstep(500.0, 1500.0, vuelo.altura))
	_mover(yo, delta)
	_sonar(delta)
	_falta_bola -= delta
	_callan -= delta
	_callan_rafagas -= delta
	if faltan < 2500.0 and vuelo.altura < 900.0:
		_falta -= delta
		if _falta <= 0.0:
			_falta = _azar.randf_range(0.14, 0.62)
			_pasa_algo(yo)
	_llevar_pareja(yo, delta, faltan)


func _sonar(delta: float) -> void:
	if not Sonidos.sonando(&"guerra_fondo"):
		return
	var p := Sonidos._bucles[&"guerra_fondo"]
	if not is_instance_valid(p):
		return
	p.bus = RuidosVuelo.CANAL
	# Con el misil cerca, la batalla queda atrás
	var cede := lerpf(0.35, 1.0, smoothstep(400.0, 1500.0, tablero.misil)) if tablero else 1.0
	var quiere := Sonidos.tabla.filas[&"guerra_fondo"].volumen_db + linear_to_db(maxf(_hay * cede, 0.0005))
	p.volume_db = lerpf(maxf(p.volume_db, -66.0), quiere, 1.0 - exp(-4.0 * delta))


func _mover(yo: Vector3, delta: float) -> void:
	for n in _quietos:
		n.position = (n.get_meta("donde") as Vector3) - yo
		(n.get_meta("luz") as OmniLight3D).light_energy = 15.0 + 5.0 * sin(_tiempo * 17.0 + n.position.x) * sin(_tiempo * 7.3)
	for b in _brillos:
		if b.visible:
			b.position = (b.get_meta("donde") as Vector3) - yo
			b.scale *= exp(-9.0 * delta)
			b.visible = b.scale.x > 1.0
	for l in _luces:
		l.position = (l.get_meta("donde") as Vector3) - yo
		l.light_energy *= exp(-6.0 * delta)
	for n: GPUParticles3D in _nubes + _tierras:
		n.position = (n.get_meta("donde") as Vector3) - yo
	var va := 0
	for t in _tiros:
		t.p += t.v * delta
		t.v.y -= 9.8 * delta
		t.queda -= delta
		if t.queda > 0.0 and va < TRAZADORAS:
			var v: Vector3 = t.v.normalized()
			_malla.multimesh.set_instance_transform(va, Transform3D(Basis.looking_at(v, Vector3.UP if absf(v.y) < 0.95 else Vector3.RIGHT).scaled_local(Antiaerea._grosor((t.p - yo).length())), t.p - yo))
			va += 1
	_malla.multimesh.visible_instance_count = va
	_tiros = _tiros.filter(func(t: Dictionary) -> bool: return t.queda > 0.0)


## Un lugar de la batalla, adelante: a esos metros, y al costado entre uno y otro.
func _un_lugar(yo: Vector3, cerca: float, lejos: float, lado: float, mas: float) -> Vector3:
	var va := _azar.randf_range(cerca, lejos)
	var medio := vuelo.en_las_islas(0, 0)
	var z := yo.z - va - medio.z
	var x := _azar.randf_range(lado, mas) * (1.0 if _azar.randf() < 0.5 else -1.0)
	var p := vuelo.en_las_islas(ruta.call(z) + x, z)
	p.y = _piso(p)
	return p


func _pasa_algo(yo: Vector3) -> void:
	var que := _azar.randf()
	if que < 0.30:
		# Un cañonazo lejos, atrás de los cerros o en la ladera
		var p := _un_lugar(yo, 1500.0, 4200.0, 350.0, 1500.0)
		_brillar(p + Vector3.UP * 6.0, _azar.randf_range(120.0, 230.0))
		_oir(&"explosion_lejos", p, -4.0)
	elif que < 0.62:
		var cerca := _azar.randf() < 0.4
		var p := _un_lugar(yo, 380.0, 900.0, 90.0, 260.0) if cerca else _un_lugar(yo, 800.0, 1900.0, 130.0, 620.0)
		impacto(p, _azar.randf_range(2.6, 4.6))
		if cerca and _falta_bola <= 0.0:
			# De las de cerca, cada tanto una es grande: bola de fuego, pedazos y humo
			_falta_bola = 2.2
			fuego.explotar(p + Vector3.UP * 4.0, 0.36)
	elif que < 0.80:
		_rafaga(_un_lugar(yo, 700.0, 3200.0, 220.0, 1300.0))
	else:
		var p := _un_lugar(yo, 700.0, 2600.0, 60.0, 800.0)
		p.y += _azar.randf_range(130.0, 520.0)
		_brillar(p, 60.0)
		_poner(_nubes, _nube, p, _azar.randf_range(2.2, 3.6))
		_nube = (_nube + 1) % NUBES
		_oir(&"explosion_media", p, -10.0)


## Cae un proyectil: fogonazo, tierra o agua, y la luz en el suelo.
func impacto(p: Vector3, mide: float) -> void:
	_brillar(p + Vector3.UP * 4.0 * mide, 36.0 * mide)
	_luces[_luz].set_meta("donde", p + Vector3.UP * 14.0)
	_luces[_luz].light_energy = 60.0 * mide
	_luz = (_luz + 1) % LUCES
	vuelo.brillar(p + Vector3.UP * 5.0, 0.30 * mide, 0.35)
	if vuelo.tierra(p) > 0.0:
		_poner(_tierras, _tierra, p, mide)
		_tierra = (_tierra + 1) % TIERRAS
	else:
		fuego._salpica(p)
		fuego._chorros[posmod(fuego._chorro - 1, Antiaerea.CHORROS)].scale = Vector3.ONE * mide * 0.8
	_oir(&"explosion_media" if p.distance_to(vuelo.lugar()) < 900.0 else &"explosion_lejos", p, -3.0)


func _poner(de: Array[GPUParticles3D], cual: int, p: Vector3, mide: float) -> void:
	de[cual].set_meta("donde", p)
	de[cual].position = p - vuelo.lugar()
	de[cual].scale = Vector3.ONE * mide
	de[cual].restart()


func _brillar(p: Vector3, mide: float) -> void:
	var b := _brillos[_brillo]
	_brillo = (_brillo + 1) % BRILLOS
	b.set_meta("donde", p)
	b.position = p - vuelo.lugar()
	b.scale = Vector3.ONE * mide
	b.show()


## Una ametralladora de allá, que le tira a otro.
func _rafaga(p: Vector3) -> void:
	p.y += 3.0
	var a := _azar.randf() * TAU
	var va := Vector3(cos(a) * 0.8, _azar.randf_range(0.30, 0.95), sin(a) * 0.8).normalized()
	for i in _azar.randi_range(7, 13):
		if _tiros.size() >= TRAZADORAS:
			break
		var v := (va + Vector3(_azar.randfn(0, 0.02), _azar.randfn(0, 0.02), _azar.randfn(0, 0.02))).normalized() * 560.0
		# Salen en fila: la de atrás viene de más atrás
		_tiros.append({"p": p + v * 0.07 * i, "v": v, "queda": _azar.randf_range(2.6, 3.6)})
	_brillar(p, 24.0)
	if _callan_rafagas <= 0.0:
		_callan_rafagas = _azar.randf_range(1.0, 2.2)
		_que_suene(&"canon_aa" if _azar.randf() < 0.5 else &"rafaga_lejos", p, -3.0)


func _oir(id: StringName, p: Vector3, db: float) -> void:
	if _callan <= 0.0:
		_callan = _azar.randf_range(0.45, 1.1)
		_que_suene(id, p, db)


## Tarda lo que tarda en llegar, y no tapa al misil.
func _que_suene(id: StringName, p: Vector3, db: float) -> void:
	db -= 4.0
	var va := p - vuelo.lugar()
	if tablero and tablero.misil < 1500.0:
		db -= 8.0
	Sonidos._en(minf(va.length() / Sonidos.VELOCIDAD, 2.5), func() -> void: RuidosVuelo.en(id, va.limit_length(420.0)).volume_db += db)


## Manda a la pareja a un buque.
func atacar(donde: Vector3) -> void:
	blanco = donde
	_pasa = -1.0
	_falta_pareja = 0.0


## Otros dos A-4B que vienen de atrás, pasan por arriba con todo y siguen: en la bahía van a otro buque.
func _llevar_pareja(yo: Vector3, delta: float, faltan: float) -> void:
	if _pasa < 0.0:
		_falta_pareja -= delta
		if _falta_pareja > 0.0 or faltan > 1500.0 or vuelo.altura > 600.0:
			return
		_pasa = 0.0
		_solto = false
		var lado := 1.0 if _azar.randf() < 0.5 else -1.0
		for i in 2:
			_van[i] = yo - vuelo.adelante() * (210.0 + i * 70.0) + vuelo.adelante().cross(Vector3.UP) * lado * (38.0 + i * 34.0) + Vector3.UP * (30.0 + i * 9.0)
			_pareja[i].show()
			_estela.cortar(i)
		RuidosVuelo.en(&"avion_rasante", Vector3(lado * 40.0, 30.0, 0.0)).volume_db -= 2.0
		Sonidos.temblo.emit(0.25)
	_pasa += delta
	for i in 2:
		var p := _van[i]
		var va: Vector3
		if blanco != null and not _solto:
			va = ((blanco as Vector3) + Vector3(i * 40.0, 34.0, 0) - p).normalized()
		elif blanco != null:
			va = Vector3(-0.35, 0.10, -1.0).normalized()
		else:
			var medio := vuelo.en_las_islas(0, 0)
			var z := p.z - medio.z
			va = Vector3(medio.x + ruta.call(z - 700.0) + (70.0 if i else -40.0) - p.x, 0, -700.0).normalized()
			var alto := maxf(_piso(p + va * 300.0), _piso(p + va * 650.0)) + 62.0 + i * 12.0
			va.y = clampf((alto - p.y) * 0.004, -0.25, 0.35)
			va = va.normalized()
		var antes: Basis = _pareja[i].basis
		var quiere := Basis.looking_at(va)
		var dobla := antes.z.cross(quiere.z).y
		_pareja[i].basis = antes.slerp(quiere * Basis(Vector3.BACK, clampf(dobla * 14.0, -1.0, 1.0)), 1.0 - exp(-1.9 * delta)).orthonormalized()
		_van[i] = p - _pareja[i].basis.z * (vuelo.rapidez + (150.0 if blanco != null else 92.0)) * delta
		_pareja[i].position = _van[i] - yo
		_estela.anotar(i, _van[i] + _pareja[i].basis.z * 5.0)
	if blanco != null and not _solto and _van[0].distance_to(blanco) < 90.0:
		_solto = true
		_bombas(blanco)
	if _pasa > (25.0 if blanco != null else 11.0):
		_pasa = -1.0
		_falta_pareja = _azar.randf_range(9.0, 15.0)
		blanco = null
		for a in _pareja:
			a.hide()


func _bombas(p: Vector3) -> void:
	await get_tree().create_timer(0.7, false).timeout
	if not is_inside_tree():
		return
	for x: float in [-46.0, 52.0]:
		impacto(Vector3(p.x + x, 0.0, p.z + 18.0), 4.2)
	fuego.explotar(p + Vector3.UP * 7.0, 0.8, true)
	_que_suene(&"explosion_buque", p, 0.0)
