class_name JugarAtaque
extends Node
## Juega "El ataque" con teclas y mouse simulados, como lo haría alguien: tira, recarga, va a buscar los cargadores, a Beto y a Ramón.
## Lo usan probar_ataque y video_ataque.

## Por la trinchera, pasando por atrás de Sosa.
const SALIDA_IZQUIERDA: Array[Vector3] = [Vector3(-1.4, 0, 0.0), Vector3(-2.9, 0, -0.5), Vector3(-4.2, 0, -2.1), Vector3(-6.0, 0, -2.6), Vector3(-8.1, 0, -3.6), Vector3(-9.8, 0, -2.35), Vector3(-10.9, 0, -2.3)]
const A_LO_DE_RAMON: Array[Vector3] = [Vector3(-9.8, 0, -2.35), Vector3(-8.1, 0, -3.6), Vector3(-6.0, 0, -2.6), Vector3(-4.2, 0, -2.1), Vector3(-2.9, 0, -0.5), Vector3(-1.4, 0, 0.0), Vector3(0.0, 0, 0.2), Vector3(1.7, 0, 0.2), Vector3(3.2, 0, -1.25), Vector3(5.2, 0, -1.3), Vector3(6.5, 0, -2.7), Vector3(7.3, 0, -3.1)]

var m: ElAtaque
var t: Combatiente
## No lo dejan caer: para filmar de corrido.
var aguanta := true
var espera_la_orden := true
var saca_del_cajon := true
var anda := false

var _meta := Vector2.ZERO


func empezar(cual: ElAtaque) -> void:
	m = cual
	t = m._martin
	anda = true
	while not t.libre:
		await get_tree().physics_frame
	_mirar(Vector3(-1.0, 0.4, -16))
	if espera_la_orden:
		while not m._descubiertos:
			await _pasa(0.1)
		await _pasa(0.35)
	await _pelear(func() -> bool: return m.momento >= ElAtaque.Momento.BETO)
	await _por_cargadores()
	await _pelear(func() -> bool: return m.momento >= ElAtaque.Momento.RAMON)
	await _ir(A_LO_DE_RAMON)
	await _de_frente(m._hablarle)
	await _tecla(KEY_E)
	await _pasa(1.0)
	while not t.libre:
		await _pasa(0.1)
	await _pelear(func() -> bool: return m.momento >= ElAtaque.Momento.FIN)
	anda = false


func _por_cargadores() -> void:
	var caja: Node3D
	for c: CajaMunicion in m.find_children("*Municion", "CajaMunicion", false, false):
		if caja == null or c.global_position.distance_to(m._pozo) < caja.global_position.distance_to(m._pozo):
			caja = c
	await _pasa(0.8)
	for i in 6:
		_mirar(_centro(caja))
		await _pasa(0.7)
		await _tecla(KEY_E)
		await _pasa(0.3)
		if m._dar.habilitado:
			break
	await _ir(SALIDA_IZQUIERDA)
	await _de_frente(m._dar)
	await _tecla(KEY_E)
	await _pasa(2.4)


## Primero frena: corriendo sigue de largo más de medio metro.
func _de_frente(g: Gesto) -> void:
	await _pasa(0.6)
	_mirar(g.global_position + Vector3.UP * 0.8)
	await _pasa(0.7)
	if t.enfocado() != g:
		print("no enfoca a ", g.cartel, " desde ", t.global_position)


func _centro(caja: Node3D) -> Vector3:
	for f: CollisionShape3D in caja.find_children("*", "CollisionShape3D", true, false):
		var medio := Vector3.ZERO
		var puntos := (f.shape as ConvexPolygonShape3D).points
		for p in puntos:
			medio += p / puntos.size()
		return f.global_transform * medio
	return caja.global_position


func _process(delta: float) -> void:
	if not anda or not t.libre:
		return
	if aguanta:
		t.vida = maxf(t.vida, 55.0)
	var k := 1.0 - exp(-7.5 * delta)
	t.rotation.y = lerp_angle(t.rotation.y, _meta.y, k)
	t._ojos.rotation.x = lerpf(t._ojos.rotation.x, _meta.x, k)


func _pasa(segundos: float) -> void:
	for i in int(ceilf(segundos * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame


func _mirar(punto: Vector3, arriba := 0.0) -> void:
	var d := punto - t._ojos.global_position
	_meta = Vector2(atan2(d.y, Vector2(d.x, d.z).length()) + arriba, atan2(-d.x, -d.z))


func _ir(puntos: Array[Vector3]) -> void:
	_apretar(KEY_W, true)
	_apretar(KEY_SHIFT, true)
	for p in puntos:
		var falta := 7.0
		while Vector2(t.global_position.x - p.x, t.global_position.z - p.z).length() > 0.45 and falta > 0.0:
			_mirar(Vector3(p.x, t._ojos.global_position.y - 0.12, p.z))
			await _pasa(0.05)
			falta -= 0.05
		if falta <= 0.0:
			print("no llegó a ", p, ", quedó en ", t.global_position)
	_apretar(KEY_SHIFT, false)
	_apretar(KEY_W, false)


## El más cercano de los que se ven.
func _objetivo() -> Britanico:
	var mejor: Britanico = null
	for b in m._ataque.vivos:
		if m._ataque.se_ve(t._ojos.global_position, b.global_position + Vector3.UP * 0.8) and (not mejor or b.global_position.distance_to(t.global_position) < mejor.global_position.distance_to(t.global_position)):
			mejor = b
	return mejor


func _pelear(hasta: Callable) -> void:
	var tiros := 0
	while not hasta.call():
		if not t.libre:
			await _pasa(0.2)
			continue
		if t.trabado or t.arma.cartuchos < 3:
			await _tecla(KEY_CTRL)
			await _tecla(KEY_R)
			await _pasa(2.8)
			await _tecla(KEY_CTRL)
			await _pasa(0.3)
		if t.reserva == 0 and saca_del_cajon:
			t.reabastecer()
		var b := _objetivo()
		if b == null:
			await _pasa(0.2)
			continue
		tiros += 1
		if tiros % 8 == 5 and b.global_position.distance_to(t.global_position) > 11.0 and t.granadas > 0:
			_mirar(b.global_position, 0.02)
			await _pasa(0.4)
			await _tecla(KEY_G)
			await _pasa(0.9)
			continue
		for i in 7:
			if b.vivo():
				_mirar(b.global_position + Vector3.UP * 0.8)
				await _pasa(0.07)
		for i in 3:
			if not b.vivo() or t.trabado or hasta.call():
				break
			_mirar(b.global_position + Vector3(randf_range(-0.2, 0.2), 0.8, 0))
			_boton(true)
			await _pasa(0.07)
			_boton(false)
			await _pasa(0.28)


func _boton(si: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = si
	Input.parse_input_event(e)


func _apretar(cual: Key, si: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.keycode = cual
	e.pressed = si
	Input.parse_input_event(e)


func _tecla(cual: Key) -> void:
	_apretar(cual, true)
	await _pasa(0.07)
	_apretar(cual, false)
	await _pasa(0.07)
