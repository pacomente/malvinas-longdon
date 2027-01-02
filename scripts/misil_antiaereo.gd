class_name MisilAntiaereo
extends Node3D
## Un misil que persigue al avión del jugador. Dobla menos que el avión: el que gira fuerte cuando lo tiene cerca, zafa; el que se pega al agua, también.
## Las distancias y velocidades están pensadas para que se pueda esquivar, no son las de uno real.

signal pego
signal erro

const RAPIDO := 430.0
const GIRA := 0.62
const VIVE := 8.5
const REVIENTA := 16.0

var vuelo: Vuelo
var donde := Vector3.ZERO
var va := Vector3.UP
var suelo := Callable()
## Deja de seguirlo cuando lo perdió.
var sigue := true

var _tiempo := 0.0
var _cerca := INF
var _antes := -1.0
var _rastro: Rastros
var _cuerpo := Node3D.new()
var _listo := false
var _motor: AudioStreamPlayer3D
var _paso := false


func _init(de: Vuelo, desde: Vector3, hacia: Vector3) -> void:
	vuelo = de
	donde = desde
	va = hacia.normalized()


func _ready() -> void:
	_rastro = Rastros.new(vuelo)
	_rastro.dura = 5.5
	_rastro.ancho = Vector2(0.5, 5.5)
	_rastro.punta = 45.0
	_rastro.color = Color(0.88, 0.88, 0.87, 0.85)
	get_parent().add_child.call_deferred(_rastro)
	add_child(_cuerpo)
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.10
	tubo.bottom_radius = 0.10
	tubo.height = 1.5
	tubo.material = Cabina._mate(Color(0.72, 0.72, 0.68), 0.4)
	var t := MeshInstance3D.new()
	t.mesh = tubo
	t.rotation.x = PI * 0.5
	_cuerpo.add_child(t)
	for gira in 2:
		var aleta := BoxMesh.new()
		aleta.size = Vector3(0.7, 0.02, 0.35)
		aleta.material = tubo.material
		var a := MeshInstance3D.new()
		a.mesh = aleta
		a.rotation.z = gira * PI * 0.5
		_cuerpo.add_child(a)
	var fuego := QuadMesh.new()
	fuego.size = Vector2.ONE * 3.2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.render_priority = 3
	m.disable_fog = true
	m.albedo_color = Color(5.0, 3.0, 1.4)
	m.albedo_texture = Mancha.resplandor()
	fuego.material = m
	var f := MeshInstance3D.new()
	f.name = "Fuego"
	f.mesh = fuego
	f.position.z = 1.1
	_cuerpo.add_child(f)
	RuidosVuelo.de_lejos(&"misil_tiran", (donde - vuelo.lugar()).limit_length(900.0), 0.5)
	_motor = RuidosVuelo.en(&"misil_motor", Vector3.ZERO)
	_motor.reparent(self, false)
	_motor.position = Vector3.ZERO
	_motor.volume_db = -30.0
	_poner()


func _poner() -> void:
	position = donde - vuelo.lugar()
	if va.length() > 0.1:
		_cuerpo.basis = Basis.looking_at(va, Vector3.UP if absf(va.normalized().y) < 0.95 else Vector3.RIGHT)
	# De lejos el fuego tiene que verse
	(_cuerpo.get_node("Fuego") as Node3D).scale = Vector3.ONE * clampf(position.length() / 140.0, 0.8, 11.0) * randf_range(0.8, 1.2)


func _process(delta: float) -> void:
	if _listo:
		if _rastro.vacio():
			_rastro.queue_free()
			queue_free()
		return
	_tiempo += delta
	var yo := vuelo.lugar()
	var falta := yo - donde
	var lejos := falta.length()
	# Arranca despacio y agarra velocidad
	var rapido := lerpf(120.0, RAPIDO, smoothstep(0.0, 1.4, _tiempo))
	if sigue and _tiempo > 0.35:
		var llega := minf(lejos / maxf(rapido, 1.0), 2.5)
		var hacia := (falta + vuelo.adelante() * vuelo.rapidez * llega * 0.9).normalized()
		var puede := GIRA * delta
		# De cerca no le da para seguir un giro cerrado
		if lejos < 750.0 and absf(vuelo.giro.z) > 0.65:
			puede *= 0.30
		if yo.y < 17.0 and lejos < 1200.0:
			puede *= 0.35
		var a := va.angle_to(hacia)
		if a > 0.0001:
			va = va.slerp(hacia, minf(1.0, puede / a)).normalized()
		if a > 1.35 and _tiempo > 1.5:
			sigue = false
	donde += va * rapido * delta
	_poner()
	_rastro.anotar(0, donde - va * 1.4)
	lejos = donde.distance_to(yo)
	var se_va := lejos > _cerca + 6.0
	_cerca = minf(_cerca, lejos)
	_oirse(lejos, delta)
	var piso := float(suelo.call(donde)) if suelo.is_valid() else 0.0
	if lejos < REVIENTA:
		_terminar(true)
	elif (se_va and _cerca < 130.0) or _tiempo > VIVE or donde.y < piso + 0.5:
		_terminar(false)


## El motor se oye más agudo mientras se acerca. Un instante antes de cruzarse suena el zumbido de la pasada.
func _oirse(lejos: float, delta: float) -> void:
	var viene := (_antes - lejos) / maxf(delta, 0.001) if _antes > 0.0 else 0.0
	_antes = lejos
	_motor.volume_db = move_toward(_motor.volume_db, 4.0, 60.0 * delta)
	_motor.pitch_scale = lerpf(_motor.pitch_scale, clampf(340.0 / maxf(340.0 - viene * 0.55, 150.0), 0.62, 1.75), 1.0 - exp(-10.0 * delta))
	if not _paso and viene > 60.0 and lejos < viene * 0.75:
		_paso = true
		RuidosVuelo.en(&"misil_pasa", position.limit_length(60.0))


func _terminar(le_dio: bool) -> void:
	_listo = true
	_cuerpo.hide()
	_motor.queue_free()
	if le_dio:
		pego.emit()
	else:
		erro.emit()
