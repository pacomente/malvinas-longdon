class_name LaDefensa
extends ElAtaque
## "Los que quedan", escena 4: "Defensa en la posición". Una explosión tapó el puesto de Beto y él no contesta.
## Sosa va a buscarlo por arriba de la tierra que tapó la trinchera, y solo avanza mientras Martín lo cubre. Después lo desentierra, y hay que tener lejos a los que suben.
## Beto vive, pero quedó sordo: en lo peor le tira cargadores a Martín, como Martín se los llevó a él. Al final para el fuego, aclara un poco y se nombran.
## La trinchera, los británicos y la batalla son los de El ataque. Los diálogos los escribió Claude.

## Las mismas partes que en El ataque, con otros nombres: la primera y la última no se pelean.
enum Parte { NADIE_CONTESTA, SOSA, TIERRA, BETO, ULTIMA, FIN }
enum Sosa { PELEA, CRUZA, CAVA }

const SIGUE := "res://escenas/los_companeros.tscn"
const PUESTO_DE_SOSA := Vector3(-6.0, 0, -3.55)
## Lo que se derrumbó: de dónde a dónde, el ancho, y cuánto pasa del borde (o cuánto le falta).
const DERRUMBES: Array[Array] = [[Vector3(-8.8, 0, -3.25), Vector3(-10.2, 0, -2.45), 2.15, 0.36], [Vector3(-12.2, 0, -2.75), Vector3(-12.8, 0, -2.7), 1.75, -0.24]]
## Cuánto se hunde la tierra en el borde, para que no quede en el aire.
const SE_HUNDE := 1.15
const GRILLA_DE_TIERRA := 0.16
const PIEDRAS_SUELTAS := 26
## Por dónde se arrastra Sosa, a cuántos metros por segundo, y dónde cava: baja al puesto de Beto y le saca la tierra a la pendiente que quedó.
const CRUCE: Array[Vector3] = [Vector3(-6.0, 0, -3.55), Vector3(-7.4, 0, -3.6), Vector3(-8.6, 0, -3.25), Vector3(-10.0, 0, -2.5), Vector3(-11.4, 0, -2.6), Vector3(-12.2, 0, -2.75)]
const SE_ARRASTRA := 0.22
const CAVA_EN := Vector3(-11.4, 0, -2.75)
## Un tiro de Martín que pasa a estos metros de un inglés le da a Sosa estos segundos para avanzar.
const LOS_TAPA_A := 3.5
const DA_TIEMPO := 1.3
const TIEMPO_JUNTO := 4.0
## Los que pueden tirarle a Sosa: del medio para la izquierda.
const LADO_DE_SOSA := 3.0
const TARDA_EN_CAVAR := 46.0
## Si uno llega a estos metros del puesto de Beto, Sosa deja de cavar.
const ENCIMA_A := 10.5
const LLEGA_A_SU_PUESTO := 1.7
## Lo último: cuánto dura, con qué empieza Martín, y cuándo Beto le tira otro cargador.
const LA_ULTIMA := 72.0
const RESERVA := 40
const LE_QUEDAN_POCOS := 9
const CADA_CARGADOR := 9.0
## Dónde queda sentado Beto cuando lo sacan, y para dónde mira.
const SE_SIENTA_BETO := Vector3(-6.75, 0, -3.05)
const GIRO_DE_BETO := 1.35
## La luz de la noche cerrada y la de antes de que amanezca: cielo, ambiente, luna, bruma.
const DE_NOCHE: Array = [0.035, 0.24, 0.16, Color(0.014, 0.017, 0.023)]
const ACLARA: Array = [0.20, 0.62, 0.30, Color(0.085, 0.10, 0.125)]

## Cuánto aclaró, de 0 a 1.
var alba := 0.0

var _sosa_hace := Sosa.PELEA
## Metros que lleva cruzados, y segundos que le quedan para seguir.
var _cruzo := 0.0
var _tapados := 0.0
var _avanza := false
var _cavado := 0.0
var _acosado := false
var _casco: MeshInstance3D
var _contraluz: Contraluz
var _palada := 0.0


func _init() -> void:
	llegan_a = {Parte.SOSA: 14.5, Parte.TIERRA: 11.0, Parte.BETO: 12.0, Parte.ULTIMA: 7.0}
	siempre_hay = {Parte.SOSA: 6, Parte.TIERRA: 7, Parte.BETO: 0, Parte.ULTIMA: 10}


# --- El lugar

func _poner_mag() -> void:
	super()
	# El Beto que pelea no está: lo tapó la tierra
	_companeros.erase(_beto)
	_beto.hide()
	_beto.set_physics_process(false)
	_beto.collision_layer = 0
	for d in DERRUMBES:
		_derrumbar(d[0], d[1], d[2], d[3])
	_poner_casco()
	_martin.paso_un_tiro.connect(_cubre)
	# Los gritos de siempre que lo nombran, acá no van: no contesta
	for id: String in _dialogo.tabla.ids():
		if not id.begins_with("de_") and (_dialogo.tabla.filas(id)[0]["texto"] as String).contains("Beto"):
			_gritos._dicho[id] = INF


## El que está sentado en esta escena es Beto.
func _armar_quebrado() -> void:
	_quebrado.tono = Color(0.80, 0.73, 0.65)
	_sentar(_quebrado, "Beto", SE_SIENTA_BETO, GIRO_DE_BETO)
	_dialogo.lugares["Beto"] = _quebrado
	_mostrar_a_beto(false)


func _mostrar_a_beto(si: bool) -> void:
	_quebrado.visible = si
	_quebrado.process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED
	(_quebrado.get_node(^"Cuerpo/Bulto") as CollisionShape3D).disabled = not si


## A cada lado de un punto, el borde más bajo de la trinchera.
func _borde(punto: Vector3, costado: Vector3) -> float:
	return minf(_ataque.suelo_en(punto + costado * 1.9), _ataque.suelo_en(punto - costado * 1.9))


## Un montón de tierra que tapa la trinchera de un punto a otro. sube: cuánto pasa del borde.
func _derrumbar(desde: Vector3, hasta: Vector3, ancho: float, sube: float) -> void:
	var costado := (hasta - desde).normalized().cross(Vector3.UP)
	var bordes := Vector2(_borde(desde, costado), _borde(hasta, costado))
	var a := Vector2(desde.x, desde.z)
	var b := Vector2(hasta.x, hasta.z)
	var ruido := FastNoiseLite.new()
	ruido.seed = 5
	ruido.frequency = 0.9
	ruido.fractal_octaves = 4
	var esquina := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * ancho
	var mide := (a - b).abs() + Vector2.ONE * ancho * 2.0
	var lados := Vector2i((mide / GRILLA_DE_TIERRA).ceil()) + Vector2i.ONE
	var arma := SurfaceTool.new()
	arma.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in lados.y:
		for ix in lados.x:
			var p := esquina + Vector2(ix, iz) * GRILLA_DE_TIERRA
			var en := Geometry2D.get_closest_point_to_segment(p, a, b)
			var k := en.distance_to(p) / ancho + ruido.get_noise_2dv(p) * 0.22
			var alto := lerpf(bordes.x, bordes.y, en.distance_to(a) / a.distance_to(b)) + sube * (1.0 - k * k) - SE_HUNDE * smoothstep(0.55, 1.0, k)
			# Terrones: nada queda liso
			alto += ruido.get_noise_2dv(p * 3.1) * 0.16 + absf(ruido.get_noise_2dv(p * 9.0)) * 0.07
			arma.set_color(Color(1, 0, 1))
			arma.set_uv(p)
			arma.add_vertex(Vector3(p.x, alto, p.y))
	for iz in lados.y - 1:
		for ix in lados.x - 1:
			var i := iz * lados.x + ix
			for n: int in [i, i + 1, i + lados.x, i + 1, i + lados.x + 1, i + lados.x]:
				arma.add_index(n)
	arma.generate_normals()
	arma.generate_tangents()
	var tierra := MeshInstance3D.new()
	tierra.name = "Derrumbe"
	tierra.mesh = arma.commit()
	tierra.material_override = suelo
	add_child(tierra)
	_pisar_sobre(tierra)
	(tierra.get_child(0) as Piso).collision_layer = 1 | 4
	_piedras_sueltas(a, b, ancho)


## Lo que voló: piedras del parapeto y cascotes, medio enterrados.
func _piedras_sueltas(a: Vector2, b: Vector2, ancho: float) -> void:
	# El choque de la tierra recién puesta todavía no contesta
	for i in 2:
		await get_tree().physics_frame
	var rocas := (load("res://assets/escaneados/rocas_longdon.glb") as PackedScene).instantiate()
	var azar := RandomNumberGenerator.new()
	azar.seed = 8
	for i in PIEDRAS_SUELTAS:
		var cual: String = ["Canto", "Laja", "Cuna", "Cascote", "Astilla"][azar.randi() % 5]
		var malla := (rocas.find_child(cual) as MeshInstance3D).mesh
		var p := a.lerp(b, azar.randf()) + Vector2.from_angle(azar.randf() * TAU) * ancho * sqrt(azar.randf()) * 0.75
		var piedra := MeshInstance3D.new()
		piedra.mesh = malla
		var sucia := ($Pedregal as Pedregal)._mojar(malla.surface_get_material(0)).duplicate() as ShaderMaterial
		sucia.set_shader_parameter("tinte", Vector3(0.20, 0.17, 0.14))
		piedra.material_override = sucia
		add_child(piedra)
		var mide := azar.randf_range(0.07, 0.24)
		piedra.scale = Vector3.ONE * mide / maxf(malla.get_aabb().size.x, malla.get_aabb().size.z)
		piedra.rotation = Vector3(azar.randf_range(-0.6, 0.6), azar.randf() * TAU, azar.randf_range(-0.6, 0.6))
		piedra.position = _en_el_suelo(Vector3(p.x, 0, p.y)) + Vector3.UP * mide * 0.10
	rocas.free()


## Lo único que se ve de Beto: el casco, apoyado en la tierra.
func _poner_casco() -> void:
	var suyo := _beto._soldado.find_child("Casco", true, false) as MeshInstance3D
	var caja := suyo.mesh.get_aabb()
	_casco = MeshInstance3D.new()
	_casco.mesh = suyo.mesh
	_casco.material_override = suyo.get_surface_override_material(0)
	add_child(_casco)
	var escala := 0.29 / maxf(caja.size.x, caja.size.z)
	var giro := Basis.from_euler(Vector3(0.35, 0.8, -0.5))
	for i in 2:
		await get_tree().physics_frame
	_casco.global_transform = Transform3D(giro * escala, _en_el_suelo(CAVA_EN + Vector3(-0.1, 0, 0.42)) + Vector3.UP * 0.05 - giro * escala * caja.get_center())


# --- Los tiempos

func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("saltar") and momento == Parte.BETO and not _martin.libre:
		_apurado = true
		_dialogo.cortar()
		return
	super(evento)


func _despertar() -> void:
	_martin.libre = false
	_tablero.hide()
	Sonidos.bucle(&"viento_fuerte", 3.0)
	_empezar_la_batalla()
	_contraluz = get_node(^"Contraluz")
	await _nadie_contesta()
	_descubiertos = true
	paso = Paso.OLEADA
	await _pelear_desde(Parte.SOSA)


func _partes() -> Dictionary:
	return {Parte.SOSA: _cubrir_a_sosa, Parte.TIERRA: _sacarlo, Parte.BETO: _beto_vive, Parte.ULTIMA: _la_ultima}


## La noche se va de a poco: de una parte a la otra se ve un poco más.
func _aclarar(hasta: float, segundos: float) -> void:
	create_tween().tween_property(self, "alba", hasta, segundos)


func _process(_delta: float) -> void:
	if not _contraluz:
		return
	var aire := ($Ambiente as WorldEnvironment).environment
	aire.background_energy_multiplier = lerpf(DE_NOCHE[0], ACLARA[0], alba)
	aire.ambient_light_energy = lerpf(DE_NOCHE[1], ACLARA[1], alba)
	($Luna as DirectionalLight3D).light_energy = lerpf(DE_NOCHE[2], ACLARA[2], alba)
	_contraluz._oscuro = (DE_NOCHE[3] as Color).lerp(ACLARA[3], alba)


# --- 1. Nadie contesta

func _nadie_contesta() -> void:
	_cine.cerrar_franjas(true, true)
	($Pantalla/Punto as Control).hide()
	_ver_a_martin(true)
	_martin.ponerse(Recluta.Postura.AGACHADO)
	for c in _companeros:
		c._cartel.hide()
		c.cara.tirita = true
		_callar(c, true)
	_pantalla.mostrar_mensaje("Espacio: adelantar", 3.0)
	# El humo todavía sale de donde estaba Beto
	var puesto := _en_el_suelo(PUESTO_DE_BETO)
	_otra_bengala()
	await _pausa(Sonidos.BENGALA_PRENDE - 0.9)
	Explosion.en(self, puesto + Vector3(-1.5, 0, -4.5), false, 60.0)
	await _pausa(0.8)
	var desde := _en_el_suelo(Vector3(-7.6, 0, 0.6)) + Vector3.UP * 1.7
	_cine.plano(desde, puesto + Vector3(0.6, 0.3, 0), 50.0, puesto + Vector3.UP * 0.3, 8.0, desde + Vector3(-1.1, -0.35, -0.6), puesto + Vector3(0, 0.1, 0))
	_pantalla.abrir_telon(0.9 if not _apurado else 0.1)
	await _pausa(3.0)
	_sosa.cara.gesto = "Miedo"
	_mirar_a(_sosa, puesto + Vector3.UP * 0.6)
	_cara_de(_sosa, 1.0, 0.75, 0.02, 34.0, 0.12)
	await _pausa(0.9)
	await _decir("de_voy_1")
	_mirar_a(_sosa, _pozo + Vector3.UP * 1.4)
	await _decir("de_voy_2")
	await _pausa(0.7)
	_sosa.cara.gesto = "Enojo"
	_sosa.cara.fuerza = 0.5
	await _decir("de_voy_3")
	await _pausa(0.5)
	await _pantalla.cerrar_telon(0.25 if not _apurado else 0.1)
	_apurado = false
	_ver_a_martin(false)
	_martin.global_position = _pozo
	_martin.reset_physics_interpolation()
	_martin.ponerse(Recluta.Postura.PARADO)
	_martin.orientar(Basis.looking_at(Vector3(-0.45, -0.06, -1)))
	_martin.camara().make_current()
	_cine.cerrar_franjas(false, true)
	($Pantalla/Punto as Control).show()
	for c in _companeros:
		_mirar_a(c, null)
		c._cartel.show()
		_callar(c, false)
	_ataque.mandar([-1, 0, -1] as Array[int])
	_otra_bengala()
	await _pantalla.abrir_telon(0.4)
	_martin.libre = true
	_tablero.show()


# --- 2. Cubrir a Sosa

## Un tiro de Martín: si pasó cerca de uno de los que le tiran a Sosa, le da tiempo para avanzar.
func _cubre(desde: Vector3, hasta: Vector3) -> void:
	for b in _ataque.vivos:
		var pecho := b.global_position + Vector3.UP
		if b.global_position.x < LADO_DE_SOSA and Geometry3D.get_closest_point_to_segment(pecho, desde, hasta).distance_to(pecho) < LOS_TAPA_A:
			_tapados = minf(_tapados + DA_TIEMPO, TIEMPO_JUNTO)
			return


func _le_pueden_tirar() -> bool:
	return _ataque.vivos.any(func(b: Britanico) -> bool: return b.global_position.x < LADO_DE_SOSA)


## Qué hace Sosa: pelear como siempre, cruzar arrastrándose o cavar. Las dos últimas las mueve esta escena.
func _que_sosa(haga: Sosa) -> void:
	_sosa_hace = haga
	_sosa.set_physics_process(haga == Sosa.PELEA)
	_sosa._manos.fuerza = 0.0
	_sosa._soldado.punteria().encogido = 0.0
	if haga == Sosa.PELEA:
		_sosa._soldado.poner_arma("l1a1")
		return
	_sosa._pasar_a(Infante.Estado.CUBIERTO)
	_sosa._poner_alto(0.6)
	if haga == Sosa.CRUZA:
		_cruzo = 0.0
		_tapados = 0.0
		_sosa.cara.gesto = "Miedo"
	else:
		_cavado = 0.0
		_sosa.global_position = _en_el_suelo(CRUCE[-1])
		_sosa.reset_physics_interpolation()


func _largo_del_cruce() -> float:
	var largo := 0.0
	for i in range(1, CRUCE.size()):
		largo += CRUCE[i].distance_to(CRUCE[i - 1])
	return largo


func _physics_process(delta: float) -> void:
	super(delta)
	if _sosa_hace == Sosa.PELEA:
		return
	# Le tiran, pero no lo matan: la historia lo necesita
	_sosa.vida = Infante.VIDA
	if _sosa_hace == Sosa.CRUZA:
		_arrastrar_a_sosa(delta)
	else:
		_cavar(delta)


func _arrastrar_a_sosa(delta: float) -> void:
	_tapados = maxf(0.0, _tapados - delta)
	_avanza = _tapados > 0.0 or not _le_pueden_tirar()
	_sosa._soldado.mover("Arrastrarse" if _avanza else "Tierra", SE_ARRASTRA / Tirador.PASO["Arrastrarse"] * 1.5 if _avanza else 1.0)
	_sosa._soldado.posar("l1a1_Arrastrar" if _avanza else "l1a1_Tierra")
	_sosa._soldado.punteria().encogido = 0.0
	if not _avanza:
		return
	_cruzo += SE_ARRASTRA * delta
	var falta := _cruzo
	for i in range(1, CRUCE.size()):
		var tramo := CRUCE[i] - CRUCE[i - 1]
		if falta > tramo.length() and i < CRUCE.size() - 1:
			falta -= tramo.length()
			continue
		var p := CRUCE[i - 1] + tramo.normalized() * minf(falta, tramo.length())
		_sosa.global_position = Vector3(p.x, lerpf(_sosa.global_position.y, _ataque.suelo_en(p), 1.0 - exp(-6.0 * delta)), p.z)
		_sosa._girar(tramo, delta, 3.0)
		return


func _cubrir_a_sosa(yo: int) -> void:
	_aclarar(0.12, 30.0)
	_que_sosa(Sosa.CRUZA)
	_pantalla.mostrar_objetivo("Cubrí a Sosa: tirales a los que suben por la izquierda")
	var largo := _largo_del_cruce()
	var clavado := 0.0
	var otra := 4.0
	while yo == _intento and _cruzo < largo:
		await _esperar(0.1)
		_que_no_falten([-1, 0] if randf() < 0.4 else [-1])
		clavado = 0.0 if _avanza else clavado + 0.1
		otra -= 0.1
		if otra > 0.0:
			continue
		if clavado > 1.5:
			otra = INSISTEN * 0.7
			_gritos.charlar("de_fija_%d" % randi_range(1, 2), true)
		elif _avanza and _cruzo > largo * 0.35 and _cruzo < largo * 0.8:
			otra = INSISTEN
			_gritos.charlar("de_pasa_1", true)


# --- 3. La tierra

func _estan_encima() -> bool:
	return _ataque.vivos.any(func(b: Britanico) -> bool: return b.global_position.distance_to(_sosa.global_position) < ENCIMA_A)


## Saca la tierra con las manos, de rodillas. Si se le acercan, se tira al suelo.
func _cavar(delta: float) -> void:
	_acosado = _estan_encima()
	_sosa._soldado.poner_arma("l1a1" if _acosado else "nada")
	_sosa._soldado.mover("Tierra" if _acosado else "Agachado", 0.8)
	_sosa._soldado.posar("l1a1_Tierra" if _acosado else "l1a1_Bajo")
	_sosa._soldado.punteria().encogido = 0.0 if _acosado else 0.45
	_sosa._manos.fuerza = move_toward(_sosa._manos.fuerza, 0.0 if _acosado else 1.0, delta * 3.0)
	_sosa._girar((CAVA_EN if not _acosado else _sosa.global_position + Vector3(0.2, 0, -1)) - _sosa.global_position, delta, 5.0)
	if _acosado:
		return
	_cavado += delta
	_palada += delta * 1.25
	# Las dos manos se clavan adelante y tiran la tierra para atrás
	var hacia := (CAVA_EN - _sosa.global_position) * Vector3(1, 0, 1)
	hacia = hacia.normalized()
	var costado := hacia.cross(Vector3.UP)
	for lado: float in [1.0, -1.0]:
		var va := fmod(_palada + (0.12 if lado > 0.0 else 0.0), 1.0)
		var lejos := lerpf(0.66, 0.36, smoothstep(0.35, 0.9, va)) if va > 0.35 else lerpf(0.36, 0.66, va / 0.35)
		var p := _en_el_suelo(_sosa.global_position + hacia * lejos + costado * lado * 0.15)
		p.y += 0.02 + (0.20 * sin(PI * va / 0.35) if va < 0.35 else 0.0)
		if lado > 0.0:
			_sosa._manos.derecha = p
		else:
			_sosa._manos.izquierda = p
	if fmod(_palada, 1.0) < delta * 1.25:
		_efectos.polvo(_sosa._manos.derecha + Vector3.UP * 0.05, (Vector3.UP - hacia * 0.8).normalized())


func _sacarlo(yo: int) -> void:
	_aclarar(0.28, 40.0)
	_que_sosa(Sosa.CAVA)
	_gritos.charlar("de_tierra_1", true)
	_pantalla.mostrar_objetivo("Sosa encontró a Beto. Ocupá el puesto de Sosa, a la izquierda")
	_ataque.mandar([-1, -1, 0] as Array[int])
	var puesto := Vector2(PUESTO_DE_SOSA.x, PUESTO_DE_SOSA.z)
	var llego := false
	var espero := 0.0
	var aviso := 9.0
	var por_derecha := false
	while yo == _intento and _cavado < TARDA_EN_CAVAR:
		await _esperar(0.1)
		aviso -= 0.1
		espero += 0.1
		_que_no_falten([1, -1] if por_derecha and randf() < 0.5 else [-1])
		if not llego and (espero > 25.0 or Vector2(_martin.global_position.x, _martin.global_position.z).distance_to(puesto) < LLEGA_A_SU_PUESTO):
			llego = true
			_pantalla.mostrar_objetivo("Sosa está sacando a Beto. Que no se le acerquen")
		if _acosado and aviso <= 0.0:
			aviso = INSISTEN
			_gritos.charlar("de_cerca_1", true)
		if not por_derecha and _cavado > TARDA_EN_CAVAR * 0.45:
			# Y mientras tanto, del otro lado, a Ramón también se le vienen
			por_derecha = true
			_gritos.charlar("de_ramon_1", true)
			_ataque.mandar([1, 1, 0] as Array[int])
			_mortero(randf_range(9.0, 12.0))
	if yo != _intento:
		return
	_gritos.charlar("de_sale_1", true)
	_pantalla.mostrar_objetivo("")
	await _esperar(2.6)


# --- 4. Beto

func _beto_vive(yo: int) -> void:
	_apurado = false
	_martin.invulnerable = true
	# Una cae cerca y por un instante no se ve nada: cuando abre los ojos, Sosa ya lo trajo
	Explosion.en(self, _en_el_suelo(PUESTO_DE_SOSA + Vector3(1.5, 0, -7.0)), false, 60.0)
	await _pantalla.cerrar_telon(0.08)
	_que_sosa(Sosa.PELEA)
	_casco.hide()
	_mostrar_a_beto(true)
	_callar(_ramon, true)
	_callar(_sosa, true)
	_sosa._pasar_a(Infante.Estado.CUBIERTO)
	_sosa.global_position = _en_el_suelo(PUESTO_DE_SOSA + Vector3(1.65, 0, 1.35))
	_sosa.set_physics_process(false)
	_sosa.rotation.y = atan2(_sosa.global_position.x - SE_SIENTA_BETO.x, _sosa.global_position.z - SE_SIENTA_BETO.z)
	_sosa.reset_physics_interpolation()
	_sosa._cartel.hide()
	_quebrado.cara.gesto = "Miedo"
	_quebrado.cara.gesto_al_hablar = "Triste"
	_quebrado.cara.fuerza = 0.7
	_quebrado.cuerpo.torso = Vector3(0.20, 0, 0.06)
	_quebrado.cuerpo.tirita = 0.8
	_quebrado.cuerpo.respira = 28.0
	_quebrado.cuerpo.manias = false
	_quebrado.cuerpo.manos("pecho", 0.0)
	_quebrado.cuerpo.mano("l", "casco", 0.0)
	_quebrado.cuerpo.mirar(_quebrado.global_position + _quebrado.global_basis * Vector3(0.2, 0.2, 1.0))
	_quebrado.cuerpo.asentar()
	await _pausa(0.7)
	var luz := _agacharse_enfrente()
	luz.light_energy = 1.7
	luz.omni_range = 4.0
	var enfrente := _quebrado.global_basis.z
	var costado := _quebrado.global_basis.x
	var ojos := _quebrado.ojos()
	var desde := ojos + enfrente * 1.25 + costado * 0.15 + Vector3.UP * 0.12
	_cine.plano(desde, ojos + Vector3.DOWN * 0.12, 42.0, _quebrado, 9.0, desde - enfrente * 0.25, ojos + Vector3.DOWN * 0.08)
	_pantalla.abrir_telon(0.9 if not _apurado else 0.1)
	await _pausa(1.5)
	await _decir("de_beto_1")
	_quebrado.cuerpo.mirar(_cine, 2.2)
	_quebrado.cuerpo.torso = Vector3(0.08, 0, 0)
	await _pausa(0.9)
	await _decir("de_beto_2")
	await _decir("de_beto_3")
	_quebrado.cuerpo.mano("l", "oreja", 0.9)
	await _pausa(0.6)
	ojos = _quebrado.ojos()
	_cine.plano(ojos + enfrente * 0.95 - costado * 0.22 + Vector3.UP * 0.04, ojos + Vector3.DOWN * 0.05, 30.0, _quebrado, 7.0)
	_cine.seguir(_quebrado)
	await _decir("de_beto_4")
	await _pausa(0.4)
	# Sosa, sin aire, con las manos todavía negras
	_sosa.cara.gesto = ""
	_mirar_a(_sosa, _quebrado.ojos())
	_cara_de(_sosa, 1.0, 0.5, -0.02, 36.0, 0.08)
	await _pausa(0.5)
	await _decir("de_beto_5")
	_quebrado.cuerpo.mirar(_sosa.boca(), 2.4)
	_quebrado.cuerpo.mano("l", "juntas", 0.9)
	_quebrado.cuerpo.mano("r", "juntas", 0.9)
	ojos = _quebrado.ojos()
	_cine.plano(ojos + enfrente * 1.05 + costado * 0.12 + Vector3.UP * 0.04, ojos + Vector3.DOWN * 0.05, 32.0, _quebrado, 9.0)
	_cine.seguir(_quebrado)
	await _decir("de_beto_6")
	_quebrado.cuerpo.mirar(_cine, 2.2)
	await _decir("de_beto_7")
	_quebrado.cara.gesto = "Sonrisa"
	_quebrado.cara.gesto_al_hablar = "Sonrisa"
	_quebrado.cara.fuerza = 0.35
	await _decir("de_beto_8")
	await _pausa(1.6)
	_apurado = false
	_mirar_a(_sosa, null)
	_sosa._cartel.show()
	_a_cargar()
	_dejarlo(yo, luz)


## Beto se queda sentado al lado de Sosa, llenando cargadores.
func _a_cargar() -> void:
	_quebrado.cara.gesto = "Miedo"
	_quebrado.cara.gesto_al_hablar = "Enojo"
	_quebrado.cara.fuerza = 0.5
	_quebrado.cuerpo.torso = Vector3(0.22, 0, 0)
	_quebrado.cuerpo.tirita = 0.6
	_quebrado.cuerpo.respira = 20.0
	_quebrado.cuerpo.manos("juntas", 0.8)
	_quebrado.cuerpo.mirar(_quebrado.global_position + _quebrado.global_basis * Vector3(0, 0.15, 0.7))


# --- 5. La última

## No queda nada en los cajones.
func _vaciar_cajones(si: bool) -> void:
	for caja: CajaMunicion in find_children("*Municion", "CajaMunicion", false, false):
		caja.collision_layer = 1 if si else 1 | 2


func _la_ultima(yo: int) -> void:
	paso = Paso.OLEADA
	_aclarar(0.6, 60.0)
	_mostrar_a_beto(true)
	_casco.hide()
	_a_cargar()
	_que_sosa(Sosa.PELEA)
	_sosa.ubicar()
	for c in _companeros:
		_callar(c, false)
	_vaciar_cajones(true)
	_martin.arma.cartuchos = _martin.arma.capacidad
	_martin.reserva = RESERVA
	_martin.granadas = 1
	_martin.cambio.emit()
	Sonidos.bucle(&"batalla_lejana", 3.0)
	_gritos.charlar("de_todo_1", true)
	_pantalla.mostrar_objetivo("No queda munición en el cajón. Que no pasen")
	_ataque.mandar([0, -1, 1, 0, 1, -1, 0] as Array[int])
	_otra_bengala()
	var va := 0.0
	var otro := 0.0
	var grito := false
	while yo == _intento and va < LA_ULTIMA:
		await _esperar(0.5)
		if yo != _intento:
			return
		va += 0.5
		otro -= 0.5
		_que_no_falten([[1, 0], [0, -1], [0]].pick_random(), 0 if va < LA_ULTIMA - 14.0 else 5)
		if otro <= 0.0 and _martin.en_pie() and _martin.reserva + _martin.arma.cartuchos <= LE_QUEDAN_POCOS:
			otro = CADA_CARGADOR
			_tirarle_un_cargador()
		if not grito and va >= LA_ULTIMA * 0.5:
			grito = true
			_gritos.charlar("de_nadie_1", true)
			_pantalla.mostrar_objetivo("Resistí. Beto te tira cargadores")
			for i in 2:
				_mortero(randf_range(8.0, 11.0))
				await _esperar(0.6)
				va += 0.6
	if yo != _intento:
		return
	await _se_van(yo)


## Lo que en la escena anterior hizo Martín por él. Grita de más, porque no se oye.
func _tirarle_un_cargador() -> void:
	_quebrado.cuerpo.mano("r", "abierta", 0.35)
	_quebrado.cuerpo.mirar(_martin.camara(), 4.0)
	_gritos.charlar("de_toma_%d" % randi_range(1, 2), true)
	var malla := (_beto._soldado.find_child("Arma_l1a1_Cargador", true, false) as MeshInstance3D).mesh
	var vuela := MeshInstance3D.new()
	vuela.mesh = malla
	add_child(vuela)
	var caja := malla.get_aabb()
	var escala := 0.19 / maxf(caja.size.x, maxf(caja.size.y, caja.size.z))
	var desde := _quebrado.ojos() + Vector3.UP * 0.2
	await _esperar(0.35)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var giro := Basis.from_euler(Vector3(k * 7.0, k * 3.0, 0)) * escala
		vuela.global_transform = Transform3D(giro, desde.lerp(_martin.pecho(), k) + Vector3.UP * 4.0 * 0.9 * k * (1.0 - k) - giro * caja.get_center()), 0.0, 1.0, 0.8)
	await t.finished
	vuela.queue_free()
	_a_cargar()
	if not _martin.en_pie():
		return
	_martin.reserva += _martin.arma.capacidad
	_martin._sonar("cambio", 0.0)
	_martin.cambio.emit()


## Dejan de tirar y bajan, corriendo de a uno, hasta perderse en el humo.
func _se_van(yo: int) -> void:
	_martin.invulnerable = true
	paso = Paso.RESPIRO
	_ataque.set_physics_process(false)
	_ataque.tiran_a_la_vez = 0
	en_calma = true
	_pantalla.mostrar_objetivo("")
	Sonidos.parar(&"batalla_lejana", 6.0)
	_aclarar(1.0, 14.0)
	for b: Britanico in _ataque.vivos.duplicate():
		if b.estado == Infante.Estado.ASOMADO:
			b._pasar_a(Infante.Estado.CUBIERTO)
		var baja := _en_el_suelo(Vector3(b.global_position.x * 1.15, 0, maxf(b.global_position.z - 34.0, -62.0)))
		get_tree().create_timer(randf_range(0.0, 3.0), false).timeout.connect(func() -> void:
			if is_instance_valid(b) and b.vivo():
				b.correr_por(_ataque.camino(b.global_position, baja)))
	await _esperar(2.4)
	_gritos.charlar("de_bajan_1", true)
	for c in _companeros:
		_callar(c, true)
	await _hasta(func() -> bool: return not _dialogo.activo(), yo, 8.0)
	await _esperar(2.0)


# --- 6. Se nombran

func _cerrar_la_escena() -> void:
	momento = Parte.FIN
	paso = Paso.FIN
	_apurado = false
	_martin.libre = false
	_tablero.hide()
	($Pantalla/Punto as Control).hide()
	_pantalla.mostrar_objetivo("")
	await _pantalla.cerrar_telon(0.7)
	Sonidos.parar(&"viento_fuerte", 4.0)
	Sonidos.bucle(&"viento_suave", 3.0)
	alba = 1.0
	# Alrededor también dejaron de tirar
	en_calma = true
	if has_node(^"Lejanos"):
		$Lejanos.queue_free()
	for b in _ataque.vivos:
		b.hide()
		b.set_physics_process(false)
	_martin.global_position = _pozo
	_martin.reset_physics_interpolation()
	_martin.ponerse(Recluta.Postura.AGACHADO)
	_martin.orientar(Basis.looking_at(Vector3(0.1, -0.05, -1)))
	_ver_a_martin(true)
	for c in _companeros:
		c._cartel.hide()
		c.ubicar()
		_callar(c, true)
		c.cara.gesto = ""
	_cine.cerrar_franjas(true, true)
	var atras := _pozo + Vector3(-1.3, 1.95, 2.3)
	_cine.plano(atras, _pozo + Vector3(0.8, 0.6, -6.0), 50.0, _pozo + Vector3.UP, 14.0, atras + Vector3(0.3, -0.2, -0.6))
	_pantalla.abrir_telon(1.8 if not _apurado else 0.1)
	await _pausa(4.2)
	await _decir("de_lista_1")
	await _pausa(0.8)
	_cara_de(_sosa, 1.0, -0.55, 0.0, 34.0, 0.13)
	await _pausa(0.8)
	await _decir("de_lista_2")
	await _pausa(0.7)
	_ramon.cara.gesto = "Triste"
	_ramon.cara.fuerza = 0.5
	_cara_de(_ramon, 0.9, 0.5, -0.03, 32.0)
	await _decir("de_lista_3")
	_mirar_a(_ramon, _pozo + Vector3.UP)
	await _pausa(0.8)
	await _decir("de_lista_4")
	await _pausa(0.9)
	# Beto no contesta. Otra vez
	_cine.plano(_pozo + Vector3(0.9, 1.5, 2.3), _pozo + Vector3(-1.6, 0.75, -2.0), 42.0, _pozo + Vector3.UP, 9.0, _pozo + Vector3(0.7, 1.4, 1.9))
	await _decir("de_lista_5")
	await _pausa(2.6)
	await _decir("de_lista_6")
	await _pausa(1.0)
	var enfrente := _quebrado.global_basis.z
	var ojos := _quebrado.ojos()
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.62, 0.74, 1.0)
	luz.light_energy = 1.1
	luz.omni_range = 4.0
	luz.light_specular = 0.0
	add_child(luz)
	luz.global_position = ojos + enfrente * 1.0 + Vector3.UP * 0.9
	_cine.plano(ojos + enfrente * 1.15 + _quebrado.global_basis.x * 0.25 + Vector3.UP * 0.05, ojos + Vector3.DOWN * 0.08, 34.0, _quebrado, 9.0)
	_cine.seguir(_quebrado)
	await _pausa(1.5)
	_quebrado.cuerpo.mirar(_martin.camara(), 3.2)
	_quebrado.cuerpo.torso = Vector3(0.06, 0, 0)
	_quebrado.cara.gesto = "Sonrisa"
	_quebrado.cara.gesto_al_hablar = "Sonrisa"
	_quebrado.cara.fuerza = 0.3
	await _pausa(0.4)
	await _decir("de_lista_7")
	await _pausa(2.0)
	await _pantalla.cerrar_telon(1.2)
	terminado = true
	_pantalla.mostrar_titulo("Todavía eran cuatro.")
	Sonidos.parar(&"viento_suave", 5.0)
	await _esperar(4.0)
	_pantalla.mostrar_final("Seguir: los compañeros", SIGUE)


# --- Volver a empezar

func _puede_hablar(quien: String) -> bool:
	# Mientras cava o se arrastra, Sosa solo dice lo de la historia
	return quien != "Beto" and not (quien == "Sosa" and _sosa_hace != Sosa.PELEA) and super(quien)


func _donde_vuelve() -> Vector3:
	return _en_el_suelo(PUESTO_DE_SOSA + Vector3(0.7, 0, 0.45)) + Vector3.UP * 0.05 if momento == Parte.TIERRA else _pozo


func _al_volver() -> void:
	_sosa_hace = Sosa.PELEA
	_vaciar_cajones(false)
	if momento == Parte.SOSA:
		_ataque.mandar([-1, 0, -1] as Array[int])
